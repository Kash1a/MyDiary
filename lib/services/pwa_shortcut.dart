enum PwaShortcut { newEntry, search }

PwaShortcut? pwaShortcut(Uri uri) => switch (uri.queryParameters['shortcut']) {
  'new' => PwaShortcut.newEntry,
  'search' => PwaShortcut.search,
  _ => null,
};
