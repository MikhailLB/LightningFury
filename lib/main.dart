import 'package:firebase_app_check/firebase_app_check.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'theme.dart';
import 'env/app_profile.dart';
import 'flow/ignition_gate.dart';
import 'link/attribution_hub.dart';
import 'link/signal_center.dart';
import 'link/vault_store.dart';
import 'net/gateway_client.dart';
import 'net/net_sensor.dart';
import 'net/ua_http_client.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Firebase is optional at build/run time — if the config is missing
  // the shell simply runs without push/app-check.
  try {
    await Firebase.initializeApp();
    await FirebaseAppCheck.instance.activate(
      androidProvider: kDebugMode
          ? AndroidProvider.debug
          : AndroidProvider.playIntegrity,
    );
  } catch (_) {}

  // Portal (WebView) needs both orientations; the native game locks
  // itself to portrait from its own screens.
  await SystemChrome.setPreferredOrientations(const [
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
    DeviceOrientation.landscapeLeft,
    DeviceOrientation.landscapeRight,
  ]);
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.light,
    ),
  );

  await furyHttp.warmUp();

  final vault = VaultStore();
  await vault.boot();

  final sensor = NetSensor();
  final attribution = AttributionHub();
  final gateway = GatewayClient(vault);
  final signals = SignalCenter(vault);

  runApp(
    FuryApp(
      vault: vault,
      sensor: sensor,
      attribution: attribution,
      gateway: gateway,
      signals: signals,
    ),
  );
}

class FuryApp extends StatelessWidget {
  final VaultStore vault;
  final NetSensor sensor;
  final AttributionHub attribution;
  final GatewayClient gateway;
  final SignalCenter signals;

  const FuryApp({
    super.key,
    required this.vault,
    required this.sensor,
    required this.attribution,
    required this.gateway,
    required this.signals,
  });

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: AppProfile.displayName,
      debugShowCheckedModeBanner: false,
      theme: buildAppTheme(),
      home: IgnitionGate(
        vault: vault,
        sensor: sensor,
        attribution: attribution,
        gateway: gateway,
        signals: signals,
      ),
    );
  }
}

/// Locks the app to portrait. Used by the native puzzle game, whose
/// gameplay must stay strictly vertical.
Future<void> lockPortrait() async {
  await SystemChrome.setPreferredOrientations(const [
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
  ]);
}

/// Allows every orientation. Used by the game's own loading screen.
Future<void> allowAllOrientations() async {
  await SystemChrome.setPreferredOrientations(const [
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
    DeviceOrientation.landscapeLeft,
    DeviceOrientation.landscapeRight,
  ]);
}
