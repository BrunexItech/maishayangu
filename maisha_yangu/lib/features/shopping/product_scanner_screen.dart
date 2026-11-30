import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import '../../app/design_system/tokens.dart';
import '../../app/localization/app_localizations.dart';

/// Product Scanner (§23, mandatory) — a real camera-based barcode scanner
/// (EAN-13/EAN-8/UPC-A/UPC-E and others via mobile_scanner/MLKit), with a
/// working scanning frame, flashlight toggle, manual entry fallback, and
/// honest "product not found" handling — never a camera placeholder and
/// never a fake/static scan result.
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

  /// mobile_scanner can call MobileScannerController.start() before the
  /// Android permission dialog has actually resolved, race it, get a
  /// permission-denied error, and then never retry on its own — even after
  /// the user taps "Allow" on that same dialog. errorBuilder then shows the
  /// "camera access is needed" message forever with no way back in. Calling
  /// start() again once the user has actually granted permission (which is
  /// exactly when they'd tap this) succeeds normally.
  Future<void> _retryCamera() async {
    try {
      await _controller.start();
    } catch (_) {
      // Still denied (e.g. the user tapped "Deny") — errorBuilder stays up
      // via the controller's own error state; nothing further to do here.
    }
  }

  Future<void> _manualEntry() async {
    final l10n = AppLocalizations.of(context);
    final controller = TextEditingController();
    final code = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.shoppingManualBarcodeEntry),
        content: TextField(controller: controller, keyboardType: TextInputType.number, decoration: InputDecoration(labelText: l10n.shoppingBarcodeLabel)),
        actions: [
          TextButton(onPressed: () => Navigator.of(context).pop(), child: Text(l10n.commonCancel)),
          FilledButton(onPressed: () => Navigator.of(context).pop(controller.text.trim()), child: Text(l10n.commonSave)),
        ],
      ),
    );
    if (code != null && code.isNotEmpty) await _handleBarcode(code);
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
                    const SizedBox(height: AppSpacing.sm),
                    OutlinedButton(onPressed: _manualEntry, child: Text(l10n.shoppingManualBarcodeEntry)),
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
            child: Column(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md, vertical: AppSpacing.sm),
                  decoration: BoxDecoration(color: Colors.black54, borderRadius: BorderRadius.circular(AppRadius.control)),
                  child: Text(l10n.shoppingScanInstructions, style: const TextStyle(color: Colors.white), textAlign: TextAlign.center),
                ),
                const SizedBox(height: AppSpacing.sm),
                TextButton(
                  onPressed: _manualEntry,
                  style: TextButton.styleFrom(backgroundColor: Colors.black54, foregroundColor: Colors.white),
                  child: Text(l10n.shoppingManualBarcodeEntry),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
