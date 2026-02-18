import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:mushafuk_quran/adhkar_repository.dart';
import 'package:mushafuk_quran/storage_service.dart';

// ألوان متوافقة مع ألوان التطبيق الأساسية (خلفية فاتحة وبني رئيسي).
const _primaryColor = Color(0xFF6B5730);
const _bgColor = Color(0xFFFFFAF6);
const _cardColor = Color(0xFFF4E8D9);
const _muted = Color(0xFF8F7D63);
const _chip = Color(0xFFC19A7B);

class AdhkarPage extends StatefulWidget {
  const AdhkarPage({super.key});

  @override
  State<AdhkarPage> createState() => _AdhkarPageState();
}

class _AdhkarPageState extends State<AdhkarPage> {
  final AdhkarRepository _repo = AdhkarRepository();
  final StorageService _storage = StorageService();
  List<AdhkarCategory> _categories = [];
  final Set<int> _bookmarkedIds = {};
  String _query = '';
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final data = await _repo.loadCategories();
      final saved = await _storage.loadAdhkarBookmarks();
      if (!mounted) return;
      setState(() {
        _categories = data;
        _bookmarkedIds
          ..clear()
          ..addAll(saved.map((b) => b.categoryId));
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = e.toString();
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final filtered = _categories.where((c) {
      if (_query.isEmpty) return true;
      final q = _query.toLowerCase();
      return c.category.toLowerCase().contains(q);
    }).toList();

    return Scaffold(
      backgroundColor: _bgColor,
      body: SafeArea(
        child: Column(
          children: [
            _Header(onSearch: (value) => setState(() => _query = value)),
            Expanded(child: _buildBody(filtered)),
          ],
        ),
      ),
    );
  }

  Widget _buildBody(List<AdhkarCategory> filtered) {
    if (_loading) {
      return const Center(
        child: CircularProgressIndicator(color: _primaryColor),
      );
    }
    if (_error != null) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.error_outline, color: _primaryColor),
            const SizedBox(height: 8),
            Text(
              'تعذر تحميل الأذكار',
              style: const TextStyle(color: Colors.white),
            ),
            const SizedBox(height: 6),
            Text(
              _error!,
              textAlign: TextAlign.center,
              style: const TextStyle(color: _muted, fontSize: 12),
            ),
            const SizedBox(height: 10),
            ElevatedButton.icon(
              onPressed: _load,
              style: ElevatedButton.styleFrom(
                backgroundColor: _primaryColor,
                foregroundColor: Colors.white,
              ),
              icon: const Icon(Icons.refresh),
              label: const Text('إعادة المحاولة'),
            ),
          ],
        ),
      );
    }
    if (filtered.isEmpty) {
      return const Center(
        child: Text('لا توجد نتائج', style: TextStyle(color: Colors.white)),
      );
    }

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      child: GridView.builder(
        itemCount: filtered.length,
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 2,
          mainAxisSpacing: 12,
          crossAxisSpacing: 12,
          childAspectRatio: 0.9,
        ),
        itemBuilder: (context, index) {
          final category = filtered[index];
          return _CategoryCard(
            category: category,
            bookmarked: _bookmarkedIds.contains(category.id),
            onToggleBookmark: () => _toggleBookmark(category),
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => AdhkarDetailPage(category: category),
              ),
            ),
          );
        },
      ),
    );
  }

  Future<void> _toggleBookmark(AdhkarCategory category) async {
    final isBookmarked = _bookmarkedIds.contains(category.id);
    setState(() {
      if (isBookmarked) {
        _bookmarkedIds.remove(category.id);
      } else {
        _bookmarkedIds.add(category.id);
      }
    });

    if (isBookmarked) {
      await _storage.removeAdhkarBookmark(category.id);
    } else {
      final preview = category.items.isNotEmpty
          ? category.items.first.text
          : '';
      await _storage.addAdhkarBookmark(
        AdhkarBookmark(
          categoryId: category.id,
          category: category.category,
          text: preview,
        ),
      );
    }
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.onSearch});

  final ValueChanged<String> onSearch;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TextField(
            onChanged: onSearch,
            style: const TextStyle(color: _primaryColor),
            decoration: InputDecoration(
              hintText: 'ابحث باستخدام العنوان',
              hintStyle: TextStyle(color: _primaryColor.withOpacity(0.6)),
              filled: true,
              fillColor: _cardColor,
              prefixIcon: const Icon(Icons.search, color: _primaryColor),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: BorderSide.none,
              ),
            ),
          ),
          const SizedBox(height: 10),
        ],
      ),
    );
  }
}

class _CategoryCard extends StatelessWidget {
  const _CategoryCard({
    required this.category,
    required this.onTap,
    required this.bookmarked,
    required this.onToggleBookmark,
  });

  final AdhkarCategory category;
  final VoidCallback onTap;
  final bool bookmarked;
  final VoidCallback onToggleBookmark;

  @override
  Widget build(BuildContext context) {
    final iconPath = category.icon.trim();
    return InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
          color: _cardColor,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.08),
              blurRadius: 12,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        padding: const EdgeInsets.all(12),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Align(
              alignment: Alignment.topRight,
              child: IconButton(
                icon: Icon(
                  bookmarked ? Icons.star : Icons.star_border,
                  color: bookmarked
                      ? _primaryColor
                      : _primaryColor.withOpacity(0.7),
                ),
                onPressed: onToggleBookmark,
              ),
            ),
            const SizedBox(height: 10),
            Container(
              height: 56,
              width: 56,
              decoration: BoxDecoration(
                color: _chip.withOpacity(0.3),
                shape: BoxShape.circle,
              ),
              child: iconPath.isNotEmpty
                  ? (iconPath.toLowerCase().endsWith('.svg')
                        ? SvgPicture.asset(
                            iconPath,
                            colorFilter: const ColorFilter.mode(
                              _primaryColor,
                              BlendMode.srcIn,
                            ),
                            fit: BoxFit.scaleDown,
                          )
                        : Image.asset(
                            iconPath,
                            fit: BoxFit.contain,
                            color: _primaryColor,
                            colorBlendMode: BlendMode.srcIn,
                          ))
                  : const Icon(Icons.self_improvement, color: _primaryColor),
            ),
            const SizedBox(height: 12),
            Text(
              category.category,
              textAlign: TextAlign.center,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: _primaryColor,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class AdhkarDetailPage extends StatefulWidget {
  const AdhkarDetailPage({super.key, required this.category});

  final AdhkarCategory category;

  @override
  State<AdhkarDetailPage> createState() => _AdhkarDetailPageState();
}

class _AdhkarDetailPageState extends State<AdhkarDetailPage> {
  final PageController _pageController = PageController();
  final Map<int, int> _progress = {};
  int _currentIndex = 0;

  List<AdhkarItem> get _items => widget.category.items;

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  void _increment(AdhkarItem item) {
    final target = item.count <= 0 ? 1 : item.count;
    final current = _progress[item.id] ?? 0;
    final next = (current + 1).clamp(0, target);
    setState(() => _progress[item.id] = next);

    if (next >= target) {
      if (_currentIndex < _items.length - 1) {
        _pageController.nextPage(
          duration: const Duration(milliseconds: 320),
          curve: Curves.easeOut,
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('أكملت جميع الأذكار'),
            duration: Duration(seconds: 1),
          ),
        );
      }
    }
  }

  void _decrement(AdhkarItem item) {
    final target = item.count <= 0 ? 1 : item.count;
    final current = _progress[item.id] ?? 0;
    final next = (current - 1).clamp(0, target);
    setState(() => _progress[item.id] = next);
  }

  @override
  Widget build(BuildContext context) {
    if (_items.isEmpty) {
      return Scaffold(
        backgroundColor: _bgColor,
        appBar: AppBar(
          backgroundColor: _bgColor,
          elevation: 0,
          iconTheme: const IconThemeData(color: Colors.white),
        ),
        body: const Center(
          child: Text(
            'لا يوجد محتوى لهذا القسم',
            style: TextStyle(color: Colors.white),
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor: _bgColor,
      appBar: AppBar(
        backgroundColor: _bgColor,
        elevation: 0,
        iconTheme: const IconThemeData(color: _primaryColor),
        title: Text(
          widget.category.category,
          style: const TextStyle(color: _primaryColor),
        ),
      ),
      body: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => _increment(_items[_currentIndex]),
        onLongPress: () => _decrement(_items[_currentIndex]),
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: _chip.withOpacity(0.25),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      'المجموع ${_items.length}',
                      style: const TextStyle(
                        color: _primaryColor,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  const Spacer(),
                  Text(
                    '${_currentIndex + 1}/${_items.length}',
                    style: const TextStyle(
                      color: _primaryColor,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: PageView.builder(
                controller: _pageController,
                itemCount: _items.length,
                onPageChanged: (i) => setState(() => _currentIndex = i),
                itemBuilder: (context, index) {
                  final item = _items[index];
                  final progress = _progress[item.id] ?? 0;
                  final target = item.count <= 0 ? 1 : item.count;
                  return _DetailCard(
                    item: item,
                    progress: progress,
                    target: target,
                    order: index + 1,
                    total: _items.length,
                  );
                },
              ),
            ),
            const SizedBox(height: 8),
            _DotIndicator(count: _items.length, activeIndex: _currentIndex),
            const SizedBox(height: 14),
          ],
        ),
      ),
    );
  }
}

class _DetailCard extends StatelessWidget {
  const _DetailCard({
    required this.item,
    required this.progress,
    required this.target,
    required this.order,
    required this.total,
  });

  final AdhkarItem item;
  final int progress;
  final int target;
  final int order;
  final int total;

  @override
  Widget build(BuildContext context) {
    final ratio = (progress / target).clamp(0.0, 1.0);
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          const SizedBox(height: 8),
          Text(
            'ذكر $order / $total',
            style: const TextStyle(color: _muted, fontSize: 13),
          ),
          const SizedBox(height: 14),
          Text(
            item.text,
            textAlign: TextAlign.center,
            textDirection: TextDirection.rtl,
            style: const TextStyle(
              color: _primaryColor,
              fontSize: 20,
              height: 1.6,
              fontFamily: 'Mushaf',
            ),
          ),
          const SizedBox(height: 20),
          const SizedBox(height: 24),
          _ProgressBadge(progress: progress, target: target, ratio: ratio),
          const SizedBox(height: 14),
          const Text(
            'اضغط في أي مكان لزيادة العد. ينتقل تلقائياً للذكر التالي عند الاكتمال. ضغطة مطولة للتراجع.',
            textAlign: TextAlign.center,
            style: TextStyle(color: _muted, fontSize: 12, height: 1.5),
          ),
        ],
      ),
    );
  }
}

class _ProgressBadge extends StatelessWidget {
  const _ProgressBadge({
    required this.progress,
    required this.target,
    required this.ratio,
  });

  final int progress;
  final int target;
  final double ratio;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 150,
      height: 150,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Container(
            width: 140,
            height: 140,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: _cardColor,
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.08),
                  blurRadius: 12,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
          ),
          SizedBox(
            width: 140,
            height: 140,
            child: CircularProgressIndicator(
              value: ratio,
              strokeWidth: 10,
              backgroundColor: _primaryColor.withOpacity(0.1),
              color: _primaryColor,
            ),
          ),
          Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                '$progress / $target',
                style: const TextStyle(
                  color: _primaryColor,
                  fontWeight: FontWeight.w800,
                  fontSize: 18,
                ),
              ),
              const SizedBox(height: 6),
              const Text(
                'التكرار',
                style: TextStyle(color: _muted, fontSize: 12),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _DotIndicator extends StatelessWidget {
  const _DotIndicator({required this.count, required this.activeIndex});

  final int count;
  final int activeIndex;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: 12),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: List.generate(count, (i) {
          final active = i == activeIndex;
          return AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            margin: const EdgeInsets.symmetric(horizontal: 4),
            height: 8,
            width: active ? 20 : 8,
            decoration: BoxDecoration(
              color: active ? _primaryColor : _primaryColor.withOpacity(0.25),
              borderRadius: BorderRadius.circular(20),
            ),
          );
        }),
      ),
    );
  }
}
