import 'dart:io';
import 'dart:typed_data';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:uuid/uuid.dart';

/// Stores images under the app documents directory as relative paths.
class StorageService {
  StorageService({this.documentsDir});

  Directory? documentsDir;
  final _uuid = const Uuid();

  Future<Directory> _docs() async {
    return documentsDir ??= await getApplicationDocumentsDirectory();
  }

  Future<Directory> _imagesDir() async {
    final dir = Directory(p.join((await _docs()).path, 'images'));
    if (!await dir.exists()) {
      await dir.create(recursive: true);
    }
    return dir;
  }

  Future<String> saveImage(File source) async {
    final ext = p.extension(source.path);
    return saveImageBytes(await source.readAsBytes(), ext);
  }

  Future<String> saveImageBytes(Uint8List bytes, String ext) async {
    final images = await _imagesDir();
    final suffix = ext.isEmpty ? '.jpg' : (ext.startsWith('.') ? ext : '.$ext');
    final name = 'img_${_uuid.v4()}$suffix';
    final dest = File(p.join(images.path, name));
    await dest.writeAsBytes(bytes, flush: true);
    return 'images/$name';
  }

  Future<void> deleteImage(String relativePath) async {
    final file = await getImageFile(relativePath);
    if (await file.exists()) {
      await file.delete();
    }
  }

  Future<File> getImageFile(String relativePath) async {
    final docs = await _docs();
    return File(p.join(docs.path, relativePath));
  }
}
