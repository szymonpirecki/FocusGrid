import 'dart:js_interop';

@JS('focusGridSetModalOpen')
external JSFunction? get _focusGridSetModalOpen;

/// Synchronizes `html.modal-open`, `body.modal-open`, and `<meta name="theme-color">`
/// in mobile browsers (especially iOS Safari) while the result modal is visible.
///
/// Safely no-ops if the host HTML does not define `window.focusGridSetModalOpen`.
void setWebModalOpen(bool isOpen) {
  _focusGridSetModalOpen?.callAsFunction(null, isOpen.toJS);
}
