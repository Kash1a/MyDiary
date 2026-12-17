import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:my_diary/models/contact_item.dart';
import 'package:my_diary/models/topic.dart';
import 'package:my_diary/services/contacts_import_service.dart';
import 'package:my_diary/services/database.dart' show AppDatabase;
import 'package:my_diary/services/database_service.dart';

void main() {
  late DatabaseService db;
  late String topicId;

  setUp(() async {
    db = DatabaseService(
      database: AppDatabase.withExecutor(NativeDatabase.memory()),
    );
    await db.init();
    topicId = (await db.getAllTopics())
        .firstWhere((t) => t.type == TopicType.contacts)
        .id;
  });

  tearDown(() => db.dispose());

  test('skips duplicate phone numbers', () async {
    await db.insertContact(
      ContactItem(
        id: '',
        topicId: topicId,
        name: 'Existing',
        phone: '090-0000-0000',
      ),
    );
    final svc = ContactsImportService(
      db: db,
      requestPermission: () async => true,
      fetchContacts: () async => const [
        PhoneContactDraft(name: 'Dup', phone: '09000000000'),
        PhoneContactDraft(name: 'New', phone: '0911111111'),
      ],
    );
    final result = await svc.importFromPhone(topicId);
    expect(result.imported, 1);
    expect(result.skipped, 1);
    final all = await db.getAllContacts();
    expect(all.map((c) => c.name), containsAll(['Existing', 'New']));
  });

  test(
    'permission request exception returns a failure without reading contacts',
    () async {
      var fetched = false;
      final svc = ContactsImportService(
        db: db,
        requestPermission: () async => throw StateError('unavailable'),
        fetchContacts: () async {
          fetched = true;
          return [];
        },
      );
      final result = await svc.importFromPhone(topicId);
      expect(result.failed, 1);
      expect(fetched, isFalse);
    },
  );

  test('deduplicates repeated numbers within the imported list', () async {
    final svc = ContactsImportService(
      db: db,
      requestPermission: () async => true,
      fetchContacts: () async => const [
        PhoneContactDraft(name: 'A', phone: '+84 90 123'),
        PhoneContactDraft(name: 'B', phone: '+84-90-123'),
      ],
    );
    final result = await svc.importFromPhone(topicId);
    expect(result.imported, 1);
    expect(result.skipped, 1);
  });

  test('denied permission imports nothing', () async {
    final svc = ContactsImportService(
      db: db,
      requestPermission: () async => false,
      fetchContacts: () async => const [
        PhoneContactDraft(name: 'X', phone: '1'),
      ],
    );
    final result = await svc.importFromPhone(topicId);
    expect(result.denied, isTrue);
    expect(await db.getAllContacts(), isEmpty);
  });
}
