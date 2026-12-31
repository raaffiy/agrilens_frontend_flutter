import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';
import '../config/app_config.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';
import '../widgets/agri_widgets.dart';

class KnowledgeHubScreen extends StatefulWidget {
  const KnowledgeHubScreen({super.key});

  @override
  State<KnowledgeHubScreen> createState() => _KnowledgeHubScreenState();
}

class _KnowledgeHubScreenState extends State<KnowledgeHubScreen> with SingleTickerProviderStateMixin {
  late final TabController _tabCtrl = TabController(length: 3, vsync: this);
  List<Map<String, dynamic>> _modules = [];
  List<Map<String, dynamic>> _news = [];
  List<Map<String, dynamic>> _discussions = [];
  bool _loading = true;
  String _moduleCat = 'Semua';
  String _forumSearch = '';
  final Set<int> _openAnswers = {};
  bool _initializedOnce = false;
  int _lastDataVersion = -1;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final version = context.watch<AppState>().dataVersion;
    if (!_initializedOnce) {
      _initializedOnce = true;
      _lastDataVersion = version;
      _loadAll();
    } else if (version != _lastDataVersion) {
      _lastDataVersion = version;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _loadAll();
      });
    }
  }

  @override
  void dispose() {
    _tabCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadAll() async {
    final app = context.read<AppState>();
    setState(() => _loading = true);
    try {
      final results = await Future.wait([
        app.api.get('/api/modules'),
        app.api.get('/api/news'),
        app.api.get('/api/discussions'),
      ]);
      if (!mounted) return;
      setState(() {
        _modules = (results[0] as List? ?? []).map((e) => Map<String, dynamic>.from(e as Map)).toList();
        _news = (results[1] as List? ?? []).map((e) => Map<String, dynamic>.from(e as Map)).toList();
        _discussions = (results[2] as List? ?? []).map((e) => Map<String, dynamic>.from(e as Map)).toList();
      });
    } catch (e) {
      if (mounted) showAgriToast(context, e.toString(), tone: AgriTone.rose);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _openAskModal() {
    final contentCtrl = TextEditingController();
    bool submitting = false;
    String? sheetError;

    showAgriFormSheet(
      context,
      title: 'Tanya Forum',
      subtitle: 'Tanyakan kendala budidaya tanaman',
      builder: (sheetCtx) => StatefulBuilder(
        builder: (_, setModalState) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AgriSheetErrorBanner(error: sheetError),
            TextField(
              controller: contentCtrl,
              maxLines: 4,
              decoration: const InputDecoration(
                labelText: 'Detail Pertanyaan',
                hintText: 'Tulis detail pertanyaan budidaya Anda...',
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: submitting ? null : () => Navigator.of(sheetCtx).pop(),
                    child: const Text('Batal'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: ElevatedButton(
                    onPressed: submitting
                        ? null
                        : () async {
                            if (contentCtrl.text.trim().isEmpty) {
                              setModalState(() => sheetError = 'Detail pertanyaan tidak boleh kosong.');
                              return;
                            }
                            setModalState(() {
                              submitting = true;
                              sheetError = null;
                            });
                            try {
                              await context.read<AppState>().api.postJson('/api/discussions', {
                                'content': contentCtrl.text.trim(),
                              });
                              if (!sheetCtx.mounted) return;
                              Navigator.of(sheetCtx).pop();
                              if (mounted) {
                                showAgriToast(context, 'Pertanyaan berhasil diposting!');
                                _loadAll();
                              }
                            } catch (e) {
                              setModalState(() {
                                submitting = false;
                                sheetError = e.toString();
                              });
                            }
                          },
                    child: Text(submitting ? 'Mengirim...' : 'Kirim Pertanyaan'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AgriGlassAppBar(
        title: 'Edukasi & Forum',
        bottom: TabBar(
          controller: _tabCtrl,
          labelColor: AppColors.primary,
          unselectedLabelColor: AppColors.textSecondary,
          indicatorColor: AppColors.primary,
          labelStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
          tabs: const [
            Tab(text: 'Modul'),
            Tab(text: 'Berita'),
            Tab(text: 'Forum'),
          ],
        ),
      ),
      body: _loading
          ? ListView(
              padding: const EdgeInsets.all(16),
              children: const [
                AgriSkeletonBox(height: 120),
                SizedBox(height: 12),
                AgriSkeletonBox(height: 120),
              ],
            )
          : TabBarView(
              controller: _tabCtrl,
              children: [
                _buildModulesTab(),
                _buildNewsTab(),
                _buildForumTab(),
              ],
            ),
    );
  }

  Widget _buildModulesTab() {
    final filtered = _modules
        .where((m) => _moduleCat == 'Semua' || m['category'] == _moduleCat)
        .toList();

    return RefreshIndicator(
      color: AppColors.primary,
      onRefresh: _loadAll,
      child: ListView(
        padding: EdgeInsets.fromLTRB(16, 14, 16, AgriLayout.bottomNavInset(context)),
        children: [
          AgriFilterChips<String>(
            value: _moduleCat,
            onChanged: (v) => setState(() => _moduleCat = v),
            options: const [
              AgriFilterOption(value: 'Semua', label: 'Semua'),
              AgriFilterOption(value: 'Panduan Menanam', label: 'Panduan Menanam'),
              AgriFilterOption(value: 'Panduan Membuat Pupuk', label: 'Buat Pupuk'),
            ],
          ),
          const SizedBox(height: 14),
          if (filtered.isEmpty)
            const AgriEmptyState(
              icon: Icons.menu_book_outlined,
              title: 'Belum ada modul',
              description: 'Modul panduan budidaya akan segera tersedia.',
            )
          else
            ...filtered.map((m) {
              final isPupuk = m['category'] == 'Panduan Membuat Pupuk';
              final imgUrl = isPupuk
                  ? AppConfig.getYouTubeThumbnail(m['image']?.toString())
                  : m['image']?.toString();
              return Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: AgriCard(
                  onTap: () => Navigator.of(context).push(
                    agriFadeRoute(ModuleDetailScreen(moduleId: (m['id'] as num).toInt(), allModules: _modules)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Stack(
                        children: [
                          AgriNetworkImage(
                            urlOrPath: imgUrl,
                            height: 165,
                            borderRadius: const BorderRadius.vertical(top: Radius.circular(18)),
                            fallbackIcon: Icons.menu_book_rounded,
                          ),
                          Positioned(
                            top: 10,
                            left: 10,
                            child: AgriStatusBadge(label: m['category']?.toString() ?? 'Modul', tone: AgriTone.green),
                          ),
                          if (isPupuk)
                            Positioned(
                              top: 10,
                              right: 10,
                              child: Container(
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                decoration: BoxDecoration(
                                  color: AppColors.roseText,
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: const Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(Icons.play_circle_outline, color: Colors.white, size: 14),
                                    SizedBox(width: 4),
                                    Text('Video', style: TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w700)),
                                  ],
                                ),
                              ),
                            ),
                        ],
                      ),
                      Padding(
                        padding: const EdgeInsets.all(14),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              m['title']?.toString() ?? '-',
                              style: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.w700, color: AppColors.heading),
                            ),
                            const SizedBox(height: 5),
                            Text(
                              m['short_desc']?.toString().isNotEmpty == true
                                  ? m['short_desc'].toString()
                                  : (m['long_desc']?.toString() ?? ''),
                              maxLines: 3,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(fontSize: 12.5, color: AppColors.textSecondary, height: 1.4),
                            ),
                            const SizedBox(height: 8),
                            const Text(
                              'Baca →',
                              style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: AppColors.primary),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }),
        ],
      ),
    );
  }

  Widget _buildNewsTab() {
    return RefreshIndicator(
      color: AppColors.primary,
      onRefresh: _loadAll,
      child: ListView(
        padding: EdgeInsets.fromLTRB(16, 14, 16, AgriLayout.bottomNavInset(context)),
        children: _news.isEmpty
            ? [
                const AgriEmptyState(
                  icon: Icons.newspaper_outlined,
                  title: 'Belum ada berita',
                  description: 'Berita agritech & pasar akan tampil di sini.',
                ),
              ]
            : _news.map((item) {
                final tone = _newsTone(item['category']?.toString());
                return Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: AgriCard(
                    onTap: () => Navigator.of(context).push(
                      agriFadeRoute(NewsDetailScreen(newsId: (item['id'] as num).toInt(), allNews: _news)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        AgriNetworkImage(
                          urlOrPath: item['image']?.toString(),
                          height: 165,
                          borderRadius: const BorderRadius.vertical(top: Radius.circular(18)),
                          fallbackIcon: Icons.newspaper_rounded,
                        ),
                        Padding(
                          padding: const EdgeInsets.all(14),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Wrap(
                                alignment: WrapAlignment.spaceBetween,
                                crossAxisAlignment: WrapCrossAlignment.center,
                                spacing: 8,
                                runSpacing: 6,
                                children: [
                                  AgriStatusBadge(label: item['category']?.toString() ?? 'Berita', tone: tone),
                                  Text(
                                    AppConfig.formatDate(item['post_date']?.toString()),
                                    style: const TextStyle(fontSize: 11, color: AppColors.textSecondary),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 8),
                              Text(
                                item['title']?.toString() ?? '-',
                                style: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.w700, color: AppColors.heading),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                item['long_desc']?.toString() ?? '',
                                maxLines: 3,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(fontSize: 12.5, color: AppColors.textSecondary, height: 1.4),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }).toList(),
      ),
    );
  }

  Widget _buildForumTab() {
    final q = _forumSearch.trim().toLowerCase();
    final filtered = _discussions.where((d) {
      if (q.isEmpty) return true;
      return (d['content']?.toString().toLowerCase().contains(q) ?? false) ||
          (d['answer']?.toString().toLowerCase().contains(q) ?? false);
    }).toList();

    return RefreshIndicator(
      color: AppColors.primary,
      onRefresh: _loadAll,
      child: ListView(
        padding: EdgeInsets.fromLTRB(16, 14, 16, AgriLayout.bottomNavInset(context)),
        children: [
          Row(
            children: [
              Expanded(
                child: TextField(
                  onChanged: (v) => setState(() => _forumSearch = v),
                  decoration: const InputDecoration(
                    hintText: 'Cari topik atau jawaban...',
                    prefixIcon: Icon(Icons.search_rounded, size: 20, color: AppColors.textSecondary),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              ElevatedButton.icon(
                onPressed: _openAskModal,
                icon: const Icon(Icons.add_rounded, size: 18),
                label: const Text('Tanya'),
              ),
            ],
          ),
          const SizedBox(height: 14),
          if (filtered.isEmpty)
            const AgriEmptyState(
              icon: Icons.forum_outlined,
              title: 'Belum ada topik diskusi',
              description: 'Kirim pertanyaan pertama seputar budidaya tanaman.',
            )
          else
            ...filtered.map((item) {
              final id = (item['id'] as num?)?.toInt() ?? 0;
              final answer = item['answer']?.toString() ?? '';
              final hasAnswer = answer.trim().isNotEmpty;
              final isOpen = _openAnswers.contains(id);

              return Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: AgriCard(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Wrap(
                        alignment: WrapAlignment.spaceBetween,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        spacing: 8,
                        runSpacing: 6,
                        children: [
                          AgriStatusBadge(
                            label: hasAnswer ? 'Terjawab' : 'Menunggu',
                            tone: hasAnswer ? AgriTone.green : AgriTone.amber,
                          ),
                          Text(
                            AppConfig.formatDate(item['created_at']?.toString()),
                            style: const TextStyle(fontSize: 11, color: AppColors.textSecondary),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(
                        item['content']?.toString() ?? '',
                        style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: AppColors.heading, height: 1.45),
                      ),
                      if (item['user'] is Map) ...[
                        const SizedBox(height: 4),
                        Text(
                          'Oleh: ${item['user']['nama']}',
                          style: const TextStyle(fontSize: 11.5, color: AppColors.textSecondary),
                        ),
                      ],
                      if (hasAnswer) ...[
                        const SizedBox(height: 10),
                        InkWell(
                          onTap: () {
                            setState(() {
                              if (isOpen) {
                                _openAnswers.remove(id);
                              } else {
                                _openAnswers.add(id);
                              }
                            });
                          },
                          child: Row(
                            children: [
                              Icon(
                                isOpen ? Icons.keyboard_arrow_up_rounded : Icons.keyboard_arrow_down_rounded,
                                size: 18,
                                color: AppColors.primary,
                              ),
                              const SizedBox(width: 4),
                              Text(
                                isOpen ? 'Tutup Jawaban' : 'Lihat Jawaban',
                                style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: AppColors.primary),
                              ),
                            ],
                          ),
                        ),
                        if (isOpen) ...[
                          const SizedBox(height: 8),
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: AppColors.primarySoft.withValues(alpha: 0.55),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(color: AppColors.primarySoftBorder),
                            ),
                            child: Text(
                              answer,
                              style: const TextStyle(fontSize: 12.5, color: AppColors.heading, height: 1.45),
                            ),
                          ),
                        ],
                      ],
                    ],
                  ),
                ),
              );
            }),
        ],
      ),
    );
  }
}

AgriTone _newsTone(String? category) {
  return switch (category) {
    'Harga Pasar' => AgriTone.green,
    'Cuaca & Iklim' => AgriTone.amber,
    'Hama dan Penyakit' || 'Hama & Penyakit' => AgriTone.rose,
    'Teknologi' => AgriTone.sky,
    _ => AgriTone.slate,
  };
}

class ModuleDetailScreen extends StatefulWidget {
  final int moduleId;
  final List<Map<String, dynamic>> allModules;

  const ModuleDetailScreen({super.key, required this.moduleId, required this.allModules});

  @override
  State<ModuleDetailScreen> createState() => _ModuleDetailScreenState();
}

class _ModuleDetailScreenState extends State<ModuleDetailScreen> {
  Map<String, dynamic>? _module;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final res = await context.read<AppState>().api.get('/api/modules/${widget.moduleId}');
      if (mounted && res is Map) {
        setState(() {
          _module = Map<String, dynamic>.from(res);
          _loading = false;
        });
        return;
      }
    } catch (_) {}
    if (mounted) {
      final fallback = widget.allModules.where((m) => (m['id'] as num?)?.toInt() == widget.moduleId);
      setState(() {
        if (fallback.isNotEmpty) _module = fallback.first;
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final m = _module;
    final isPupuk = m?['category'] == 'Panduan Membuat Pupuk';
    final videoId = isPupuk ? AppConfig.getYouTubeVideoId(m?['image']?.toString()) : null;
    final imgUrl = videoId != null ? AppConfig.getYouTubeThumbnail(m?['image']?.toString()) : m?['image']?.toString();

    return Scaffold(
      appBar: const AgriGlassAppBar(title: 'Detail Modul'),
      body: _loading
          ? ListView(padding: const EdgeInsets.all(16), children: const [AgriSkeletonBox(height: 220)])
          : m == null
              ? const Center(child: Text('Modul tidak ditemukan.'))
              : ListView(
                  padding: const EdgeInsets.fromLTRB(16, 14, 16, 28),
                  children: [
                    AgriStatusBadge(label: m['category']?.toString() ?? 'Modul', tone: AgriTone.green),
                    const SizedBox(height: 10),
                    Text(
                      m['title']?.toString() ?? '-',
                      style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700, color: AppColors.heading),
                    ),
                    if ((m['short_desc']?.toString() ?? '').isNotEmpty) ...[
                      const SizedBox(height: 6),
                      Text(
                        m['short_desc'].toString(),
                        style: const TextStyle(fontSize: 13.5, color: AppColors.textSecondary, height: 1.5),
                      ),
                    ],
                    const SizedBox(height: 14),
                    Stack(
                      alignment: Alignment.center,
                      children: [
                        AgriNetworkImage(
                          urlOrPath: imgUrl,
                          height: 210,
                          borderRadius: BorderRadius.circular(18),
                        ),
                        if (videoId != null)
                          ElevatedButton.icon(
                            onPressed: () async {
                              final uri = Uri.tryParse(m['image'].toString());
                              if (uri != null) {
                                try {
                                  final launched = await launchUrl(uri, mode: LaunchMode.externalApplication);
                                  if (!launched && context.mounted) {
                                    showAgriToast(context, 'Tidak dapat membuka tautan YouTube.', tone: AgriTone.amber);
                                  }
                                } catch (_) {
                                  if (context.mounted) {
                                    showAgriToast(context, 'Tidak dapat membuka tautan YouTube.', tone: AgriTone.amber);
                                  }
                                }
                              }
                            },
                            style: ElevatedButton.styleFrom(backgroundColor: AppColors.roseText),
                            icon: const Icon(Icons.play_arrow_rounded),
                            label: const Text('Tonton Video YouTube'),
                          ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    if ((m['long_desc']?.toString() ?? '').isNotEmpty)
                      _DetailSection(title: 'Deskripsi Panduan', body: m['long_desc'].toString()),
                    if ((m['benefits']?.toString() ?? '').isNotEmpty)
                      _DetailSection(
                        title: isPupuk ? 'Bahan-bahan' : 'Manfaat',
                        body: m['benefits'].toString(),
                      ),
                    if ((m['planting_steps']?.toString() ?? '').isNotEmpty)
                      _DetailSection(
                        title: 'Langkah-langkah',
                        body: m['planting_steps'].toString(),
                        highlight: true,
                      ),
                    if ((m['care_tips']?.toString() ?? '').isNotEmpty)
                      _DetailSection(
                        title: isPupuk ? 'Alat yang Dibutuhkan' : 'Tips Perawatan',
                        body: m['care_tips'].toString(),
                      ),
                  ],
                ),
    );
  }
}

class NewsDetailScreen extends StatefulWidget {
  final int newsId;
  final List<Map<String, dynamic>> allNews;

  const NewsDetailScreen({super.key, required this.newsId, required this.allNews});

  @override
  State<NewsDetailScreen> createState() => _NewsDetailScreenState();
}

class _NewsDetailScreenState extends State<NewsDetailScreen> {
  Map<String, dynamic>? _news;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final res = await context.read<AppState>().api.get('/api/news/${widget.newsId}');
      if (mounted && res is Map) {
        setState(() {
          _news = Map<String, dynamic>.from(res);
          _loading = false;
        });
        return;
      }
    } catch (_) {}
    if (mounted) {
      final fallback = widget.allNews.where((n) => (n['id'] as num?)?.toInt() == widget.newsId);
      setState(() {
        if (fallback.isNotEmpty) _news = fallback.first;
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final n = _news;
    return Scaffold(
      appBar: const AgriGlassAppBar(title: 'Detail Berita'),
      body: _loading
          ? ListView(padding: const EdgeInsets.all(16), children: const [AgriSkeletonBox(height: 220)])
          : n == null
              ? const Center(child: Text('Berita tidak ditemukan.'))
              : ListView(
                  padding: const EdgeInsets.fromLTRB(16, 14, 16, 28),
                  children: [
                    AgriNetworkImage(
                      urlOrPath: n['image']?.toString(),
                      height: 210,
                      borderRadius: BorderRadius.circular(18),
                    ),
                    const SizedBox(height: 14),
                    Wrap(
                      spacing: 10,
                      runSpacing: 6,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        AgriStatusBadge(
                          label: n['category']?.toString() ?? 'Berita',
                          tone: _newsTone(n['category']?.toString()),
                        ),
                        Text(
                          AppConfig.formatDate(n['post_date']?.toString()),
                          style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Text(
                      n['title']?.toString() ?? '-',
                      style: const TextStyle(fontSize: 21, fontWeight: FontWeight.w700, color: AppColors.heading),
                    ),
                    const SizedBox(height: 12),
                    AgriCard(
                      padding: const EdgeInsets.all(16),
                      child: Text(
                        n['long_desc']?.toString() ?? '',
                        style: const TextStyle(fontSize: 14, height: 1.65, color: AppColors.heading),
                      ),
                    ),
                  ],
                ),
    );
  }
}

class _DetailSection extends StatelessWidget {
  final String title;
  final String body;
  final bool highlight;

  const _DetailSection({required this.title, required this.body, this.highlight = false});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: AgriCard(
        padding: const EdgeInsets.all(16),
        color: highlight ? AppColors.primarySoft.withValues(alpha: 0.45) : AppColors.surface,
        borderColor: highlight ? AppColors.primarySoftBorder : AppColors.border,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: AppColors.heading),
            ),
            const SizedBox(height: 8),
            Text(
              body,
              style: const TextStyle(fontSize: 13.5, height: 1.6, color: AppColors.heading),
            ),
          ],
        ),
      ),
    );
  }
}

