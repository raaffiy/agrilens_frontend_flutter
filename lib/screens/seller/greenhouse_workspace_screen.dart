import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import '../../config/app_config.dart';
import '../../state/app_state.dart';
import '../../theme/app_theme.dart';
import '../../widgets/agri_widgets.dart';

class GreenhouseWorkspaceScreen extends StatefulWidget {
  const GreenhouseWorkspaceScreen({super.key});

  @override
  State<GreenhouseWorkspaceScreen> createState() => _GreenhouseWorkspaceScreenState();
}

class _GreenhouseWorkspaceScreenState extends State<GreenhouseWorkspaceScreen> {
  final ImagePicker _picker = ImagePicker();
  List<Map<String, dynamic>> _greenhouses = [];
  int? _selectedId;
  Map<String, dynamic>? _detail;
  bool _loadingList = true;
  bool _loadingDetail = false;
  String _activeTab = 'plants'; // 'plants' | 'environment' | 'care' | 'harvest'

  // Environment manual input controllers
  final _tempCtrl = TextEditingController(text: '28.5');
  final _airHumCtrl = TextEditingController(text: '70');
  final _soilHumCtrl = TextEditingController(text: '60');
  final _phCtrl = TextEditingController(text: '6.3');
  final _luxCtrl = TextEditingController(text: '18500');
  bool _savingEnv = false;

  @override
  void initState() {
    super.initState();
    _fetchGreenhouses();
  }

  @override
  void dispose() {
    _tempCtrl.dispose();
    _airHumCtrl.dispose();
    _soilHumCtrl.dispose();
    _phCtrl.dispose();
    _luxCtrl.dispose();
    super.dispose();
  }

  Future<void> _fetchGreenhouses() async {
    final app = context.read<AppState>();
    setState(() => _loadingList = true);
    try {
      final res = await app.api.get('/api/greenhouses');
      if (!mounted) return;
      final list = (res?['greenhouses'] as List? ?? [])
          .map((e) => Map<String, dynamic>.from(e as Map))
          .toList();
      setState(() {
        _greenhouses = list;
        if (list.isNotEmpty) {
          if (_selectedId == null || !list.any((g) => g['id'] == _selectedId)) {
            _selectedId = (list.first['id'] as num).toInt();
          }
        } else {
          _selectedId = null;
          _detail = null;
        }
      });
      if (_selectedId != null) {
        await _fetchDetail(_selectedId!);
      }
    } catch (e) {
      if (mounted) showAgriToast(context, e.toString(), tone: AgriTone.rose);
    } finally {
      if (mounted) setState(() => _loadingList = false);
    }
  }

  Future<void> _fetchDetail(int id) async {
    final app = context.read<AppState>();
    setState(() => _loadingDetail = true);
    try {
      final res = await app.api.get('/api/greenhouses/$id');
      if (!mounted) return;
      if (res?['greenhouse'] is Map) {
        setState(() => _detail = Map<String, dynamic>.from(res['greenhouse'] as Map));
      }
    } catch (e) {
      if (mounted) showAgriToast(context, e.toString(), tone: AgriTone.rose);
    } finally {
      if (mounted) setState(() => _loadingDetail = false);
    }
  }

  void _openGreenhouseForm({Map<String, dynamic>? editing}) {
    final nameCtrl = TextEditingController(text: editing?['name']?.toString() ?? '');
    final locCtrl = TextEditingController(text: editing?['location']?.toString() ?? '');
    final areaCtrl = TextEditingController(text: editing?['area_m2']?.toString() ?? '');
    final tMinCtrl = TextEditingController(text: (editing?['target_temp_min'] ?? 20).toString());
    final tMaxCtrl = TextEditingController(text: (editing?['target_temp_max'] ?? 32).toString());
    final pMinCtrl = TextEditingController(text: (editing?['target_ph_min'] ?? 5.5).toString());
    final pMaxCtrl = TextEditingController(text: (editing?['target_ph_max'] ?? 7.0).toString());
    File? imageFile;
    final existingImage = editing?['image']?.toString() ?? '';
    String? imageError;
    String? sheetError;
    bool saving = false;

    showAgriFormSheet(
      context,
      title: editing != null ? 'Edit Unit Greenhouse' : 'Tambah Unit Greenhouse',
      subtitle: 'Foto unit (siap live), lokasi & target optimal',
      builder: (sheetCtx) => StatefulBuilder(
        builder: (_, setModalState) {
          Future<void> pickGreenhouseImage(ImageSource source) async {
            final picked = await _picker.pickImage(source: source, maxWidth: 1400, imageQuality: 85);
            if (picked == null) return;

            final ext = picked.path.split('.').last.toLowerCase();
            if (!['jpg', 'jpeg', 'png', 'webp'].contains(ext)) {
              setModalState(() => imageError = 'Format gambar harus JPG, JPEG, PNG, atau WEBP.');
              return;
            }
            final bytes = await picked.length();
            if (bytes > 5 * 1024 * 1024) {
              setModalState(() => imageError = 'Ukuran gambar Unit Greenhouse maksimal 5 MB.');
              return;
            }
            setModalState(() {
              imageFile = File(picked.path);
              imageError = null;
            });
          }

          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              AgriSheetErrorBanner(error: sheetError),
              const Text(
                'Foto Greenhouse *',
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.heading),
              ),
              const SizedBox(height: 3),
              const Text(
                'JPG/PNG/WEBP, maks. 5 MB',
                style: TextStyle(fontSize: 11.5, color: AppColors.textSecondary, height: 1.35),
              ),
              const SizedBox(height: 8),
              if (imageFile != null)
                Stack(
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(14),
                      child: Image.file(imageFile!, height: 165, width: double.infinity, fit: BoxFit.cover),
                    ),
                    const Positioned(
                      top: 8,
                      left: 8,
                      child: AgriStatusBadge(
                        label: 'Gambar Baru Dipilih',
                        tone: AgriTone.green,
                        icon: Icons.videocam_outlined,
                      ),
                    ),
                  ],
                )
              else if (existingImage.isNotEmpty)
                Stack(
                  children: [
                    AgriNetworkImage(
                      urlOrPath: existingImage,
                      height: 165,
                      borderRadius: BorderRadius.circular(14),
                      fallbackIcon: Icons.park_outlined,
                    ),
                    const Positioned(
                      top: 8,
                      left: 8,
                      child: AgriStatusBadge(
                        label: 'Gambar Unit Saat Ini',
                        tone: AgriTone.green,
                        icon: Icons.videocam_outlined,
                      ),
                    ),
                  ],
                )
              else
                Container(
                  height: 120,
                  decoration: BoxDecoration(
                    color: AppColors.background,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: imageError != null ? AppColors.roseBorder : AppColors.primarySoftBorder,
                    ),
                  ),
                  child: const Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.add_photo_alternate_outlined, size: 32, color: AppColors.primary),
                      SizedBox(height: 6),
                      Text(
                        'Belum ada gambar Unit Greenhouse',
                        style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: AppColors.heading),
                      ),
                      Text(
                        'Pilih dari galeri atau kamera di bawah',
                        style: TextStyle(fontSize: 11, color: AppColors.textSecondary),
                      ),
                    ],
                  ),
                ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: saving ? null : () => pickGreenhouseImage(ImageSource.gallery),
                      icon: const Icon(Icons.photo_library_outlined, size: 17, color: AppColors.primary),
                      label: Text(
                        (imageFile != null || existingImage.isNotEmpty) ? 'Ganti (Galeri)' : 'Pilih Galeri',
                        style: const TextStyle(fontSize: 12.5),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: saving ? null : () => pickGreenhouseImage(ImageSource.camera),
                      icon: const Icon(Icons.camera_alt_outlined, size: 17, color: AppColors.primary),
                      label: const Text('Kamera', style: TextStyle(fontSize: 12.5)),
                    ),
                  ),
                ],
              ),
              if (imageError != null) ...[
                const SizedBox(height: 6),
                Text(
                  imageError!,
                  style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600, color: AppColors.roseText),
                ),
              ],
              const SizedBox(height: 12),
              TextField(controller: nameCtrl, decoration: const InputDecoration(labelText: 'Nama Greenhouse *')),
              const SizedBox(height: 10),
              TextField(controller: locCtrl, decoration: const InputDecoration(labelText: 'Lokasi *')),
              const SizedBox(height: 10),
              TextField(
                controller: areaCtrl,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                decoration: const InputDecoration(labelText: 'Luas (m²) (Opsional)'),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: tMinCtrl,
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      decoration: const InputDecoration(labelText: 'Suhu Min (°C)'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: TextField(
                      controller: tMaxCtrl,
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      decoration: const InputDecoration(labelText: 'Suhu Max (°C)'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: pMinCtrl,
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      decoration: const InputDecoration(labelText: 'pH Min'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: TextField(
                      controller: pMaxCtrl,
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      decoration: const InputDecoration(labelText: 'pH Max'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: saving
                    ? null
                    : () async {
                        if (nameCtrl.text.trim().isEmpty || locCtrl.text.trim().isEmpty) {
                          setModalState(() => sheetError = 'Nama dan lokasi greenhouse wajib diisi.');
                          return;
                        }
                        if (imageFile == null && existingImage.isEmpty) {
                          setModalState(() {
                            imageError = 'Gambar Unit Greenhouse wajib diunggah.';
                            sheetError = 'Gambar Unit Greenhouse wajib diunggah.';
                          });
                          return;
                        }

                        setModalState(() {
                          saving = true;
                          sheetError = null;
                        });
                        try {
                          final fields = <String, String>{
                            'name': nameCtrl.text.trim(),
                            'location': locCtrl.text.trim(),
                            if (areaCtrl.text.trim().isNotEmpty) 'area_m2': areaCtrl.text.trim(),
                            'target_temp_min': tMinCtrl.text.trim().isEmpty ? '20' : tMinCtrl.text.trim(),
                            'target_temp_max': tMaxCtrl.text.trim().isEmpty ? '32' : tMaxCtrl.text.trim(),
                            'target_ph_min': pMinCtrl.text.trim().isEmpty ? '5.5' : pMinCtrl.text.trim(),
                            'target_ph_max': pMaxCtrl.text.trim().isEmpty ? '7.0' : pMaxCtrl.text.trim(),
                          };
                          final app = context.read<AppState>();
                          final res = await app.api.postMultipart(
                            editing != null ? '/api/greenhouses/${editing['id']}' : '/api/greenhouses',
                            fields: fields,
                            filePaths: imageFile != null ? {'image': imageFile!.path} : null,
                            methodOverride: editing != null ? 'PUT' : '',
                          );
                          app.notifyDataChanged();
                          if (!sheetCtx.mounted) return;
                          Navigator.of(sheetCtx).pop();
                          if (res?['greenhouse']?['id'] != null) {
                            _selectedId = (res['greenhouse']['id'] as num).toInt();
                          }
                          if (mounted) {
                            showAgriToast(
                              context,
                              editing != null ? 'Greenhouse diperbarui.' : 'Greenhouse ditambahkan.',
                            );
                            _fetchGreenhouses();
                          }
                        } catch (e) {
                          setModalState(() {
                            saving = false;
                            sheetError = e.toString();
                          });
                        }
                      },
                child: Text(saving ? 'Menyimpan...' : 'Simpan Greenhouse'),
              ),
            ],
          );
        },
      ),
    );
  }

  Future<void> _deleteGreenhouse(int id) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Hapus Greenhouse?'),
        content: const Text('Seluruh tanaman dan log terkait greenhouse ini juga akan terhapus.'),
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
      final app = context.read<AppState>();
      await app.api.delete('/api/greenhouses/$id');
      app.notifyDataChanged();
      if (mounted) {
        showAgriToast(context, 'Greenhouse dihapus.', tone: AgriTone.sky);
        _selectedId = null;
        _fetchGreenhouses();
      }
    } catch (e) {
      if (mounted) showAgriToast(context, e.toString(), tone: AgriTone.rose);
    }
  }

  void _openAddPlantModal() {
    if (_selectedId == null) return;
    final nameCtrl = TextEditingController();
    final varietyCtrl = TextEditingController();
    final qtyCtrl = TextEditingController(text: '25');
    final plantedCtrl = TextEditingController(text: DateTime.now().toIso8601String().split('T').first);
    final estCtrl = TextEditingController();
    final notesCtrl = TextEditingController();
    File? photoFile;
    bool saving = false;
    String? sheetError;

    showAgriFormSheet(
      context,
      title: 'Tambah Batch Tanaman',
      subtitle: 'Catat batch penanaman baru ke ${_detail?['name'] ?? ''}',
      builder: (sheetCtx) => StatefulBuilder(
        builder: (_, setModalState) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AgriSheetErrorBanner(error: sheetError),
            TextField(controller: nameCtrl, decoration: const InputDecoration(labelText: 'Nama Tanaman *')),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(child: TextField(controller: varietyCtrl, decoration: const InputDecoration(labelText: 'Varietas'))),
                const SizedBox(width: 8),
                Expanded(
                  child: TextField(
                    controller: qtyCtrl,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(labelText: 'Jumlah'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: plantedCtrl,
                    decoration: const InputDecoration(labelText: 'Tgl Tanam (YYYY-MM-DD) *'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: TextField(
                    controller: estCtrl,
                    decoration: const InputDecoration(labelText: 'Est. Panen (YYYY-MM-DD)'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            OutlinedButton.icon(
              onPressed: () async {
                final picked = await _picker.pickImage(source: ImageSource.gallery, maxWidth: 1200, imageQuality: 85);
                if (picked != null) setModalState(() => photoFile = File(picked.path));
              },
              icon: const Icon(Icons.photo_camera_outlined, color: AppColors.primary),
              label: Text(photoFile != null ? 'Foto Dipilih' : 'Unggah Foto Tanaman (Opsional)'),
            ),
            const SizedBox(height: 10),
            TextField(controller: notesCtrl, maxLines: 2, decoration: const InputDecoration(labelText: 'Catatan')),
            const SizedBox(height: 14),
            ElevatedButton(
              onPressed: saving
                  ? null
                  : () async {
                      if (nameCtrl.text.trim().isEmpty || plantedCtrl.text.trim().isEmpty) {
                        setModalState(() => sheetError = 'Nama tanaman dan tanggal tanam wajib diisi.');
                        return;
                      }
                      setModalState(() {
                        saving = true;
                        sheetError = null;
                      });
                      try {
                        final app = context.read<AppState>();
                        await app.api.postMultipart(
                              '/api/greenhouses/$_selectedId/plants',
                              fields: {
                                'name': nameCtrl.text.trim(),
                                if (varietyCtrl.text.trim().isNotEmpty) 'variety': varietyCtrl.text.trim(),
                                'planted_at': plantedCtrl.text.trim(),
                                if (estCtrl.text.trim().isNotEmpty) 'estimated_harvest_at': estCtrl.text.trim(),
                                'quantity': qtyCtrl.text.trim().isEmpty ? '1' : qtyCtrl.text.trim(),
                                if (notesCtrl.text.trim().isNotEmpty) 'notes': notesCtrl.text.trim(),
                              },
                              filePaths: photoFile != null ? {'photo': photoFile!.path} : null,
                            );
                        app.notifyDataChanged();
                        if (!sheetCtx.mounted) return;
                        Navigator.of(sheetCtx).pop();
                        if (mounted) {
                          showAgriToast(context, 'Tanaman berhasil ditambahkan.');
                          _fetchDetail(_selectedId!);
                        }
                      } catch (e) {
                        setModalState(() {
                          saving = false;
                          sheetError = e.toString();
                        });
                      }
                    },
              child: Text(saving ? 'Menyimpan...' : 'Simpan Tanaman'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _deletePlant(int plantId) async {
    try {
      final app = context.read<AppState>();
      await app.api.delete('/api/plants/$plantId');
      app.notifyDataChanged();
      if (mounted && _selectedId != null) {
        showAgriToast(context, 'Tanaman dihapus.', tone: AgriTone.sky);
        _fetchDetail(_selectedId!);
      }
    } catch (e) {
      if (mounted) showAgriToast(context, e.toString(), tone: AgriTone.rose);
    }
  }

  void _openGrowthModal(Map<String, dynamic> plant) {
    final heightCtrl = TextEditingController();
    final leafCtrl = TextEditingController();
    final notesCtrl = TextEditingController();
    String condition = 'sehat';
    File? photoFile;
    bool saving = false;
    String? sheetError;

    showAgriFormSheet(
      context,
      title: 'Catat Perkembangan: ${plant['name']}',
      builder: (sheetCtx) => StatefulBuilder(
        builder: (_, setModalState) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AgriSheetErrorBanner(error: sheetError),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: heightCtrl,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    decoration: const InputDecoration(labelText: 'Tinggi (cm)'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: TextField(
                    controller: leafCtrl,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(labelText: 'Jumlah Daun'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            DropdownButtonFormField<String>(
              initialValue: condition,
              isExpanded: true,
              decoration: const InputDecoration(labelText: 'Kondisi Tanaman'),
              items: const [
                DropdownMenuItem(value: 'sehat', child: Text('Sehat')),
                DropdownMenuItem(value: 'perlu_perhatian', child: Text('Perlu Perhatian')),
                DropdownMenuItem(value: 'sakit', child: Text('Sakit')),
              ],
              onChanged: (v) => setModalState(() => condition = v ?? 'sehat'),
            ),
            const SizedBox(height: 10),
            OutlinedButton.icon(
              onPressed: () async {
                final picked = await _picker.pickImage(source: ImageSource.gallery, maxWidth: 1200, imageQuality: 85);
                if (picked != null) setModalState(() => photoFile = File(picked.path));
              },
              icon: const Icon(Icons.photo_outlined, color: AppColors.primary),
              label: Text(photoFile != null ? 'Foto Dipilih' : 'Dokumentasi Foto (Opsional)'),
            ),
            const SizedBox(height: 10),
            TextField(controller: notesCtrl, maxLines: 2, decoration: const InputDecoration(labelText: 'Catatan Perkembangan')),
            const SizedBox(height: 14),
            ElevatedButton(
              onPressed: saving
                  ? null
                  : () async {
                      setModalState(() {
                        saving = true;
                        sheetError = null;
                      });
                      try {
                        await context.read<AppState>().api.postMultipart(
                              '/api/plants/${plant['id']}/growth-logs',
                              fields: {
                                if (heightCtrl.text.trim().isNotEmpty) 'height_cm': heightCtrl.text.trim(),
                                if (leafCtrl.text.trim().isNotEmpty) 'leaf_count': leafCtrl.text.trim(),
                                'condition': condition,
                                if (notesCtrl.text.trim().isNotEmpty) 'notes': notesCtrl.text.trim(),
                              },
                              filePaths: photoFile != null ? {'photo': photoFile!.path} : null,
                            );
                        if (!sheetCtx.mounted) return;
                        Navigator.of(sheetCtx).pop();
                        if (mounted && _selectedId != null) {
                          showAgriToast(context, 'Perkembangan tanaman dicatat.');
                          _fetchDetail(_selectedId!);
                        }
                      } catch (e) {
                        setModalState(() {
                          saving = false;
                          sheetError = e.toString();
                        });
                      }
                    },
              child: Text(saving ? 'Menyimpan...' : 'Simpan Perkembangan'),
            ),
          ],
        ),
      ),
    );
  }

  void _openGrowthHistory(Map<String, dynamic> plant) {
    final logs = (plant['growth_logs'] as List? ?? [])
        .map((e) => Map<String, dynamic>.from(e as Map))
        .toList();

    showAgriFormSheet(
      context,
      title: 'Riwayat: ${plant['name']}',
      subtitle: '${logs.length} catatan pertumbuhan',
      builder: (_) => logs.isEmpty
          ? const Text('Belum ada catatan pertumbuhan.', style: TextStyle(color: AppColors.textSecondary))
          : Column(
              children: logs.map((l) {
                final cond = l['condition']?.toString() ?? 'sehat';
                return Container(
                  margin: const EdgeInsets.only(bottom: 10),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.background,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: AppColors.border),
                  ),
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
                            label: cond,
                            tone: cond == 'sakit'
                                ? AgriTone.rose
                                : cond == 'perlu_perhatian'
                                    ? AgriTone.amber
                                    : AgriTone.green,
                          ),
                          Text(
                            AppConfig.formatDateTime(l['recorded_at']?.toString()),
                            style: const TextStyle(fontSize: 11, color: AppColors.textSecondary),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Tinggi: ${l['height_cm'] ?? '-'} cm • Daun: ${l['leaf_count'] ?? '-'} helai',
                        style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.heading),
                      ),
                      if ((l['notes']?.toString() ?? '').isNotEmpty) ...[
                        const SizedBox(height: 4),
                        Text(l['notes'].toString(), style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                      ],
                      if ((l['photo']?.toString() ?? '').isNotEmpty) ...[
                        const SizedBox(height: 8),
                        AgriNetworkImage(
                          urlOrPath: l['photo'].toString(),
                          height: 120,
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ],
                    ],
                  ),
                );
              }).toList(),
            ),
    );
  }

  Future<void> _recordEnvironment() async {
    if (_selectedId == null) return;
    setState(() => _savingEnv = true);
    try {
      final res = await context.read<AppState>().api.postJson('/api/greenhouses/$_selectedId/environment-logs', {
        'temperature_c': double.tryParse(_tempCtrl.text) ?? 28.5,
        'air_humidity_pct': double.tryParse(_airHumCtrl.text) ?? 70,
        'soil_moisture_pct': double.tryParse(_soilHumCtrl.text) ?? 60,
        'soil_ph': double.tryParse(_phCtrl.text) ?? 6.3,
        if (_luxCtrl.text.trim().isNotEmpty) 'light_lux': double.tryParse(_luxCtrl.text),
      });
      if (!mounted) return;
      final generated = (res?['recommendations_generated'] as List? ?? []).length;
      showAgriToast(
        context,
        generated > 0
            ? 'Lingkungan dicatat & $generated rekomendasi perawatan dibuat.'
            : 'Kondisi lingkungan berhasil dicatat.',
      );
      _fetchDetail(_selectedId!);
    } catch (e) {
      if (mounted) showAgriToast(context, e.toString(), tone: AgriTone.rose);
    } finally {
      if (mounted) setState(() => _savingEnv = false);
    }
  }

  void _openScheduleModal(Map<String, dynamic> plant) {
    String careType = 'watering';
    final titleCtrl = TextEditingController(text: 'Penyiraman Pagi Rutin');
    final freqCtrl = TextEditingController(text: '1');
    final dateCtrl = TextEditingController(text: DateTime.now().toIso8601String().split('T').first);
    final dosageCtrl = TextEditingController();
    bool saving = false;
    String? sheetError;

    showAgriFormSheet(
      context,
      title: 'Tambah Jadwal: ${plant['name']}',
      builder: (sheetCtx) => StatefulBuilder(
        builder: (_, setModalState) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AgriSheetErrorBanner(error: sheetError),
            DropdownButtonFormField<String>(
              initialValue: careType,
              isExpanded: true,
              decoration: const InputDecoration(labelText: 'Jenis Perawatan'),
              items: const [
                DropdownMenuItem(value: 'watering', child: Text('Penyiraman')),
                DropdownMenuItem(value: 'fertilizing', child: Text('Pemupukan')),
                DropdownMenuItem(value: 'pest_control', child: Text('Pengendalian Hama')),
                DropdownMenuItem(value: 'pruning', child: Text('Pemangkasan')),
              ],
              onChanged: (v) => setModalState(() => careType = v ?? 'watering'),
            ),
            const SizedBox(height: 10),
            TextField(controller: titleCtrl, decoration: const InputDecoration(labelText: 'Judul Jadwal *')),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: freqCtrl,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(labelText: 'Interval (Hari)'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: TextField(
                    controller: dateCtrl,
                    decoration: const InputDecoration(labelText: 'Mulai (YYYY-MM-DD)'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            TextField(controller: dosageCtrl, decoration: const InputDecoration(labelText: 'Dosis / Catatan')),
            const SizedBox(height: 14),
            ElevatedButton(
              onPressed: saving
                  ? null
                  : () async {
                      if (titleCtrl.text.trim().isEmpty || dateCtrl.text.trim().isEmpty) {
                        setModalState(() => sheetError = 'Judul dan tanggal mulai jadwal wajib diisi.');
                        return;
                      }
                      setModalState(() {
                        saving = true;
                        sheetError = null;
                      });
                      try {
                        await context.read<AppState>().api.postJson('/api/plants/${plant['id']}/care-schedules', {
                          'care_type': careType,
                          'title': titleCtrl.text.trim(),
                          'frequency_days': int.tryParse(freqCtrl.text) ?? 1,
                          'next_due_date': dateCtrl.text.trim(),
                          if (dosageCtrl.text.trim().isNotEmpty) 'dosage_notes': dosageCtrl.text.trim(),
                        });
                        if (!sheetCtx.mounted) return;
                        Navigator.of(sheetCtx).pop();
                        if (mounted && _selectedId != null) {
                          showAgriToast(context, 'Jadwal perawatan ditambahkan.');
                          _fetchDetail(_selectedId!);
                        }
                      } catch (e) {
                        setModalState(() {
                          saving = false;
                          sheetError = e.toString();
                        });
                      }
                    },
              child: Text(saving ? 'Menyimpan...' : 'Simpan Jadwal'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _completeCare(int plantId, Map<String, dynamic> schedule) async {
    try {
      await context.read<AppState>().api.postJson('/api/plants/$plantId/care-logs', {
        'care_schedule_id': schedule['id'],
        'care_type': schedule['care_type'],
        'notes': '${schedule['title']} selesai dilakukan.',
      });
      if (mounted && _selectedId != null) {
        showAgriToast(context, 'Perawatan dicatat & jadwal berikutnya diperbarui.');
        _fetchDetail(_selectedId!);
      }
    } catch (e) {
      if (mounted) showAgriToast(context, e.toString(), tone: AgriTone.rose);
    }
  }

  Future<void> _resolveRecommendation(int recId) async {
    try {
      await context.read<AppState>().api.patchJson('/api/recommendations/$recId/resolve');
      if (mounted && _selectedId != null) {
        showAgriToast(context, 'Rekomendasi ditandai sudah ditangani.');
        _fetchDetail(_selectedId!);
      }
    } catch (e) {
      if (mounted) showAgriToast(context, e.toString(), tone: AgriTone.rose);
    }
  }

  void _openHarvestModal(Map<String, dynamic> plant) {
    final schedCtrl = TextEditingController(text: DateTime.now().toIso8601String().split('T').first);
    final qtyCtrl = TextEditingController(text: '10');
    final unitCtrl = TextEditingController(text: 'kg');
    String grade = 'A';
    String status = 'scheduled';
    final notesCtrl = TextEditingController();
    bool saving = false;
    String? sheetError;

    showAgriFormSheet(
      context,
      title: 'Catat Panen: ${plant['name']}',
      builder: (sheetCtx) => StatefulBuilder(
        builder: (_, setModalState) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AgriSheetErrorBanner(error: sheetError),
            TextField(controller: schedCtrl, decoration: const InputDecoration(labelText: 'Jadwal Panen (YYYY-MM-DD)')),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: qtyCtrl,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    decoration: const InputDecoration(labelText: 'Hasil / Estimasi'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(child: TextField(controller: unitCtrl, decoration: const InputDecoration(labelText: 'Satuan'))),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: DropdownButtonFormField<String>(
                    initialValue: grade,
                    isExpanded: true,
                    decoration: const InputDecoration(labelText: 'Kualitas'),
                    items: const [
                      DropdownMenuItem(value: 'A', child: Text('Grade A')),
                      DropdownMenuItem(value: 'B', child: Text('Grade B')),
                      DropdownMenuItem(value: 'C', child: Text('Grade C')),
                    ],
                    onChanged: (v) => setModalState(() => grade = v ?? 'A'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: DropdownButtonFormField<String>(
                    initialValue: status,
                    isExpanded: true,
                    decoration: const InputDecoration(labelText: 'Status'),
                    items: const [
                      DropdownMenuItem(value: 'scheduled', child: Text('Terjadwal')),
                      DropdownMenuItem(value: 'completed', child: Text('Selesai Panen')),
                    ],
                    onChanged: (v) => setModalState(() => status = v ?? 'scheduled'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            TextField(controller: notesCtrl, decoration: const InputDecoration(labelText: 'Catatan Panen')),
            const SizedBox(height: 14),
            ElevatedButton(
              onPressed: saving
                  ? null
                  : () async {
                      final parsedQty = double.tryParse(qtyCtrl.text.trim());
                      if (schedCtrl.text.trim().isEmpty || parsedQty == null || parsedQty <= 0) {
                        setModalState(() => sheetError = 'Tanggal panen dan jumlah hasil yang valid wajib diisi.');
                        return;
                      }
                      setModalState(() {
                        saving = true;
                        sheetError = null;
                      });
                      try {
                        await context.read<AppState>().api.postJson('/api/plants/${plant['id']}/harvests', {
                          'scheduled_date': schedCtrl.text.trim(),
                          'quantity': parsedQty,
                          'unit': unitCtrl.text.trim().isEmpty ? 'kg' : unitCtrl.text.trim(),
                          'quality_grade': grade,
                          'status': status,
                          if (notesCtrl.text.trim().isNotEmpty) 'notes': notesCtrl.text.trim(),
                        });
                        if (!sheetCtx.mounted) return;
                        Navigator.of(sheetCtx).pop();
                        if (mounted && _selectedId != null) {
                          showAgriToast(context, 'Data panen berhasil disimpan.');
                          _fetchDetail(_selectedId!);
                        }
                      } catch (e) {
                        setModalState(() {
                          saving = false;
                          sheetError = e.toString();
                        });
                      }
                    },
              child: Text(saving ? 'Menyimpan...' : 'Simpan Data Panen'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _completeHarvest(int harvestId) async {
    try {
      await context.read<AppState>().api.patchJson('/api/harvests/$harvestId', {'status': 'completed'});
      if (mounted && _selectedId != null) {
        showAgriToast(context, 'Panen ditandai selesai.');
        _fetchDetail(_selectedId!);
      }
    } catch (e) {
      if (mounted) showAgriToast(context, e.toString(), tone: AgriTone.rose);
    }
  }

  void _openPublishModal(Map<String, dynamic> plant) {
    final nameCtrl = TextEditingController(text: plant['name']?.toString() ?? '');
    String category = 'Sayuran Segar';
    final priceCtrl = TextEditingController(text: '18000');
    final stockCtrl = TextEditingController(text: '20');
    final unitCtrl = TextEditingController(text: 'pack');
    final descCtrl = TextEditingController(
      text: 'Hasil budidaya ${plant['name']} dari ${_detail?['name'] ?? 'greenhouse'}. Kondisi sehat & segar.',
    );
    bool saving = false;
    String? sheetError;

    showAgriFormSheet(
      context,
      title: 'Publikasi ke Marketplace',
      subtitle: 'Tampilkan hasil panen ${plant['name']} ke katalog Marketplace COD',
      builder: (sheetCtx) => StatefulBuilder(
        builder: (_, setModalState) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AgriSheetErrorBanner(error: sheetError),
            TextField(controller: nameCtrl, decoration: const InputDecoration(labelText: 'Nama Produk')),
            const SizedBox(height: 10),
            DropdownButtonFormField<String>(
              initialValue: category,
              isExpanded: true,
              decoration: const InputDecoration(labelText: 'Kategori'),
              items: const [
                DropdownMenuItem(value: 'Sayuran Segar', child: Text('Sayuran Segar')),
                DropdownMenuItem(value: 'Bibit Sayuran', child: Text('Bibit Sayuran')),
                DropdownMenuItem(value: 'Tanaman Hias', child: Text('Tanaman Hias')),
                DropdownMenuItem(value: 'Tanaman Buah', child: Text('Tanaman Buah')),
              ],
              onChanged: (v) => setModalState(() => category = v ?? 'Sayuran Segar'),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: priceCtrl,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(labelText: 'Harga (Rp)'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: TextField(
                    controller: stockCtrl,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(labelText: 'Stok'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(child: TextField(controller: unitCtrl, decoration: const InputDecoration(labelText: 'Unit'))),
              ],
            ),
            const SizedBox(height: 10),
            TextField(controller: descCtrl, maxLines: 2, decoration: const InputDecoration(labelText: 'Deskripsi')),
            const SizedBox(height: 14),
            ElevatedButton(
              onPressed: saving
                  ? null
                  : () async {
                      if (nameCtrl.text.trim().isEmpty || descCtrl.text.trim().isEmpty) {
                        setModalState(() => sheetError = 'Nama dan deskripsi produk wajib diisi.');
                        return;
                      }
                      final parsedPrice = int.tryParse(priceCtrl.text.trim());
                      final parsedStock = int.tryParse(stockCtrl.text.trim());
                      if (parsedPrice == null || parsedPrice <= 0) {
                        setModalState(() => sheetError = 'Harga produk harus lebih dari 0.');
                        return;
                      }
                      if (parsedStock == null || parsedStock < 1) {
                        setModalState(() => sheetError = 'Stok awal minimal 1.');
                        return;
                      }
                      setModalState(() {
                        saving = true;
                        sheetError = null;
                      });
                      try {
                        final app = context.read<AppState>();
                        await app.api.postJson('/api/seller/products', {
                          'greenhouse_plant_id': plant['id'],
                          'name': nameCtrl.text.trim(),
                          'category': category,
                          'description': descCtrl.text.trim(),
                          'price': parsedPrice,
                          'stock': parsedStock,
                          'unit': unitCtrl.text.trim().isEmpty ? 'pack' : unitCtrl.text.trim(),
                          if ((plant['photo']?.toString() ?? '').isNotEmpty) 'image': plant['photo'].toString(),
                        });
                        app.notifyDataChanged();
                        if (!sheetCtx.mounted) return;
                        Navigator.of(sheetCtx).pop();
                        if (mounted) showAgriToast(context, 'Produk berhasil dipublikasikan ke Marketplace!');
                      } catch (e) {
                        setModalState(() {
                          saving = false;
                          sheetError = e.toString();
                        });
                      }
                    },
              child: Text(saving ? 'Mempublikasikan...' : 'Publikasikan Produk'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final plants = (_detail?['plants'] as List? ?? []).map((e) => Map<String, dynamic>.from(e as Map)).toList();
    final envLogs = (_detail?['environment_logs'] as List? ?? []).map((e) => Map<String, dynamic>.from(e as Map)).toList();
    final recs = (_detail?['recommendations'] as List? ?? []).map((e) => Map<String, dynamic>.from(e as Map)).toList();

    return Scaffold(
      appBar: AgriGlassAppBar(
        title: 'Greenhouse',
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 10),
            child: IconButton.filled(
              onPressed: () => _openGreenhouseForm(),
              style: IconButton.styleFrom(backgroundColor: AppColors.primary, foregroundColor: Colors.white),
              icon: const Icon(Icons.add_rounded),
              tooltip: 'Tambah Greenhouse',
            ),
          ),
        ],
      ),
      body: RefreshIndicator(
        color: AppColors.primary,
        onRefresh: _fetchGreenhouses,
        child: _loadingList
            ? ListView(padding: const EdgeInsets.all(16), children: const [AgriSkeletonBox(height: 150)])
            : _greenhouses.isEmpty
                ? ListView(
                    padding: const EdgeInsets.all(16),
                    children: [
                      AgriEmptyState(
                        icon: Icons.park_outlined,
                        title: 'Belum ada unit greenhouse',
                        description: 'Buat unit pertama untuk mulai memantau kebun.',
                        action: ElevatedButton.icon(
                          onPressed: () => _openGreenhouseForm(),
                          icon: const Icon(Icons.add_rounded),
                          label: const Text('Buat Greenhouse Pertama'),
                        ),
                      ),
                    ],
                  )
                : ListView(
                    padding: const EdgeInsets.fromLTRB(16, 14, 16, 28),
                    children: [
                      AgriFilterChips<int>(
                        value: _selectedId ?? (_greenhouses.first['id'] as num).toInt(),
                        onChanged: (id) {
                          setState(() => _selectedId = id);
                          _fetchDetail(id);
                        },
                        options: _greenhouses
                            .map((g) => AgriFilterOption<int>(
                                  value: (g['id'] as num).toInt(),
                                  label: g['name'].toString(),
                                  icon: Icons.park_outlined,
                                ))
                            .toList(),
                      ),
                      const SizedBox(height: 12),

                      if (_loadingDetail && _detail == null)
                        const AgriSkeletonBox(height: 160)
                      else if (_detail != null) ...[
                        // Greenhouse Visual Showcase (Below FilterChips, Above Detail)
                        if (_detail!['image'] != null && _detail!['image'].toString().isNotEmpty)
                          InkWell(
                            onTap: () => showAgriImageLightbox(
                              context,
                              urlOrPath: _detail!['image'].toString(),
                              title: _detail!['name']?.toString(),
                              subtitle: _detail!['location']?.toString(),
                              badge: 'Preview Kondisi • Siap Live Stream',
                            ),
                            borderRadius: BorderRadius.circular(20),
                            child: AgriCard(
                              borderRadius: BorderRadius.circular(20),
                              child: Stack(
                                children: [
                                  AgriNetworkImage(
                                    urlOrPath: _detail!['image'].toString(),
                                    height: 185,
                                    borderRadius: BorderRadius.circular(19),
                                    fallbackIcon: Icons.park_outlined,
                                  ),
                                  Positioned.fill(
                                    child: DecoratedBox(
                                      decoration: BoxDecoration(
                                        borderRadius: BorderRadius.circular(19),
                                        gradient: LinearGradient(
                                          begin: Alignment.topCenter,
                                          end: Alignment.bottomCenter,
                                          colors: [
                                            Colors.black.withValues(alpha: 0.08),
                                            Colors.transparent,
                                            AppColors.heading.withValues(alpha: 0.65),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ),
                                  const Positioned(
                                    left: 10,
                                    top: 10,
                                    child: AgriStatusBadge(
                                      label: 'Siap Live Stream',
                                      tone: AgriTone.green,
                                      icon: Icons.videocam_outlined,
                                    ),
                                  ),
                                  Positioned(
                                    right: 10,
                                    top: 10,
                                    child: AgriGlassContainer(
                                      borderRadius: BorderRadius.circular(999),
                                      blurSigma: 12,
                                      opacity: 0.84,
                                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                                      child: const Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Icon(Icons.zoom_out_map_rounded, size: 13, color: AppColors.primary),
                                          SizedBox(width: 4),
                                          Text(
                                            'Perbesar',
                                            style: TextStyle(
                                              fontSize: 11,
                                              fontWeight: FontWeight.w700,
                                              color: AppColors.heading,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                  Positioned(
                                    left: 12,
                                    right: 12,
                                    bottom: 10,
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          _detail!['name']?.toString() ?? '-',
                                          style: const TextStyle(
                                            color: Colors.white,
                                            fontSize: 14.5,
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                        Text(
                                          _detail!['location']?.toString() ?? '-',
                                          style: TextStyle(
                                            color: Colors.white.withValues(alpha: 0.85),
                                            fontSize: 11.5,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          )
                        else
                          AgriCard(
                            padding: const EdgeInsets.all(14),
                            child: Row(
                              children: [
                                Container(
                                  width: 42,
                                  height: 42,
                                  decoration: BoxDecoration(
                                    color: AppColors.primarySoft,
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: const Icon(Icons.videocam_outlined, color: AppColors.primary, size: 22),
                                ),
                                const SizedBox(width: 12),
                                const Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'Belum ada foto unit',
                                        style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.heading),
                                      ),
                                      Text(
                                        'Unggah foto kondisi greenhouse.',
                                        style: TextStyle(fontSize: 11.5, color: AppColors.textSecondary),
                                      ),
                                    ],
                                  ),
                                ),
                                TextButton(
                                  onPressed: () => _openGreenhouseForm(editing: _detail),
                                  child: const Text('Unggah'),
                                ),
                              ],
                            ),
                          ),
                        const SizedBox(height: 12),

                        // Greenhouse Info Banner (Clean Detail Only)
                        AgriCard(
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      _detail!['name']?.toString() ?? '-',
                                      style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: AppColors.heading),
                                    ),
                                  ),
                                  IconButton(
                                    onPressed: () => _openGreenhouseForm(editing: _detail),
                                    icon: const Icon(Icons.edit_outlined, size: 19, color: AppColors.primary),
                                    visualDensity: VisualDensity.compact,
                                  ),
                                  IconButton(
                                    onPressed: () => _deleteGreenhouse((_detail!['id'] as num).toInt()),
                                    icon: const Icon(Icons.delete_outline_rounded, size: 19, color: AppColors.roseText),
                                    visualDensity: VisualDensity.compact,
                                  ),
                                ],
                              ),
                              Text(
                                '${_detail!['location'] ?? '-'}${_detail!['area_m2'] != null ? ' • ${_detail!['area_m2']} m²' : ''}',
                                style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
                              ),
                              const SizedBox(height: 10),
                              Wrap(
                                spacing: 6,
                                runSpacing: 6,
                                children: [
                                  AgriStatusBadge(
                                    label: 'Suhu ${_detail!['target_temp_min'] ?? '-'}–${_detail!['target_temp_max'] ?? '-'}°C',
                                    tone: AgriTone.amber,
                                    icon: Icons.thermostat_outlined,
                                  ),
                                  AgriStatusBadge(
                                    label: 'Lembap ${_detail!['target_humidity_min'] ?? '-'}–${_detail!['target_humidity_max'] ?? '-'}%',
                                    tone: AgriTone.sky,
                                    icon: Icons.water_drop_outlined,
                                  ),
                                  AgriStatusBadge(
                                    label: 'pH ${_detail!['target_ph_min'] ?? '-'}–${_detail!['target_ph_max'] ?? '-'}',
                                    tone: AgriTone.green,
                                    icon: Icons.science_outlined,
                                  ),
                                ],
                              ),
                              const SizedBox(height: 12),
                              AgriFilterChips<String>(
                                value: _activeTab,
                                onChanged: (v) => setState(() => _activeTab = v),
                                options: const [
                                  AgriFilterOption(value: 'plants', label: 'Tanaman'),
                                  AgriFilterOption(value: 'environment', label: 'Lingkungan'),
                                  AgriFilterOption(value: 'care', label: 'Perawatan'),
                                  AgriFilterOption(value: 'harvest', label: 'Panen & Jual'),
                                ],
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 14),

                        if (_activeTab == 'plants') _buildPlantsTab(plants),
                        if (_activeTab == 'environment') _buildEnvironmentTab(envLogs),
                        if (_activeTab == 'care') _buildCareTab(plants, recs),
                        if (_activeTab == 'harvest') _buildHarvestTab(plants),
                      ],
                    ],
                  ),
      ),
    );
  }

  Widget _buildPlantsTab(List<Map<String, dynamic>> plants) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: Text(
                'Batch Tanaman (${plants.length})',
                style: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.w700, color: AppColors.heading),
              ),
            ),
            const SizedBox(width: 8),
            ElevatedButton.icon(
              onPressed: _openAddPlantModal,
              icon: const Icon(Icons.add_rounded, size: 17),
              label: const Text('Tanaman'),
            ),
          ],
        ),
        const SizedBox(height: 12),
        if (plants.isEmpty)
          const AgriEmptyState(
            icon: Icons.eco_outlined,
            title: 'Belum ada batch tanaman',
            description: 'Tambahkan tanaman untuk pantau tumbuh hingga panen.',
          )
        else
          ...plants.map((p) {
            final growthLogs = (p['growth_logs'] as List? ?? []);
            final latest = growthLogs.isNotEmpty ? growthLogs.first : null;
            return Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: AgriCard(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        AgriNetworkImage(
                          urlOrPath: p['photo']?.toString(),
                          width: 62,
                          height: 62,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                p['name']?.toString() ?? '-',
                                style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: AppColors.heading),
                              ),
                              Text(
                                'Varietas: ${p['variety'] ?? '-'} • Jumlah: ${p['quantity'] ?? 1}',
                                style: const TextStyle(fontSize: 11.5, color: AppColors.textSecondary),
                              ),
                              Text(
                                'Tanam: ${p['planted_at'] ?? '-'}',
                                style: const TextStyle(fontSize: 11.5, color: AppColors.textSecondary),
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          onPressed: () => _deletePlant((p['id'] as num).toInt()),
                          icon: const Icon(Icons.delete_outline_rounded, size: 19, color: AppColors.roseText),
                        ),
                      ],
                    ),
                    if (latest != null) ...[
                      const SizedBox(height: 10),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: AppColors.background,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: AppColors.border),
                        ),
                        child: Text(
                          'Terbaru: Tinggi ${latest['height_cm'] ?? '-'} cm • Daun ${latest['leaf_count'] ?? '-'} helai • Kondisi: ${latest['condition']}',
                          style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.heading),
                        ),
                      ),
                    ],
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: ElevatedButton.icon(
                            onPressed: () => _openGrowthModal(p),
                            icon: const Icon(Icons.trending_up_rounded, size: 16),
                            label: const FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Text('Catat Growth', style: TextStyle(fontSize: 12)),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: () => _openGrowthHistory(p),
                            icon: const Icon(Icons.history_rounded, size: 16),
                            label: FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Text('Riwayat (${growthLogs.length})', style: const TextStyle(fontSize: 12)),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            );
          }),
      ],
    );
  }

  Widget _buildEnvironmentTab(List<Map<String, dynamic>> envLogs) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AgriCard(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Expanded(
                    child: Text(
                      'Catat Lingkungan',
                      style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w700, color: AppColors.heading),
                    ),
                  ),
                  const SizedBox(width: 8),
                  const AgriStatusBadge(label: 'Siap IoT', tone: AgriTone.sky, icon: Icons.sensors_rounded),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _tempCtrl,
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      decoration: const InputDecoration(labelText: 'Suhu (°C)'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: TextField(
                      controller: _airHumCtrl,
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      decoration: const InputDecoration(labelText: 'Kelembapan (%)'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _soilHumCtrl,
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      decoration: const InputDecoration(labelText: 'Tanah (%)'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: TextField(
                      controller: _phCtrl,
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      decoration: const InputDecoration(labelText: 'pH Tanah'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _luxCtrl,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                decoration: const InputDecoration(labelText: 'Cahaya (Lux - Opsional)'),
              ),
              const SizedBox(height: 14),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: _savingEnv ? null : _recordEnvironment,
                  icon: const Icon(Icons.thermostat_rounded, size: 18),
                  label: Text(_savingEnv ? 'Menyimpan...' : 'Simpan Lingkungan'),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        Text(
          'Riwayat Pengukuran (${envLogs.length})',
          style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: AppColors.heading),
        ),
        const SizedBox(height: 10),
        if (envLogs.isEmpty)
          const AgriEmptyState(
            icon: Icons.sensors_off_outlined,
            title: 'Belum ada log lingkungan',
            description: 'Catat suhu, kelembapan & pH pada form di atas.',
          )
        else
          ...envLogs.map((log) => Padding(
                padding: const EdgeInsets.only(bottom: 10),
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
                            label: log['source'] == 'iot_sensor' ? 'IoT Sensor' : 'Input Manual',
                            tone: log['source'] == 'iot_sensor' ? AgriTone.sky : AgriTone.green,
                          ),
                          Text(
                            AppConfig.formatDateTime(log['recorded_at']?.toString()),
                            style: const TextStyle(fontSize: 11, color: AppColors.textSecondary),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Suhu ${log['temperature_c']}°C • Udara ${log['air_humidity_pct']}% • Tanah ${log['soil_moisture_pct']}% • pH ${log['soil_ph']}',
                        style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: AppColors.heading),
                      ),
                    ],
                  ),
                ),
              )),
      ],
    );
  }

  Widget _buildCareTab(List<Map<String, dynamic>> plants, List<Map<String, dynamic>> recs) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'Rekomendasi Perawatan (${recs.length})',
          style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: AppColors.heading),
        ),
        const SizedBox(height: 10),
        if (recs.isEmpty)
          const AgriEmptyState(
            icon: Icons.verified_outlined,
            title: 'Tidak ada peringatan perawatan',
            description: 'Kondisi tanaman & lingkungan terpantau baik.',
          )
        else
          ...recs.map((rec) {
            final resolved = rec['is_resolved'] == true;
            final sev = rec['severity']?.toString() ?? 'info';
            return Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: AgriCard(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        AgriStatusBadge(
                          label: resolved ? 'Sudah Ditangani' : sev.toUpperCase(),
                          tone: resolved
                              ? AgriTone.green
                              : sev == 'critical'
                                  ? AgriTone.rose
                                  : AgriTone.amber,
                        ),
                        const SizedBox(width: 8),
                        if (rec['plant'] is Map)
                          Expanded(
                            child: Text(
                              rec['plant']['name'].toString(),
                              style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600, color: AppColors.primary),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      rec['title']?.toString() ?? '-',
                      style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: AppColors.heading),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      rec['recommendation_text']?.toString() ?? '',
                      style: const TextStyle(fontSize: 12.5, color: AppColors.textSecondary, height: 1.45),
                    ),
                    if (!resolved) ...[
                      const SizedBox(height: 10),
                      Align(
                        alignment: Alignment.centerRight,
                        child: ElevatedButton.icon(
                          onPressed: () => _resolveRecommendation((rec['id'] as num).toInt()),
                          icon: const Icon(Icons.check_rounded, size: 16),
                          label: const Text('Tandai Ditangani', style: TextStyle(fontSize: 12)),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            );
          }),
        const SizedBox(height: 16),
        const Text(
          'Jadwal Perawatan Tanaman',
          style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: AppColors.heading),
        ),
        const SizedBox(height: 10),
        ...plants.map((plant) {
          final schedules = (plant['care_schedules'] as List? ?? []).map((e) => Map<String, dynamic>.from(e as Map)).toList();
          return Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: AgriCard(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Text(
                          plant['name']?.toString() ?? '-',
                          style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w700, color: AppColors.heading),
                        ),
                      ),
                      OutlinedButton.icon(
                        onPressed: () => _openScheduleModal(plant),
                        icon: const Icon(Icons.add_rounded, size: 15),
                        label: const Text('Jadwal', style: TextStyle(fontSize: 12)),
                      ),
                    ],
                  ),
                  if (schedules.isEmpty)
                    const Text('Belum ada jadwal rutin.', style: TextStyle(fontSize: 12, color: AppColors.textSecondary))
                  else
                    ...schedules.map((sch) => Container(
                          margin: const EdgeInsets.only(top: 8),
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: AppColors.background,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: AppColors.border),
                          ),
                          child: Row(
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(sch['title']?.toString() ?? '-', style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700)),
                                    Text(
                                      'Setiap ${sch['frequency_days']} hari • Berikutnya: ${sch['next_due_date']}',
                                      style: const TextStyle(fontSize: 11, color: AppColors.textSecondary),
                                    ),
                                  ],
                                ),
                              ),
                              ElevatedButton(
                                onPressed: () => _completeCare((plant['id'] as num).toInt(), sch),
                                style: ElevatedButton.styleFrom(padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8)),
                                child: const Text('Selesai', style: TextStyle(fontSize: 11.5)),
                              ),
                            ],
                          ),
                        )),
                ],
              ),
            ),
          );
        }),
      ],
    );
  }

  Widget _buildHarvestTab(List<Map<String, dynamic>> plants) {
    if (plants.isEmpty) {
      return const AgriEmptyState(
        icon: Icons.agriculture_outlined,
        title: 'Belum ada tanaman untuk dipanen',
        description: 'Tambahkan tanaman di tab Tanaman terlebih dahulu.',
      );
    }

    return Column(
      children: plants.map((plant) {
        final harvests = (plant['harvest_records'] as List? ?? []).map((e) => Map<String, dynamic>.from(e as Map)).toList();
        return Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: AgriCard(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            plant['name']?.toString() ?? '-',
                            style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: AppColors.heading),
                          ),
                          Text(
                            'Status: ${plant['status'] ?? 'growing'}',
                            style: const TextStyle(fontSize: 11.5, color: AppColors.textSecondary),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      onPressed: () => _openHarvestModal(plant),
                      icon: const Icon(Icons.event_available_outlined, color: AppColors.primary),
                      tooltip: 'Catat Panen',
                    ),
                    IconButton(
                      onPressed: () => _openPublishModal(plant),
                      icon: const Icon(Icons.storefront_outlined, color: AppColors.skyText),
                      tooltip: 'Publikasi ke Marketplace',
                    ),
                  ],
                ),
                if (harvests.isEmpty)
                  const Text('Belum ada catatan panen.', style: TextStyle(fontSize: 12, color: AppColors.textSecondary))
                else
                  ...harvests.map((h) {
                    final completed = h['status'] == 'completed';
                    return Container(
                      margin: const EdgeInsets.only(top: 8),
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: AppColors.background,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: AppColors.border),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  '${h['quantity']} ${h['unit']} • Grade ${h['quality_grade']}',
                                  style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.heading),
                                ),
                                Text(
                                  'Jadwal: ${h['scheduled_date']} • Status: ${completed ? 'Selesai' : 'Terjadwal'}',
                                  style: const TextStyle(fontSize: 11, color: AppColors.textSecondary),
                                ),
                              ],
                            ),
                          ),
                          if (!completed)
                            ElevatedButton(
                              onPressed: () => _completeHarvest((h['id'] as num).toInt()),
                              style: ElevatedButton.styleFrom(padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8)),
                              child: const Text('Selesai', style: TextStyle(fontSize: 11.5)),
                            ),
                        ],
                      ),
                    );
                  }),
              ],
            ),
          ),
        );
      }).toList(),
    );
  }
}

