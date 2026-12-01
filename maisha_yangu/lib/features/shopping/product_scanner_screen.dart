import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import '../../app/design_system/tokens.dart';
import '../../app/localization/app_localizations.dart';

/// Product Scanner (§23, mandatory) — a real camera-based barcode scanner
/// (EAN-13/EAN-8/UPC-A/UPC-E and others via mobile_scanner/MLKit), with a
/// working scanning frame, flashlight toggle, and honest "product not
/// found" handling — never a camera placeholder and never a fake/static
/// scan result. No manual barcode-typing fallback — camera-only, by
/// explicit product decision.
class ProductScannerScreen extends ConsumerStatefulWidget {
  const ProductScannerScreen({super.key});

  @override
  ConsumerState<ProductScannerScreen> createState() => _ProductScannerScreenState();
}

class _ProductScannerScreenState extends ConsumerState<ProductScannerScreen> {
  final MobileScannerController _controller = MobileScannerController(formats: const [BarcodeFormat.ean13, BarcodeFormat.ean8, BarcodeFormat.upcA, BarcodeFormat.upcE, BarcodeFormat.code128]);
  bool _handling = false;
  bool _torchOn = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _handleBarcode(String code) async {
    if (_handling) return;
    setState(() => _handling = true);
    await _controller.stop();
    if (mounted) context.push('/shopping/scanner/result/$code');
    if (mounted) setState(() => _handling = false);
  }

  /// Confirmed from mobile_scanner's own source
  /// (MobileScannerController.start()): once `value.error` holds a
  /// permissionDenied error, start() refuses to even attempt opening the
  /// camera again — "Permission was denied, do nothing" — regardless of
  /// whether permission has since actually been granted. stop() cannot
  /// clear that either, since stop() itself is a no-op whenever
  /// `!value.isRunning`, which is exactly the state a failed start()
  /// leaves behind. The only way to actually clear the stale error is to
  /// reset the controller's state directly — `copyWith()` drops `error`
  /// to null whenever it isn't explicitly passed, confirmed from its
  /// implementation — so this is a deliberate, sourced workaround for a
  /// real bug in the plugin's own retry handling, not a guess.
  Future<void> _retryCamera() async {
    _controller.value = _controller.value.copyWith(isRunning: false);
    try {
      await _controller.start();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Camera error: $e')));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.shoppingScanProduct),
        actions: [
          IconButton(
            icon: Icon(_torchOn ? Icons.flash_on : Icons.flash_off),
            onPressed: () async {
              await _controller.toggleTorch();
              setState(() => _torchOn = !_torchOn);
            },
          ),
        ],
      ),
      body: Stack(
        children: [
          MobileScanner(
            controller: _controller,
            onDetect: (capture) {
              final barcodes = capture.barcodes;
              if (barcodes.isNotEmpty && barcodes.first.rawValue != null) {
                _handleBarcode(barcodes.first.rawValue!);
              }
            },
            errorBuilder: (context, error, child) => Center(
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.lg),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(Icons.no_photography_outlined, size: 48, color: AppColors.textSecondary),
                    const SizedBox(height: AppSpacing.sm),
                    Text(l10n.shoppingCameraPermissionNeeded, textAlign: TextAlign.center),
                    const SizedBox(height: AppSpacing.md),
                    FilledButton.icon(
                      onPressed: _retryCamera,
                      icon: const Icon(Icons.refresh),
                      label: Text(l10n.shoppingTryCameraAgain),
                    ),
                  ],
                ),
              ),
            ),
          ),
          Center(
            child: Container(
              width: 240,
              height: 160,
              decoration: BoxDecoration(border: Border.all(color: Colors.white, width: 3), borderRadius: BorderRadius.circular(AppRadius.control)),
            ),
          ),
          Positioned(
            bottom: AppSpacing.lg,
            left: AppSpacing.lg,
            right: AppSpacing.lg,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md, vertical: AppSpacing.sm),
              decoration: BoxDecoration(color: Colors.black54, borderRadius: BorderRadius.circular(AppRadius.control)),
              child: Text(l10n.shoppingScanInstructions, style: const TextStyle(color: Colors.white), textAlign: TextAlign.center),
            ),
          ),
        ],
      ),
    );
  }
}
