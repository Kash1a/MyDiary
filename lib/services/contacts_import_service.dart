import 'package:flutter/foundation.dart';
import 'package:flutter_contacts/flutter_contacts.dart' as native;

import '../models/contact_item.dart';
import 'database_service.dart';
import 'storage_service.dart';

class PhoneContactDraft {
  const PhoneContactDraft({
    required this.name,
    required this.phone,
    this.photo,
  });

  final String name;
  final String phone;
  final Uint8List? photo;
}

class ContactsImportResult {
  const ContactsImportResult({
    this.imported = 0,
    this.skipped = 0,
    this.failed = 0,
    this.denied = false,
  });

  final int imported;
  final int skipped;
  final int failed;
  final bool denied;
}

typedef PhoneContactFetcher = Future<List<PhoneContactDraft>> Function();
typedef ContactsPermissionFn = Future<bool> Function();

class ContactsImportService {
  ContactsImportService({
    required this.db,
    PhoneContactFetcher? fetchContacts,
    ContactsPermissionFn? requestPermission,
    StorageService? storage,
  }) : _fetchContacts = fetchContacts ?? _readNativeContacts,
       _requestPermission = requestPermission ?? _requestNativePermission,
       _storage = storage ?? StorageService();

  final DatabaseService db;
  final PhoneContactFetcher _fetchContacts;
  final ContactsPermissionFn _requestPermission;
  final StorageService _storage;

  static Future<bool> _requestNativePermission() async {
    if (kIsWeb ||
        (defaultTargetPlatform != TargetPlatform.android &&
            defaultTargetPlatform != TargetPlatform.iOS)) {
      return false;
    }
    final status = await native.FlutterContacts.permissions.request(
      native.PermissionType.read,
    );
    return status == native.PermissionStatus.granted ||
        status == native.PermissionStatus.limited;
  }

  static Future<List<PhoneContactDraft>> _readNativeContacts() async {
    final contacts = await native.FlutterContacts.getAll(
      properties: {
        native.ContactProperty.name,
        native.ContactProperty.phone,
        native.ContactProperty.photoThumbnail,
      },
    );
    return [
      for (final contact in contacts)
        for (final phone in contact.phones)
          PhoneContactDraft(
            name: contact.displayName ?? '',
            phone: phone.number,
            photo: contact.photo?.thumbnail,
          ),
    ];
  }

  Future<ContactsImportResult> importFromPhone(String topicId) async {
    List<PhoneContactDraft> drafts;
    try {
      if (!await _requestPermission()) {
        return const ContactsImportResult(denied: true);
      }
      drafts = await _fetchContacts();
    } catch (_) {
      return const ContactsImportResult(failed: 1);
    }
    final existing = await db.getAllContacts();
    final phones = existing
        .map((c) => _normalizePhone(c.phone))
        .where((p) => p.isNotEmpty)
        .toSet();
    var imported = 0;
    var skipped = 0;
    var failed = 0;
    for (final draft in drafts) {
      final phone = _normalizePhone(draft.phone);
      if (phone.isNotEmpty && phones.contains(phone)) {
        skipped++;
        continue;
      }
      try {
        final photo = draft.photo;
        final photoPath = photo == null || photo.isEmpty
            ? null
            : await _storage.saveImageBytes(photo, '.jpg');
        await db.insertContact(
          ContactItem(
            id: '',
            topicId: topicId,
            name: draft.name,
            phone: draft.phone,
            photo: photoPath,
          ),
        );
        if (phone.isNotEmpty) phones.add(phone);
        imported++;
      } catch (_) {
        failed++;
      }
    }
    return ContactsImportResult(
      imported: imported,
      skipped: skipped,
      failed: failed,
    );
  }

  static String _normalizePhone(String phone) =>
      phone.replaceAll(RegExp(r'\D'), '');
}
