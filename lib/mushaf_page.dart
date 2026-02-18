import 'package:flutter/material.dart';
import 'package:mushafuk_quran/quran_repository.dart';

class MushafPage extends StatefulWidget {
  const MushafPage({Key? key, required this.surah}) : super(key: key);

  final SurahContent surah;

  @override
  State<MushafPage> createState() => _MushafPageState();
}

class _MushafPageState extends State<MushafPage> {
  static const Color pageBg = Color(0xFFF4E8D9);
  static const Color ink = Color(0xFF4C3A21);

  late final PageController _controller;
  late List<List<Verse>> _pages;
  bool pagedMode = false;
  bool showTranslation = false;
  String _headerLabel = '';

  @override
  void initState() {
    super.initState();
    _pages = _paginate(widget.surah.verses);
    _controller = PageController();
    _headerLabel = _formatLabel(widget.surah.verses.first);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Scaffold(
        backgroundColor: pageBg,
        body: Stack(
          children: [
            pagedMode
                ? PageView.builder(
                    controller: _controller,
                    itemCount: _pages.length,
                    scrollDirection: Axis.horizontal,
                    reverse: false,
                    onPageChanged: (index) {
                      if (index >= 0 && index < _pages.length) {
                        setState(
                          () =>
                              _headerLabel = _formatLabel(_pages[index].first),
                        );
                      }
                    },
                    itemBuilder: (context, index) {
                      final verses = _pages[index];
                      return _MushafSheet(
                        surah: widget.surah,
                        verses: verses,
                        pageIndex: index,
                        totalPages: _pages.length,
                        showTranslation: showTranslation,
                      );
                    },
                  )
                : _MushafScroll(
                    surah: widget.surah,
                    showTranslation: showTranslation,
                  ),

            Positioned(
              top: 10,
              left: 12,
              right: 12,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      _IconPill(icon: Icons.settings_outlined, onTap: () {}),
                      const SizedBox(width: 8),
                      _IconPill(
                        icon: showTranslation
                            ? Icons.translate_rounded
                            : Icons.translate,
                        onTap: () =>
                            setState(() => showTranslation = !showTranslation),
                      ),
                      const SizedBox(width: 8),
                      _IconPill(
                        icon: pagedMode
                            ? Icons.swap_vertical_circle
                            : Icons.menu_book,
                        onTap: () => setState(() => pagedMode = !pagedMode),
                      ),
                    ],
                  ),
                  _CenterChip(label: _headerLabel),
                  _IconPill(
                    icon: Icons.close,
                    onTap: () => Navigator.pop(context),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  List<List<Verse>> _paginate(List<Verse> verses) {
    const target = 1400;
    final pages = <List<Verse>>[];
    var current = <Verse>[];
    var count = 0;
    for (final v in verses) {
      final len = v.arabic.length;
      if (current.isNotEmpty && count + len > target) {
        pages.add(current);
        current = <Verse>[];
        count = 0;
      }
      current.add(v);
      count += len;
    }
    if (current.isNotEmpty) pages.add(current);
    return pages.isEmpty ? [verses] : pages;
  }

  String _formatLabel(Verse verse) {
    final juz = verse.juz;
    final page = verse.page;
    final juzLabel = juz > 0 ? 'جزء $juz' : 'جزء غير معروف';
    final pageLabel = page > 0 ? 'صفحة $page' : 'صفحة غير معروفة';
    return '$juzLabel  •  $pageLabel';
  }
}

class _MushafSheet extends StatelessWidget {
  const _MushafSheet({
    required this.surah,
    required this.verses,
    required this.pageIndex,
    required this.totalPages,
    required this.showTranslation,
  });

  final SurahContent surah;
  final List<Verse> verses;
  final int pageIndex;
  final int totalPages;
  final bool showTranslation;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 48, 14, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Align(
            alignment: Alignment.centerRight,
            child: Text(
              surah.arabicName,
              style: const TextStyle(
                color: _MushafPageState.ink,
                fontSize: 18,
                fontWeight: FontWeight.w700,
                fontFamily: 'Mushaf',
              ),
            ),
          ),
          const SizedBox(height: 6),
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
              cacheExtent: 600,
              itemCount: _chunked(verses).length,
              itemBuilder: (context, index) {
                final block = _chunked(verses)[index];
                return Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: showTranslation
                      ? _EnglishFlow(verses: block)
                      : _ArabicFlow(verses: block),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _MushafScroll extends StatelessWidget {
  const _MushafScroll({required this.surah, required this.showTranslation});

  final SurahContent surah;
  final bool showTranslation;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 48, 14, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Align(
            alignment: Alignment.centerRight,
            child: Text(
              surah.arabicName,
              style: const TextStyle(
                color: _MushafPageState.ink,
                fontSize: 18,
                fontWeight: FontWeight.w700,
                fontFamily: 'Mushaf',
              ),
            ),
          ),
          const SizedBox(height: 6),
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
              cacheExtent: 800,
              itemCount: _chunked(surah.verses).length,
              itemBuilder: (context, index) {
                final block = _chunked(surah.verses)[index];
                return Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: showTranslation
                      ? _EnglishFlow(verses: block)
                      : _ArabicFlow(verses: block),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _CenterChip extends StatelessWidget {
  const _CenterChip({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.9),
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 8),
        ],
      ),
      child: Text(
        label,
        style: const TextStyle(
          color: _MushafPageState.ink,
          fontWeight: FontWeight.w700,
          fontSize: 13,
        ),
      ),
    );
  }
}

class _IconPill extends StatelessWidget {
  const _IconPill({required this.icon, required this.onTap});

  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          color: Colors.white,
          shape: BoxShape.circle,
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.08),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Icon(icon, color: _MushafPageState.ink),
      ),
    );
  }
}

class _ArabicFlow extends StatelessWidget {
  const _ArabicFlow({required this.verses});

  final List<Verse> verses;

  @override
  Widget build(BuildContext context) {
    final spans = <InlineSpan>[];
    for (final v in verses) {
      spans.add(TextSpan(text: '${v.arabic} '));
      spans.add(
        WidgetSpan(
          alignment: PlaceholderAlignment.middle,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 3, vertical: 2),
            child: _AyahBadge(number: v.number, size: 24),
          ),
        ),
      );
      spans.add(const TextSpan(text: '  '));
    }

    return RichText(
      textDirection: TextDirection.rtl,
      textAlign: TextAlign.justify,
      textHeightBehavior: const TextHeightBehavior(
        applyHeightToFirstAscent: false,
        applyHeightToLastDescent: false,
      ),
      strutStyle: const StrutStyle(
        fontSize: 24,
        height: 1.65,
        leading: 0.08,
        forceStrutHeight: true,
        fontFamily: 'Mushaf',
        fontWeight: FontWeight.w700,
      ),
      text: TextSpan(
        style: const TextStyle(
          color: _MushafPageState.ink,
          fontSize: 24,
          height: 1.65,
          fontWeight: FontWeight.w700,
          fontFamily: 'Mushaf',
          letterSpacing: 0.2,
        ),
        children: spans,
      ),
    );
  }
}

class _EnglishFlow extends StatelessWidget {
  const _EnglishFlow({required this.verses});

  final List<Verse> verses;

  @override
  Widget build(BuildContext context) {
    final spans = <InlineSpan>[];
    for (final v in verses) {
      spans.add(TextSpan(text: '${v.translation} '));
      spans.add(
        WidgetSpan(
          alignment: PlaceholderAlignment.middle,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
            child: _AyahBadge(number: v.number, size: 24),
          ),
        ),
      );
      spans.add(const TextSpan(text: '  '));
    }

    return RichText(
      textDirection: TextDirection.ltr,
      textAlign: TextAlign.justify,
      textHeightBehavior: const TextHeightBehavior(
        applyHeightToFirstAscent: false,
        applyHeightToLastDescent: false,
      ),
      strutStyle: const StrutStyle(
        fontSize: 16,
        height: 1.55,
        leading: 0.08,
        forceStrutHeight: true,
        fontFamily: 'Poppins',
        fontWeight: FontWeight.w600,
      ),
      text: TextSpan(
        style: const TextStyle(
          color: _MushafPageState.ink,
          fontSize: 16,
          height: 1.55,
          fontWeight: FontWeight.w600,
          fontFamily: 'Poppins',
          letterSpacing: 0.1,
        ),
        children: spans,
      ),
    );
  }
}

// Split verses into smaller blocks to avoid very large RichText spans in big surahs.
List<List<Verse>> _chunked(List<Verse> verses, {int size = 40}) {
  if (verses.length <= size) return [verses];
  final result = <List<Verse>>[];
  for (var i = 0; i < verses.length; i += size) {
    final end = (i + size).clamp(0, verses.length);
    result.add(verses.sublist(i, end));
  }
  return result;
}

class _AyahBadge extends StatelessWidget {
  const _AyahBadge({required this.number, this.size = 24});

  final int number;
  final double size;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Image.asset(
            'assets/images/Vector.png',
            width: size,
            height: size,
            fit: BoxFit.contain,
          ),
          Text(
            '$number',
            style: TextStyle(
              color: _MushafPageState.ink,
              fontSize: size * 0.38,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}
