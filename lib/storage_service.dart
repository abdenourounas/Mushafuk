import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';

int _asInt(dynamic value, {int fallback = 0}) {
  if (value is int) return value;
  if (value is num) return value.toInt();
  if (value is String) return int.tryParse(value) ?? fallback;
  return fallback;
}

class LastRead {
  LastRead({required this.surahId, required this.verse});

  final int surahId;
  final int verse;

  Map<String, dynamic> toJson() => {'surahId': surahId, 'verse': verse};

  factory LastRead.fromJson(Map<String, dynamic> json) => LastRead(
    surahId: _asInt(json['surahId']),
    verse: _asInt(json['verse'], fallback: 1),
  );
}

class Bookmark {
  Bookmark({required this.surahId, required this.verse});

  final int surahId;
  final int verse;

  Map<String, dynamic> toJson() => {'surahId': surahId, 'verse': verse};

  factory Bookmark.fromJson(Map<String, dynamic> json) => Bookmark(
    surahId: _asInt(json['surahId']),
    verse: _asInt(json['verse'], fallback: 1),
  );
}

class AdhkarBookmark {
  AdhkarBookmark({
    required this.categoryId,
    required this.category,
    required this.text,
  });

  final int categoryId;
  final String category;
  final String text;

  Map<String, dynamic> toJson() => {
    'categoryId': categoryId,
    'category': category,
    'text': text,
  };

  factory AdhkarBookmark.fromJson(Map<String, dynamic> json) => AdhkarBookmark(
    categoryId: _asInt(json['categoryId']),
    category: json['category']?.toString() ?? '',
    text: json['text']?.toString() ?? '',
  );
}

class StorageService {
  static const _lastReadKey = 'last_read';
  static const _lastReadListKey = 'last_read_list';
  static const _bookmarksKey = 'bookmarks';
  static const _adhkarBookmarksKey = 'adhkar_bookmarks';
  static const _lastAdhkarKey = 'last_adhkar';

  Future<void> saveLastRead(int surahId, int verse) async {
    final prefs = await SharedPreferences.getInstance();
    final payload = jsonEncode({'surahId': surahId, 'verse': verse});
    await prefs.setString(_lastReadKey, payload);
    // Maintain recent history of last reads (max 5), most recent first.
    final list = prefs.getStringList(_lastReadListKey) ?? <String>[];
    final encoded = payload;
    // Remove older duplicate of the same surah to avoid clutter.
    list.removeWhere((item) {
      try {
        final map = jsonDecode(item) as Map<String, dynamic>;
        return _asInt(map['surahId']) == surahId;
      } catch (_) {
        return false;
      }
    });
    list.insert(0, encoded);
    while (list.length > 5) {
      list.removeLast();
    }
    await prefs.setStringList(_lastReadListKey, list);
  }

  Future<LastRead?> loadLastRead() async {
    final prefs = await SharedPreferences.getInstance();
    final list = prefs.getStringList(_lastReadListKey);
    if (list != null && list.isNotEmpty) {
      final first = list.first;
      try {
        final map = jsonDecode(first) as Map<String, dynamic>;
        return LastRead.fromJson(map);
      } catch (_) {
        // Fall back to legacy key.
      }
    }
    final raw = prefs.getString(_lastReadKey);
    if (raw == null) return null;
    try {
      final map = jsonDecode(raw) as Map<String, dynamic>;
      return LastRead.fromJson(map);
    } catch (_) {
      return null;
    }
  }

  Future<List<LastRead>> loadLastReads() async {
    final prefs = await SharedPreferences.getInstance();
    final rawList = prefs.getStringList(_lastReadListKey);
    if (rawList == null || rawList.isEmpty) {
      final legacy = await loadLastRead();
      return legacy == null ? <LastRead>[] : <LastRead>[legacy];
    }
    final result = <LastRead>[];
    for (final item in rawList.take(5)) {
      try {
        final map = jsonDecode(item) as Map<String, dynamic>;
        result.add(LastRead.fromJson(map));
      } catch (_) {
        continue;
      }
    }
    return result;
  }

  Future<List<Bookmark>> loadBookmarks() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getStringList(_bookmarksKey) ?? <String>[];
    final result = <Bookmark>[];
    for (final item in raw) {
      try {
        final map = jsonDecode(item) as Map<String, dynamic>;
        result.add(Bookmark.fromJson(map));
      } catch (_) {
        continue;
      }
    }
    return result;
  }

  Future<void> addBookmark(int surahId, int verse) async {
    final prefs = await SharedPreferences.getInstance();
    final current = prefs.getStringList(_bookmarksKey) ?? <String>[];
    final encoded = jsonEncode({'surahId': surahId, 'verse': verse});
    // Keep only the latest bookmark per surah; remove any previous bookmark of this surah.
    current.removeWhere((item) {
      try {
        final map = jsonDecode(item) as Map<String, dynamic>;
        return _asInt(map['surahId']) == surahId;
      } catch (_) {
        return false;
      }
    });
    current.add(encoded);
    await prefs.setStringList(_bookmarksKey, current);
  }

  Future<void> removeBookmark(int surahId, int verse) async {
    final prefs = await SharedPreferences.getInstance();
    final current = prefs.getStringList(_bookmarksKey) ?? <String>[];
    current.removeWhere((item) {
      try {
        final map = jsonDecode(item) as Map<String, dynamic>;
        return map['surahId'] == surahId && map['verse'] == verse;
      } catch (_) {
        return false;
      }
    });
    await prefs.setStringList(_bookmarksKey, current);
  }

  Future<List<AdhkarBookmark>> loadAdhkarBookmarks() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getStringList(_adhkarBookmarksKey) ?? <String>[];
    final result = <AdhkarBookmark>[];
    for (final item in raw) {
      try {
        final map = jsonDecode(item) as Map<String, dynamic>;
        final b = AdhkarBookmark.fromJson(map);
        if (b.category.isNotEmpty) {
          result.add(b);
        }
      } catch (_) {
        continue;
      }
    }
    return result;
  }

  Future<void> addAdhkarBookmark(AdhkarBookmark bookmark) async {
    final prefs = await SharedPreferences.getInstance();
    final current = prefs.getStringList(_adhkarBookmarksKey) ?? <String>[];
    // Keep one per category; replace if exists.
    current.removeWhere((item) {
      try {
        final map = jsonDecode(item) as Map<String, dynamic>;
        return _asInt(map['categoryId']) == bookmark.categoryId;
      } catch (_) {
        return false;
      }
    });
    current.add(jsonEncode(bookmark.toJson()));
    await prefs.setStringList(_adhkarBookmarksKey, current);
    await saveLastAdhkar(bookmark);
  }

  Future<void> removeAdhkarBookmark(int categoryId) async {
    final prefs = await SharedPreferences.getInstance();
    final current = prefs.getStringList(_adhkarBookmarksKey) ?? <String>[];
    current.removeWhere((item) {
      try {
        final map = jsonDecode(item) as Map<String, dynamic>;
        return _asInt(map['categoryId']) == categoryId;
      } catch (_) {
        return false;
      }
    });
    await prefs.setStringList(_adhkarBookmarksKey, current);
  }

  Future<void> saveLastAdhkar(AdhkarBookmark bookmark) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_lastAdhkarKey, jsonEncode(bookmark.toJson()));
  }

  Future<AdhkarBookmark?> loadLastAdhkar() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_lastAdhkarKey);
    if (raw == null) return null;
    try {
      final map = jsonDecode(raw) as Map<String, dynamic>;
      final b = AdhkarBookmark.fromJson(map);
      if (b.category.isEmpty) return null;
      return b;
    } catch (_) {
      return null;
    }
  }
}
