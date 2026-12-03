import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

/// Proves the exact mechanism product_scanner_screen.dart's _retryCamera
/// relies on, directly against mobile_scanner's own MobileScannerState —
/// not a guess about plugin internals, since the previous "stop() then
/// start()" fix looked plausible too and turned out to do nothing on a
/// real device (confirmed live: camera permission set to "Allow always",
/// retry still inert). This test fails loudly if a future mobile_scanner
/// version changes copyWith to preserve `error` by default, which would
/// silently break the real retry fix again.
void main() {
  test('MobileScannerState.copyWith() clears `error` to null when omitted', () {
    const errorState = MobileScannerState(
      availableCameras: null,
      cameraDirection: CameraFacing.back,
      cameraLensType: CameraLensType.any,
      isInitialized: true,
      isStarting: false,
      isRunning: false,
      size: Size.zero,
      torchState: TorchState.unavailable,
      deviceOrientation: DeviceOrientation.portraitUp,
      zoomScale: 1.0,
      error: MobileScannerException(errorCode: MobileScannerErrorCode.permissionDenied),
    );
    expect(errorState.error?.errorCode, MobileScannerErrorCode.permissionDenied);

    // This is exactly what _retryCamera() does: copyWith(isRunning: false)
    // with no `error:` argument.
    final reset = errorState.copyWith(isRunning: false);

    expect(reset.error, isNull, reason: 'a stale permissionDenied error must be cleared for start() to retry at all');
    expect(reset.isRunning, false);
    // Unrelated fields must still carry over via their own `?? this.x` fallback.
    expect(reset.cameraDirection, CameraFacing.back);
    expect(reset.isInitialized, true);
  });
}
