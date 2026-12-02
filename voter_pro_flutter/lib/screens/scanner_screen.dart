import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:voter_pro_flutter/core/theme.dart';
<<<<<<< HEAD
import 'package:voter_pro_flutter/l10n/app_localizations.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
=======
import 'package:voter_pro_flutter/widgets/app_ui.dart';
>>>>>>> 7d9a064186e94a6c61a5e16545a32014311ba222

class ScannerScreen extends StatefulWidget {
  const ScannerScreen({super.key});

  @override
  State<ScannerScreen> createState() => _ScannerScreenState();
}

class _ScannerScreenState extends State<ScannerScreen> {
  final MobileScannerController controller = MobileScannerController();
  bool _isProcessing = false;
  final ImagePicker _picker = ImagePicker();

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  Future<void> _pickFromGallery() async {
    final XFile? image = await _picker.pickImage(source: ImageSource.gallery);
<<<<<<< HEAD
    if (image != null) {
      if (!mounted) return;
      final l10n = AppLocalizations.of(context)!;
      showDialog(
        context: context,
        builder: (context) => AlertDialog(
          title: Text(
            l10n.scanner_imageSelected,
            style: GoogleFonts.inter(fontWeight: FontWeight.bold),
          ),
          content: Text(
            l10n.scanner_galleryNote(image.path),
=======
    if (image != null && mounted) {
      showDialog(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Image Selected'),
          content: Text(
            'Selected image: ${image.name}\n\nGallery OCR/QR scanning will be added in an upcoming update.',
>>>>>>> 7d9a064186e94a6c61a5e16545a32014311ba222
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text(l10n.common_ok),
            ),
          ],
        ),
      );
    }
  }

  void _onDetect(BarcodeCapture capture) {
    if (_isProcessing) return;

    final barcodes = capture.barcodes;
    if (barcodes.isNotEmpty) {
      final barcode = barcodes.first;
      if (barcode.rawValue != null) {
        setState(() => _isProcessing = true);

<<<<<<< HEAD
        final l10n = AppLocalizations.of(context)!;
        // Show result dialog
=======
>>>>>>> 7d9a064186e94a6c61a5e16545a32014311ba222
        showDialog(
          context: context,
          barrierDismissible: false,
          builder: (context) => AlertDialog(
<<<<<<< HEAD
            title: Text(
              l10n.scanner_scannedData,
              style: GoogleFonts.inter(fontWeight: FontWeight.bold),
=======
            title: const Text('Scanned Data'),
            content: SelectableText(
              barcode.rawValue!,
              style: GoogleFonts.inter(fontSize: 14, color: AppTheme.inkPrimary),
>>>>>>> 7d9a064186e94a6c61a5e16545a32014311ba222
            ),
            actions: [
              TextButton(
                onPressed: () {
                  Navigator.pop(context);
                  setState(() => _isProcessing = false);
                },
                child: Text(l10n.scanner_scanAgain),
              ),
              ElevatedButton(
                onPressed: () {
                  Navigator.pop(context);
                  context.pop();
                },
<<<<<<< HEAD
                child: Text(
                  l10n.common_done,
                  style: const TextStyle(color: AppTheme.primaryDark),
                ),
=======
                child: const Text('Done'),
>>>>>>> 7d9a064186e94a6c61a5e16545a32014311ba222
              ),
            ],
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
<<<<<<< HEAD
    final l10n = AppLocalizations.of(context)!;

    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        elevation: 0,
        title: Text(
          l10n.scanner_title,
          style: GoogleFonts.inter(
            fontWeight: FontWeight.bold,
            color: Colors.white,
          ),
        ),
        backgroundColor: Colors.transparent,
        iconTheme: const IconThemeData(color: Colors.white),
        actions: [
          IconButton(
            icon: ValueListenableBuilder<MobileScannerState>(
              valueListenable: controller,
              builder: (context, state, child) {
                switch (state.torchState) {
                  case TorchState.off:
                  case TorchState.unavailable:
                    return const Icon(Icons.flashlight_off);
                  case TorchState.on:
                  case TorchState.auto:
                    return const Icon(
                      Icons.flashlight_on,
                      color: Colors.yellow,
                    );
                }
              },
            ),
            onPressed: () => controller.toggleTorch(),
          ),
          IconButton(
            icon: const Icon(Icons.flip_camera_ios),
            onPressed: () => controller.switchCamera(),
          ),
        ],
      ),
      extendBodyBehindAppBar: true,
=======
    final frameWidth = MediaQuery.of(context).size.width * 0.82;
    final frameHeight = MediaQuery.of(context).size.height * 0.48;

    return Scaffold(
      backgroundColor: Colors.black,
>>>>>>> 7d9a064186e94a6c61a5e16545a32014311ba222
      body: Stack(
        children: [
          MobileScanner(controller: controller, onDetect: _onDetect),

          // Dimmed Overlay Cutout
          ColorFiltered(
            colorFilter: ColorFilter.mode(
<<<<<<< HEAD
              Colors.black.withValues(alpha: 0.5),
=======
              Colors.black.withValues(alpha: 0.55),
>>>>>>> 7d9a064186e94a6c61a5e16545a32014311ba222
              BlendMode.srcOut,
            ),
            child: Stack(
              children: [
                Container(
                  decoration: const BoxDecoration(
                    color: Colors.black,
                    backgroundBlendMode: BlendMode.dstOut,
                  ),
                ),
                Center(
                  child: Container(
                    width: frameWidth,
                    height: frameHeight,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(20),
                    ),
                  ),
                ),
              ],
            ),
          ),

          // Corner Brackets
          Center(
            child: SizedBox(
              width: frameWidth,
              height: frameHeight,
              child: Stack(
                children: [
<<<<<<< HEAD
                  // Top left
                  Positioned(
                    top: 0,
                    left: 0,
                    child: Container(
                      width: 40,
                      height: 40,
                      decoration: const BoxDecoration(
                        border: Border(
                          top: BorderSide(color: Colors.white, width: 4),
                          left: BorderSide(color: Colors.white, width: 4),
                        ),
                      ),
                    ),
                  ),
                  // Top right
                  Positioned(
                    top: 0,
                    right: 0,
                    child: Container(
                      width: 40,
                      height: 40,
                      decoration: const BoxDecoration(
                        border: Border(
                          top: BorderSide(color: Colors.white, width: 4),
                          right: BorderSide(color: Colors.white, width: 4),
                        ),
                      ),
                    ),
                  ),
                  // Bottom left
                  Positioned(
                    bottom: 0,
                    left: 0,
                    child: Container(
                      width: 40,
                      height: 40,
                      decoration: const BoxDecoration(
                        border: Border(
                          bottom: BorderSide(color: Colors.white, width: 4),
                          left: BorderSide(color: Colors.white, width: 4),
                        ),
                      ),
                    ),
                  ),
                  // Bottom right
                  Positioned(
                    bottom: 0,
                    right: 0,
                    child: Container(
                      width: 40,
                      height: 40,
                      decoration: const BoxDecoration(
                        border: Border(
                          bottom: BorderSide(color: Colors.white, width: 4),
                          right: BorderSide(color: Colors.white, width: 4),
                        ),
                      ),
                    ),
                  ),
=======
                  _corner(top: 0, left: 0, isTop: true, isLeft: true),
                  _corner(top: 0, right: 0, isTop: true, isLeft: false),
                  _corner(bottom: 0, left: 0, isTop: false, isLeft: true),
                  _corner(bottom: 0, right: 0, isTop: false, isLeft: false),
>>>>>>> 7d9a064186e94a6c61a5e16545a32014311ba222
                ],
              ),
            ),
          ),
<<<<<<< HEAD
          // Bottom controls
          Positioned(
            bottom: 60,
            left: 0,
            right: 0,
            child: Column(
              children: [
                Text(
                  l10n.scanner_placeFrame,
                  style: GoogleFonts.inter(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 32),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    _buildControlButton(
                      icon: Icons.photo_library,
                      label: l10n.scanner_gallery,
                      onTap: _pickFromGallery,
                    ),
                    _buildCaptureButton(),
                    _buildControlButton(
                      icon: Icons.flash_on,
                      label: l10n.scanner_flash,
                      onTap: () => controller.toggleTorch(),
=======

          // Top SafeArea Header Controls
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
              child: Row(
                children: [
                  AppHeaderActionButton(
                    icon: Icons.arrow_back_ios_new_rounded,
                    onTap: () => Navigator.of(context).pop(),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'QR & ID Scanner',
                      style: GoogleFonts.inter(
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  ValueListenableBuilder<MobileScannerState>(
                    valueListenable: controller,
                    builder: (context, state, _) {
                      final isOn =
                          state.torchState == TorchState.on || state.torchState == TorchState.auto;
                      return AppHeaderActionButton(
                        icon: isOn ? Icons.flashlight_on_rounded : Icons.flashlight_off_rounded,
                        onTap: () => controller.toggleTorch(),
                      );
                    },
                  ),
                  const SizedBox(width: 8),
                  AppHeaderActionButton(
                    icon: Icons.flip_camera_ios_rounded,
                    onTap: () => controller.switchCamera(),
                  ),
                ],
              ),
            ),
          ),

          // Bottom Dock
          Positioned(
            bottom: 36,
            left: 16,
            right: 16,
            child: SafeArea(
              top: false,
              child: Column(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.6),
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(color: Colors.white.withValues(alpha: 0.2)),
>>>>>>> 7d9a064186e94a6c61a5e16545a32014311ba222
                    ),
                    child: Text(
                      'Align Voter ID / QR code inside the frame',
                      style: GoogleFonts.inter(
                        color: Colors.white,
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [
                      _buildControlButton(
                        icon: Icons.photo_library_rounded,
                        label: 'Gallery',
                        onTap: _pickFromGallery,
                      ),
                      _buildCaptureButton(),
                      _buildControlButton(
                        icon: Icons.flash_on_rounded,
                        label: 'Flash',
                        onTap: () => controller.toggleTorch(),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _corner({
    double? top,
    double? bottom,
    double? left,
    double? right,
    required bool isTop,
    required bool isLeft,
  }) {
    const stroke = BorderSide(color: AppTheme.accentColor, width: 3.5);
    return Positioned(
      top: top,
      bottom: bottom,
      left: left,
      right: right,
      child: Container(
        width: 34,
        height: 34,
        decoration: BoxDecoration(
          border: Border(
            top: isTop ? stroke : BorderSide.none,
            bottom: !isTop ? stroke : BorderSide.none,
            left: isLeft ? stroke : BorderSide.none,
            right: !isLeft ? stroke : BorderSide.none,
          ),
        ),
      ),
    );
  }

  Widget _buildControlButton({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
  }) {
    return InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: onTap,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
<<<<<<< HEAD
              color: Colors.white.withValues(alpha: 0.2),
=======
              color: Colors.white.withValues(alpha: 0.18),
>>>>>>> 7d9a064186e94a6c61a5e16545a32014311ba222
              shape: BoxShape.circle,
              border: Border.all(color: Colors.white.withValues(alpha: 0.25)),
            ),
            child: Icon(icon, color: Colors.white, size: 22),
          ),
          const SizedBox(height: 8),
          Text(
            label,
            style: GoogleFonts.inter(
              color: Colors.white,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCaptureButton() {
    return Container(
      padding: const EdgeInsets.all(5),
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(color: AppTheme.accentColor, width: 2.5),
      ),
      child: Container(
        width: 58,
        height: 58,
        decoration: const BoxDecoration(
          color: Colors.white,
          shape: BoxShape.circle,
        ),
        child: const Icon(
          Icons.qr_code_scanner_rounded,
          color: AppTheme.primaryDark,
          size: 26,
        ),
      ),
    );
  }
}
