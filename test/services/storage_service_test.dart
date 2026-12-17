import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:my_diary/services/storage_service.dart';
import 'package:path/path.dart' as p;

void main() {
  late Directory tmp;
  late StorageService svc;

  setUp(() async {
    tmp = await Directory.systemTemp.createTemp('mydiary_img_');
    svc = StorageService(documentsDir: tmp);
  });

  tearDown(() async {
    if (await tmp.exists()) await tmp.delete(recursive: true);
  });

  test(
    'saveImage copies file under images/ and returns relative path',
    () async {
      final src = File(p.join(tmp.path, 'src.jpg'));
      await src.writeAsBytes([1, 2, 3, 4]);
      final rel = await svc.saveImage(src);
      expect(rel.startsWith('images/'), isTrue);
      final dest = await svc.getImageFile(rel);
      expect(await dest.exists(), isTrue);
      expect(await dest.readAsBytes(), [1, 2, 3, 4]);
    },
  );

  test('deleteImage removes the stored file', () async {
    final src = File(p.join(tmp.path, 'src.jpg'));
    await src.writeAsBytes([9]);
    final rel = await svc.saveImage(src);
    await svc.deleteImage(rel);
    expect(await (await svc.getImageFile(rel)).exists(), isFalse);
  });
}
