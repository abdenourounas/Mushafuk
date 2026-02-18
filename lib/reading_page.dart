import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:audioplayers/audioplayers.dart';
import 'package:mushafuk_quran/quran_repository.dart';
import 'package:mushafuk_quran/storage_service.dart';
import 'package:share_plus/share_plus.dart';

class ReadingArgs {
  ReadingArgs({
    required this.surah,
    this.initialVerse,
    this.openMushaf = false,
  });

  final SurahContent surah;
  final int? initialVerse;
  final bool openMushaf;
}

class ReadingPage extends StatefulWidget {
  const ReadingPage({
    Key? key,
    required this.surah,
    this.initialVerse,
    this.openMushaf = false,
  }) : super(key: key);

  final SurahContent surah;
  final int? initialVerse;
  final bool openMushaf;

  static const bg = Color(0xFFFFFAF6);
  static const primary = Color(0xFF6B5730);
  static const chip = Color(0xFFC19A7B);
  static const card = Color(0xFFF4E8D9);

  @override
  State<ReadingPage> createState() => _ReadingPageState();
}

class _ReadingPageState extends State<ReadingPage> {
  final ScrollController _scrollController = ScrollController();
  final Map<int, GlobalKey> verseKeys = {};
  final GlobalKey _shareCardKey = GlobalKey();

  bool showArabic = true;
  bool showTranslation = true;
  bool mushafMode = false;
  double arabicSize = 24;
  double translationSize = 14;

  late List<List<Verse>> _mushafPages;

  final QuranRepository _repository = QuranRepository();
  final StorageService _storage = StorageService();
  late final AudioPlayer _player;
  List<Recitation> _recitations = [];
  Recitation? _selectedRecitation;
  bool _isPlaying = false;
  bool _isLoadingAudio = false;
  bool _isBuffering = false;
  final Set<int> _bookmarkedVerses = {};
  bool _autoScroll = false;
  Timer? _autoScrollTimer;
  Verse? _shareVerse;

  SurahContent get surah => widget.surah;

  @override
  void initState() {
    super.initState();
    mushafMode = widget.openMushaf;
    _mushafPages = _paginateVerses(surah.verses);
    _player = AudioPlayer();
    _player.onPlayerStateChanged.listen((state) {
      final playing = state == PlayerState.playing;
      if (mounted) {
        setState(() {
          _isPlaying = playing;
          _isBuffering = false;
        });
      }
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _saveInitialLastRead();
      final target = widget.initialVerse;
      if (target != null) {
        _scrollTo(target);
      }
    });
    _loadBookmarks();
  }

  Future<void> _captureAndShare(int verseNumber) async {
    if (mushafMode) {
      _toast(context, 'اخرج من وضع المصحف لمشاركة الآية');
      return;
    }

    _toast(context, 'جارٍ تجهيز المشاركة...');
    final verse = surah.verses.firstWhere(
      (v) => v.number == verseNumber,
      orElse: () => surah.verses.first,
    );

    // Prepare hidden share card for capture.
    if (mounted) {
      setState(() => _shareVerse = verse);
    }

    await WidgetsBinding.instance.endOfFrame;
    RenderRepaintBoundary? boundary;
    for (var i = 0; i < 4; i++) {
      boundary =
          _shareCardKey.currentContext?.findRenderObject()
              as RenderRepaintBoundary?;
      if (boundary != null &&
          boundary.size.isFinite &&
          boundary.size.longestSide > 0) {
        break;
      }
      await WidgetsBinding.instance.endOfFrame;
    }

    if (boundary == null) {
      _toast(context, 'تعذر تجهيز الصورة');
      await _shareTextFallback(verseNumber);
      if (mounted) setState(() => _shareVerse = null);
      return;
    }

    try {
      final image = await boundary.toImage(pixelRatio: 3);
      final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
      if (byteData == null) {
        _toast(context, 'تعذر تجهيز الصورة');
        await _shareTextFallback(verseNumber);
        return;
      }
      final pngBytes = byteData.buffer.asUint8List();
      final file = XFile.fromData(
        pngBytes,
        name: 'ayah-${surah.id}-$verseNumber.png',
        mimeType: 'image/png',
      );
      final caption = '${surah.transliteration} - Ayah $verseNumber';
      await Share.shareXFiles([file], text: caption);
      _toast(context, 'تم فتح المشاركة');
    } catch (_) {
      _toast(context, 'تعذر مشاركة الآية');
      await _shareTextFallback(verseNumber);
    } finally {
      if (mounted) setState(() => _shareVerse = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    String _placeLabel(String place) {
      final lower = place.toLowerCase();
      if (lower == 'meccan') return 'maca';
      if (lower == 'medinan') return 'madina';
      return place;
    }

    return Scaffold(
      backgroundColor: ReadingPage.bg,
      appBar: AppBar(
        backgroundColor: ReadingPage.bg,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(
            Icons.arrow_back_ios_new,
            color: ReadingPage.primary,
          ),
          onPressed: () => Navigator.pop(context),
        ),
        centerTitle: true,
        title: Text(
          surah.transliteration,
          style: const TextStyle(
            color: ReadingPage.primary,
            fontFamily: 'Poppins',
            fontWeight: FontWeight.bold,
            fontSize: 18,
          ),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.search_rounded, color: ReadingPage.primary),
            onPressed: () => showSearch(
              context: context,
              delegate: _VerseSearchDelegate(
                surah: surah,
                onSelect: (index) => _scrollTo(index),
              ),
            ),
          ),
          IconButton(
            icon: const Icon(
              Icons.menu_book_outlined,
              color: ReadingPage.primary,
            ),
            onPressed: () {
              Navigator.pushNamed(context, '/mushaf', arguments: surah);
            },
          ),
          IconButton(
            icon: const Icon(Icons.more_vert, color: ReadingPage.primary),
            onPressed: () => _openQuickTools(context),
          ),
        ],
      ),
      body: Stack(
        children: [
          if (_shareVerse != null)
            Positioned.fill(
              child: IgnorePointer(
                child: Align(
                  alignment: Alignment.topCenter,
                  child: Opacity(
                    opacity: 0.01,
                    child: RepaintBoundary(
                      key: _shareCardKey,
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: _ShareCard(
                          surahName: surah.transliteration,
                          basmala: 'بِسْمِ اللّٰهِ الرَّحْمٰنِ الرَّحِيمِ',
                          verseNumber: _shareVerse!.number,
                          arabic: _shareVerse!.arabic,
                          translation: _shareVerse!.translation,
                          arabicSize: arabicSize + 2,
                          translationSize: translationSize,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 8,
                ),
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: ReadingPage.card,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              surah.transliteration,
                              style: const TextStyle(
                                color: ReadingPage.primary,
                                fontFamily: 'Poppins',
                                fontWeight: FontWeight.w700,
                                fontSize: 18,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              '${_placeLabel(surah.type)} • ${surah.totalVerses} verses',
                              style: TextStyle(
                                color: ReadingPage.primary.withOpacity(0.7),
                                fontFamily: 'Poppins',
                                fontSize: 12,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              surah.arabicName,
                              style: const TextStyle(
                                color: ReadingPage.primary,
                                fontFamily: 'Poppins',
                                fontWeight: FontWeight.bold,
                                fontSize: 22,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Container(
                        width: 60,
                        height: 60,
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
                        child: const Icon(
                          Icons.mosque,
                          color: ReadingPage.primary,
                          size: 32,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 16),
                child: Text(
                  '﷽',
                  style: TextStyle(
                    color: ReadingPage.primary,
                    fontSize: 28,
                    fontFamily: 'Poppins',
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Expanded(
                child: mushafMode
                    ? PageView.builder(
                        scrollDirection: Axis.horizontal,
                        itemCount: _mushafPages.length,
                        itemBuilder: (context, pageIndex) {
                          final pageVerses = _mushafPages[pageIndex];
                          return _MushafPage(
                            verses: pageVerses,
                            arabicSize: arabicSize + 2,
                          );
                        },
                      )
                    : ListView.builder(
                        controller: _scrollController,
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        itemCount: surah.verses.length,
                        itemBuilder: (context, index) {
                          final verse = surah.verses[index];
                          final bookmarked = _bookmarkedVerses.contains(
                            verse.number,
                          );
                          final key = verseKeys.putIfAbsent(
                            verse.number,
                            () => GlobalKey(),
                          );
                          return RepaintBoundary(
                            key: key,
                            child: Padding(
                              padding: const EdgeInsets.only(bottom: 12),
                              child: _AyahCard(
                                number: verse.number,
                                arabic: showArabic ? verse.arabic : '',
                                translation: showTranslation
                                    ? verse.translation
                                    : '',
                                arabicSize: arabicSize,
                                translationSize: translationSize,
                                isBookmarked: bookmarked,
                                onBookmark: () => _toggleBookmark(verse.number),
                                onShare: () => _captureAndShare(verse.number),
                              ),
                            ),
                          );
                        },
                      ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 12,
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    _IconCircle(
                      icon: _isPlaying ? Icons.pause : Icons.play_arrow,
                      onTap: _togglePlay,
                    ),
                    _IconCircle(
                      icon: Icons.bookmark_border,
                      onTap: () => _toggleBookmark(widget.initialVerse ?? 1),
                    ),
                    _IconCircle(
                      icon: Icons.share_outlined,
                      onTap: _shareCurrentAyah,
                    ),
                    _IconCircle(
                      icon: Icons.settings_outlined,
                      onTap: () => _openQuickTools(context),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  color: Colors.white,
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.05),
                      blurRadius: 12,
                      offset: const Offset(0, -2),
                    ),
                  ],
                ),
                child: Row(
                  children: [
                    _BottomPill(
                      icon: Icons.headphones,
                      label: 'Audio Manager',
                      onTap: _openAudioManager,
                    ),
                    const SizedBox(width: 12),
                    _BottomPill(
                      icon: Icons.swipe_vertical,
                      label: _autoScroll ? 'Stop Auto Scroll' : 'Auto Scroll',
                      active: _autoScroll,
                      onTap: _toggleAutoScroll,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Future<void> _scrollTo(int verseNumber) async {
    if (mushafMode) {
      _toast(context, 'Exit mushaf view to jump to ayah');
      return;
    }
    final key = verseKeys.putIfAbsent(verseNumber, () => GlobalKey());
    if (key.currentContext != null) {
      await Scrollable.ensureVisible(
        key.currentContext!,
        duration: const Duration(milliseconds: 450),
      );
    } else {
      // Wait a frame for build, then retry once.
      await WidgetsBinding.instance.endOfFrame;
      if (key.currentContext != null) {
        await Scrollable.ensureVisible(
          key.currentContext!,
          duration: const Duration(milliseconds: 450),
        );
      }
    }
    await _storage.saveLastRead(surah.id, verseNumber);
  }

  Future<void> _shareCurrentAyah() async {
    final verseNumber = widget.initialVerse ?? 1;
    await _captureAndShare(verseNumber);
  }

  Future<void> _shareTextFallback(int verseNumber) async {
    try {
      final verse = surah.verses.firstWhere(
        (v) => v.number == verseNumber,
        orElse: () => surah.verses.first,
      );
      final buffer = StringBuffer()
        ..writeln('${surah.transliteration} - Ayah $verseNumber')
        ..writeln(verse.arabic)
        ..writeln()
        ..writeln(verse.translation);
      await Share.share(buffer.toString());
    } catch (_) {
      _toast(context, 'تعذر مشاركة الآية نصياً');
    }
  }

  Future<RenderRepaintBoundary?> _locateBoundary(int verseNumber) async {
    final key = verseKeys.putIfAbsent(verseNumber, () => GlobalKey());
    RenderRepaintBoundary? boundary;
    for (var i = 0; i < 8; i++) {
      boundary =
          key.currentContext?.findRenderObject() as RenderRepaintBoundary?;
      if (boundary != null) {
        // Ensure it's a boundary with a painted child.
        if (boundary.size.isEmpty) {
          await WidgetsBinding.instance.endOfFrame;
          continue;
        }
        return boundary;
      }
      await WidgetsBinding.instance.endOfFrame;
    }
    return null;
  }

  Future<void> _saveInitialLastRead() async {
    try {
      await _storage.saveLastRead(surah.id, widget.initialVerse ?? 1);
    } catch (_) {
      // Ignore persistence errors at this stage; refresh will retry on navigation.
    }
  }

  Future<void> _loadBookmarks() async {
    final list = await _storage.loadBookmarks();
    if (!mounted) return;
    setState(() {
      _bookmarkedVerses
        ..clear()
        ..addAll(list.where((b) => b.surahId == surah.id).map((b) => b.verse));
    });
  }

  Future<void> _toggleBookmark(int verseNumber) async {
    final already = _bookmarkedVerses.contains(verseNumber);
    if (already) {
      await _storage.removeBookmark(surah.id, verseNumber);
      if (mounted) {
        setState(() => _bookmarkedVerses.remove(verseNumber));
      }
      _toast(context, 'تم حذف العلامة');
    } else {
      await _storage.addBookmark(surah.id, verseNumber);
      if (mounted) {
        setState(() => _bookmarkedVerses.add(verseNumber));
      }
      _toast(context, 'تم حفظ العلامة');
    }
  }

  Future<void> _togglePlay() async {
    // Allow stopping even while buffering.
    if (_isPlaying || _isBuffering) {
      await _player.stop();
      if (mounted) {
        setState(() {
          _isPlaying = false;
          _isBuffering = false;
        });
      }
      return;
    }
    if (_selectedRecitation == null) {
      await _ensureRecitationsLoaded();
      if (_selectedRecitation == null) return;
    }
    await _playRecitation(_selectedRecitation!);
  }

  Future<void> _ensureRecitationsLoaded() async {
    if (_recitations.isNotEmpty || _isLoadingAudio) return;
    setState(() => _isLoadingAudio = true);
    try {
      final list = await _repository.loadRecitationsForSurah(surah.id);
      if (!mounted) return;
      if (list.isEmpty) {
        _toast(context, 'لا تتوفر روابط صوتية لهذا السورة');
        return;
      }
      setState(() {
        _recitations = list;
        _selectedRecitation = list.first;
      });
    } catch (e) {
      if (mounted) {
        _toast(context, 'تعذر تحميل الصوت: $e');
      }
    } finally {
      if (mounted) {
        setState(() => _isLoadingAudio = false);
      }
    }
  }

  Future<void> _playRecitation(Recitation recitation) async {
    if (recitation.url.isEmpty) {
      _toast(context, 'رابط الصوت غير متوفر');
      return;
    }
    setState(() {
      _selectedRecitation = recitation;
      _isBuffering = true;
    });
    try {
      await _player.stop();
      await _player.play(UrlSource(recitation.url));
    } catch (e) {
      _toast(context, 'تعذر تشغيل الصوت');
    }
  }

  void _openAudioManager() async {
    await _ensureRecitationsLoaded();
    if (!mounted || _recitations.isEmpty) return;
    showModalBottomSheet(
      context: context,
      backgroundColor: ReadingPage.bg,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (_) {
        return SafeArea(
          child: ListView.builder(
            itemCount: _recitations.length,
            itemBuilder: (ctx, index) {
              final r = _recitations[index];
              final selected = r.id == _selectedRecitation?.id;
              return ListTile(
                title: Text(r.reciterAr.isNotEmpty ? r.reciterAr : r.reciterEn),
                subtitle: Text(r.rewayaAr.isNotEmpty ? r.rewayaAr : r.rewayaEn),
                trailing: selected
                    ? const Icon(Icons.check, color: ReadingPage.primary)
                    : null,
                onTap: () {
                  Navigator.pop(ctx);
                  _playRecitation(r);
                },
              );
            },
          ),
        );
      },
    );
  }

  List<List<Verse>> _paginateVerses(List<Verse> verses) {
    const targetChars = 1200;
    final pages = <List<Verse>>[];
    var current = <Verse>[];
    var count = 0;
    for (final v in verses) {
      final len = v.arabic.length + v.translation.length;
      if (current.isNotEmpty && count + len > targetChars) {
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

  void _openQuickTools(BuildContext context) {
    showModalBottomSheet(
      context: context,
      backgroundColor: ReadingPage.bg,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) {
        return StatefulBuilder(
          builder: (ctx, setSheet) {
            return _QuickToolsSheet(
              showArabic: showArabic,
              showTranslation: showTranslation,
              mushafMode: mushafMode,
              arabicSize: arabicSize,
              translationSize: translationSize,
              onArabicToggle: (v) {
                setSheet(() {});
                setState(() => showArabic = v);
              },
              onTranslationToggle: (v) {
                setSheet(() {});
                setState(() => showTranslation = v);
              },
              onMushafToggle: (v) {
                setSheet(() {});
                setState(() {
                  mushafMode = v;
                  if (v) {
                    _mushafPages = _paginateVerses(surah.verses);
                  }
                });
              },
              onArabicSize: (v) {
                setSheet(() {});
                setState(() => arabicSize = v);
              },
              onTranslationSize: (v) {
                setSheet(() {});
                setState(() => translationSize = v);
              },
              onNavigate: (label) {
                Navigator.pop(ctx);
                switch (label) {
                  case 'Sura':
                    _scrollController.animateTo(
                      0,
                      duration: const Duration(milliseconds: 320),
                      curve: Curves.easeOut,
                    );
                    break;
                  case 'Page':
                    Navigator.pushNamed(context, '/mushaf', arguments: surah);
                    break;
                  case 'Juz':
                  case 'Hizb':
                  case 'Ruku':
                    _toast(context, '$label navigation coming soon');
                    break;
                  default:
                    _toast(context, 'Navigate to $label coming soon');
                }
              },
            );
          },
        );
      },
    );
  }

  void _toast(BuildContext context, String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        duration: const Duration(milliseconds: 900),
      ),
    );
  }

  void _toggleAutoScroll() {
    if (mushafMode) {
      _toast(context, 'أوقف وضع المصحف لتفعيل السحب التلقائي');
      return;
    }
    if (_autoScroll) {
      _stopAutoScroll();
    } else {
      _startAutoScroll();
    }
  }

  void _startAutoScroll() {
    if (!_scrollController.hasClients) return;
    _autoScrollTimer?.cancel();
    const interval = Duration(milliseconds: 140);
    const step = 10.0; // gentler pace ≈ 70px/sec
    setState(() => _autoScroll = true);
    _autoScrollTimer = Timer.periodic(interval, (timer) {
      if (!mounted || !_scrollController.hasClients) {
        _stopAutoScroll();
        return;
      }
      final max = _scrollController.position.maxScrollExtent;
      final next = _scrollController.offset + step;
      if (next >= max) {
        _scrollController.animateTo(
          max,
          duration: interval,
          curve: Curves.linear,
        );
        _stopAutoScroll();
        return;
      }
      _scrollController.animateTo(
        next,
        duration: interval,
        curve: Curves.linear,
      );
    });
  }

  void _stopAutoScroll() {
    _autoScrollTimer?.cancel();
    _autoScrollTimer = null;
    if (mounted) {
      setState(() => _autoScroll = false);
    }
  }

  @override
  void dispose() {
    _autoScrollTimer?.cancel();
    _scrollController.dispose();
    _player.stop();
    _player.release();
    _player.dispose();
    _shareVerse = null;
    super.dispose();
  }
}

class _MushafPage extends StatelessWidget {
  const _MushafPage({required this.verses, required this.arabicSize});

  final List<Verse> verses;
  final double arabicSize;

  @override
  Widget build(BuildContext context) {
    final spans = <InlineSpan>[];
    for (final v in verses) {
      spans.add(TextSpan(text: '${v.arabic} '));
      spans.add(
        WidgetSpan(
          alignment: PlaceholderAlignment.middle,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
            child: _AyahBadge(number: v.number, size: 28),
          ),
        ),
      );
      spans.add(const TextSpan(text: '  '));
    }

    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.05),
              blurRadius: 12,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: SelectableText.rich(
          TextSpan(children: spans),
          textAlign: TextAlign.right,
          textDirection: TextDirection.rtl,
          style: TextStyle(
            color: ReadingPage.primary,
            fontSize: arabicSize,
            height: 1.9,
            fontFamily: 'Poppins',
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }
}

class _AyahCard extends StatelessWidget {
  const _AyahCard({
    required this.number,
    required this.arabic,
    required this.translation,
    required this.arabicSize,
    required this.translationSize,
    required this.isBookmarked,
    required this.onBookmark,
    required this.onShare,
    this.compact = false,
  });

  final int number;
  final String arabic;
  final String translation;
  final double arabicSize;
  final double translationSize;
  final bool isBookmarked;
  final VoidCallback onBookmark;
  final VoidCallback onShare;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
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
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (!compact) ...[
            Row(
              children: [
                _AyahBadge(number: number),
                const Spacer(),
                IconButton(
                  icon: Icon(
                    isBookmarked ? Icons.bookmark : Icons.bookmark_border,
                    color: ReadingPage.primary,
                  ),
                  onPressed: onBookmark,
                ),
                IconButton(
                  icon: const Icon(
                    Icons.share_outlined,
                    color: ReadingPage.primary,
                  ),
                  onPressed: onShare,
                ),
              ],
            ),
            const SizedBox(height: 10),
          ],
          if (arabic.isNotEmpty) ...[
            Text(
              arabic,
              textAlign: TextAlign.right,
              style: TextStyle(
                color: ReadingPage.primary,
                fontSize: arabicSize,
                height: 1.8,
                fontFamily: 'Poppins',
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 10),
          ],
          if (translation.isNotEmpty)
            Text(
              translation,
              style: TextStyle(
                color: ReadingPage.primary.withOpacity(0.7),
                fontSize: translationSize,
                height: 1.5,
                fontFamily: 'Poppins',
              ),
            ),
        ],
      ),
    );
  }
}

class _ShareCard extends StatelessWidget {
  const _ShareCard({
    required this.surahName,
    required this.basmala,
    required this.verseNumber,
    required this.arabic,
    required this.translation,
    required this.arabicSize,
    required this.translationSize,
  });

  final String surahName;
  final String basmala;
  final int verseNumber;
  final String arabic;
  final String translation;
  final double arabicSize;
  final double translationSize;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 900,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.08),
            blurRadius: 12,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Center(
            child: Column(
              children: [
                Text(
                  basmala,
                  style: TextStyle(
                    color: ReadingPage.primary,
                    fontSize: arabicSize + 2,
                    fontFamily: 'Poppins',
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  surahName,
                  style: const TextStyle(
                    color: ReadingPage.primary,
                    fontSize: 18,
                    fontFamily: 'Poppins',
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 12),
              ],
            ),
          ),
          _AyahBadge(number: verseNumber),
          const SizedBox(height: 12),
          Text(
            arabic,
            textAlign: TextAlign.right,
            style: TextStyle(
              color: ReadingPage.primary,
              fontSize: arabicSize,
              height: 1.8,
              fontFamily: 'Poppins',
              fontWeight: FontWeight.bold,
            ),
          ),
          if (translation.isNotEmpty) ...[
            const SizedBox(height: 12),
            Text(
              translation,
              style: TextStyle(
                color: ReadingPage.primary.withOpacity(0.75),
                fontSize: translationSize,
                height: 1.5,
                fontFamily: 'Poppins',
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _IconCircle extends StatelessWidget {
  const _IconCircle({required this.icon, required this.onTap});

  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(24),
      child: Container(
        width: 46,
        height: 46,
        decoration: BoxDecoration(
          color: Colors.white,
          shape: BoxShape.circle,
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.05),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Icon(icon, color: ReadingPage.primary),
      ),
    );
  }
}

class _AyahBadge extends StatelessWidget {
  const _AyahBadge({required this.number, this.size = 32});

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
              color: ReadingPage.primary,
              fontSize: size * 0.38,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

class _BottomPill extends StatelessWidget {
  const _BottomPill({
    required this.icon,
    required this.label,
    this.active = false,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 12),
          decoration: BoxDecoration(
            color: active
                ? ReadingPage.primary.withOpacity(0.16)
                : ReadingPage.card,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                icon,
                color: active ? ReadingPage.primary : ReadingPage.primary,
              ),
              const SizedBox(width: 6),
              Text(
                label,
                style: const TextStyle(
                  color: ReadingPage.primary,
                  fontFamily: 'Poppins',
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _VerseSearchDelegate extends SearchDelegate<int?> {
  _VerseSearchDelegate({required this.surah, required this.onSelect});

  final SurahContent surah;
  final ValueChanged<int> onSelect;

  @override
  String? get searchFieldLabel => 'Search ayah or word';

  @override
  List<Widget>? buildActions(BuildContext context) {
    return [
      IconButton(
        icon: const Icon(Icons.clear, color: ReadingPage.primary),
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
      icon: const Icon(Icons.arrow_back, color: ReadingPage.primary),
      onPressed: () => close(context, null),
    );
  }

  @override
  Widget buildResults(BuildContext context) => _buildList();

  @override
  Widget buildSuggestions(BuildContext context) => _buildList();

  Widget _buildList() {
    final lowered = query.toLowerCase();
    final matches = surah.verses.where((v) {
      return v.translation.toLowerCase().contains(lowered) ||
          v.arabic.contains(query) ||
          v.number.toString() == query.trim();
    }).toList();

    if (matches.isEmpty) {
      return Center(
        child: Text(
          'No matching ayah',
          style: TextStyle(
            color: ReadingPage.primary.withOpacity(0.6),
            fontFamily: 'Poppins',
          ),
        ),
      );
    }

    return ListView.builder(
      itemCount: matches.length,
      itemBuilder: (context, index) {
        final v = matches[index];
        return ListTile(
          title: Text('Ayah ${v.number}'),
          subtitle: Text(
            v.translation,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
          trailing: Text(v.arabic, textAlign: TextAlign.right),
          onTap: () {
            onSelect(v.number);
            close(context, v.number);
          },
        );
      },
    );
  }
}

class _QuickToolsSheet extends StatelessWidget {
  const _QuickToolsSheet({
    required this.showArabic,
    required this.showTranslation,
    required this.mushafMode,
    required this.arabicSize,
    required this.translationSize,
    required this.onArabicToggle,
    required this.onTranslationToggle,
    required this.onMushafToggle,
    required this.onArabicSize,
    required this.onTranslationSize,
    required this.onNavigate,
  });

  final bool showArabic;
  final bool showTranslation;
  final bool mushafMode;
  final double arabicSize;
  final double translationSize;
  final ValueChanged<bool> onArabicToggle;
  final ValueChanged<bool> onTranslationToggle;
  final ValueChanged<bool> onMushafToggle;
  final ValueChanged<double> onArabicSize;
  final ValueChanged<double> onTranslationSize;
  final ValueChanged<String> onNavigate;

  @override
  Widget build(BuildContext context) {
    const tabs = ['Sura', 'Page', 'Juz', 'Hizb', 'Ruku'];
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: ReadingPage.primary.withOpacity(0.3),
                  borderRadius: BorderRadius.circular(3),
                ),
              ),
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: ReadingPage.primary.withOpacity(0.12),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: tabs.map((label) {
                  return Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    child: InkWell(
                      onTap: () => onNavigate(label),
                      borderRadius: BorderRadius.circular(10),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 10,
                        ),
                        decoration: BoxDecoration(
                          color: ReadingPage.chip.withOpacity(0.12),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          label,
                          style: const TextStyle(
                            color: ReadingPage.primary,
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
            const SizedBox(height: 16),
            _ToggleRow(
              label: 'Arabic',
              value: showArabic,
              onChanged: onArabicToggle,
            ),
            _ToggleRow(
              label: 'Translation',
              value: showTranslation,
              onChanged: onTranslationToggle,
            ),
            _ToggleRow(
              label: 'Mushaf View',
              value: mushafMode,
              onChanged: onMushafToggle,
            ),
            _ToggleRow(label: 'Word by Word', value: false, onChanged: (_) {}),
            const SizedBox(height: 12),
            const Text(
              'Font Settings',
              style: TextStyle(
                color: ReadingPage.primary,
                fontFamily: 'Poppins',
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 10),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: ReadingPage.primary.withOpacity(0.15),
                ),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: const [
                  Text(
                    'Font',
                    style: TextStyle(
                      color: ReadingPage.primary,
                      fontFamily: 'Poppins',
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  Text(
                    'Uthmani',
                    style: TextStyle(
                      color: ReadingPage.primary,
                      fontFamily: 'Poppins',
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            _SliderRow(
              label: 'Arabic Font Size',
              value: arabicSize,
              min: 12,
              max: 32,
              onChanged: onArabicSize,
            ),
            const SizedBox(height: 8),
            _SliderRow(
              label: 'Translation Font Size',
              value: translationSize,
              min: 12,
              max: 32,
              onChanged: onTranslationSize,
            ),
            const SizedBox(height: 12),
          ],
        ),
      ),
    );
  }
}

class _ToggleRow extends StatelessWidget {
  const _ToggleRow({
    required this.label,
    required this.value,
    required this.onChanged,
  });

  final String label;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          Expanded(
            child: Row(
              children: [
                Text(
                  label,
                  style: const TextStyle(
                    color: ReadingPage.primary,
                    fontFamily: 'Poppins',
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
          Switch(
            value: value,
            activeColor: ReadingPage.chip,
            onChanged: onChanged,
          ),
        ],
      ),
    );
  }
}

class _SliderRow extends StatelessWidget {
  const _SliderRow({
    required this.label,
    required this.value,
    required this.min,
    required this.max,
    required this.onChanged,
  });

  final String label;
  final double value;
  final double min;
  final double max;
  final ValueChanged<double> onChanged;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            color: ReadingPage.primary,
            fontFamily: 'Poppins',
            fontWeight: FontWeight.w600,
          ),
        ),
        Slider(
          value: value,
          onChanged: onChanged,
          min: min,
          max: max,
          activeColor: ReadingPage.chip,
          inactiveColor: ReadingPage.primary.withOpacity(0.2),
        ),
      ],
    );
  }
}
