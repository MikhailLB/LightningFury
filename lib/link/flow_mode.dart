// ============================================================
// FLOW MODE — persistent routing decision for the shell
// ============================================================
//   undecided → first launch, not yet routed
//   portal    → install was approved, always show the WebView
//   native    → install was declined, always show the puzzle game
//
// Once a launch resolves to `native`, it stays native forever: the
// backend owns conversion, the client never re-asks.
// ============================================================

enum FlowMode {
  undecided,
  portal,
  native;

  String get token => switch (this) {
        FlowMode.portal => 'portal',
        FlowMode.native => 'native',
        FlowMode.undecided => 'undecided',
      };

  static FlowMode parse(String? raw) => switch (raw) {
        'portal' => FlowMode.portal,
        'native' => FlowMode.native,
        _ => FlowMode.undecided,
      };
}
