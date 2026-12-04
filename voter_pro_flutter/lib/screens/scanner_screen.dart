import 'dart:io' show Platform;
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:voter_pro_flutter/core/desktop_responsive.dart';
import 'package:voter_pro_flutter/core/routes.dart';
import 'package:voter_pro_flutter/core/theme.dart';
import 'package:voter_pro_flutter/l10n/app_localizations.dart';
import 'package:voter_pro_flutter/providers/desktop_nav_provider.dart';
import 'package:voter_pro_flutter/services/voter_service.dart';
import 'package:voter_pro_flutter/widgets/app_ui.dart';

class ScannerScreen extends ConsumerStatefulWidget {
  const ScannerScreen({super.key});

  @override
  ConsumerState<ScannerScreen> createState() => _ScannerScreenState();
}

class _ScannerScreenState extends ConsumerState<ScannerScreen> {
  MobileScannerController? controller;
  bool _isProcessing = false;
  final ImagePicker _picker = ImagePicker();

  bool get _supportsCameraScanner {
    if (kIsWeb) return true;
    return Platform.isAndroid || Platform.isIOS || Platform.isMacOS;
  }

  @override
  void initState() {
    super.initState();
    if (_supportsCameraScanner) {
      controller = MobileScannerController();
    }
  }

  @override
  void dispose() {
    controller?.dispose();
    super.dispose();
  }

  Future<void> _pickFromGallery() async {
    final l10n = AppLocalizations.of(context)!;
    final XFile? image = await _picker.pickImage(source: ImageSource.gallery);
    if (image != null && mounted) {
      showDialog(
        context: context,
        builder: (context) => AlertDialog(
          title: Text(l10n.scanner_imageSelected),
          content: Text(l10n.scanner_galleryNote(image.name)),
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
    final l10n = AppLocalizations.of(context)!;

    final barcodes = capture.barcodes;
    if (barcodes.isNotEmpty) {
      final barcode = barcodes.first;
      if (barcode.rawValue != null) {
        setState(() => _isProcessing = true);

        showDialog(
          context: context,
          barrierDismissible: false,
          builder: (context) => AlertDialog(
            title: Text(l10n.scanner_scannedData),
            content: SelectableText(
              barcode.rawValue!,
              style: GoogleFonts.inter(fontSize: 14, color: AppTheme.inkPrimary),
            ),
            actions: [
              TextButton(
                onPressed: () {
                  Navigator.pop(context);
                  setState(() => _isProcessing = false);
                },
                child: Text(l10n.scanner_scanAgain),
              ),
              ElevatedButton.icon(
                onPressed: () {
                  final scanned = barcode.rawValue!.trim();
                  Navigator.pop(context);
                  final filters = AdvancedSearchFilters(cardNo: scanned);
                  if (DesktopResponsive.isDesktopMode(context)) {
                    ref.read(desktopNavProvider.notifier).setScreen(
                          'search',
                          searchType: 'advanced-search',
                          title: 'EPIC / QR: $scanned',
                          filters: filters,
                        );
                  } else {
                    context.push(
                      AppRoutes.search,
                      extra: <String, dynamic>{
                        'searchType': 'advanced-search',
                        'title': 'EPIC / QR: $scanned',
                        'initialFilters': filters,
                      },
                    );
                  }
                },
                icon: const Icon(Icons.search_rounded, size: 17),
                label: const Text('Find Voter'),
              ),
            ],
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final isDesktop = DesktopResponsive.isDesktopMode(context);

    if (!_supportsCameraScanner || controller == null) {
      return Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 480),
          child: AppCard(
            padding: const EdgeInsets.all(28),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 72,
                  height: 72,
                  decoration: BoxDecoration(
                    color: AppTheme.brand50,
                    shape: BoxShape.circle,
                    border: Border.all(color: AppTheme.brand200),
                  ),
                  child: const Icon(
                    Icons.qr_code_scanner_rounded,
                    size: 34,
                    color: AppTheme.primaryDark,
                  ),
                ),
                const SizedBox(height: 18),
                Text(
                  l10n.scanner_qrTitle,
                  style: GoogleFonts.inter(
                    fontSize: 19,
                    fontWeight: FontWeight.w600,
                    color: AppTheme.inkPrimary,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  l10n.scanner_desktopNote,
                  textAlign: TextAlign.center,
                  style: GoogleFonts.inter(
                    fontSize: 13.5,
                    color: AppTheme.inkMuted,
                    height: 1.45,
                  ),
                ),
                const SizedBox(height: 22),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    OutlinedButton.icon(
                      onPressed: _pickFromGallery,
                      icon: const Icon(Icons.photo_library_rounded, size: 18),
                      label: Text(l10n.scanner_selectImage),
                    ),
                    const SizedBox(width: 12),
                    ElevatedButton.icon(
                      onPressed: () {
                        if (isDesktop) {
                          ref.read(desktopNavProvider.notifier).setScreen('search');
                        } else if (Navigator.canPop(context)) {
                          context.pop();
                        }
                      },
                      icon: const Icon(Icons.person_search_rounded, size: 18),
                      label: Text(l10n.scanner_searchById),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      );
    }

    final frameWidth = MediaQuery.of(context).size.width * (isDesktop ? 0.42 : 0.82);
    final frameHeight = MediaQuery.of(context).size.height * 0.48;

    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        children: [
          MobileScanner(controller: controller!, onDetect: _onDetect),
          ColorFiltered(
            colorFilter: ColorFilter.mode(
              Colors.black.withValues(alpha: 0.55),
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
          Center(
            child: SizedBox(
              width: frameWidth,
              height: frameHeight,
              child: Stack(
                children: [
                  _corner(top: 0, left: 0, isTop: true, isLeft: true),
                  _corner(top: 0, right: 0, isTop: true, isLeft: false),
                  _corner(bottom: 0, left: 0, isTop: false, isLeft: true),
                  _corner(bottom: 0, right: 0, isTop: false, isLeft: false),
                ],
              ),
            ),
          ),
          if (!isDesktop)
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
                        l10n.scanner_qrTitle,
                        style: GoogleFonts.inter(
                          color: Colors.white,
                          fontSize: 18,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    ValueListenableBuilder<MobileScannerState>(
                      valueListenable: controller!,
                      builder: (context, state, _) {
                        final isOn =
                            state.torchState == TorchState.on || state.torchState == TorchState.auto;
                        return AppHeaderActionButton(
                          icon: isOn ? Icons.flashlight_on_rounded : Icons.flashlight_off_rounded,
                          onTap: () => controller!.toggleTorch(),
                        );
                      },
                    ),
                    const SizedBox(width: 8),
                    AppHeaderActionButton(
                      icon: Icons.flip_camera_ios_rounded,
                      onTap: () => controller!.switchCamera(),
                    ),
                  ],
                ),
              ),
            ),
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
                    ),
                    child: Text(
                      l10n.scanner_alignFrame,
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
                        label: l10n.scanner_gallery,
                        onTap: _pickFromGallery,
                      ),
                      _buildCaptureButton(),
                      _buildControlButton(
                        icon: Icons.flash_on_rounded,
                        label: l10n.scanner_flash,
                        onTap: () => controller!.toggleTorch(),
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
              color: Colors.white.withValues(alpha: 0.18),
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
              fontWeight: FontWeight.w500,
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
