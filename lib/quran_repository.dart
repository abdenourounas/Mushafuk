import 'dart:convert';
import 'package:flutter/services.dart' show rootBundle;

class QuranRepository {
  Future<List<SurahContent>> load() => loadSurahs();

  Future<List<Recitation>> loadRecitationsForSurah(int surahId) async {
    final path = 'assets/data/json/audio/audio_surah_${surahId}.json';
    final raw = await rootBundle.loadString(path);
    final List<dynamic> list = jsonDecode(raw) as List<dynamic>;

    return list
        .map((item) {
          final reciter = (item['reciter'] as Map<String, dynamic>?) ?? {};
          final rewaya = (item['rewaya'] as Map<String, dynamic>?) ?? {};
          return Recitation(
            id: item['id'] as int? ?? 0,
            reciterAr: reciter['ar']?.toString() ?? '',
            reciterEn: reciter['en']?.toString() ?? '',
            rewayaAr: rewaya['ar']?.toString() ?? '',
            rewayaEn: rewaya['en']?.toString() ?? '',
            url: item['link']?.toString() ?? '',
          );
        })
        .where((r) => r.url.isNotEmpty)
        .toList();
  }

  Future<List<SurahContent>> loadSurahs() async {
    final List<SurahContent> surahs = [];

    for (var i = 1; i <= 114; i++) {
      final path = 'assets/data/json/surah/surah_$i.json';
      final raw = await rootBundle.loadString(path);
      final Map<String, dynamic> data = jsonDecode(raw) as Map<String, dynamic>;

      final versesData = (data['verses'] as List<dynamic>)
          .cast<Map<String, dynamic>>();

      final verses = versesData.map((v) {
        final text = (v['text'] as Map<String, dynamic>?) ?? {};
        return Verse(
          number: v['number'] as int? ?? 0,
          arabic: text['ar']?.toString() ?? '',
          translation: text['en']?.toString() ?? '',
          page: v['page'] as int? ?? 0,
          juz: v['juz'] as int? ?? 0,
          sajda: _parseSajda(v['sajda']),
        );
      }).toList();

      surahs.add(
        SurahContent(
          id: data['number'] as int? ?? i,
          arabicName: data['name']?['ar']?.toString() ?? '',
          transliteration:
              data['name']?['transliteration']?.toString() ??
              data['name']?['en']?.toString() ??
              '',
          type: data['revelation_place']?['en']?.toString() ?? '',
          totalVerses: data['verses_count'] as int? ?? verses.length,
          verses: verses,
        ),
      );
    }

    surahs.sort((a, b) => a.id.compareTo(b.id));
    return surahs;
  }

  bool _parseSajda(dynamic value) {
    if (value is bool) return value;
    if (value is Map<String, dynamic>) {
      final obligatory = value['obligatory'];
      final recommended = value['recommended'];
      if (obligatory is bool) return obligatory;
      if (recommended is bool) return recommended;
    }
    return false;
  }

  Future<List<PageInfo>> loadPages() async {
    final raw = await rootBundle.loadString('assets/data/pagesQuran.json');
    final List<dynamic> list = jsonDecode(raw) as List<dynamic>;

    return list.map((p) {
      final imageUrl = p['image']?['url']?.toString() ?? '';
      final normalizedImage = imageUrl.startsWith('/data/')
          ? 'assets$imageUrl'
          : imageUrl;

      return PageInfo(
        page: p['page'] as int? ?? 0,
        startSurah: p['start']?['surah_number'] as int? ?? 0,
        startVerse: p['start']?['verse'] as int? ?? 0,
        endSurah: p['end']?['surah_number'] as int? ?? 0,
        endVerse: p['end']?['verse'] as int? ?? 0,
        imagePath: normalizedImage,
      );
    }).toList()..sort((a, b) => a.page.compareTo(b.page));
  }

  List<JuzAnchor> buildJuzIndex(List<SurahContent> surahs) {
    final anchors = <int, JuzAnchor>{};
    for (final surah in surahs) {
      for (final verse in surah.verses) {
        if (verse.juz == 0) continue;
        anchors.putIfAbsent(
          verse.juz,
          () => JuzAnchor(
            juz: verse.juz,
            surahId: surah.id,
            verse: verse.number,
            page: verse.page,
          ),
        );
      }
    }

    final sorted = anchors.values.toList()
      ..sort((a, b) => a.juz.compareTo(b.juz));
    return sorted;
  }
}

class PageInfo {
  PageInfo({
    required this.page,
    required this.startSurah,
    required this.startVerse,
    required this.endSurah,
    required this.endVerse,
    required this.imagePath,
  });

  final int page;
  final int startSurah;
  final int startVerse;
  final int endSurah;
  final int endVerse;
  final String imagePath;
}

class JuzAnchor {
  JuzAnchor({
    required this.juz,
    required this.surahId,
    required this.verse,
    required this.page,
  });

  final int juz;
  final int surahId;
  final int verse;
  final int page;
}

class Recitation {
  Recitation({
    required this.id,
    required this.reciterAr,
    required this.reciterEn,
    required this.rewayaAr,
    required this.rewayaEn,
    required this.url,
  });

  final int id;
  final String reciterAr;
  final String reciterEn;
  final String rewayaAr;
  final String rewayaEn;
  final String url;
}

class SurahContent {
  SurahContent({
    required this.id,
    required this.arabicName,
    required this.transliteration,
    required this.type,
    required this.totalVerses,
    required this.verses,
  });

  final int id;
  final String arabicName;
  final String transliteration;
  final String type;
  final int totalVerses;
  final List<Verse> verses;
}

class Verse {
  Verse({
    required this.number,
    required this.arabic,
    required this.translation,
    required this.page,
    required this.juz,
    required this.sajda,
  });

  final int number;
  final String arabic;
  final String translation;
  final int page;
  final int juz;
  final bool sajda;
}
