import 'dart:async';
import 'dart:io';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:webview_flutter/webview_flutter.dart';
import 'package:webview_flutter_android/webview_flutter_android.dart';
import '../net/net_sensor.dart';
import '../net/ua_http_client.dart';
import '../link/signal_center.dart';
import '../link/vault_store.dart';
import 'offline_stage.dart';

// ============================================================
// PORTAL STAGE — full-screen WebView shell
// ============================================================
// Renders the approved URL immersively in both orientations.
//
// Baked-in hardening:
//   • back never exits the app (walks WebView history instead)
//   • debounced connectivity drop → offline stage (700ms absorbs the
//     VPN interface flicker)
//   • onWebResourceError instantly covers the native error page with a
//     spinner; DNS/disconnect codes skip the redundant probe
//   • too-many-redirects retry (max 3) from the last good main-frame url
//   • landscape safe-zone padding so content never slides under the
//     camera cutout; portrait keeps the status-bar gap
//   • JS injections: safe-area killer + keyboard scroll-into-view
//   • file upload, third-party cookies, gesture-free video autoplay
// ============================================================

/// Deferred pre-warm hook (kept intentionally light).
Future<void> warmPortalEngine() async {}

class PortalStage extends StatefulWidget {
  final String url;
  final VaultStore vault;
  final SignalCenter signals;
  final NetSensor sensor;

  const PortalStage({
    super.key,
    required this.url,
    required this.vault,
    required this.signals,
    required this.sensor,
  });

  @override
  State<PortalStage> createState() => _PortalStageState();
}

class _PortalStageState extends State<PortalStage>
    with WidgetsBindingObserver {
  late final WebViewController _web;
  bool _spinning = true;
  bool _routedOffline = false;
  StreamSubscription<List<ConnectivityResult>>? _netSub;
  Timer? _dropDebounce;

  String? _lastMainFrameUrl;
  int _redirectRetries = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    SystemChrome.setPreferredOrientations(const [
      DeviceOrientation.portraitUp,
      DeviceOrientation.portraitDown,
      DeviceOrientation.landscapeLeft,
      DeviceOrientation.landscapeRight,
    ]);
    _goImmersive();
    _buildController();
    _wireConnectivity();

    widget.signals.onLiveUrl = (url) {
      if (mounted) _web.loadRequest(Uri.parse(url));
    };
  }

  void _goImmersive() {
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _goImmersive();
  }

  void _buildController() {
    _web = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setUserAgent(furyHttp.userAgent)
      ..setBackgroundColor(Colors.black)
      ..enableZoom(false)
      ..setNavigationDelegate(
        NavigationDelegate(
          onPageStarted: (_) {
            if (mounted) setState(() => _spinning = true);
          },
          onPageFinished: (_) {
            if (mounted) setState(() => _spinning = false);
            _redirectRetries = 0;
            _killSafeArea();
            _fixKeyboard();
          },
          onWebResourceError: _onWebError,
          onHttpError: (_) {},
          onNavigationRequest: _onNavRequest,
        ),
      );

    _tuneAndroid();
    _web.loadRequest(Uri.parse(widget.url));
  }

  void _onWebError(WebResourceError error) {
    if (error.isForMainFrame != true) return;
    final blurb = error.description.toLowerCase();

    final isRedirectLoop = blurb.contains('too_many_redirects') ||
        blurb.contains('too many redirects') ||
        error.errorCode == -1007 ||
        error.errorCode == -9;
    if (isRedirectLoop &&
        _lastMainFrameUrl != null &&
        _redirectRetries < 3) {
      _redirectRetries++;
      _web.loadRequest(Uri.parse(_lastMainFrameUrl!));
      return;
    }

    // Cover the native error page immediately.
    if (mounted) setState(() => _spinning = true);

    final dnsOrDrop = blurb.contains('name_not_resolved') ||
        blurb.contains('internet_disconnected') ||
        blurb.contains('network_changed') ||
        error.errorCode == -105 ||
        error.errorCode == -106 ||
        error.errorCode == -21;

    if (dnsOrDrop) {
      _bailToOffline();
    } else {
      _bailToOfflineIfDown();
    }
  }

  NavigationDecision _onNavRequest(NavigationRequest request) {
    final uri = Uri.tryParse(request.url);
    if (uri == null) return NavigationDecision.prevent;
    const inApp = {'http', 'https', 'about', 'data', 'blob'};
    if (inApp.contains(uri.scheme)) {
      if (request.isMainFrame) _lastMainFrameUrl = request.url;
      return NavigationDecision.navigate;
    }
    _launchExternal(uri);
    return NavigationDecision.prevent;
  }

  void _tuneAndroid() {
    if (!Platform.isAndroid) return;
    if (_web.platform is! AndroidWebViewController) return;
    final android = _web.platform as AndroidWebViewController;
    android.setMediaPlaybackRequiresUserGesture(false);
    android.setOnShowFileSelector(_pickFiles);

    final cookies = AndroidWebViewCookieManager(
      AndroidWebViewCookieManagerCreationParams
          .fromPlatformWebViewCookieManagerCreationParams(
        const PlatformWebViewCookieManagerCreationParams(),
      ),
    );
    cookies.setAcceptThirdPartyCookies(android, true);
  }

  Future<List<String>> _pickFiles(FileSelectorParams params) async {
    try {
      final result = await FilePicker.platform.pickFiles(
        allowMultiple: params.mode == FileSelectorMode.openMultiple,
        type: FileType.any,
      );
      if (result != null) {
        return result.files
            .where((f) => f.path != null)
            .map((f) => Uri.file(f.path!).toString())
            .toList();
      }
    } catch (_) {}
    return const [];
  }

  void _wireConnectivity() {
    _netSub = widget.sensor.changes.listen((results) {
      final allDown = results.every((r) => r == ConnectivityResult.none);
      if (!allDown) {
        _dropDebounce?.cancel();
        return;
      }
      _dropDebounce?.cancel();
      _dropDebounce = Timer(const Duration(milliseconds: 700), () {
        _bailToOfflineIfDown();
      });
    });
  }

  Future<void> _bailToOfflineIfDown() async {
    if (_routedOffline) return;
    final online = await widget.sensor.isOnline();
    if (online || !mounted) return;
    _bailToOffline();
  }

  Future<void> _bailToOffline() async {
    if (_routedOffline || !mounted) return;
    _routedOffline = true;
    final current = await _web.currentUrl() ?? widget.url;
    if (!mounted) return;
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(
        builder: (_) => OfflineStage(
          rebuild: (_) => PortalStage(
            url: current,
            vault: widget.vault,
            signals: widget.signals,
            sensor: widget.sensor,
          ),
        ),
      ),
    );
  }

  void _fixKeyboard() {
    _web.runJavaScript(r'''
(function(){
  if (window.__furyKb) return;
  window.__furyKb = true;
  function editable(n){ if(!n) return false; var t=n.tagName;
    return t==='INPUT'||t==='TEXTAREA'||n.isContentEditable===true; }
  function bring(){
    var n=document.activeElement; if(!editable(n)) return;
    var vv=window.visualViewport;
    if(vv){
      var r=n.getBoundingClientRect(); var bottom=vv.offsetTop+vv.height;
      if(r.bottom>bottom-20||r.top<vv.offsetTop){
        n.scrollIntoView({behavior:'auto',block:'nearest'});
      }
    } else { n.scrollIntoView({behavior:'auto',block:'nearest'}); }
  }
  document.addEventListener('focusin',function(e){
    if(editable(e.target)) setTimeout(bring,350);
  });
  if(window.visualViewport){
    var last=window.visualViewport.height;
    window.visualViewport.addEventListener('resize',function(){
      var h=window.visualViewport.height;
      if(h<last) setTimeout(bring,120);
      last=h;
    });
  }
})();
''');
  }

  void _killSafeArea() {
    _web.runJavaScript(r'''
(function(){
  if(window.__furySa) return;
  window.__furySa=true;
  var ID='__fury_sa';
  var CSS=':root{'+
    '--safe-area-inset-top:0px!important;--safe-area-inset-right:0px!important;'+
    '--safe-area-inset-bottom:0px!important;--safe-area-inset-left:0px!important;'+
    '--sat:0px!important;--sar:0px!important;--sab:0px!important;--sal:0px!important;'+
  '}'+
  'html,body,#app,#root,#__nuxt,#__layout{'+
    'padding-top:0!important;padding-left:0!important;padding-right:0!important;'+
  '}';
  function kbOpen(){
    if(!window.visualViewport) return false;
    return window.visualViewport.height < window.innerHeight*0.75;
  }
  function apply(){
    if(kbOpen()) return;
    var head=document.head||document.documentElement; if(!head) return;
    var m=document.querySelector('meta[name="viewport"]');
    if(m && !/viewport-fit\s*=\s*contain/i.test(m.getAttribute('content')||'')){
      var c=(m.getAttribute('content')||'').replace(/,?\s*viewport-fit\s*=\s*\w+/ig,'').trim();
      m.setAttribute('content', c+(c?', ':'')+'viewport-fit=contain');
    }
    var s=document.getElementById(ID);
    if(!s){ s=document.createElement('style'); s.id=ID; head.appendChild(s); }
    if(s.textContent!==CSS) s.textContent=CSS;
  }
  apply();
  ['pushState','replaceState'].forEach(function(fn){
    var orig=history[fn];
    history[fn]=function(){ var r=orig.apply(this,arguments);
      setTimeout(apply,80); setTimeout(apply,400); return r; };
  });
  window.addEventListener('popstate',function(){ setTimeout(apply,80); });
  setInterval(apply,2500);
})();
''');
  }

  Future<void> _launchExternal(Uri uri) async {
    try {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    } catch (_) {}
  }

  Future<void> _back() async {
    if (await _web.canGoBack()) await _web.goBack();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _netSub?.cancel();
    _dropDebounce?.cancel();
    widget.signals.onLiveUrl = null;
    SystemChrome.setEnabledSystemUIMode(
      SystemUiMode.manual,
      overlays: SystemUiOverlay.values,
    );
    SystemChrome.setPreferredOrientations(const [
      DeviceOrientation.portraitUp,
      DeviceOrientation.portraitDown,
      DeviceOrientation.landscapeLeft,
      DeviceOrientation.landscapeRight,
    ]);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final orientation = MediaQuery.of(context).orientation;
    final vp = MediaQuery.of(context).viewPadding;
    final landscape = orientation == Orientation.landscape;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) async {
        if (!didPop) await _back();
      },
      child: Scaffold(
        backgroundColor: Colors.black,
        resizeToAvoidBottomInset: false,
        body: Stack(
          fit: StackFit.expand,
          children: [
            Padding(
              // Keep content out of the camera cutout: horizontal
              // insets in landscape, status-bar gap in portrait.
              padding: EdgeInsets.only(
                top: landscape ? 0 : vp.top,
                left: landscape ? vp.left : 0,
                right: landscape ? vp.right : 0,
              ),
              child: WebViewWidget(controller: _web),
            ),
            if (_spinning)
              Container(
                color: Colors.black.withValues(alpha: 0.55),
                child: const Center(
                  child: CircularProgressIndicator(
                    valueColor:
                        AlwaysStoppedAnimation<Color>(Color(0xFFE8B84B)),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
