import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:path/path.dart' as p;
import 'package:pointycastle/export.dart';
import 'package:uuid/uuid.dart';

import '../models/diary_block.dart';
import '../models/diary_entry.dart';
import '../models/topic.dart';
import '../models/user_profile.dart';
import '../platform/io_bridge.dart'
    if (dart.library.io) '../platform/io_bridge_io.dart';
import 'backup_merge.dart';
import 'database_service.dart';
import 'legacy_importer.dart';
import 'storage_service.dart';

export 'backup_merge.dart' show ImportResult;

class BackupService {
  BackupService({required this.db, StorageService? storage})
    : storage = storage ?? StorageService();

  final DatabaseService db;
  final StorageService storage;
  final _uuid = const Uuid();

  bool containsSensitiveLocation(List<DiaryEntry> entries) {
    return entries.any(
      (e) =>
          (e.location.address != null && e.location.address!.isNotEmpty) ||
          e.location.latitude != null ||
          e.location.longitude != null,
    );
  }

  Future<Map<String, dynamic>> buildPayload() async {
    final topics = await db.getAllTopics();
    final diaries = await db.getAllDiaryEntries();
    final profile = await db.getProfile();
    return {
      'format': 'mydiary-flutter',
      'version': 1,
      'exported_at': DateTime.now().toIso8601String(),
      'profile': profile.toJson(),
      'topics': topics
          .where((t) => t.type == TopicType.diary)
          .map((t) => t.toJson())
          .toList(),
      'diaries': diaries.map((d) => d.toJson()).toList(),
    };
  }

  Future<Uint8List> exportBytes({String? password}) async {
    final payload = jsonEncode(await buildPayload());
    final archive = Archive();
    archive.addFile(ArchiveFile.string('backup.json', payload));
    await _addImages(archive);
    var bytes = Uint8List.fromList(ZipEncoder().encode(archive));
    if (password != null && password.isNotEmpty) {
      bytes = _encrypt(bytes, password);
    }
    return bytes;
  }

  Future<dynamic> exportZip({
    String? password,
    required dynamic outputDir,
  }) async {
    final bytes = await exportBytes(password: password);
    if (!await outputDir.exists()) {
      await outputDir.create(recursive: true);
    }
    final file = fileAt(
      p.join(
        outputDir.path as String,
        'MyDiaryBackup_${DateTime.now().millisecondsSinceEpoch}.zip',
      ),
    );
    await file.writeAsBytes(bytes, flush: true);
    return file;
  }

  Future<ImportResult> importBytes(Uint8List bytes, {String? password}) async {
    var data = bytes;
    if (_looksEncrypted(data)) {
      if (password == null || password.isEmpty) {
        return const ImportResult(ok: false, warnings: ['needs_password']);
      }
      try {
        data = _decrypt(data, password);
      } catch (_) {
        return const ImportResult(ok: false, warnings: ['wrong_password']);
      }
    }
    if (data.length < 4 || data[0] != 0x50 || data[1] != 0x4B) {
      return const ImportResult(ok: false, warnings: ['invalid_zip']);
    }
    Archive archive;
    try {
      archive = ZipDecoder().decodeBytes(data);
    } catch (_) {
      return const ImportResult(ok: false, warnings: ['invalid_zip']);
    }
    final jsonFile = archive.files.cast<ArchiveFile?>().firstWhere(
      (f) =>
          f?.name == 'backup.json' || f?.name.endsWith('/backup.json') == true,
      orElse: () => null,
    );
    if (jsonFile == null) {
      return const ImportResult(ok: false, warnings: ['missing_backup_json']);
    }
    final map = jsonDecode(
      utf8.decode(jsonFile.content as List<int>),
    ) as Map<String, dynamic>;
    if (LegacyImporter.isLegacy(map)) {
      Future<ImportResult> runLegacy() =>
          LegacyImporter(db: db, storage: storage).importArchive(archive);
      if (db.usesWebStore) return runLegacy();
      return db.db.transaction(runLegacy);
    }
    final format = map['format'];
    if (format != 'mydiary-flutter' && format != 'mydiary.v1') {
      return const ImportResult(ok: false, warnings: ['unknown_format']);
    }
    final extracted = _extractImages(archive);
    final allocated = await _allocateImageDestinations(extracted);
    Future<ImportResult> merge(Future<void> Function() promote) async {
      final profileData = map['profile'];
      final topics = <Topic>[];
      final flags = <bool>[];
      for (final raw in (map['topics'] as List? ?? [])) {
        if (raw is! Map<String, dynamic>) {
          throw const FormatException('invalid topic');
        }
        final topic = Topic.fromJson(raw);
        if (topic.type != TopicType.diary) continue;
        topics.add(topic);
        flags.add(raw['is_default'] == true);
      }
      final diaries = <DiaryEntry>[];
      for (final raw in (map['diaries'] as List? ?? [])) {
        if (raw is! Map<String, dynamic>) {
          throw const FormatException('invalid diary');
        }
        diaries.add(
          _remapEntryPhotos(DiaryEntry.fromJson(raw), allocated.remap),
        );
      }
      UserProfile? profile;
      if (profileData is Map<String, dynamic>) {
        profile = _remapProfilePhotos(
          UserProfile.fromJson(profileData),
          allocated.remap,
        );
      }
      final result = await db.mergeImportedData(
        topics: topics,
        diaries: diaries,
        topicIsDefault: flags,
        profile: profile,
      );
      await promote();
      return result;
    }

    return commitStagedImages(
      storage: storage,
      images: allocated.files,
      run: (promote) {
        if (db.usesWebStore) return merge(promote);
        return db.db.transaction(() => merge(promote));
      },
    );
  }

  Future<ImportResult> importZip(dynamic file, {String? password}) async {
    return importBytes(
      await file.readAsBytes() as Uint8List,
      password: password,
    );
  }

  DiaryEntry _remapEntryPhotos(DiaryEntry entry, Map<String, String> remap) {
    return entry.copyWith(
      blocks: [
        for (final b in entry.blocks)
          if (b.type == BlockType.photo && b.content.isNotEmpty)
            b.copyWith(
              content: remap[relativeImagePath(b.content)] ??
                  remap[b.content] ??
                  relativeImagePath(b.content),
            )
          else
            b,
      ],
    );
  }

  UserProfile _remapProfilePhotos(
    UserProfile profile,
    Map<String, String> remap,
  ) {
    String? mapOne(String? path) {
      if (path == null || path.isEmpty) return path;
      final n = relativeImagePath(path);
      return remap[n] ?? remap[path] ?? n;
    }

    return profile.copyWith(
      avatar: mapOne(profile.avatar),
      bannerBg: mapOne(profile.bannerBg),
    );
  }

  Future<_AllocatedImages> _allocateImageDestinations(
    Map<String, Uint8List> images,
  ) async {
    final remap = <String, String>{};
    final files = <String, Uint8List>{};
    for (final image in images.entries) {
      if (image.value.isEmpty) continue;
      var dest = image.key;
      try {
        final existing = await storage.readImageBytes(dest);
        if (existing != null) {
          final ext = p.extension(dest);
          dest = 'images/img_${_uuid.v4()}${ext.isEmpty ? '.jpg' : ext}';
        }
      } catch (_) {
        continue;
      }
      remap[image.key] = dest;
      files[dest] = image.value;
    }
    return _AllocatedImages(files: files, remap: remap);
  }

  Future<void> _addImages(Archive archive) async {
    final diaries = await db.getAllDiaryEntries();
    final paths = <String>{};
    for (final e in diaries) {
      for (final b in e.blocks) {
        if (b.type == BlockType.photo && b.content.isNotEmpty) {
          paths.add(b.content);
        }
      }
    }
    final profile = await db.getProfile();
    if (profile.avatar != null && profile.avatar!.isNotEmpty) {
      paths.add(profile.avatar!);
    }
    if (profile.bannerBg != null && profile.bannerBg!.isNotEmpty) {
      paths.add(profile.bannerBg!);
    }
    for (final rel in paths) {
      try {
        final zipRel = relativeImagePath(rel);
        final data =
            await storage.readImageBytes(rel) ??
            await storage.readImageBytes(zipRel);
        if (data != null && data.isNotEmpty) {
          archive.addFile(ArchiveFile(zipRel, data.length, data));
        }
      } catch (_) {}
    }
  }

  Map<String, Uint8List> _extractImages(Archive archive) {
    final images = <String, Uint8List>{};
    for (final f in archive.files) {
      if (!f.isFile) continue;
      final name = f.name.replaceAll('\\', '/');
      if (name == 'backup.json' || name.endsWith('/backup.json')) continue;
      if (!name.contains('images/')) continue;
      final rel = name.substring(name.indexOf('images/'));
      final parts = rel.split('/');
      if (parts.any((part) => part == '..' || part == '.' || part.isEmpty)) {
        continue;
      }
      try {
        final bytes = Uint8List.fromList(f.content as List<int>);
        if (bytes.isEmpty) continue;
        images[rel] = bytes;
      } catch (_) {}
    }
    return images;
  }

  bool _looksEncrypted(Uint8List data) {
    if (data.length < 6) return false;
    const magic = [77, 68, 69, 78, 67, 49]; // MDENC1
    for (var i = 0; i < 6; i++) {
      if (data[i] != magic[i]) return false;
    }
    return true;
  }

  Uint8List _encrypt(Uint8List plain, String password) {
    final salt = _random(16);
    final nonce = _random(12);
    final key = _kdf(password, salt);
    final cipher = GCMBlockCipher(AESEngine())
      ..init(true, AEADParameters(KeyParameter(key), 128, nonce, Uint8List(0)));
    final out = cipher.process(plain);
    return Uint8List.fromList([
      ...utf8.encode('MDENC1'),
      ...salt,
      ...nonce,
      ...out,
    ]);
  }

  Uint8List _decrypt(Uint8List data, String password) {
    final magic = utf8.decode(data.sublist(0, 6));
    if (magic != 'MDENC1') throw const FormatException('not encrypted');
    final salt = data.sublist(6, 22);
    final nonce = data.sublist(22, 34);
    final cipherBytes = data.sublist(34);
    final key = _kdf(password, salt);
    final cipher = GCMBlockCipher(
      AESEngine(),
    )..init(false, AEADParameters(KeyParameter(key), 128, nonce, Uint8List(0)));
    return cipher.process(cipherBytes);
  }

  Uint8List _kdf(String password, Uint8List salt) {
    final d = PBKDF2KeyDerivator(HMac(SHA256Digest(), 64))
      ..init(Pbkdf2Parameters(salt, 10000, 32));
    return d.process(Uint8List.fromList(utf8.encode(password)));
  }

  Uint8List _random(int n) {
    final r = Random.secure();
    return Uint8List.fromList(List<int>.generate(n, (_) => r.nextInt(256)));
  }
}

class _AllocatedImages {
  const _AllocatedImages({required this.files, required this.remap});

  final Map<String, Uint8List> files;
  final Map<String, String> remap;
}

/// Normalizes a stored photo ref to a zip/app-relative `images/...` path.
String relativeImagePath(String raw) {
  var n = raw.replaceAll('\\', '/');
  if (n.contains('images/')) {
    n = n.substring(n.indexOf('images/'));
  } else {
    n = 'images/${n.split('/').last}';
  }
  return n;
}

/// Writes ZIP images to a staging prefix first, then copies them to dest
/// only after [run] (typically a DB transaction) succeeds. Dest collisions
/// are backed up and restored if dest write or [run] fails.
Future<T> commitStagedImages<T>({
  required StorageService storage,
  required Map<String, Uint8List> images,
  required Future<T> Function(Future<void> Function() promote) run,
}) async {
  final token = DateTime.now().microsecondsSinceEpoch;
  String staged(String rel) => '.import_staging/$token/$rel';
  try {
    for (final image in images.entries) {
      await storage.writeImageBytes(staged(image.key), image.value);
    }
    final originals = <String, Uint8List?>{};
    try {
      return await run(() async {
        for (final image in images.entries) {
          originals[image.key] = await storage.readImageBytes(image.key);
          if (originals[image.key] != null) continue;
          final bytes = await storage.readImageBytes(staged(image.key));
          if (bytes != null) {
            await storage.writeImageBytes(image.key, bytes);
          }
        }
      });
    } catch (_) {
      for (final entry in originals.entries) {
        if (entry.value == null) {
          await storage.deleteImage(entry.key);
        } else {
          await storage.writeImageBytes(entry.key, entry.value!);
        }
      }
      rethrow;
    }
  } finally {
    for (final image in images.entries) {
      await storage.deleteImage(staged(image.key));
    }
  }
}
