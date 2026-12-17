import 'dart:io';

import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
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

  Future<String> saveImage(File source) async {
    final ext = p.extension(source.path);
    return saveImageBytes(await source.readAsBytes(), ext);
  }

  Future<String> saveImageBytes(Uint8List bytes, String ext) async {
    final suffix = ext.isEmpty ? '.jpg' : (ext.startsWith('.') ? ext : '.$ext');
    final name = 'img_${_uuid.v4()}$suffix';
    final path = 'images/$name';
    await writeImageBytes(path, bytes);
    return path;
  }

  Future<Uint8List?> readImageBytes(String relativePath) async {
    if (kIsWeb) {
      final value = (await SharedPreferences.getInstance()).getString(
        'image:$relativePath',
      );
      return value == null ? null : base64Decode(value);
    }
    final file = await getImageFile(relativePath);
    return await file.exists() ? file.readAsBytes() : null;
  }

  Future<void> writeImageBytes(String relativePath, Uint8List bytes) async {
    if (kIsWeb) {
      await (await SharedPreferences.getInstance()).setString(
        'image:$relativePath',
        base64Encode(bytes),
      );
      return;
    }
    final file = await getImageFile(relativePath);
    await file.parent.create(recursive: true);
    await file.writeAsBytes(bytes, flush: true);
  }

  Future<void> deleteImage(String relativePath) async {
    if (kIsWeb) {
      await (await SharedPreferences.getInstance()).remove(
        'image:$relativePath',
      );
      return;
    }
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
