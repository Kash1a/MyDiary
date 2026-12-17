import '../models/contact_item.dart';
import '../models/diary_entry.dart';
import '../models/memo_item.dart';
import 'database_service.dart';

class SearchResult {
  const SearchResult({
    this.diaries = const [],
    this.memos = const [],
    this.contacts = const [],
  });

  final List<DiaryEntry> diaries;
  final List<MemoItem> memos;
  final List<ContactItem> contacts;

  bool get isEmpty => diaries.isEmpty && memos.isEmpty && contacts.isEmpty;
}

class SearchService {
  SearchService(this.db);

  final DatabaseService db;

  Future<SearchResult> search(String query) async {
    final q = query.trim().toLowerCase();
    if (q.isEmpty) return const SearchResult();

    final diaries = await db.getAllDiaryEntries();
    final memos = await db.getAllMemos();
    final contacts = await db.getAllContacts();

    bool hit(String? s) => (s ?? '').toLowerCase().contains(q);

    return SearchResult(
      diaries: diaries
          .where(
            (e) =>
                hit(e.title) ||
                hit(e.location.name) ||
                hit(e.location.address) ||
                e.blocks.any((b) => hit(b.content)) ||
                e.tags.any(hit),
          )
          .toList(),
      memos: memos.where((m) => hit(m.content)).toList(),
      contacts: contacts
          .where(
            (c) =>
                hit(c.name) || hit(c.phone) || hit(c.relation) || hit(c.note),
          )
          .toList(),
    );
  }

  static List<DiaryEntry> filterByTags(
    List<DiaryEntry> entries,
    List<String> selected, {
    required bool matchAll,
  }) {
    if (selected.isEmpty) return entries;
    return entries.where((e) {
      if (matchAll) {
        return selected.every(e.tags.contains);
      }
      return selected.any(e.tags.contains);
    }).toList();
  }
}
