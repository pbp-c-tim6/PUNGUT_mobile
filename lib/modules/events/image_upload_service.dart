import 'package:flutter/foundation.dart';
import 'package:image/image.dart' as img;
import 'package:image_picker/image_picker.dart';

class PreparedUploadImage {
  const PreparedUploadImage({
    required this.bytes,
    required this.fileName,
    required this.originalSize,
  });

  final Uint8List bytes;
  final String fileName;
  final int originalSize;
}

class ImageUploadException implements Exception {
  const ImageUploadException(this.message);

  final String message;

  @override
  String toString() => message;
}

class ImageUploadService {
  static const int maxInputBytes = 30 * 1024 * 1024;
  static const int maxOutputBytes = 4500 * 1024;
  static const int maxDecodedPixels = 30 * 1000 * 1000;

  static Future<PreparedUploadImage> prepare(XFile file) async {
    final bytes = await file.readAsBytes();
    if (bytes.isEmpty) {
      throw const ImageUploadException('Foto yang dipilih kosong.');
    }
    if (bytes.length > maxInputBytes) {
      throw const ImageUploadException(
        'Ukuran foto asli terlalu besar (maksimal 30 MB). Pilih foto lain atau kecilkan ukuran foto terlebih dahulu.',
      );
    }

    final compressed = await compute(_compressImage, bytes);
    return PreparedUploadImage(
      bytes: compressed,
      fileName: 'pungut_foto.jpg',
      originalSize: bytes.length,
    );
  }

  static Uint8List _compressImage(Uint8List bytes) {
    final format = _imageFormat(bytes);
    if (format == null) {
      throw const ImageUploadException(
        'Format foto tidak didukung. Pilih foto JPG, PNG, atau WebP.',
      );
    }

    try {
      // Decode only one frame and cap pixel count to protect memory when the
      // selected file has unexpectedly large dimensions.
      img.Decoder.defaultMaxPixels = maxDecodedPixels;
      final decoded = img.decodeImage(bytes, frame: 0);
      if (decoded == null || decoded.width <= 0 || decoded.height <= 0) {
        throw const ImageUploadException(
          'Foto tidak dapat dibaca. Coba pilih file gambar lain.',
        );
      }

      final oriented = img.bakeOrientation(decoded);
      for (final maxDimension in [1800, 1500, 1200, 960]) {
        final resized =
            oriented.width > maxDimension || oriented.height > maxDimension
            ? img.copyResize(
                oriented,
                width: oriented.width >= oriented.height ? maxDimension : null,
                height: oriented.height > oriented.width ? maxDimension : null,
                interpolation: img.Interpolation.average,
              )
            : oriented;

        for (final quality in [82, 72, 62, 52]) {
          final output = img.encodeJpg(resized, quality: quality);
          if (output.length <= maxOutputBytes) {
            return Uint8List.fromList(output);
          }
        }
      }
    } on ImageUploadException {
      rethrow;
    } catch (_) {
      throw const ImageUploadException(
        'Foto belum dapat diproses. Coba pilih foto JPG atau PNG yang lain.',
      );
    }

    throw const ImageUploadException(
      'Foto belum bisa diperkecil ke ukuran yang aman. Pilih foto dengan resolusi lebih rendah.',
    );
  }

  static String? _imageFormat(Uint8List bytes) {
    if (bytes.length >= 3 &&
        bytes[0] == 0xFF &&
        bytes[1] == 0xD8 &&
        bytes[2] == 0xFF) {
      return 'jpeg';
    }
    const pngSignature = [0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A];
    if (bytes.length >= pngSignature.length) {
      var matches = true;
      for (var index = 0; index < pngSignature.length; index++) {
        if (bytes[index] != pngSignature[index]) {
          matches = false;
          break;
        }
      }
      if (matches) return 'png';
    }
    if (bytes.length >= 12 &&
        String.fromCharCodes(bytes.sublist(0, 4)) == 'RIFF' &&
        String.fromCharCodes(bytes.sublist(8, 12)) == 'WEBP') {
      return 'webp';
    }
    return null;
  }
}
