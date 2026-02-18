import 'dart:convert';

import 'package:flutter/services.dart' show rootBundle;

class AdhkarRepository {
  static const String _assetRoot = 'assets/Adhkar-json-main';

  Future<List<AdhkarCategory>> loadCategories() async {
    final raw = await rootBundle.loadString('$_assetRoot/adhkar.json');
    final List<dynamic> list = jsonDecode(raw) as List<dynamic>;

    final categories = <AdhkarCategory>[];
    for (final entry in list) {
      if (entry is! Map<String, dynamic>) continue;
      final title = entry['category']?.toString().trim() ?? '';
      if (title.isEmpty) continue;

      final itemsRaw = (entry['array'] as List<dynamic>?) ?? const [];
      final items = itemsRaw
          .whereType<Map<String, dynamic>>()
          .map(
            (item) => AdhkarItem(
              id: item['id'] as int? ?? 0,
              text: item['text']?.toString() ?? '',
              count: item['count'] as int? ?? 1,
              audio: _resolveAssetPath(item['audio']?.toString() ?? ''),
              filename: item['filename']?.toString() ?? '',
            ),
          )
          .where((item) => item.text.isNotEmpty)
          .toList();

      categories.add(
        AdhkarCategory(
          id: entry['id'] as int? ?? categories.length + 1,
          category: title,
          icon: entry['icon']?.toString() ?? '',
          audio: _resolveAssetPath(entry['audio']?.toString() ?? ''),
          filename: entry['filename']?.toString() ?? '',
          items: items,
        ),
      );
    }
    return categories;
  }

  static String _resolveAssetPath(String raw) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) return '';
    final withExt = trimmed.contains('.') ? trimmed : '$trimmed.mp3';
    if (withExt.startsWith('assets/')) return withExt;
    final withoutSlash = withExt.startsWith('/')
        ? withExt.substring(1)
        : withExt;
    return '$_assetRoot/$withoutSlash';
  }

  static String assetKeyForPlayer(String path) {
    if (path.isEmpty) return '';
    var key = path.trim();
    if (key.startsWith('/')) key = key.substring(1);
    if (key.startsWith('assets/')) {
      key = key.substring('assets/'.length);
    }
    return key;
  }
}

class AdhkarCategory {
  const AdhkarCategory({
    required this.id,
    required this.category,
    required this.icon,
    required this.audio,
    required this.filename,
    required this.items,
  });

  final int id;
  final String category;
  final String icon;
  final String audio;
  final String filename;
  final List<AdhkarItem> items;
}

class AdhkarItem {
  const AdhkarItem({
    required this.id,
    required this.text,
    required this.count,
    required this.audio,
    required this.filename,
  });

  final int id;
  final String text;
  final int count;
  final String audio;
  final String filename;
}
