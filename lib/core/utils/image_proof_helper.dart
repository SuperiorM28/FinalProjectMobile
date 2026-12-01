import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:image/image.dart' as img;
import 'package:image_picker/image_picker.dart';

/// Hasil pemilihan & kompresi foto bukti (keluhan maupun pembayaran).
class PickedProofImage {
  const PickedProofImage({
    required this.fileName,
    required this.bytes,
    required this.dataUri,
  });

  final String fileName;
  final Uint8List bytes;
  final String dataUri;

  String get formattedSize {
    final kb = bytes.lengthInBytes / 1024;
    if (kb >= 1024) {
      return '${(kb / 1024).toStringAsFixed(1)} MB';
    }
    return '${kb.toStringAsFixed(0)} KB';
  }
}

/// Helper lintas platform (Android, iOS, Chrome Web) untuk memilih, memvalidasi,
/// dan mengompresi foto bukti agar aman disimpan di Firestore.
class ImageProofHelper {
  ImageProofHelper._();

  static const int _maxOriginalBytes = 5 * 1024 * 1024; // 5 MB
  static final ImagePicker _picker = ImagePicker();

  /// Menampilkan pilihan sumber foto (Kamera / Galeri) dengan desain KosKu.
  static Future<ImageSource?> showSourcePicker(BuildContext context) {
    return showModalBottomSheet<ImageSource>(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 38,
                  height: 4,
                  decoration: BoxDecoration(
                    color: const Color(0xFFCBD5E1),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              const Text(
                'Pilih Sumber Foto',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  color: Color(0xFF0F172A),
                ),
              ),
              const SizedBox(height: 4),
              const Text(
                'Ambil foto langsung dari kamera atau pilih gambar dari galeri perangkat Anda.',
                style: TextStyle(
                  fontSize: 12.5,
                  color: Color(0xFF64748B),
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: _SourceOptionTile(
                      icon: Icons.photo_camera_outlined,
                      title: 'Ambil Foto',
                      subtitle: 'Buka Kamera',
                      onTap: () => Navigator.of(ctx).pop(ImageSource.camera),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _SourceOptionTile(
                      icon: Icons.photo_library_outlined,
                      title: 'Pilih Galeri',
                      subtitle: 'JPG / PNG',
                      onTap: () => Navigator.of(ctx).pop(ImageSource.gallery),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// Memilih foto dari [source] (atau memunculkan pilihan jika null),
  /// memvalidasi ukuran maksimal 5 MB, lalu mengompresinya menjadi JPEG ringan.
  static Future<PickedProofImage?> pickAndCompress(
    BuildContext context, {
    ImageSource? source,
  }) async {
    final chosenSource = source ?? await showSourcePicker(context);
    if (chosenSource == null) return null;

    final XFile? file = await _picker.pickImage(
      source: chosenSource,
      maxWidth: 1280,
      imageQuality: 85,
    );
    if (file == null) return null;

    final rawBytes = await file.readAsBytes();
    if (rawBytes.lengthInBytes > _maxOriginalBytes) {
      throw const FormatException(
        'Ukuran gambar melebihi batas maksimal 5 MB.',
      );
    }

    final compressedBytes = _compressToJpeg(rawBytes);
    final base64Str = base64Encode(compressedBytes);
    final fileName = file.name.trim().isEmpty
        ? 'bukti_${DateTime.now().millisecondsSinceEpoch}.jpg'
        : file.name.trim();

    return PickedProofImage(
      fileName: fileName,
      bytes: compressedBytes,
      dataUri: 'data:image/jpeg;base64,$base64Str',
    );
  }

  /// Mengubah string `data:image/...;base64,...` kembali menjadi byte gambar.
  static Uint8List? decodeDataUri(String? value) {
    if (value == null || !value.startsWith('data:image/')) return null;
    final commaIndex = value.indexOf(',');
    if (commaIndex == -1 || commaIndex + 1 >= value.length) return null;
    try {
      return base64Decode(value.substring(commaIndex + 1));
    } catch (_) {
      return null;
    }
  }

  static Uint8List _compressToJpeg(Uint8List rawBytes) {
    try {
      final decoded = img.decodeImage(rawBytes);
      if (decoded == null) return rawBytes;
      final resized = decoded.width > 800
          ? img.copyResize(decoded, width: 800)
          : decoded;
      return Uint8List.fromList(img.encodeJpg(resized, quality: 72));
    } catch (_) {
      return rawBytes;
    }
  }
}

class _SourceOptionTile extends StatelessWidget {
  const _SourceOptionTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: const Color(0xFFF4F7FF),
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: const Color(0xFFDCE7FE)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: const Color(0xFFDCE7FE),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  icon,
                  size: 22,
                  color: const Color(0xFF0D47E1),
                ),
              ),
              const SizedBox(height: 8),
              Text(
                title,
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                  color: Color(0xFF0F172A),
                ),
              ),
              const SizedBox(height: 2),
              Text(
                subtitle,
                style: const TextStyle(
                  fontSize: 11.5,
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
