import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:uuid/uuid.dart';

import '../platform/idb_kv.dart';
import '../platform/image_compress.dart';
import '../platform/io_bridge.dart'
    if (dart.library.io) '../platform/io_bridge_io.dart';

class StorageQuotaException implements Exception {
  const StorageQuotaException();
}

/// Stores images under the app documents directory as relative paths.
class StorageService {
  StorageService({this.documentsDir, IdbKv? kv, bool? useWeb})
    : _kv = kv ?? createIdbKv(),
      useWeb = useWeb ?? kIsWeb;

  dynamic documentsDir;
  final IdbKv _kv;
  final bool useWeb;
  final _uuid = const Uuid();

  Future<dynamic> _docs() async {
    if (useWeb) {
      throw UnsupportedError('path_provider is not used on web');
    }
    return documentsDir ??= await getApplicationDocumentsDirectory();
  }

  Future<String> saveImage(dynamic source) async {
    final ext = p.extension(source.path as String);
    return saveImageBytes(await source.readAsBytes() as Uint8List, ext);
  }

  Future<String> saveImageBytes(Uint8List bytes, String ext) async {
    var data = bytes;
    if (useWeb) {
      data = await compressImageForWeb(bytes);
    }
    final suffix = ext.isEmpty ? '.jpg' : (ext.startsWith('.') ? ext : '.$ext');
    final name = 'img_${_uuid.v4()}$suffix';
    final path = 'images/$name';
    await writeImageBytes(path, data);
    return path;
  }

  Future<Uint8List?> readImageBytes(String relativePath) async {
    if (useWeb) {
      var value = await _kv.getString('image:$relativePath');
      if (value == null) {
        value = (await SharedPreferences.getInstance()).getString(
          'image:$relativePath',
        );
        if (value != null) {
          await _kv.setString('image:$relativePath', value);
        }
      }
      return value == null ? null : base64Decode(value);
    }
    final file = await getImageFile(relativePath);
    return await file.exists() ? await file.readAsBytes() : null;
  }

  Future<void> writeImageBytes(String relativePath, Uint8List bytes) async {
    if (useWeb) {
      try {
        await _kv.setString('image:$relativePath', base64Encode(bytes));
      } catch (e) {
        if (e is StorageQuotaException) rethrow;
        final msg = e.toString().toLowerCase();
        if (msg.contains('quota')) throw const StorageQuotaException();
        rethrow;
      }
      return;
    }
    final file = await getImageFile(relativePath);
    await file.parent.create(recursive: true);
    await file.writeAsBytes(bytes, flush: true);
  }

  Future<void> deleteImage(String relativePath) async {
    if (useWeb) {
      await _kv.remove('image:$relativePath');
      return;
    }
    final file = await getImageFile(relativePath);
    if (await file.exists()) {
      await file.delete();
    }
  }

  Future<dynamic> getImageFile(String relativePath) async {
    final docs = await _docs();
    return fileAt(p.join(docs.path as String, relativePath));
  }
}
