import 'package:flutter/material.dart';
import 'package:mushafuk_quran/quran_repository.dart';
import 'package:mushafuk_quran/reading_page.dart';
import 'package:mushafuk_quran/storage_service.dart';
import 'package:mushafuk_quran/adhkar_page.dart';
import 'package:mushafuk_quran/adhkar_repository.dart';

class WelcomePages extends StatefulWidget {
  const WelcomePages({
    Key? key,
    required this.surahs,
    required this.pages,
    required this.juzIndex,
  }) : super(key: key);

  final List<SurahContent> surahs;
  final List<PageInfo> pages;
  final List<JuzAnchor> juzIndex;

  static const bg = Color(0xFFFFFAF6);
  static const primary = Color(0xFF6B5730);
  static const chip = Color(0xFFC19A7B);
  static const card = Color(0xFFF4E8D9);
  @override
  State<WelcomePages> createState() => _WelcomePagesState();
}

class _WelcomePagesState extends State<WelcomePages> {
  int currentIndex = 0;
  final StorageService _storage = StorageService();
  LastRead? _lastRead;
  List<LastRead> _lastReads = [];
  List<Bookmark> _bookmarks = [];
  List<AdhkarBookmark> _adhkarBookmarks = [];

  List<SurahContent> get surahs => widget.surahs;
  Map<int, SurahContent> get surahById => {for (final s in surahs) s.id: s};

  String _placeLabel(String place) {
    final lower = place.toLowerCase();
    if (lower == 'meccan') return 'mecca';
    if (lower == 'medinan') return 'medinan';
    return place;
  }

  Future<void> _loadPersistent() async {
    final last = await _storage.loadLastRead();
    final lastList = await _storage.loadLastReads();
    final marks = await _storage.loadBookmarks();
    final adhkarMarks = await _storage.loadAdhkarBookmarks();
    if (!mounted) return;
    setState(() {
      _lastRead = last;
      _lastReads = lastList;
      _bookmarks = marks;
      _adhkarBookmarks = adhkarMarks;
    });
  }

  @override
  void initState() {
    super.initState();
    _loadPersistent();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: WelcomePages.bg,
      drawer: _buildDrawer(context),
      appBar: AppBar(
        backgroundColor: WelcomePages.bg,
        elevation: 0,
        title: const Text(
          'Al Quran',
          style: TextStyle(
            color: WelcomePages.primary,
            fontSize: 20,
            fontFamily: 'Poppins',
            fontWeight: FontWeight.bold,
          ),
        ),
        leading: Builder(
          builder: (ctx) => IconButton(
            icon: const Icon(Icons.menu_rounded, color: WelcomePages.primary),
            iconSize: 32,
            onPressed: () => Scaffold.of(ctx).openDrawer(),
          ),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.search_rounded, color: WelcomePages.primary),
            iconSize: 28,
            onPressed: () => showSearch(
              context: context,
              delegate: _SurahSearchDelegate(
                surahs: surahs,
                onSelect: (s) => Navigator.pushNamed(
                  context,
                  '/reading',
                  arguments: s,
                ).then((_) => _loadPersistent()),
              ),
            ),
          ),
        ],
      ),
      bottomNavigationBar: BottomNavigationBar(
        type: BottomNavigationBarType.fixed,
        currentIndex: currentIndex,
        backgroundColor: WelcomePages.bg,
        selectedItemColor: WelcomePages.primary,
        unselectedItemColor: WelcomePages.primary.withOpacity(0.5),
        showUnselectedLabels: true,
        onTap: (i) {
          if (i == 3) {
            _loadPersistent();
          }
          setState(() => currentIndex = i);
        },
        items: [
          BottomNavigationBarItem(
            icon: Image.asset(
              'assets/images/home.png',
              width: 24,
              height: 24,
              fit: BoxFit.contain,
            ),
            label: 'Home',
          ),
          BottomNavigationBarItem(
            icon: Image.asset(
              'assets/images/surah.png',
              width: 24,
              height: 24,
              fit: BoxFit.contain,
            ),
            label: 'Surah',
          ),
          BottomNavigationBarItem(
            icon: Image.asset(
              'assets/images/adkar.png',
              width: 24,
              height: 24,
              fit: BoxFit.contain,
            ),
            label: 'Adhkar',
          ),
          BottomNavigationBarItem(
            icon: Image.asset(
              'assets/images/bookmark.png',
              width: 24,
              height: 24,
              fit: BoxFit.contain,
            ),
            label: 'Bookmarks',
          ),
          BottomNavigationBarItem(
            icon: Image.asset(
              'assets/images/stt.png',
              width: 24,
              height: 24,
              fit: BoxFit.contain,
            ),
            label: 'Settings',
          ),
        ],
      ),
      body: IndexedStack(
        index: currentIndex,
        children: [
          _HomeTab(
            surahs: surahs,
            pages: widget.pages,
            juzIndex: widget.juzIndex,
            lastRead: _lastRead,
            lastReads: _lastReads,
            onRefresh: _loadPersistent,
            placeLabel: _placeLabel,
          ),
          _SurahTab(
            surahs: surahs,
            onOpen: _loadPersistent,
            placeLabel: _placeLabel,
          ),
          const AdhkarPage(),
          _BookmarkTab(
            bookmarks: _bookmarks,
            adhkarBookmarks: _adhkarBookmarks,
            surahById: surahById,
            onRefresh: _loadPersistent,
          ),
          _SettingsTab(),
        ],
      ),
    );
  }

  Drawer _buildDrawer(BuildContext context) {
    return Drawer(
      child: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ListTile(
              leading: Image.asset(
                'assets/images/home.png',
                width: 24,
                height: 24,
                fit: BoxFit.contain,
              ),
              title: const Text('Home'),
              onTap: () {
                setState(() => currentIndex = 0);
                Navigator.pop(context);
              },
            ),
            ListTile(
              leading: Image.asset(
                'assets/images/surah.png',
                width: 24,
                height: 24,
                fit: BoxFit.contain,
              ),
              title: const Text('Surah'),
              onTap: () {
                setState(() => currentIndex = 1);
                Navigator.pop(context);
              },
            ),
            ListTile(
              leading: Image.asset(
                'assets/images/adkar.png',
                width: 24,
                height: 24,
                fit: BoxFit.contain,
              ),
              title: const Text('Adhkar'),
              onTap: () {
                setState(() => currentIndex = 2);
                Navigator.pop(context);
              },
            ),
            ListTile(
              leading: Image.asset(
                'assets/images/bookmark.png',
                width: 24,
                height: 24,
                fit: BoxFit.contain,
              ),
              title: const Text('Bookmarks'),
              onTap: () {
                setState(() => currentIndex = 3);
                Navigator.pop(context);
              },
            ),
            ListTile(
              leading: Image.asset(
                'assets/images/stt.png',
                width: 24,
                height: 24,
                fit: BoxFit.contain,
              ),
              title: const Text('Settings'),
              onTap: () {
                setState(() => currentIndex = 4);
                Navigator.pop(context);
              },
            ),
            const Spacer(),
            const Padding(
              padding: EdgeInsets.all(16),
              child: Text(
                'Developed by Ab2xdev',
                style: TextStyle(
                  color: WelcomePages.primary,
                  fontWeight: FontWeight.bold,
                  fontFamily: 'Poppins',
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

enum _FilterType { sura, page, juz, hizb, ruku }

class _HomeTab extends StatefulWidget {
  const _HomeTab({
    required this.surahs,
    required this.pages,
    required this.juzIndex,
    required this.lastRead,
    required this.lastReads,
    required this.onRefresh,
    required this.placeLabel,
  });

  final List<SurahContent> surahs;
  final List<PageInfo> pages;
  final List<JuzAnchor> juzIndex;
  final LastRead? lastRead;
  final List<LastRead> lastReads;
  final Future<void> Function() onRefresh;
  final String Function(String) placeLabel;

  @override
  State<_HomeTab> createState() => _HomeTabState();
}

class _HomeTabState extends State<_HomeTab> {
  _FilterType selected = _FilterType.sura;

  late final Map<int, SurahContent> surahById = {
    for (final s in surahs) s.id: s,
  };

  List<SurahContent> get surahs => widget.surahs;
  List<PageInfo> get pages => widget.pages;
  List<JuzAnchor> get juzIndex => widget.juzIndex;
  String Function(String) get placeLabel => widget.placeLabel;
  List<LastRead> get lastReads => widget.lastReads;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 12),
          const Text(
            'Last Read',
            style: TextStyle(
              color: WelcomePages.primary,
              fontSize: 22,
              fontFamily: 'Poppins',
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          _buildLastRead(),
          const SizedBox(height: 8),
          _FilterTabs(
            selected: selected,
            onSelect: (f) => setState(() => selected = f),
          ),
          const SizedBox(height: 12),
          Expanded(child: _buildBody(context)),
          const SizedBox(height: 12),
        ],
      ),
    );
  }

  Widget _buildLastRead() {
    final list = lastReads.take(5).toList();
    if (list.isEmpty) {
      return _PlaceholderCard(
        message: 'ابدأ القراءة اليوم',
        onTap: () {
          final first = surahs.isNotEmpty ? surahs.first : null;
          if (first != null) {
            Navigator.pushNamed(
              context,
              '/reading',
              arguments: first,
            ).then((_) => widget.onRefresh());
          }
        },
      );
    }

    final cards = <Widget>[];
    for (final lr in list) {
      final surah = surahById[lr.surahId];
      if (surah == null) continue;
      cards.add(
        _LastReadCard(
          surah: surah,
          subtitle: 'Verse ${lr.verse}',
          onTap: () => Navigator.pushNamed(
            context,
            '/reading',
            arguments: ReadingArgs(surah: surah, initialVerse: lr.verse),
          ).then((_) => widget.onRefresh()),
        ),
      );
    }

    // Ensure at least one card; respect max five via take above.
    if (cards.isEmpty) {
      return _PlaceholderCard(message: 'السورة غير متوفرة');
    }

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(children: cards),
    );
  }

  Widget _buildBody(BuildContext context) {
    switch (selected) {
      case _FilterType.sura:
        return _SurahList(
          surahs: surahs,
          onOpen: widget.onRefresh,
          placeLabel: placeLabel,
        );
      case _FilterType.page:
        return _NumberList(
          count: pages.length,
          title: 'Page',
          onTap: (n) => _openPage(context, n),
        );
      case _FilterType.juz:
        return _NumberList(
          count: juzIndex.length,
          title: 'Juz',
          onTap: (n) => _openJuz(context, n),
        );
      case _FilterType.hizb:
        return _NumberList(
          count: 60,
          title: 'Hizb',
          onTap: (n) => _showInfo(
            context,
            'جاري إضافة خريطة الأحزاب لفتح الحزب $n مباشرة',
          ),
        );
      case _FilterType.ruku:
        return _NumberList(
          count: 556,
          title: 'Ruku',
          onTap: (n) => _showInfo(
            context,
            'جاري إضافة خريطة الركوع لفتح الركوع $n مباشرة',
          ),
        );
    }
  }

  void _openPage(BuildContext context, int pageNumber) {
    final info = pages.firstWhere(
      (p) => p.page == pageNumber,
      orElse: () => PageInfo(
        page: 0,
        startSurah: 0,
        startVerse: 0,
        endSurah: 0,
        endVerse: 0,
        imagePath: '',
      ),
    );

    if (info.page == 0) {
      _showInfo(context, 'تعذر العثور على الصفحة');
      return;
    }

    final surah = surahById[info.startSurah];
    if (surah == null) {
      _showInfo(context, 'تعذر فتح الصفحة $pageNumber');
      return;
    }

    Navigator.pushNamed(
      context,
      '/reading',
      arguments: ReadingArgs(
        surah: surah,
        initialVerse: info.startVerse,
        openMushaf: true,
      ),
    ).then((_) => widget.onRefresh());
  }

  void _openJuz(BuildContext context, int juzNumber) {
    final anchor = juzIndex.firstWhere(
      (j) => j.juz == juzNumber,
      orElse: () => JuzAnchor(juz: 0, surahId: 0, verse: 0, page: 0),
    );

    if (anchor.juz == 0) {
      _showInfo(context, 'تعذر فتح الجزء $juzNumber');
      return;
    }

    final surah = surahById[anchor.surahId];
    if (surah == null) {
      _showInfo(context, 'تعذر فتح الجزء $juzNumber');
      return;
    }

    Navigator.pushNamed(
      context,
      '/reading',
      arguments: ReadingArgs(surah: surah, initialVerse: anchor.verse),
    ).then((_) => widget.onRefresh());
  }

  void _showInfo(BuildContext context, String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), duration: const Duration(seconds: 1)),
    );
  }
}

class _SurahTab extends StatelessWidget {
  const _SurahTab({
    required this.surahs,
    required this.onOpen,
    required this.placeLabel,
  });

  final List<SurahContent> surahs;
  final Future<void> Function() onOpen;
  final String Function(String) placeLabel;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: _SurahList(surahs: surahs, onOpen: onOpen, placeLabel: placeLabel),
    );
  }
}

class _BookmarkTab extends StatelessWidget {
  const _BookmarkTab({
    required this.bookmarks,
    required this.adhkarBookmarks,
    required this.surahById,
    required this.onRefresh,
  });

  final List<Bookmark> bookmarks;
  final List<AdhkarBookmark> adhkarBookmarks;
  final Map<int, SurahContent> surahById;
  final Future<void> Function() onRefresh;

  @override
  Widget build(BuildContext context) {
    final hasQuran = bookmarks.isNotEmpty;
    final hasAdhkar = adhkarBookmarks.isNotEmpty;

    if (!hasQuran && !hasAdhkar) {
      return Center(
        child: Text(
          'No bookmarks yet',
          style: TextStyle(
            color: WelcomePages.primary.withOpacity(0.7),
            fontFamily: 'Poppins',
          ),
        ),
      );
    }

    final storage = StorageService();

    Future<void> _openAdhkar(AdhkarBookmark item) async {
      try {
        final categories = await AdhkarRepository().loadCategories();
        final category = categories.firstWhere(
          (c) => c.id == item.categoryId,
          orElse: () => categories.firstWhere(
            (c) => c.category == item.category,
            orElse: () => categories.first,
          ),
        );
        // Navigate to adhkar detail if found.
        // ignore: use_build_context_synchronously
        await Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => AdhkarDetailPage(category: category),
          ),
        );
        // ignore: use_build_context_synchronously
        await onRefresh();
      } catch (_) {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('تعذر فتح الذكر المحفوظ')),
          );
        }
      }
    }

    Widget _quranCard(Bookmark item) {
      final surah = surahById[item.surahId];
      if (surah == null) return const SizedBox.shrink();
      return _BookmarkCard(
        title: surah.transliteration,
        subtitle: 'Verse ${item.verse}',
        onTap: () => Navigator.pushNamed(
          context,
          '/reading',
          arguments: ReadingArgs(surah: surah, initialVerse: item.verse),
        ).then((_) => onRefresh()),
        onDelete: () async {
          await storage.removeBookmark(item.surahId, item.verse);
          await onRefresh();
        },
      );
    }

    Widget _adhkarCard(AdhkarBookmark item) {
      return _BookmarkCard(
        title: item.category,
        subtitle: item.text.isNotEmpty ? item.text : 'ذكر محفوظ',
        onTap: () => _openAdhkar(item),
        onDelete: () async {
          await storage.removeAdhkarBookmark(item.categoryId);
          await onRefresh();
        },
        icon: Icons.star,
      );
    }

    return ListView(
      padding: const EdgeInsets.all(12),
      children: [
        if (hasQuran) ...[
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 6),
            child: Text(
              'Quran',
              style: TextStyle(
                color: WelcomePages.primary,
                fontWeight: FontWeight.w700,
                fontSize: 16,
              ),
            ),
          ),
          ...bookmarks.map(_quranCard),
          const SizedBox(height: 12),
        ],
        if (hasAdhkar) ...[
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 6),
            child: Text(
              'Adhkar',
              style: TextStyle(
                color: WelcomePages.primary,
                fontWeight: FontWeight.w700,
                fontSize: 16,
              ),
            ),
          ),
          ...adhkarBookmarks.map(_adhkarCard),
        ],
      ],
    );
  }
}

class _BookmarkCard extends StatelessWidget {
  const _BookmarkCard({
    required this.title,
    required this.subtitle,
    required this.onTap,
    required this.onDelete,
    this.icon,
  });

  final String title;
  final String subtitle;
  final VoidCallback onTap;
  final VoidCallback onDelete;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: ListTile(
        contentPadding: EdgeInsets.zero,
        leading: icon != null
            ? Icon(icon, color: WelcomePages.primary)
            : const Icon(Icons.bookmark, color: WelcomePages.primary),
        title: Text(
          title,
          style: const TextStyle(
            color: WelcomePages.primary,
            fontWeight: FontWeight.w700,
          ),
        ),
        subtitle: Text(
          subtitle,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(color: WelcomePages.primary.withOpacity(0.7)),
        ),
        trailing: IconButton(
          icon: const Icon(Icons.delete_outline, color: WelcomePages.primary),
          onPressed: onDelete,
        ),
        onTap: onTap,
      ),
    );
  }
}

class _SettingsTab extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: const [
        ListTile(
          leading: Icon(Icons.palette, color: WelcomePages.primary),
          title: Text('Theme'),
          subtitle: Text('Light'),
        ),
        ListTile(
          leading: Icon(Icons.translate, color: WelcomePages.primary),
          title: Text('Translation'),
          subtitle: Text('English'),
        ),
      ],
    );
  }
}

class _SurahList extends StatelessWidget {
  const _SurahList({
    required this.surahs,
    required this.onOpen,
    required this.placeLabel,
  });

  final List<SurahContent> surahs;
  final Future<void> Function() onOpen;
  final String Function(String) placeLabel;

  @override
  Widget build(BuildContext context) {
    return ListView.separated(
      itemCount: surahs.length,
      separatorBuilder: (_, __) => const SizedBox(height: 8),
      itemBuilder: (context, index) {
        final item = surahs[index];
        return InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: () => Navigator.pushNamed(
            context,
            '/reading',
            arguments: item,
          ).then((_) => onOpen()),
          child: Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(14),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.05),
                  blurRadius: 12,
                  offset: const Offset(0, 6),
                ),
              ],
            ),
            child: Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: WelcomePages.bg,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: WelcomePages.primary.withOpacity(0.3),
                    ),
                  ),
                  child: Center(
                    child: Text(
                      '${item.id}',
                      style: const TextStyle(
                        color: WelcomePages.primary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        item.transliteration,
                        style: const TextStyle(
                          color: WelcomePages.primary,
                          fontSize: 16,
                          fontFamily: 'Poppins',
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${item.totalVerses} Verses | ${placeLabel(item.type)}',
                        style: TextStyle(
                          color: WelcomePages.primary.withOpacity(0.6),
                          fontSize: 12,
                          fontFamily: 'Poppins',
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                Text(
                  item.arabicName,
                  textAlign: TextAlign.right,
                  style: const TextStyle(
                    color: WelcomePages.primary,
                    fontSize: 18,
                    fontFamily: 'Poppins',
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _LastReadCard extends StatelessWidget {
  const _LastReadCard({
    required this.surah,
    required this.subtitle,
    this.onTap,
  });

  final SurahContent surah;
  final String subtitle;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap:
          onTap ??
          (() => Navigator.pushNamed(context, '/reading', arguments: surah)),
      child: Container(
        margin: const EdgeInsets.only(right: 10, top: 4, bottom: 12),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: WelcomePages.card,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              surah.transliteration,
              style: TextStyle(
                color: WelcomePages.primary,
                fontSize: 16,
                fontFamily: 'Poppins',
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              subtitle,
              style: TextStyle(
                color: WelcomePages.primary.withOpacity(0.7),
                fontSize: 12,
                fontFamily: 'Poppins',
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PlaceholderCard extends StatelessWidget {
  const _PlaceholderCard({required this.message, this.onTap});

  final String message;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(right: 10, top: 4, bottom: 12),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: WelcomePages.card,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Text(
          message,
          style: TextStyle(
            color: WelcomePages.primary,
            fontSize: 14,
            fontFamily: 'Poppins',
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }
}

class _FilterTabs extends StatelessWidget {
  const _FilterTabs({required this.selected, required this.onSelect});

  final _FilterType selected;
  final ValueChanged<_FilterType> onSelect;

  @override
  Widget build(BuildContext context) {
    const tabs = [
      _FilterType.sura,
      _FilterType.page,
      _FilterType.juz,
      _FilterType.hizb,
      _FilterType.ruku,
    ];
    String labelFor(_FilterType t) {
      switch (t) {
        case _FilterType.sura:
          return 'Sura';
        case _FilterType.page:
          return 'Page';
        case _FilterType.juz:
          return 'Juz';
        case _FilterType.hizb:
          return 'Hizb';
        case _FilterType.ruku:
          return 'Ruku';
      }
    }

    return Container(
      padding: const EdgeInsets.all(6),
      decoration: BoxDecoration(
        color: WelcomePages.primary.withOpacity(0.12),
        borderRadius: BorderRadius.circular(12),
      ),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: tabs.map((t) {
            final isSelected = t == selected;
            return Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: InkWell(
                borderRadius: BorderRadius.circular(10),
                onTap: () => onSelect(t),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    color: isSelected ? WelcomePages.chip : Colors.transparent,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    labelFor(t),
                    style: TextStyle(
                      color: isSelected ? Colors.white : WelcomePages.primary,
                      fontFamily: 'Poppins',
                      fontWeight: FontWeight.w600,
                      fontSize: 13,
                    ),
                  ),
                ),
              ),
            );
          }).toList(),
        ),
      ),
    );
  }
}

class _NumberList extends StatelessWidget {
  const _NumberList({
    required this.count,
    required this.title,
    required this.onTap,
  });

  final int count;
  final String title;
  final ValueChanged<int> onTap;

  @override
  Widget build(BuildContext context) {
    return ListView.separated(
      itemCount: count,
      separatorBuilder: (_, __) => const SizedBox(height: 8),
      itemBuilder: (context, index) {
        final n = index + 1;
        return InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: () => onTap(n),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(
              color: WelcomePages.card,
              borderRadius: BorderRadius.circular(12),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.05),
                  blurRadius: 10,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: WelcomePages.card,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: WelcomePages.primary.withOpacity(0.3),
                    ),
                  ),
                  child: Center(
                    child: Text(
                      '$n',
                      style: const TextStyle(
                        color: Colors.transparent,
                        fontWeight: FontWeight.w700,
                        fontFamily: 'Poppins',
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    '$title $n',
                    style: TextStyle(
                      color: WelcomePages.primary,
                      fontFamily: 'Poppins',
                      fontWeight: FontWeight.w600,
                      fontSize: 15,
                    ),
                  ),
                ),
                const Icon(Icons.chevron_right, color: WelcomePages.primary),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _SurahSearchDelegate extends SearchDelegate<SurahContent?> {
  _SurahSearchDelegate({required this.surahs, required this.onSelect});

  final List<SurahContent> surahs;
  final ValueChanged<SurahContent> onSelect;

  @override
  String? get searchFieldLabel => 'Search surah by name';

  @override
  ThemeData appBarTheme(BuildContext context) {
    final base = Theme.of(context);
    return base.copyWith(
      inputDecorationTheme: const InputDecorationTheme(
        hintStyle: TextStyle(color: WelcomePages.primary),
      ),
      textTheme: base.textTheme.apply(bodyColor: WelcomePages.primary),
      appBarTheme: const AppBarTheme(backgroundColor: WelcomePages.bg),
    );
  }

  @override
  List<Widget>? buildActions(BuildContext context) {
    return [
      IconButton(
        icon: const Icon(Icons.clear, color: WelcomePages.primary),
        onPressed: () {
          query = '';
          showSuggestions(context);
        },
      ),
    ];
  }

  @override
  Widget? buildLeading(BuildContext context) {
    return IconButton(
      icon: const Icon(Icons.arrow_back, color: WelcomePages.primary),
      onPressed: () => close(context, null),
    );
  }

  @override
  Widget buildResults(BuildContext context) => _buildList();

  @override
  Widget buildSuggestions(BuildContext context) => _buildList();

  Widget _buildList() {
    final lowered = query.toLowerCase();
    final matches = surahs.where((s) {
      return s.transliteration.toLowerCase().contains(lowered) ||
          s.arabicName.contains(query);
    }).toList();

    if (matches.isEmpty) {
      return Center(
        child: Text(
          'No results',
          style: TextStyle(
            color: WelcomePages.primary.withOpacity(0.6),
            fontFamily: 'Poppins',
          ),
        ),
      );
    }

    return ListView.builder(
      itemCount: matches.length,
      itemBuilder: (context, index) {
        final item = matches[index];
        return ListTile(
          title: Text(item.transliteration),
          subtitle: Text('${item.totalVerses} verses'),
          trailing: Text(item.arabicName),
          onTap: () {
            close(context, item);
            Future.microtask(() => onSelect(item));
          },
        );
      },
    );
  }
}
