import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import '../../config/app_config.dart';
import '../../state/app_state.dart';
import '../../theme/app_theme.dart';
import '../../widgets/agri_widgets.dart';

class AdminContentScreen extends StatefulWidget {
  const AdminContentScreen({super.key});

  @override
  State<AdminContentScreen> createState() => _AdminContentScreenState();
}

class _AdminContentScreenState extends State<AdminContentScreen> {
  final ImagePicker _picker = ImagePicker();
  String _activeTab = 'modules'; // 'modules' | 'news' | 'discussions'
  List<Map<String, dynamic>> _modules = [];
  List<Map<String, dynamic>> _news = [];
  List<Map<String, dynamic>> _discussions = [];
  bool _loading = true;
  String _search = '';

  @override
  void initState() {
    super.initState();
    _loadAll();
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

  List<Map<String, dynamic>> get _currentList {
    final base = switch (_activeTab) {
      'news' => _news,
      'discussions' => _discussions,
      _ => _modules,
    };
    final q = _search.trim().toLowerCase();
    if (q.isEmpty) return base;
    return base.where((item) {
      return (item['title']?.toString().toLowerCase().contains(q) ?? false) ||
          (item['category']?.toString().toLowerCase().contains(q) ?? false) ||
          (item['content']?.toString().toLowerCase().contains(q) ?? false);
    }).toList();
  }

  Future<void> _deleteItem(int id) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Hapus Konten?'),
        content: const Text('Data yang dihapus tidak dapat dikembalikan.'),
        actions: [
          TextButton(onPressed: () => Navigator.of(ctx).pop(false), child: const Text('Batal')),
          ElevatedButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.roseText),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    try {
      await context.read<AppState>().api.delete('/api/$_activeTab/$id');
      if (mounted) {
        context.read<AppState>().notifyDataChanged();
        showAgriToast(context, 'Konten berhasil dihapus.', tone: AgriTone.sky);
        _loadAll();
      }
    } catch (e) {
      if (mounted) showAgriToast(context, e.toString(), tone: AgriTone.rose);
    }
  }

  void _openForm({Map<String, dynamic>? editing}) {
    if (_activeTab == 'modules') {
      _openModuleSheet(editing: editing);
    } else if (_activeTab == 'news') {
      _openNewsSheet(editing: editing);
    } else {
      _openDiscussionSheet(editing: editing);
    }
  }

  void _openModuleSheet({Map<String, dynamic>? editing}) {
    final titleCtrl = TextEditingController(text: editing?['title']?.toString() ?? '');
    String cat = editing?['category']?.toString() ?? 'Panduan Menanam';
    if (cat != 'Panduan Menanam' && cat != 'Panduan Membuat Pupuk') {
      cat = 'Panduan Menanam';
    }
    final ytCtrl = TextEditingController(
      text: cat == 'Panduan Membuat Pupuk' ? (editing?['image']?.toString() ?? '') : '',
    );
    final shortCtrl = TextEditingController(text: editing?['short_desc']?.toString() ?? '');
    final longCtrl = TextEditingController(text: editing?['long_desc']?.toString() ?? '');
    final benefitsCtrl = TextEditingController(text: editing?['benefits']?.toString() ?? '');
    final stepsCtrl = TextEditingController(text: editing?['planting_steps']?.toString() ?? '');
    final careCtrl = TextEditingController(text: editing?['care_tips']?.toString() ?? '');
    File? imageFile;
    bool saving = false;
    String? sheetError;

    showAgriFormSheet(
      context,
      title: editing != null ? 'Edit Modul Edukasi' : 'Tambah Modul Edukasi',
      builder: (sheetCtx) => StatefulBuilder(
        builder: (_, setModalState) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AgriSheetErrorBanner(error: sheetError),
            TextField(controller: titleCtrl, decoration: const InputDecoration(labelText: 'Judul Modul *')),
            const SizedBox(height: 10),
            DropdownButtonFormField<String>(
              initialValue: cat,
              isExpanded: true,
              decoration: const InputDecoration(labelText: 'Kategori'),
              items: const [
                DropdownMenuItem(value: 'Panduan Menanam', child: Text('Panduan Menanam')),
                DropdownMenuItem(value: 'Panduan Membuat Pupuk', child: Text('Panduan Membuat Pupuk')),
              ],
              onChanged: (v) => setModalState(() => cat = v ?? 'Panduan Menanam'),
            ),
            const SizedBox(height: 10),
            if (cat == 'Panduan Membuat Pupuk')
              TextField(
                controller: ytCtrl,
                decoration: const InputDecoration(labelText: 'Link Video YouTube *'),
              )
            else ...[
              OutlinedButton.icon(
                onPressed: () async {
                  final picked = await _picker.pickImage(source: ImageSource.gallery, maxWidth: 1200, imageQuality: 85);
                  if (picked != null) setModalState(() => imageFile = File(picked.path));
                },
                icon: const Icon(Icons.image_outlined, color: AppColors.primary),
                label: Text(imageFile != null ? 'Gambar Dipilih' : 'Pilih Gambar Modul (Opsional)'),
              ),
              const SizedBox(height: 10),
              TextField(controller: shortCtrl, decoration: const InputDecoration(labelText: 'Deskripsi Singkat')),
            ],
            const SizedBox(height: 10),
            TextField(controller: longCtrl, maxLines: 3, decoration: const InputDecoration(labelText: 'Deskripsi Lengkap *')),
            const SizedBox(height: 10),
            TextField(
              controller: benefitsCtrl,
              maxLines: 2,
              decoration: InputDecoration(labelText: cat == 'Panduan Membuat Pupuk' ? 'Bahan-bahan' : 'Manfaat'),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: stepsCtrl,
              maxLines: 2,
              decoration: InputDecoration(labelText: cat == 'Panduan Membuat Pupuk' ? 'Langkah Pembuatan' : 'Langkah Penanaman'),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: careCtrl,
              maxLines: 2,
              decoration: InputDecoration(labelText: cat == 'Panduan Membuat Pupuk' ? 'Alat yang Dibutuhkan' : 'Tips Perawatan'),
            ),
            const SizedBox(height: 14),
            ElevatedButton(
              onPressed: saving
                  ? null
                  : () async {
                      if (titleCtrl.text.trim().isEmpty || longCtrl.text.trim().isEmpty) {
                        setModalState(() => sheetError = 'Judul dan deskripsi lengkap modul wajib diisi.');
                        return;
                      }
                      if (cat == 'Panduan Membuat Pupuk' && ytCtrl.text.trim().isEmpty) {
                        setModalState(() => sheetError = 'Link video YouTube wajib diisi.');
                        return;
                      }
                      setModalState(() {
                        saving = true;
                        sheetError = null;
                      });
                      try {
                        final app = context.read<AppState>();
                        final fields = <String, String>{
                          'title': titleCtrl.text.trim(),
                          'category': cat,
                          'short_desc': shortCtrl.text.trim(),
                          'long_desc': longCtrl.text.trim(),
                          'benefits': benefitsCtrl.text.trim(),
                          'planting_steps': stepsCtrl.text.trim(),
                          'care_tips': careCtrl.text.trim(),
                          if (cat == 'Panduan Membuat Pupuk' && ytCtrl.text.trim().isNotEmpty) 'image': ytCtrl.text.trim(),
                          if (app.user?['id'] != null) 'userId': '${app.user!['id']}',
                        };
                        await app.api.postMultipart(
                          editing != null ? '/api/modules/${editing['id']}' : '/api/modules',
                          methodOverride: editing != null ? 'PUT' : '',
                          fields: fields,
                          filePaths: (cat != 'Panduan Membuat Pupuk' && imageFile != null)
                              ? {'image': imageFile!.path}
                              : null,
                        );
                        if (!sheetCtx.mounted) return;
                        Navigator.of(sheetCtx).pop();
                        if (mounted) {
                          context.read<AppState>().notifyDataChanged();
                          showAgriToast(context, 'Modul berhasil disimpan.');
                          _loadAll();
                        }
                      } catch (e) {
                        setModalState(() {
                          saving = false;
                          sheetError = e.toString();
                        });
                      }
                    },
              child: Text(saving ? 'Menyimpan...' : 'Simpan Modul'),
            ),
          ],
        ),
      ),
    );
  }

  void _openNewsSheet({Map<String, dynamic>? editing}) {
    final titleCtrl = TextEditingController(text: editing?['title']?.toString() ?? '');
    String cat = editing?['category']?.toString() ?? 'Teknologi';
    final dateCtrl = TextEditingController(
      text: editing?['post_date']?.toString().split('T').first ??
          DateTime.now().toIso8601String().split('T').first,
    );
    final longCtrl = TextEditingController(text: editing?['long_desc']?.toString() ?? '');
    File? imageFile;
    bool saving = false;
    String? sheetError;

    const cats = ['Teknologi', 'Harga Pasar', 'Cuaca & Iklim', 'Hama & Penyakit', 'Kebijakan Pertanian'];
    if (!cats.contains(cat)) cat = cats.first;

    showAgriFormSheet(
      context,
      title: editing != null ? 'Edit Berita' : 'Tambah Berita',
      builder: (sheetCtx) => StatefulBuilder(
        builder: (_, setModalState) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AgriSheetErrorBanner(error: sheetError),
            TextField(controller: titleCtrl, decoration: const InputDecoration(labelText: 'Judul Berita *')),
            const SizedBox(height: 10),
            DropdownButtonFormField<String>(
              initialValue: cat,
              isExpanded: true,
              decoration: const InputDecoration(labelText: 'Kategori'),
              items: cats.map((c) => DropdownMenuItem(value: c, child: Text(c))).toList(),
              onChanged: (v) => setModalState(() => cat = v ?? cats.first),
            ),
            const SizedBox(height: 10),
            TextField(controller: dateCtrl, decoration: const InputDecoration(labelText: 'Tanggal (YYYY-MM-DD) *')),
            const SizedBox(height: 10),
            OutlinedButton.icon(
              onPressed: () async {
                final picked = await _picker.pickImage(source: ImageSource.gallery, maxWidth: 1200, imageQuality: 85);
                if (picked != null) setModalState(() => imageFile = File(picked.path));
              },
              icon: const Icon(Icons.image_outlined, color: AppColors.primary),
              label: Text(imageFile != null ? 'Gambar Dipilih' : 'Pilih Gambar Berita (Opsional)'),
            ),
            const SizedBox(height: 10),
            TextField(controller: longCtrl, maxLines: 4, decoration: const InputDecoration(labelText: 'Isi Berita *')),
            const SizedBox(height: 14),
            ElevatedButton(
              onPressed: saving
                  ? null
                  : () async {
                      if (titleCtrl.text.trim().isEmpty || longCtrl.text.trim().isEmpty) {
                        setModalState(() => sheetError = 'Judul dan isi berita wajib diisi.');
                        return;
                      }
                      setModalState(() {
                        saving = true;
                        sheetError = null;
                      });
                      try {
                        final app = context.read<AppState>();
                        await app.api.postMultipart(
                          editing != null ? '/api/news/${editing['id']}' : '/api/news',
                          methodOverride: editing != null ? 'PUT' : '',
                          fields: {
                            'title': titleCtrl.text.trim(),
                            'category': cat,
                            'post_date': dateCtrl.text.trim(),
                            'long_desc': longCtrl.text.trim(),
                            if (app.user?['id'] != null) 'userId': '${app.user!['id']}',
                          },
                          filePaths: imageFile != null ? {'image': imageFile!.path} : null,
                        );
                        if (!sheetCtx.mounted) return;
                        Navigator.of(sheetCtx).pop();
                        if (mounted) {
                          context.read<AppState>().notifyDataChanged();
                          showAgriToast(context, 'Berita berhasil disimpan.');
                          _loadAll();
                        }
                      } catch (e) {
                        setModalState(() {
                          saving = false;
                          sheetError = e.toString();
                        });
                      }
                    },
              child: Text(saving ? 'Menyimpan...' : 'Simpan Berita'),
            ),
          ],
        ),
      ),
    );
  }

  void _openDiscussionSheet({Map<String, dynamic>? editing}) {
    final contentCtrl = TextEditingController(text: editing?['content']?.toString() ?? '');
    final answerCtrl = TextEditingController(text: editing?['answer']?.toString() ?? '');
    bool saving = false;
    String? sheetError;

    showAgriFormSheet(
      context,
      title: editing != null ? 'Jawab Diskusi Forum' : 'Tambah Topik Forum',
      builder: (sheetCtx) => StatefulBuilder(
        builder: (_, setModalState) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AgriSheetErrorBanner(error: sheetError),
            TextField(
              controller: contentCtrl,
              readOnly: editing != null,
              maxLines: 3,
              decoration: const InputDecoration(labelText: 'Pertanyaan / Topik'),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: answerCtrl,
              maxLines: 4,
              decoration: const InputDecoration(labelText: 'Jawaban Admin'),
            ),
            const SizedBox(height: 14),
            ElevatedButton(
              onPressed: saving
                  ? null
                  : () async {
                      if (contentCtrl.text.trim().isEmpty) {
                        setModalState(() => sheetError = 'Pertanyaan / topik forum wajib diisi.');
                        return;
                      }
                      setModalState(() {
                        saving = true;
                        sheetError = null;
                      });
                      try {
                        final api = context.read<AppState>().api;
                        if (editing != null) {
                          await api.putJson('/api/discussions/${editing['id']}', {
                            'content': contentCtrl.text.trim(),
                            'answer': answerCtrl.text.trim(),
                          });
                        } else {
                          await api.postJson('/api/discussions', {
                            'content': contentCtrl.text.trim(),
                            if (answerCtrl.text.trim().isNotEmpty) 'answer': answerCtrl.text.trim(),
                          });
                        }
                        if (!sheetCtx.mounted) return;
                        Navigator.of(sheetCtx).pop();
                        if (mounted) {
                          context.read<AppState>().notifyDataChanged();
                          showAgriToast(context, 'Diskusi berhasil diperbarui.');
                          _loadAll();
                        }
                      } catch (e) {
                        setModalState(() {
                          saving = false;
                          sheetError = e.toString();
                        });
                      }
                    },
              child: Text(saving ? 'Menyimpan...' : 'Simpan'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final list = _currentList;
    return Scaffold(
      appBar: AgriGlassAppBar(
        title: 'Kelola Konten',
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 10),
            child: IconButton.filled(
              onPressed: () => _openForm(),
              style: IconButton.styleFrom(backgroundColor: AppColors.primary, foregroundColor: Colors.white),
              icon: const Icon(Icons.add_rounded),
            ),
          ),
        ],
      ),
      body: RefreshIndicator(
        color: AppColors.primary,
        onRefresh: _loadAll,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 28),
          children: [
            AgriFilterChips<String>(
              value: _activeTab,
              onChanged: (v) => setState(() => _activeTab = v),
              options: [
                AgriFilterOption(value: 'modules', label: 'Modul (${_modules.length})'),
                AgriFilterOption(value: 'news', label: 'Berita (${_news.length})'),
                AgriFilterOption(value: 'discussions', label: 'Forum (${_discussions.length})'),
              ],
            ),
            const SizedBox(height: 12),
            TextField(
              onChanged: (v) => setState(() => _search = v),
              decoration: const InputDecoration(
                hintText: 'Cari konten...',
                prefixIcon: Icon(Icons.search_rounded),
              ),
            ),
            const SizedBox(height: 14),
            if (_loading) ...[
              const AgriSkeletonBox(height: 100),
              const SizedBox(height: 10),
              const AgriSkeletonBox(height: 100),
            ] else if (list.isEmpty)
              const AgriEmptyState(
                icon: Icons.inbox_outlined,
                title: 'Belum ada data',
                description: 'Tekan tombol + di kanan atas untuk menambah konten baru.',
              )
            else
              ...list.map((item) => Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: AgriCard(
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              if (_activeTab != 'discussions') ...[
                                AgriNetworkImage(
                                  urlOrPath: (_activeTab == 'modules' && item['category'] == 'Panduan Membuat Pupuk')
                                      ? AppConfig.getYouTubeThumbnail(item['image']?.toString())
                                      : item['image']?.toString(),
                                  width: 54,
                                  height: 54,
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                const SizedBox(width: 10),
                              ],
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    if (item['category'] != null)
                                      AgriStatusBadge(label: item['category'].toString(), tone: AgriTone.green),
                                    const SizedBox(height: 4),
                                    Text(
                                      item['title']?.toString() ?? item['content']?.toString() ?? '-',
                                      style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: AppColors.heading),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          if (_activeTab == 'discussions' && (item['answer']?.toString() ?? '').isNotEmpty) ...[
                            const SizedBox(height: 6),
                            Text(
                              'Jawaban: ${item['answer']}',
                              style: const TextStyle(fontSize: 12, color: AppColors.primary),
                            ),
                          ],
                          const SizedBox(height: 10),
                          Wrap(
                            alignment: WrapAlignment.end,
                            spacing: 8,
                            runSpacing: 6,
                            children: [
                              OutlinedButton.icon(
                                onPressed: () => _openForm(editing: item),
                                icon: const Icon(Icons.edit_outlined, size: 15),
                                label: Text(_activeTab == 'discussions' ? 'Jawab' : 'Edit', style: const TextStyle(fontSize: 12)),
                              ),
                              OutlinedButton.icon(
                                onPressed: () => _deleteItem((item['id'] as num).toInt()),
                                style: OutlinedButton.styleFrom(
                                  foregroundColor: AppColors.roseText,
                                  side: const BorderSide(color: AppColors.roseBorder),
                                ),
                                icon: const Icon(Icons.delete_outline_rounded, size: 15),
                                label: const Text('Hapus', style: TextStyle(fontSize: 12)),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  )),
          ],
        ),
      ),
    );
  }
}

