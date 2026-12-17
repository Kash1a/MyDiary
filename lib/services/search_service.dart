import '../models/diary_entry.dart';
import 'database_service.dart';

class SearchResult {
  const SearchResult({this.diaries = const []});

  final List<DiaryEntry> diaries;

  bool get isEmpty => diaries.isEmpty;
}

class SearchService {
  SearchService(this.db);

  final DatabaseService db;

  Future<SearchResult> search(String query) async {
    return searchEntries(await db.getAllDiaryEntries(), query);
  }

  static SearchResult searchEntries(List<DiaryEntry> diaries, String query) {
    final q = query.trim().toLowerCase();
    if (q.isEmpty) return const SearchResult();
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
