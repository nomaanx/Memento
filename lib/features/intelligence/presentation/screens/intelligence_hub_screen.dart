import 'package:dio/dio.dart';
import 'package:material_ui/material_ui.dart';
import 'package:memento/core/database/database_helper.dart';
import 'package:memento/core/theme/app_spacing.dart';
import 'package:memento/core/widgets/memento_app_bar.dart';
import 'package:memento/core/widgets/memento_card.dart';

class IntelligenceHubScreen extends StatefulWidget {
  const IntelligenceHubScreen({super.key});

  @override
  State<IntelligenceHubScreen> createState() => _IntelligenceHubScreenState();
}

class _IntelligenceHubScreenState extends State<IntelligenceHubScreen>
    with SingleTickerProviderStateMixin {
  static const List<String> _tabs = [
    'AI',
    'Business',
    'Funding & Financing',
    'Investment',
    'Products',
    'Employment & Hiring',
    'GitHub Repos',
  ];

  late TabController _tabController;
  final Dio _dio = Dio(BaseOptions(connectTimeout: const Duration(seconds: 5), receiveTimeout: const Duration(seconds: 5)));
  List<Map<String, Object?>> _items = const [];
  bool _loading = false;
  bool _isOffline = false;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: _tabs.length, vsync: this);
    _tabController.addListener(() {
      if (!_tabController.indexIsChanging) _loadFeed();
    });
    _loadFeed();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _loadFeed() async {
    final category = _tabs[_tabController.index];
    setState(() {
      _loading = true;
      _isOffline = false;
    });

    try {
      final db = await DatabaseHelper.instance.database;
      final cached = await db.query(
        'intel_feed_cache',
        where: 'category = ?',
        whereArgs: [category],
        orderBy: 'fetchedAt DESC',
        limit: 20,
      );

      final now = DateTime.now().millisecondsSinceEpoch;
      if (cached.isNotEmpty) {
        final ageMs = now - ((cached.first['fetchedAt'] as int?) ?? 0);
        if (ageMs < const Duration(minutes: 15).inMilliseconds) {
          if (mounted) {
            setState(() {
              _items = cached;
              _loading = false;
            });
          }
          return;
        }
      }

      if (category == 'GitHub Repos') {
        final res = await _dio.get<Map<String, dynamic>>(
          'https://api.github.com/search/repositories?q=ai+agent+stars:>500&sort=stars&per_page=10',
        );
        final rawItems = (res.data?['items'] as List<dynamic>?) ?? const [];
        await db.delete('intel_feed_cache', where: 'category = ?', whereArgs: [category]);
        for (final r in rawItems) {
          final m = r as Map<String, dynamic>;
          await db.insert('intel_feed_cache', {
            'id': 'gh_${m['id']}',
            'category': category,
            'title': m['full_name'] ?? 'Repo',
            'url': m['html_url'] ?? '',
            'source': 'GitHub (★${m['stargazers_count'] ?? 0})',
            'summary': m['description'] ?? '',
            'fetchedAt': now,
          });
        }
      } else {
        final res = await _dio.get<List<dynamic>>(
          'https://hacker-news.firebaseio.com/v0/topstories.json',
        );
        final ids = (res.data ?? const []).take(5).toList();
        await db.delete('intel_feed_cache', where: 'category = ?', whereArgs: [category]);
        for (final id in ids) {
          final itemRes = await _dio.get<Map<String, dynamic>>(
            'https://hacker-news.firebaseio.com/v0/item/$id.json',
          );
          final item = itemRes.data;
          if (item != null && item['title'] != null) {
            await db.insert('intel_feed_cache', {
              'id': 'hn_${category}_$id',
              'category': category,
              'title': item['title'] as String,
              'url': (item['url'] as String?) ?? 'https://news.ycombinator.com/item?id=$id',
              'source': 'Hacker News',
              'summary': 'Score: ${item['score'] ?? 0}',
              'fetchedAt': now,
            });
          }
        }
      }

      final fresh = await db.query(
        'intel_feed_cache',
        where: 'category = ?',
        whereArgs: [category],
        orderBy: 'fetchedAt DESC',
        limit: 20,
      );
      if (mounted) {
        setState(() {
          _items = fresh;
          _loading = false;
        });
      }
    } catch (_) {
      final db = await DatabaseHelper.instance.database;
      final fallback = await db.query(
        'intel_feed_cache',
        where: 'category = ?',
        whereArgs: [category],
        orderBy: 'fetchedAt DESC',
        limit: 20,
      );
      if (mounted) {
        setState(() {
          _items = fallback;
          _loading = false;
          _isOffline = true;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: MementoAppBar(
        title: 'Intelligence Hub',
        actions: [
          IconButton(icon: const Icon(Icons.refresh), onPressed: _loadFeed),
        ],
      ),
      body: Column(
        children: [
          TabBar(
            controller: _tabController,
            isScrollable: true,
            tabs: _tabs.map((t) => Tab(text: t)).toList(),
          ),
          if (_isOffline)
            const Padding(
              padding: EdgeInsets.all(AppSpacing.s),
              child: Text('Offline · Showing cached feed'),
            ),
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : _items.isEmpty
                    ? const Center(child: Text('No cached items yet. Pull to refresh when online.'))
                    : ListView.builder(
                        padding: const EdgeInsets.all(AppSpacing.l),
                        itemCount: _items.length,
                        itemBuilder: (context, index) {
                          final item = _items[index];
                          return Padding(
                            padding: const EdgeInsets.only(bottom: AppSpacing.s),
                            child: MementoCard(
                              child: ListTile(
                                contentPadding: EdgeInsets.zero,
                                title: Text(item['title'] as String? ?? ''),
                                subtitle: Text('${item['source']} • ${item['summary'] ?? ''}'),
                              ),
                            ),
                          );
                        },
                      ),
          ),
        ],
      ),
    );
  }
}
