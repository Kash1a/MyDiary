import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:path/path.dart' as p;
import 'package:pointycastle/export.dart';

import '../models/contact_item.dart';
import '../models/diary_block.dart';
import '../models/diary_entry.dart';
import '../models/memo_item.dart';
import '../models/topic.dart';
import '../models/user_profile.dart';
import 'database_service.dart';
import 'legacy_importer.dart';
import 'storage_service.dart';

class ImportResult {
  const ImportResult({
    this.topics = 0,
    this.diaries = 0,
    this.memos = 0,
    this.contacts = 0,
    this.warnings = const [],
    this.ok = true,
  });

  final int topics;
  final int diaries;
  final int memos;
  final int contacts;
  final List<String> warnings;
  final bool ok;
}

class BackupService {
  BackupService({required this.db, StorageService? storage})
    : storage = storage ?? StorageService();

  final DatabaseService db;
  final StorageService storage;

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
    final memos = await db.getAllMemos();
    final contacts = await db.getAllContacts();
    final profile = await db.getProfile();
    return {
      'format': 'mydiary-flutter',
      'version': 1,
      'exported_at': DateTime.now().toIso8601String(),
      'profile': profile.toJson(),
      'topics': topics.map((t) => t.toJson()).toList(),
      'diaries': diaries.map((d) => d.toJson()).toList(),
      'memos': memos.map((m) => m.toJson()).toList(),
      'contacts': contacts.map((c) => c.toJson()).toList(),
    };
  }

  Future<Uint8List> exportBytes({String? password}) async {
    final payload = jsonEncode(await buildPayload());
    final archive = Archive();
    archive.addFile(
      ArchiveFile('backup.json', payload.length, utf8.encode(payload)),
    );
    await _addImages(archive);
    var bytes = Uint8List.fromList(ZipEncoder().encode(archive));
    if (password != null && password.isNotEmpty) {
      bytes = _encrypt(bytes, password);
    }
    return bytes;
  }

  Future<File> exportZip({
    String? password,
    required Directory outputDir,
  }) async {
    final bytes = await exportBytes(password: password);
    if (!await outputDir.exists()) {
      await outputDir.create(recursive: true);
    }
    final file = File(
      p.join(
        outputDir.path,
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
      return db.db.transaction(
        () => LegacyImporter(db: db).importArchive(archive),
      );
    }
    final format = map['format'];
    if (format != 'mydiary-flutter' && format != 'mydiary.v1') {
      return const ImportResult(ok: false, warnings: ['unknown_format']);
    }
    final tempDir = await Directory.systemTemp.createTemp('mydiary_import_');
    try {
      final images = await _extractImages(archive, tempDir);
      final result = await db.db.transaction(() async {
        var t = 0, d = 0, m = 0, c = 0;
        final profileData = map['profile'];
        if (profileData is Map<String, dynamic>) {
          final current = await db.getProfile();
          final imported = UserProfile.fromJson(profileData);
          await db.saveProfile(
            UserProfile(
              name: imported.name,
              avatar: imported.avatar,
              bannerBg: imported.bannerBg,
              themeId: current.themeId,
              language: current.language,
            ),
          );
        }
        for (final raw in (map['topics'] as List? ?? [])) {
          await db.upsertTopic(Topic.fromJson(raw as Map<String, dynamic>));
          t++;
        }
        for (final raw in (map['diaries'] as List? ?? [])) {
          final entry = DiaryEntry.fromJson(raw as Map<String, dynamic>);
          final existing = await db.getDiaryEntry(entry.id);
          if (existing == null) {
            await db.insertDiaryEntry(entry);
          } else {
            await db.updateDiaryEntry(entry);
          }
          d++;
        }
        for (final raw in (map['memos'] as List? ?? [])) {
          await db.insertMemo(
            MemoItem.fromJson(raw as Map<String, dynamic>),
            replace: true,
          );
          m++;
        }
        for (final raw in (map['contacts'] as List? ?? [])) {
          await db.insertContact(
            ContactItem.fromJson(raw as Map<String, dynamic>),
            replace: true,
          );
          c++;
        }
        return ImportResult(topics: t, diaries: d, memos: m, contacts: c);
      });
      for (final rel in images) {
        final dest = await storage.getImageFile(rel);
        await dest.parent.create(recursive: true);
        await File(p.join(tempDir.path, rel)).copy(dest.path);
      }
      return result;
    } finally {
      await tempDir.delete(recursive: true);
    }
  }

  Future<ImportResult> importZip(File file, {String? password}) async {
    return importBytes(await file.readAsBytes(), password: password);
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
    if (profile.avatar != null) paths.add(profile.avatar!);
    if (profile.bannerBg != null) paths.add(profile.bannerBg!);
    for (final rel in paths) {
      try {
        final file = await storage.getImageFile(rel);
        if (await file.exists()) {
          final data = await file.readAsBytes();
          archive.addFile(ArchiveFile(rel, data.length, data));
        }
      } catch (_) {}
    }
  }

  Future<List<String>> _extractImages(
    Archive archive,
    Directory tempDir,
  ) async {
    final images = <String>[];
    for (final f in archive.files) {
      if (!f.isFile) continue;
      final name = f.name.replaceAll('\\', '/');
      if (!name.contains('images/')) continue;
      final rel = name.substring(name.indexOf('images/'));
      final root = p.normalize(p.absolute(p.join(tempDir.path, 'images')));
      final dest = File(p.join(tempDir.path, rel));
      final target = p.normalize(p.absolute(dest.path));
      if (!p.isWithin(root, target)) {
        throw const FormatException('Invalid image path');
      }
      await dest.parent.create(recursive: true);
      await dest.writeAsBytes(f.content as List<int>, flush: true);
      images.add(rel);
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
