import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:image_picker/image_picker.dart';
import 'package:pungut/modules/events/image_upload_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('compresses a PNG into a backend-ready JPEG', () async {
    final source = img.Image(width: 32, height: 24);
    source.clear(img.ColorRgb8(76, 132, 72));
    final png = Uint8List.fromList(img.encodePng(source));

    final prepared = await ImageUploadService.prepare(
      XFile.fromData(png, name: 'galeri.png', mimeType: 'image/png'),
    );

    expect(prepared.fileName, 'pungut_foto.jpg');
    expect(prepared.originalSize, png.length);
    expect(
      prepared.bytes.length,
      lessThanOrEqualTo(ImageUploadService.maxOutputBytes),
    );
    expect(prepared.bytes.take(3), [0xFF, 0xD8, 0xFF]);
  });

  test('rejects files without a supported image signature', () async {
    final file = XFile.fromData(
      Uint8List.fromList([1, 2, 3, 4]),
      name: 'dokumen.txt',
    );

    await expectLater(
      ImageUploadService.prepare(file),
      throwsA(isA<ImageUploadException>()),
    );
  });
}
