import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';

part 'database.g.dart';

// ---------------------------------------------------------------------------
// Drift tables (no material_ui import here!)
// ---------------------------------------------------------------------------

class Topics extends Table {
  TextColumn get id => text()();
  TextColumn get title => text()();
  TextColumn get subtitle => text().withDefault(const Constant(''))();
  TextColumn get color => text().withDefault(const Constant('#4A90E2'))();
  TextColumn get type => text()(); // diary | memo | contacts
  IntColumn get sortOrder => integer().withDefault(const Constant(0))();

  @override
  Set<Column> get primaryKey => {id};
}

class Diaries extends Table {
  TextColumn get id => text()();
  TextColumn get topicId => text()();
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime()();
  TextColumn get title => text().withDefault(const Constant(''))();
  TextColumn get mood => text().withDefault(const Constant('neutral'))();
  TextColumn get customMoodLabel => text().withDefault(const Constant(''))();
  TextColumn get weatherCondition =>
      text().withDefault(const Constant('sunny'))();
  IntColumn get weatherTempC => integer().nullable()();
  TextColumn get weatherSource =>
      text().withDefault(const Constant('manual'))();
  TextColumn get locationName => text().withDefault(const Constant(''))();
  TextColumn get locationAddress => text().nullable()();
  RealColumn get latitude => real().nullable()();
  RealColumn get longitude => real().nullable()();
  BoolColumn get isBookmarked => boolean().withDefault(const Constant(false))();
  TextColumn get tags => text().withDefault(const Constant('[]'))(); // JSON

  @override
  Set<Column> get primaryKey => {id};
}

class DiaryBlocks extends Table {
  TextColumn get id => text()();
  TextColumn get diaryId => text()();
  IntColumn get position => integer()();
  TextColumn get type => text()(); // text | photo
  TextColumn get content => text().withDefault(const Constant(''))();

  @override
  Set<Column> get primaryKey => {id};
}

class Memos extends Table {
  TextColumn get id => text()();
  TextColumn get topicId => text()();
  TextColumn get content => text()();
  BoolColumn get isDone => boolean().withDefault(const Constant(false))();
  IntColumn get sortOrder => integer().withDefault(const Constant(0))();

  @override
  Set<Column> get primaryKey => {id};
}

class Contacts extends Table {
  TextColumn get id => text()();
  TextColumn get topicId => text()();
  TextColumn get name => text()();
  TextColumn get phone => text().withDefault(const Constant(''))();
  TextColumn get photo => text().nullable()();
  TextColumn get relation => text().nullable()();
  TextColumn get note => text().nullable()();

  @override
  Set<Column> get primaryKey => {id};
}

class UserProfileTable extends Table {
  IntColumn get id => integer().withDefault(const Constant(1))();
  TextColumn get name => text().withDefault(const Constant(''))();
  TextColumn get avatar => text().nullable()();
  TextColumn get bannerBg => text().nullable()();
  TextColumn get themeId => text().withDefault(const Constant('taki_sky'))();
  TextColumn get language => text().withDefault(const Constant('vi'))();

  @override
  Set<Column> get primaryKey => {id};
}

// ---------------------------------------------------------------------------
// Database
// ---------------------------------------------------------------------------

@DriftDatabase(
  tables: [Topics, Diaries, DiaryBlocks, Memos, Contacts, UserProfileTable],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase() : super(_open());

  /// Alternative constructor for tests / custom executors.
  AppDatabase.withExecutor(super.executor);

  @override
  int get schemaVersion => 3;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (m) => m.createAll(),
    onUpgrade: (m, from, to) async {
      if (from < 2) {
        await m.addColumn(diaries, diaries.customMoodLabel);
      }
      if (from < 3) {
        final info = await customSelect('PRAGMA table_info(diaries)').get();
        final names = {for (final row in info) row.data['name'] as String};
        if (!names.contains('is_bookmarked')) {
          await m.addColumn(diaries, diaries.isBookmarked);
        }
      }
    },
  );

  static QueryExecutor _open() => driftDatabase(name: 'mydiary');
}
