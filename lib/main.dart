import 'package:flutter/material.dart';
import 'package:mushafuk_quran/quran_repository.dart';
import 'package:mushafuk_quran/reading_page.dart';
import 'package:mushafuk_quran/welcomepages.dart';
import 'package:mushafuk_quran/mushaf_page.dart';

void main() {
  runApp(MyApp(repository: QuranRepository()));
}

class MyApp extends StatelessWidget {
  const MyApp({Key? key, required this.repository}) : super(key: key);

  final QuranRepository repository;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      onGenerateRoute: (settings) {
        if (settings.name == '/reading') {
          final args = settings.arguments;
          if (args is ReadingArgs) {
            return MaterialPageRoute(
              builder: (_) => ReadingPage(
                surah: args.surah,
                initialVerse: args.initialVerse,
                openMushaf: args.openMushaf,
              ),
            );
          }
          if (args is SurahContent) {
            return MaterialPageRoute(builder: (_) => ReadingPage(surah: args));
          }
        }
        if (settings.name == '/mushaf') {
          final surah = settings.arguments as SurahContent;
          return MaterialPageRoute(builder: (_) => MushafPage(surah: surah));
        }
        return null;
      },
      home: FutureBuilder<List<dynamic>>(
        future: Future.wait([repository.loadSurahs(), repository.loadPages()]),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Scaffold(
              body: Center(child: CircularProgressIndicator()),
            );
          }
          if (snapshot.hasError) {
            return Scaffold(
              body: Center(
                child: Text('Failed to load Quran: ${snapshot.error}'),
              ),
            );
          }
          final data = snapshot.data;
          if (data == null || data.isEmpty) {
            return const Scaffold(body: Center(child: Text('No data found')));
          }
          final surahs = (data[0] as List<dynamic>).cast<SurahContent>();
          final pages = (data[1] as List<dynamic>).cast<PageInfo>();
          final juzIndex = repository.buildJuzIndex(surahs);
          return WelcomePages(surahs: surahs, pages: pages, juzIndex: juzIndex);
        },
      ),
    );
  }
}
