import 'dart:js_interop';

@JS('focusGridVibrate')
external JSFunction? get _focusGridVibrate;

/// Triggers `window.navigator.vibrate(durationMs)` on Web browsers that
/// support the Vibration API (e.g. Android Chrome). Safely no-ops on iOS Safari.
void vibrateWeb(int durationMs) {
  _focusGridVibrate?.callAsFunction(null, durationMs.toJS);
}

/// Cancels any active Web vibration (`navigator.vibrate(0)`).
void cancelWebVibration() {
  _focusGridVibrate?.callAsFunction(null, 0.toJS);
}
