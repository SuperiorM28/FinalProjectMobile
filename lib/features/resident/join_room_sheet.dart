import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image/image.dart' as img;
import 'package:image_picker/image_picker.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:zxing2/qrcode.dart' hide BarcodeFormat;

import '../../core/constants/app_colors.dart';
import '../../models/user_model.dart';
import '../../providers/rooms_provider.dart';
import 'resident_info_dialog.dart';

/// Menampilkan modal onboarding "Gabung Kamar Kos" selaras dengan UI/UX KosKu Resident.
Future<void> showJoinRoomSheet(
  BuildContext context, {
  required UserModel resident,
}) {
  return showDialog<void>(
    context: context,
    barrierColor: Colors.black54,
    builder: (_) => JoinRoomSheet(resident: resident),
  );
}

class JoinRoomSheet extends ConsumerStatefulWidget {
  const JoinRoomSheet({
    super.key,
    required this.resident,
  });

  final UserModel resident;

  @override
  ConsumerState<JoinRoomSheet> createState() => _JoinRoomSheetState();
}

class _JoinRoomSheetState extends ConsumerState<JoinRoomSheet> {
  final _formKey = GlobalKey<FormState>();
  final _codeController = TextEditingController();
  final _imagePicker = ImagePicker();
  bool _isDecodingGallery = false;

  @override
  void dispose() {
    _codeController.dispose();
    super.dispose();
  }

  Future<void> _pasteFromClipboard() async {
    final data = await Clipboard.getData(Clipboard.kTextPlain);
    final text = data?.text?.trim();
    if (text != null && text.isNotEmpty) {
      setState(() {
        _codeController.text = text.toUpperCase();
      });
    } else if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Papan klip kosong. Salin kode undangan terlebih dahulu.'),
        ),
      );
    }
  }

  void _applyScannedCode(String rawCode) {
    final cleaned = rawCode.trim().toUpperCase();
    if (cleaned.isEmpty) return;
    setState(() {
      _codeController.text = cleaned;
    });
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Kode QR berhasil dibaca! Silakan klik Hubungkan Kamar.'),
        backgroundColor: AppColors.success,
      ),
    );
  }

  Future<void> _openCameraScanner() async {
    final scannedCode = await Navigator.of(context).push<String>(
      MaterialPageRoute(
        fullscreenDialog: true,
        builder: (_) => _QrCameraScannerPage(
          onPickGallery: _pickAndDecodeQrFromGallery,
        ),
      ),
    );

    if (!mounted || scannedCode == null || scannedCode.trim().isEmpty) return;
    _applyScannedCode(scannedCode);
  }

  Future<String?> _pickAndDecodeQrFromGallery() async {
    final picked = await _imagePicker.pickImage(source: ImageSource.gallery);
    if (picked == null) return null;

    // 1. Pada Android/iOS, coba ML Kit via MobileScannerController.analyzeImage dulu.
    if (!kIsWeb && picked.path.isNotEmpty) {
      MobileScannerController? analyzerController;
      try {
        analyzerController = MobileScannerController(
          autoStart: false,
          formats: const [BarcodeFormat.qrCode],
        );
        final capture = await analyzerController.analyzeImage(picked.path);
        final nativeCode = capture?.barcodes
            .map((b) => b.rawValue?.trim())
            .firstWhere((v) => v != null && v.isNotEmpty, orElse: () => null);
        if (nativeCode != null && nativeCode.isNotEmpty) {
          return nativeCode;
        }
      } catch (_) {
        // Lanjut ke fallback decoder pure-Dart di bawah.
      } finally {
        await analyzerController?.dispose();
      }
    }

    // 2. Fallback lintas platform (Chrome Web & Mobile) menggunakan zxing2 + image.
    final bytes = await picked.readAsBytes();
    return _decodeQrFromImageBytes(bytes);
  }

  String? _decodeQrFromImageBytes(Uint8List bytes) {
    final decoded = img.decodeImage(bytes);
    if (decoded == null) return null;

    final processed = decoded.width > 1000
        ? img.copyResize(decoded, width: 1000)
        : decoded;

    final width = processed.width;
    final height = processed.height;
    final pixels = Int32List(width * height);

    for (var y = 0; y < height; y++) {
      for (var x = 0; x < width; x++) {
        final pixel = processed.getPixel(x, y);
        final r = pixel.r.toInt();
        final g = pixel.g.toInt();
        final b = pixel.b.toInt();
        pixels[y * width + x] = (0xFF << 24) | (r << 16) | (g << 8) | b;
      }
    }

    final source = RGBLuminanceSource(width, height, pixels);
    final reader = QRCodeReader();

    try {
      final result = reader.decode(BinaryBitmap(HybridBinarizer(source)));
      return result.text;
    } catch (_) {
      try {
        final result = reader.decode(
          BinaryBitmap(GlobalHistogramBinarizer(source)),
        );
        return result.text;
      } catch (_) {
        return null;
      }
    }
  }

  Future<void> _handleGalleryTap() async {
    if (_isDecodingGallery) return;
    setState(() => _isDecodingGallery = true);
    try {
      final decoded = await _pickAndDecodeQrFromGallery();
      if (!mounted) return;
      if (decoded != null && decoded.trim().isNotEmpty) {
        _applyScannedCode(decoded);
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Kode QR tidak ditemukan pada gambar. Pastikan gambar QR jelas dan tidak terpotong.',
            ),
            backgroundColor: AppColors.danger,
          ),
        );
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Gagal membaca gambar dari galeri: $e'),
          backgroundColor: AppColors.danger,
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _isDecodingGallery = false);
      }
    }
  }

  Future<void> _submitJoinRoom() async {
    if (!_formKey.currentState!.validate()) return;

    final joinedRoom = await ref
        .read(roomsControllerProvider.notifier)
        .joinRoomByInviteCode(
          resident: widget.resident,
          inviteCode: _codeController.text,
        );

    if (!mounted) return;

    if (joinedRoom != null) {
      Navigator.of(context).pop();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Berhasil terhubung ke Kamar ${joinedRoom.roomNumber}!',
          ),
          backgroundColor: AppColors.success,
        ),
      );
      return;
    }

    final error = ref.read(roomsControllerProvider).error;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(error?.toString() ?? 'Gagal bergabung ke kamar.'),
        backgroundColor: AppColors.danger,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(roomsControllerProvider);
    final isLoading = state.isLoading;
    final isBusy = isLoading || _isDecodingGallery;

    return Dialog(
      backgroundColor: Colors.white,
      surfaceTintColor: Colors.white,
      insetPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 20),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(24),
      ),
      clipBehavior: Clip.antiAlias,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: SingleChildScrollView(
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // 1. Header Modal Bernuansa Biru Lembut (seragam dengan modal Resident lain)
                Container(
                  color: const Color(0xFFF7F9FD),
                  padding: const EdgeInsets.fromLTRB(20, 18, 16, 16),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Icon(
                                  Icons.meeting_room_rounded,
                                  size: 20,
                                  color: ResidentPalette.deepRoyalBlue,
                                ),
                                SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    'Gabung Kamar Kos',
                                    style: TextStyle(
                                      fontSize: 18,
                                      fontWeight: FontWeight.w800,
                                      color: Color(0xFF0F172A),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            SizedBox(height: 4),
                            Text(
                              'Hubungkan akun Anda ke unit kamar menggunakan kode undangan atau QR dari pemilik kos',
                              style: TextStyle(
                                fontSize: 12.5,
                                color: Color(0xFF64748B),
                                height: 1.38,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      Material(
                        color: const Color(0xFFE4ECFB),
                        shape: const CircleBorder(),
                        child: InkWell(
                          customBorder: const CircleBorder(),
                          onTap: isBusy
                              ? null
                              : () => Navigator.of(context).pop(),
                          child: const SizedBox(
                            width: 34,
                            height: 34,
                            child: Icon(
                              Icons.close_rounded,
                              size: 18,
                              color: Color(0xFF334155),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                // 2. Konten Formulir Gabung Kamar
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 16, 20, 22),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // Info Akun Penghuni
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 10,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF1F5FF),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Row(
                          children: [
                            const Icon(
                              Icons.person_outline_rounded,
                              size: 18,
                              color: ResidentPalette.primaryBlue,
                            ),
                            const SizedBox(width: 8),
                            const Text(
                              'Akun Penghuni:',
                              style: TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w600,
                                color: Color(0xFF475569),
                              ),
                            ),
                            const Spacer(),
                            Flexible(
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 5,
                                ),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFDCE7FE),
                                  borderRadius: BorderRadius.circular(20),
                                ),
                                child: Text(
                                  widget.resident.name,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w800,
                                    color: Color(0xFF0F172A),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),

                      // Label & Pintasan Tempel Kode
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            'Kode Undangan Kamar',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w800,
                              color: Color(0xFF0F172A),
                            ),
                          ),
                          InkWell(
                            borderRadius: BorderRadius.circular(8),
                            onTap: isBusy ? null : _pasteFromClipboard,
                            child: const Padding(
                              padding: EdgeInsets.symmetric(
                                horizontal: 4,
                                vertical: 2,
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.content_paste_rounded,
                                    size: 14,
                                    color: ResidentPalette.primaryBlue,
                                  ),
                                  SizedBox(width: 4),
                                  Text(
                                    'Tempel Kode',
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w700,
                                      color: ResidentPalette.primaryBlue,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),

                      // Input Kode Undangan
                      TextFormField(
                        controller: _codeController,
                        textCapitalization: TextCapitalization.characters,
                        textInputAction: TextInputAction.done,
                        onFieldSubmitted: (_) => _submitJoinRoom(),
                        style: const TextStyle(
                          fontSize: 15.5,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 1.6,
                          color: Color(0xFF0F172A),
                        ),
                        decoration: InputDecoration(
                          hintText: 'Contoh: 7H4K9P',
                          hintStyle: const TextStyle(
                            color: Color(0xFF94A3B8),
                            fontSize: 13.5,
                            fontWeight: FontWeight.w500,
                            letterSpacing: 0.2,
                          ),
                          filled: true,
                          fillColor: const Color(0xFFFAFBFD),
                          prefixIcon: const Icon(
                            Icons.vpn_key_outlined,
                            color: ResidentPalette.primaryBlue,
                            size: 20,
                          ),
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 14,
                          ),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14),
                            borderSide: const BorderSide(
                              color: Color(0xFFE2E8F0),
                            ),
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14),
                            borderSide: const BorderSide(
                              color: Color(0xFFE2E8F0),
                            ),
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14),
                            borderSide: const BorderSide(
                              color: ResidentPalette.primaryBlue,
                              width: 1.6,
                            ),
                          ),
                        ),
                        validator: (value) {
                          if (value == null || value.trim().isEmpty) {
                            return 'Kode undangan kamar wajib diisi.';
                          }
                          if (value.trim().length < 4) {
                            return 'Kode undangan tidak valid.';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 14),

                      // Pilihan Pindai QR (Kamera & Galeri)
                      const Text(
                        'Pindai Undangan Kode QR',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w800,
                          color: Color(0xFF0F172A),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Expanded(
                            child: _QrActionTile(
                              icon: Icons.qr_code_scanner_rounded,
                              title: 'Buka Kamera',
                              subtitle: 'Pindai QR langsung',
                              onTap: isBusy ? null : _openCameraScanner,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: _QrActionTile(
                              icon: Icons.photo_library_outlined,
                              title: 'Buka Galeri',
                              subtitle: 'Pilih gambar QR',
                              isLoading: _isDecodingGallery,
                              onTap: isBusy ? null : _handleGalleryTap,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),

                      // Catatan Format QR
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 10,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF0F4FF),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Padding(
                              padding: EdgeInsets.only(top: 1),
                              child: Icon(
                                Icons.qr_code_2_rounded,
                                size: 17,
                                color: ResidentPalette.deepRoyalBlue,
                              ),
                            ),
                            SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                'Mendukung 6 karakter kode kamar maupun QR undangan (KOSKU:ROOM:...) dari pemilik kos.',
                                style: TextStyle(
                                  fontSize: 11.5,
                                  color: Color(0xFF475569),
                                  height: 1.38,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 18),

                      // Tombol Utama Hubungkan Kamar
                      SizedBox(
                        height: 48,
                        child: FilledButton.icon(
                          style: FilledButton.styleFrom(
                            backgroundColor: const Color(0xFF0D47E1),
                            foregroundColor: Colors.white,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                          onPressed: isBusy ? null : _submitJoinRoom,
                          icon: isLoading
                              ? const SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2.2,
                                    color: Colors.white,
                                  ),
                                )
                              : const Icon(Icons.login_rounded, size: 19),
                          label: const Text(
                            'Hubungkan Kamar Sekarang',
                            style: TextStyle(
                              fontSize: 14.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _QrActionTile extends StatelessWidget {
  const _QrActionTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.isLoading = false,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback? onTap;
  final bool isLoading;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: const Color(0xFFF4F7FF),
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: const Color(0xFFDCE7FE)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: const Color(0xFFDCE7FE),
                  borderRadius: BorderRadius.circular(11),
                ),
                child: Center(
                  child: isLoading
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2.2,
                            color: ResidentPalette.deepRoyalBlue,
                          ),
                        )
                      : Icon(
                          icon,
                          size: 20,
                          color: ResidentPalette.deepRoyalBlue,
                        ),
                ),
              ),
              const SizedBox(height: 8),
              Text(
                title,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w800,
                  color: Color(0xFF0F172A),
                ),
              ),
              const SizedBox(height: 2),
              Text(
                subtitle,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 11,
                  color: Color(0xFF64748B),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _QrCameraScannerPage extends StatefulWidget {
  const _QrCameraScannerPage({
    required this.onPickGallery,
  });

  final Future<String?> Function() onPickGallery;

  @override
  State<_QrCameraScannerPage> createState() => _QrCameraScannerPageState();
}

class _QrCameraScannerPageState extends State<_QrCameraScannerPage> {
  final MobileScannerController _controller = MobileScannerController(
    detectionSpeed: DetectionSpeed.noDuplicates,
    formats: const [BarcodeFormat.qrCode],
  );
  bool _hasPopped = false;
  bool _isTorchOn = false;
  bool _isPickingGallery = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _handleBarcodeDetect(BarcodeCapture capture) {
    if (_hasPopped) return;
    final code = capture.barcodes
        .map((barcode) => barcode.rawValue?.trim())
        .firstWhere((value) => value != null && value.isNotEmpty, orElse: () => null);
    if (code == null || code.isEmpty) return;

    _hasPopped = true;
    Navigator.of(context).pop(code);
  }

  Future<void> _pickFromGalleryInsideScanner() async {
    if (_isPickingGallery || _hasPopped) return;
    setState(() => _isPickingGallery = true);
    try {
      final decoded = await widget.onPickGallery();
      if (!mounted) return;
      if (decoded != null && decoded.trim().isNotEmpty) {
        _hasPopped = true;
        Navigator.of(context).pop(decoded);
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Kode QR tidak ditemukan pada gambar yang dipilih.',
            ),
            backgroundColor: AppColors.danger,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isPickingGallery = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        children: [
          MobileScanner(
            controller: _controller,
            onDetect: _handleBarcodeDetect,
            errorBuilder: (context, error) {
              return Center(
                child: Padding(
                  padding: const EdgeInsets.all(28),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.videocam_off_rounded,
                        color: Colors.white70,
                        size: 48,
                      ),
                      const SizedBox(height: 14),
                      const Text(
                        'Kamera tidak dapat diakses',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 17,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 6),
                      const Text(
                        'Pastikan izin kamera sudah diaktifkan, atau gunakan opsi Pilih dari Galeri di bawah untuk membaca gambar QR.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: Colors.white70,
                          fontSize: 13,
                          height: 1.4,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),

          // Bingkai target pindai di tengah layar
          IgnorePointer(
            child: Center(
              child: Container(
                width: 248,
                height: 248,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(
                    color: const Color(0xFF60A5FA),
                    width: 3,
                  ),
                ),
              ),
            ),
          ),

          // Bar atas (tutup, flash, balik kamera)
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              child: Row(
                children: [
                  _ScannerIconButton(
                    icon: Icons.close_rounded,
                    tooltip: 'Tutup',
                    onTap: () => Navigator.of(context).pop(),
                  ),
                  const SizedBox(width: 12),
                  const Expanded(
                    child: Text(
                      'Pindai QR Undangan Kamar',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  if (!kIsWeb) ...[
                    _ScannerIconButton(
                      icon: _isTorchOn
                          ? Icons.flash_on_rounded
                          : Icons.flash_off_rounded,
                      tooltip: 'Lampu Kilat',
                      onTap: () async {
                        await _controller.toggleTorch();
                        if (mounted) {
                          setState(() => _isTorchOn = !_isTorchOn);
                        }
                      },
                    ),
                    const SizedBox(width: 8),
                  ],
                  _ScannerIconButton(
                    icon: Icons.cameraswitch_rounded,
                    tooltip: 'Ganti Kamera',
                    onTap: () => _controller.switchCamera(),
                  ),
                ],
              ),
            ),
          ),

          // Instruksi & pintasan galeri di bagian bawah
          Positioned(
            left: 20,
            right: 20,
            bottom: 32,
            child: SafeArea(
              top: false,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.65),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: const Text(
                      'Arahkan kamera ke kode QR undangan kamar dari pemilik kos',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 12.5,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    height: 46,
                    child: FilledButton.icon(
                      style: FilledButton.styleFrom(
                        backgroundColor: Colors.white,
                        foregroundColor: const Color(0xFF0D47E1),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                        padding: const EdgeInsets.symmetric(horizontal: 20),
                      ),
                      onPressed: _isPickingGallery
                          ? null
                          : _pickFromGalleryInsideScanner,
                      icon: _isPickingGallery
                          ? const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Color(0xFF0D47E1),
                              ),
                            )
                          : const Icon(Icons.photo_library_outlined, size: 19),
                      label: const Text(
                        'Pilih QR dari Galeri',
                        style: TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ScannerIconButton extends StatelessWidget {
  const _ScannerIconButton({
    required this.icon,
    required this.tooltip,
    required this.onTap,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.black.withValues(alpha: 0.55),
      shape: const CircleBorder(),
      child: IconButton(
        tooltip: tooltip,
        onPressed: onTap,
        icon: Icon(icon, color: Colors.white, size: 21),
      ),
    );
  }
}
