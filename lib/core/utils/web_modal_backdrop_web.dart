import 'dart:js_interop';

@JS('focusGridSetModalOpen')
external void _focusGridSetModalOpen(JSBoolean isOpen);

/// Synchronizes `html.modal-open`, `body.modal-open`, and `<meta name="theme-color">`
/// in mobile browsers (especially iOS Safari) while the result modal is visible.
void setWebModalOpen(bool isOpen) {
  _focusGridSetModalOpen(isOpen.toJS);
}
