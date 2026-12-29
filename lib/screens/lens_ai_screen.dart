import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import '../config/app_config.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';
import '../widgets/agri_widgets.dart';

const Map<String, String> _textureLabels = {
  'lempung': 'Lempung (Gembur)',
  'berpasir': 'Berpasir',
  'liat': 'Liat / Tanah Merah',
  'humus': 'Humus / Kaya Kompos',
  'cocopeat_sekam': 'Campuran Cocopeat & Sekam',
};

const Map<String, String> _moistureLabels = {
  'kering': 'Cenderung Kering',
  'lembap': 'Lembap Ideal',
  'basah': 'Basah / Sering Tergenang',
};

const Map<String, String> _drainageLabels = {
  'baik': 'Baik (Cepat Mengalir)',
  'sedang': 'Sedang',
  'buruk': 'Buruk (Menahan Air)',
};

const Map<String, String> _sunlightLabels = {
  'penuh': 'Sinar Penuh (6–8 jam)',
  'parsial': 'Parsial / Paranet',
  'teduh': 'Teduh',
};

class LensAiScreen extends StatefulWidget {
  const LensAiScreen({super.key});

  @override
  State<LensAiScreen> createState() => _LensAiScreenState();
}

class _LensAiScreenState extends State<LensAiScreen> {
  final ImagePicker _picker = ImagePicker();
  String _activeTab = 'plant'; // 'plant' | 'soil' | 'history'

  // Plant vision state
  File? _plantImageFile;
  String _base64Data = '';
  String _mediaType = 'image/jpeg';
  bool _analyzingPlant = false;
  Map<String, dynamic>? _plantAnalysis;
  String? _plantError;
  List<Map<String, dynamic>> _userPlants = [];
  int? _linkedPlantId;

  // Manual soil state
  double _soilPh = 6.5;
  String _soilTexture = 'lempung';
  String _soilMoisture = 'lembap';
  String _drainage = 'baik';
  String _sunlight = 'penuh';
  final _soilNotesCtrl = TextEditingController();
  File? _soilPhotoFile;
  bool _soilLoading = false;
  Map<String, dynamic>? _soilResult;
  String? _soilResultImagePath;
  String? _soilError;

  // History state
  List<Map<String, dynamic>> _history = [];
  bool _historyLoading = false;
  final Set<int> _openHistoryIds = {};

  dynamic _lastUserId;
  int _lastDataVersion = -1;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final app = context.watch<AppState>();
    final userId = app.user?['id'];
    final dataVersion = app.dataVersion;

    if (userId != _lastUserId) {
      _lastUserId = userId;
      _lastDataVersion = dataVersion;
      _linkedPlantId = null;
      _userPlants = [];
      _history = [];
      if (app.isVerifiedSeller) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) _loadUserPlants();
        });
      }
      if (app.isLoggedIn && _activeTab == 'history') {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) _loadHistory();
        });
      }
    } else if (dataVersion != _lastDataVersion) {
      _lastDataVersion = dataVersion;
      if (app.isVerifiedSeller) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) _loadUserPlants();
        });
      }
    }
  }

  @override
  void dispose() {
    _soilNotesCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadUserPlants() async {
    final app = context.read<AppState>();
    try {
      final res = await app.api.get('/api/greenhouses?with_plants=1');
      final list = <Map<String, dynamic>>[];
      for (final gh in (res?['greenhouses'] as List? ?? [])) {
        final ghName = gh['name']?.toString() ?? 'GH';
        for (final p in (gh['plants'] as List? ?? [])) {
          list.add({
            'id': (p['id'] as num?)?.toInt() ?? 0,
            'label': '$ghName — ${p['name']}',
          });
        }
      }
      if (mounted) setState(() => _userPlants = list);
    } catch (_) {}
  }

  Future<void> _loadHistory() async {
    final app = context.read<AppState>();
    if (!app.isLoggedIn) return;
    setState(() => _historyLoading = true);
    try {
      final res = await app.api.get('/api/ai/diagnoses');
      if (!mounted) return;
      final list = (res?['diagnoses'] as List? ?? [])
          .map((e) => Map<String, dynamic>.from(e as Map))
          .toList();
      setState(() => _history = list);
    } catch (_) {
      if (mounted) setState(() => _history = []);
    } finally {
      if (mounted) setState(() => _historyLoading = false);
    }
  }

  Future<void> _pickPlantImage(ImageSource source) async {
    try {
      final picked = await _picker.pickImage(
        source: source,
        maxWidth: 1280,
        maxHeight: 1280,
        imageQuality: 85,
      );
      if (picked == null) return;
      final bytes = await picked.readAsBytes();
      final lower = picked.path.toLowerCase();
      final mime = lower.endsWith('.png')
          ? 'image/png'
          : lower.endsWith('.webp')
              ? 'image/webp'
              : 'image/jpeg';

      if (!mounted) return;
      setState(() {
        _plantImageFile = File(picked.path);
        _base64Data = base64Encode(bytes);
        _mediaType = mime;
        _plantAnalysis = null;
        _plantError = null;
      });
    } catch (e) {
      if (mounted) setState(() => _plantError = 'Gagal mengambil foto: $e');
    }
  }

  Future<void> _analyzePlant() async {
    if (_base64Data.isEmpty) {
      setState(() => _plantError = 'Silakan ambil foto dari kamera atau pilih gambar terlebih dahulu.');
      return;
    }

    final app = context.read<AppState>();
    setState(() {
      _analyzingPlant = true;
      _plantError = null;
      _plantAnalysis = null;
    });

    try {
      final res = await app.api.postJson('/api/ai/analyze-plant', {
        'base64': _base64Data,
        'mediaType': _mediaType,
        'plant_id': _linkedPlantId,
      });

      if (!mounted) return;
      final analysis = res?['analysis'] as Map?;
      if (analysis == null || analysis['is_plant'] != true) {
        setState(() {
          _plantError = analysis?['summary']?.toString() ?? 'Gambar tidak terdeteksi sebagai tanaman.';
        });
      } else {
        setState(() => _plantAnalysis = Map<String, dynamic>.from(analysis));
        if (res?['recommendation_created'] != null) {
          showAgriToast(context, 'Diagnosa tersimpan & rekomendasi greenhouse ditambahkan!');
        } else {
          showAgriToast(context, 'Analisis tanaman selesai!');
        }
      }
    } catch (e) {
      if (mounted) setState(() => _plantError = e.toString());
    } finally {
      if (mounted) setState(() => _analyzingPlant = false);
    }
  }

  Future<void> _pickSoilImage(ImageSource source) async {
    try {
      final picked = await _picker.pickImage(
        source: source,
        maxWidth: 1280,
        maxHeight: 1280,
        imageQuality: 85,
      );
      if (picked == null || !mounted) return;
      setState(() => _soilPhotoFile = File(picked.path));
    } catch (e) {
      if (mounted) showAgriToast(context, 'Gagal memilih foto tanah: $e', tone: AgriTone.rose);
    }
  }

  Future<void> _submitSoil() async {
    final app = context.read<AppState>();
    setState(() {
      _soilLoading = true;
      _soilError = null;
      _soilResult = null;
      _soilResultImagePath = null;
    });

    try {
      final fields = <String, String>{
        'soil_ph': _soilPh.toStringAsFixed(1),
        'soil_texture': _soilTexture,
        'soil_moisture_level': _soilMoisture,
        'drainage': _drainage,
        'sunlight_exposure': _sunlight,
        if (_soilNotesCtrl.text.trim().isNotEmpty) 'notes': _soilNotesCtrl.text.trim(),
      };

      final res = _soilPhotoFile != null
          ? await app.api.postMultipart(
              '/api/ai/recommend-soil-plants',
              fields: fields,
              filePaths: {'photo': _soilPhotoFile!.path},
            )
          : await app.api.postJson('/api/ai/recommend-soil-plants', {
              'soil_ph': double.parse(_soilPh.toStringAsFixed(1)),
              'soil_texture': _soilTexture,
              'soil_moisture_level': _soilMoisture,
              'drainage': _drainage,
              'sunlight_exposure': _sunlight,
              if (_soilNotesCtrl.text.trim().isNotEmpty) 'notes': _soilNotesCtrl.text.trim(),
            });

      if (!mounted) return;
      setState(() {
        _soilResult = res?['result'] is Map ? Map<String, dynamic>.from(res['result'] as Map) : null;
        _soilResultImagePath = res?['diagnosis']?['image_path']?.toString();
      });
      showAgriToast(context, 'Rekomendasi tanaman berdasarkan tanah siap!');
    } catch (e) {
      if (mounted) setState(() => _soilError = e.toString());
    } finally {
      if (mounted) setState(() => _soilLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();

    final tabs = [
      const AgriFilterOption<String>(value: 'plant', label: 'AI Camera', icon: Icons.camera_alt_outlined),
      const AgriFilterOption<String>(value: 'soil', label: 'Tanah Manual', icon: Icons.tune_rounded),
      if (app.isLoggedIn)
        const AgriFilterOption<String>(value: 'history', label: 'Riwayat', icon: Icons.history_rounded),
    ];

    final effectiveTab = (!app.isLoggedIn && _activeTab == 'history') ? 'plant' : _activeTab;

    return Scaffold(
      appBar: const AgriGlassAppBar(title: 'AI Camera & Tanah'),
      body: ListView(
        padding: EdgeInsets.fromLTRB(16, 14, 16, AgriLayout.bottomNavInset(context)),
        children: [
          AgriCard(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Diagnosa Tanaman',
                  style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: AppColors.heading),
                ),
                const SizedBox(height: 10),
                const Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: AgriMiniFeatureTile(
                        icon: Icons.camera_alt_outlined,
                        title: 'AI Camera',
                        subtitle: 'Cek kondisi daun',
                        tone: AgriTone.green,
                      ),
                    ),
                    SizedBox(width: 8),
                    Expanded(
                      child: AgriMiniFeatureTile(
                        icon: Icons.tune_rounded,
                        title: 'Tanah Manual',
                        subtitle: 'Rekomendasi tanam',
                        tone: AgriTone.sky,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                AgriFilterChips<String>(
                  value: effectiveTab,
                  onChanged: (val) {
                    setState(() => _activeTab = val);
                    if (val == 'history') _loadHistory();
                  },
                  options: tabs,
                ),
              ],
            ),
          ),

          const SizedBox(height: 14),

          if (effectiveTab == 'plant') _buildPlantVisionTab(app),
          if (effectiveTab == 'soil') _buildSoilTab(),
          if (effectiveTab == 'history') _buildHistoryTab(),
        ],
      ),
    );
  }

  Widget _buildPlantVisionTab(AppState app) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AgriCard(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              if (_plantImageFile != null)
                Stack(
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(16),
                      child: Image.file(
                        _plantImageFile!,
                        height: 220,
                        width: double.infinity,
                        fit: BoxFit.cover,
                      ),
                    ),
                    Positioned(
                      top: 8,
                      right: 8,
                      child: InkWell(
                        onTap: () => setState(() {
                          _plantImageFile = null;
                          _base64Data = '';
                          _plantAnalysis = null;
                          _plantError = null;
                        }),
                        child: Container(
                          padding: const EdgeInsets.all(7),
                          decoration: const BoxDecoration(
                            color: Colors.white,
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(Icons.close_rounded, color: AppColors.roseText, size: 18),
                        ),
                      ),
                    ),
                  ],
                )
              else
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(vertical: 28, horizontal: 16),
                  decoration: BoxDecoration(
                    color: AppColors.background,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: AppColors.primarySoftBorder),
                  ),
                  child: Column(
                    children: [
                      Container(
                        width: 60,
                        height: 60,
                        decoration: BoxDecoration(
                          color: AppColors.primarySoft,
                          borderRadius: BorderRadius.circular(18),
                        ),
                        child: const Icon(Icons.eco_rounded, color: AppColors.primary, size: 32),
                      ),
                      const SizedBox(height: 10),
                      const Text(
                        'Ambil foto daun/tanaman',
                        style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600, color: AppColors.heading),
                      ),
                    ],
                  ),
                ),

              if (app.isVerifiedSeller && _userPlants.isNotEmpty) ...[
                const SizedBox(height: 12),
                DropdownButtonFormField<int?>(
                  initialValue: _userPlants.any((p) => p['id'] == _linkedPlantId) ? _linkedPlantId : null,
                  isExpanded: true,
                  decoration: const InputDecoration(
                    labelText: 'Tanaman Greenhouse (Opsional)',
                  ),
                  items: [
                    const DropdownMenuItem<int?>(value: null, child: Text('-- Tanpa Tautan --')),
                    ..._userPlants.map(
                      (p) => DropdownMenuItem<int?>(
                        value: p['id'] as int,
                        child: Text(p['label'].toString(), overflow: TextOverflow.ellipsis),
                      ),
                    ),
                  ],
                  onChanged: (v) => setState(() => _linkedPlantId = v),
                ),
              ],

              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () => _pickPlantImage(ImageSource.camera),
                      icon: const Icon(Icons.camera_alt_outlined, size: 18, color: AppColors.primary),
                      label: const Text('Kamera'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () => _pickPlantImage(ImageSource.gallery),
                      icon: const Icon(Icons.photo_library_outlined, size: 18, color: AppColors.primary),
                      label: const Text('Galeri'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: (_analyzingPlant || _base64Data.isEmpty) ? null : _analyzePlant,
                  icon: const Icon(Icons.auto_awesome_rounded, size: 18),
                  label: Text(_analyzingPlant ? 'Menganalisis...' : 'Mulai Analisis'),
                ),
              ),
            ],
          ),
        ),

        if (_plantError != null) ...[
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppColors.roseBg,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppColors.roseBorder),
            ),
            child: Row(
              children: [
                const Icon(Icons.warning_amber_rounded, color: AppColors.roseText),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    _plantError!,
                    style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: AppColors.roseText),
                  ),
                ),
              ],
            ),
          ),
        ],

        if (_plantAnalysis != null) ...[
          const SizedBox(height: 14),
          _PlantAnalysisCards(analysis: _plantAnalysis!),
        ],
      ],
    );
  }

  Widget _buildSoilTab() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AgriCard(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Expanded(
                    child: Text(
                      'pH Tanah',
                      style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: AppColors.textSecondary),
                    ),
                  ),
                  Text(
                    _soilPh.toStringAsFixed(1),
                    style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: AppColors.primary),
                  ),
                ],
              ),
              Slider(
                value: _soilPh,
                min: 3.5,
                max: 9.0,
                divisions: 55,
                activeColor: AppColors.primary,
                onChanged: (v) => setState(() => _soilPh = v),
              ),
              const Row(
                children: [
                  Expanded(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Text('Asam (3.5)', style: TextStyle(fontSize: 10.5, color: AppColors.textSecondary)),
                    ),
                  ),
                  SizedBox(width: 6),
                  Expanded(
                    flex: 2,
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.center,
                      child: Text('Netral (6.5–7.0)', style: TextStyle(fontSize: 10.5, color: AppColors.textSecondary)),
                    ),
                  ),
                  SizedBox(width: 6),
                  Expanded(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerRight,
                      child: Text('Basa (9.0)', style: TextStyle(fontSize: 10.5, color: AppColors.textSecondary)),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              DropdownButtonFormField<String>(
                initialValue: _soilTexture,
                isExpanded: true,
                decoration: const InputDecoration(labelText: 'Tekstur Tanah / Media'),
                items: _textureLabels.entries
                    .map((e) => DropdownMenuItem(value: e.key, child: Text(e.value)))
                    .toList(),
                onChanged: (v) => setState(() => _soilTexture = v ?? 'lempung'),
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                initialValue: _soilMoisture,
                isExpanded: true,
                decoration: const InputDecoration(labelText: 'Kelembapan Media'),
                items: _moistureLabels.entries
                    .map((e) => DropdownMenuItem(value: e.key, child: Text(e.value)))
                    .toList(),
                onChanged: (v) => setState(() => _soilMoisture = v ?? 'lembap'),
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                initialValue: _drainage,
                isExpanded: true,
                decoration: const InputDecoration(labelText: 'Drainase'),
                items: _drainageLabels.entries
                    .map((e) => DropdownMenuItem(value: e.key, child: Text(e.value)))
                    .toList(),
                onChanged: (v) => setState(() => _drainage = v ?? 'baik'),
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                initialValue: _sunlight,
                isExpanded: true,
                decoration: const InputDecoration(labelText: 'Paparan Cahaya'),
                items: _sunlightLabels.entries
                    .map((e) => DropdownMenuItem(value: e.key, child: Text(e.value)))
                    .toList(),
                onChanged: (v) => setState(() => _sunlight = v ?? 'penuh'),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _soilNotesCtrl,
                decoration: const InputDecoration(
                  labelText: 'Catatan Tambahan (Opsional)',
                  hintText: 'Mis. polybag ukuran 30cm...',
                ),
              ),
              const SizedBox(height: 14),
              const Text(
                'Foto Tanah (Opsional)',
                style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.textSecondary),
              ),
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.background,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: AppColors.border),
                ),
                child: Column(
                  children: [
                    if (_soilPhotoFile != null)
                      Stack(
                        children: [
                          ClipRRect(
                            borderRadius: BorderRadius.circular(12),
                            child: Image.file(
                              _soilPhotoFile!,
                              height: 130,
                              width: double.infinity,
                              fit: BoxFit.cover,
                            ),
                          ),
                          Positioned(
                            top: 6,
                            right: 6,
                            child: InkWell(
                              onTap: () => setState(() => _soilPhotoFile = null),
                              child: Container(
                                padding: const EdgeInsets.all(5),
                                decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
                                child: const Icon(Icons.close_rounded, color: AppColors.roseText, size: 16),
                              ),
                            ),
                          ),
                        ],
                      ),
                    if (_soilPhotoFile != null) const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: () => _pickSoilImage(ImageSource.camera),
                            icon: const Icon(Icons.camera_alt_outlined, size: 17, color: AppColors.primary),
                            label: const FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Text('Foto Tanah', style: TextStyle(fontSize: 12.5)),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: () => _pickSoilImage(ImageSource.gallery),
                            icon: const Icon(Icons.upload_file_outlined, size: 17, color: AppColors.primary),
                            label: const FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Text('Pilih File', style: TextStyle(fontSize: 12.5)),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: _soilLoading ? null : _submitSoil,
                  child: Text(_soilLoading ? 'Menganalisis...' : 'Analisis Kondisi Tanah'),
                ),
              ),
            ],
          ),
        ),
        if (_soilError != null) ...[
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppColors.roseBg,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppColors.roseBorder),
            ),
            child: Text(
              _soilError!,
              style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: AppColors.roseText),
            ),
          ),
        ],
        if (_soilResult != null) ...[
          const SizedBox(height: 14),
          _SoilResultCards(
            result: _soilResult!,
            imagePath: _soilResultImagePath,
          ),
        ],
      ],
    );
  }

  Widget _buildHistoryTab() {
    if (_historyLoading) {
      return const Column(
        children: [
          AgriSkeletonBox(height: 92),
          SizedBox(height: 10),
          AgriSkeletonBox(height: 92),
        ],
      );
    }

    if (_history.isEmpty) {
      return const AgriEmptyState(
        icon: Icons.history_rounded,
        title: 'Belum ada riwayat diagnosa AI',
        description: 'Hasil analisis foto tanaman atau rekomendasi tanah Anda akan tersimpan otomatis di sini.',
      );
    }

    return Column(
      children: _history.map((item) {
        final id = (item['id'] as num?)?.toInt() ?? 0;
        final isOpen = _openHistoryIds.contains(id);
        final isSoil = item['mode'] == 'soil_manual';
        final parsed = Map<String, dynamic>.from(
          (item['parsed_result'] as Map?) ?? (item['result_details'] as Map?) ?? {},
        );
        final payload = item['input_payload'] is Map
            ? Map<String, dynamic>.from(item['input_payload'] as Map)
            : null;
        final summaryPreview = isSoil
            ? (parsed['soil_summary']?.toString() ?? item['summary']?.toString() ?? '')
            : (item['disease_indication']?.toString() ?? parsed['summary']?.toString() ?? '');
        final title = isSoil
            ? 'Tanah pH ${payload?['soil_ph'] ?? '-'} (${_textureLabels[payload?['soil_texture']] ?? payload?['soil_texture'] ?? '-'})'
            : '${item['identified_plant'] ?? 'Tanaman'} — ${item['leaf_condition'] ?? 'Hasil Analisis'}';

        return Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: AgriCard(
            child: Column(
              children: [
                InkWell(
                  borderRadius: BorderRadius.circular(18),
                  onTap: () {
                    setState(() {
                      if (isOpen) {
                        _openHistoryIds.remove(id);
                      } else {
                        _openHistoryIds.add(id);
                      }
                    });
                  },
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            if ((item['image_path']?.toString() ?? '').isNotEmpty) ...[
                              AgriNetworkImage(
                                urlOrPath: item['image_path']?.toString(),
                                width: 64,
                                height: 64,
                                borderRadius: BorderRadius.circular(12),
                              ),
                              const SizedBox(width: 12),
                            ],
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Wrap(
                                    spacing: 6,
                                    runSpacing: 4,
                                    children: [
                                      AgriStatusBadge(
                                        label: isSoil ? 'Tanah Manual' : 'AI Camera',
                                        tone: AgriTone.green,
                                      ),
                                      if (item['plant'] is Map)
                                        AgriStatusBadge(
                                          label: 'GH: ${item['plant']['name']}',
                                          tone: AgriTone.sky,
                                        ),
                                    ],
                                  ),
                                  const SizedBox(height: 6),
                                  Text(
                                    title,
                                    style: const TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w700,
                                      color: AppColors.heading,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    AppConfig.formatDateTime(item['created_at']?.toString()),
                                    style: const TextStyle(fontSize: 11, color: AppColors.textSecondary),
                                  ),
                                ],
                              ),
                            ),
                            Icon(
                              isOpen ? Icons.keyboard_arrow_up_rounded : Icons.keyboard_arrow_down_rounded,
                              color: AppColors.primary,
                            ),
                          ],
                        ),
                        if (summaryPreview.isNotEmpty && isOpen) ...[
                          const SizedBox(height: 8),
                          Text(
                            summaryPreview,
                            style: const TextStyle(fontSize: 12, color: AppColors.textSecondary, height: 1.4),
                          ),
                        ] else if (summaryPreview.isNotEmpty) ...[
                          const SizedBox(height: 6),
                          const Text(
                            'Ketuk untuk lihat detail',
                            style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600, color: AppColors.primary),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
                AnimatedCrossFade(
                  firstChild: const SizedBox.shrink(),
                  secondChild: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.fromLTRB(14, 14, 14, 16),
                    decoration: const BoxDecoration(
                      color: AppColors.background,
                      border: Border(top: BorderSide(color: AppColors.border)),
                      borderRadius: BorderRadius.vertical(bottom: Radius.circular(18)),
                    ),
                    child: isSoil
                        ? _SoilResultCards(
                            result: {
                              'soil_summary': parsed['soil_summary'] ?? item['summary'] ?? '',
                              'recommended_plants':
                                  parsed['recommended_plants'] ?? item['recommendations'] ?? [],
                              'soil_improvement_tips': parsed['soil_improvement_tips'] ?? [],
                            },
                            inputPayload: payload,
                            imagePath: item['image_path']?.toString(),
                          )
                        : _PlantAnalysisCards(
                            analysis: {
                              'plant_name': parsed['plant_name'] ?? item['identified_plant'] ?? '-',
                              'leaf_condition': parsed['leaf_condition'] ?? item['leaf_condition'] ?? '-',
                              'disease_indication':
                                  parsed['disease_indication'] ?? item['disease_indication'] ?? '-',
                              'nutrient_deficiency':
                                  parsed['nutrient_deficiency'] ?? item['nutrient_deficiency'] ?? '-',
                              'handling_recommendations':
                                  parsed['handling_recommendations'] ?? item['recommendations'] ?? [],
                              'summary': parsed['summary'] ?? item['summary'] ?? '',
                            },
                          ),
                  ),
                  crossFadeState: isOpen ? CrossFadeState.showSecond : CrossFadeState.showFirst,
                  duration: const Duration(milliseconds: 220),
                ),
              ],
            ),
          ),
        );
      }).toList(),
    );
  }
}

class _PlantAnalysisCards extends StatelessWidget {
  final Map<String, dynamic> analysis;

  const _PlantAnalysisCards({required this.analysis});

  @override
  Widget build(BuildContext context) {
    final steps = (analysis['handling_recommendations'] as List? ?? []).map((e) => e.toString()).toList();
    final summary = analysis['summary']?.toString() ?? '';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _InfoBox(
          icon: Icons.eco_rounded,
          label: 'Identifikasi Tanaman',
          value: analysis['plant_name']?.toString() ?? '-',
          tone: AgriTone.green,
          largeValue: true,
        ),
        const SizedBox(height: 10),
        _InfoBox(
          icon: Icons.spa_outlined,
          label: 'Kondisi Daun',
          value: analysis['leaf_condition']?.toString() ?? '-',
          tone: AgriTone.teal,
          largeValue: true,
        ),
        const SizedBox(height: 10),
        _InfoBox(
          icon: Icons.bug_report_outlined,
          label: 'Indikasi Penyakit / Hama',
          value: analysis['disease_indication']?.toString() ?? '-',
          tone: AgriTone.amber,
        ),
        const SizedBox(height: 10),
        _InfoBox(
          icon: Icons.science_outlined,
          label: 'Gejala Kekurangan Nutrisi',
          value: analysis['nutrient_deficiency']?.toString() ?? '-',
          tone: AgriTone.sky,
        ),
        const SizedBox(height: 10),
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: AppColors.primarySoft.withValues(alpha: 0.55),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.primarySoftBorder),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Row(
                children: [
                  Icon(Icons.check_circle_outline, color: AppColors.primary, size: 18),
                  SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Rekomendasi Penanganan',
                      style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: AppColors.primary),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              if (steps.isEmpty)
                const Text('Tidak ada langkah tambahan.', style: TextStyle(fontSize: 12.5))
              else
                ...List.generate(steps.length, (i) {
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 7),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          width: 20,
                          height: 20,
                          alignment: Alignment.center,
                          decoration: const BoxDecoration(
                            color: AppColors.primary,
                            shape: BoxShape.circle,
                          ),
                          child: Text(
                            '${i + 1}',
                            style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w700),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            steps[i],
                            style: const TextStyle(fontSize: 12.5, color: AppColors.heading, height: 1.4),
                          ),
                        ),
                      ],
                    ),
                  );
                }),
              if (summary.isNotEmpty) ...[
                const Divider(height: 16),
                Text(
                  summary,
                  style: const TextStyle(fontSize: 12, color: AppColors.textSecondary, height: 1.45),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class _SoilResultCards extends StatelessWidget {
  final Map<String, dynamic> result;
  final Map<String, dynamic>? inputPayload;
  final String? imagePath;

  const _SoilResultCards({
    required this.result,
    this.inputPayload,
    this.imagePath,
  });

  @override
  Widget build(BuildContext context) {
    final plants = (result['recommended_plants'] as List? ?? [])
        .map((e) => Map<String, dynamic>.from(e as Map))
        .toList();
    final tips = (result['soil_improvement_tips'] as List? ?? []).map((e) => e.toString()).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if ((imagePath != null && imagePath!.isNotEmpty) || inputPayload != null) ...[
          AgriCard(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (imagePath != null && imagePath!.isNotEmpty) ...[
                  AgriNetworkImage(
                    urlOrPath: imagePath,
                    height: 160,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  if (inputPayload != null) const SizedBox(height: 12),
                ],
                if (inputPayload != null) ...[
                  const Text(
                    'PARAMETER TANAH',
                    style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700, color: AppColors.textSecondary),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      AgriStatusBadge(label: 'pH ${inputPayload!['soil_ph'] ?? '-'}', tone: AgriTone.green),
                      AgriStatusBadge(
                        label: 'Tekstur: ${_textureLabels[inputPayload!['soil_texture']] ?? inputPayload!['soil_texture'] ?? '-'}',
                        tone: AgriTone.slate,
                      ),
                      AgriStatusBadge(
                        label: 'Kelembapan: ${inputPayload!['soil_moisture_level'] ?? '-'}',
                        tone: AgriTone.sky,
                      ),
                      AgriStatusBadge(
                        label: 'Drainase: ${inputPayload!['drainage'] ?? '-'}',
                        tone: AgriTone.teal,
                      ),
                      AgriStatusBadge(
                        label: 'Cahaya: ${inputPayload!['sunlight_exposure'] ?? '-'}',
                        tone: AgriTone.amber,
                      ),
                    ],
                  ),
                  if ((inputPayload!['notes']?.toString() ?? '').isNotEmpty) ...[
                    const SizedBox(height: 8),
                    Text(
                      'Catatan: ${inputPayload!['notes']}',
                      style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
                    ),
                  ],
                ],
              ],
            ),
          ),
          const SizedBox(height: 10),
        ],
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: AppColors.primarySoft.withValues(alpha: 0.55),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.primarySoftBorder),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'EVALUASI KONDISI TANAH',
                style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: AppColors.primary),
              ),
              const SizedBox(height: 6),
              Text(
                result['soil_summary']?.toString() ?? '-',
                style: const TextStyle(fontSize: 13, color: AppColors.heading, height: 1.5),
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        ...plants.map((p) => Padding(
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
                        Text(
                          p['name']?.toString() ?? '-',
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            color: AppColors.heading,
                          ),
                        ),
                        AgriStatusBadge(label: p['suitability']?.toString() ?? 'Cocok', tone: AgriTone.green),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      p['reason']?.toString() ?? '',
                      style: const TextStyle(fontSize: 12, color: AppColors.textSecondary, height: 1.45),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Tips Media: ${p['media_tips'] ?? '-'}',
                      style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.primary),
                    ),
                  ],
                ),
              ),
            )),
        if (tips.isNotEmpty)
          AgriCard(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Tips Perbaikan Media Tanam',
                  style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700, color: AppColors.heading),
                ),
                const SizedBox(height: 8),
                ...tips.asMap().entries.map((entry) => Container(
                      margin: const EdgeInsets.only(bottom: 8),
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: AppColors.background,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: AppColors.border),
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            width: 22,
                            height: 22,
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: AppColors.primarySoft,
                              borderRadius: BorderRadius.circular(7),
                            ),
                            child: Text(
                              '${entry.key + 1}',
                              style: const TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                color: AppColors.primary,
                              ),
                            ),
                          ),
                          const SizedBox(width: 9),
                          Expanded(
                            child: Text(
                              entry.value,
                              style: const TextStyle(fontSize: 12, color: AppColors.heading, height: 1.4),
                            ),
                          ),
                        ],
                      ),
                    )),
              ],
            ),
          ),
      ],
    );
  }
}

class _InfoBox extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final AgriTone tone;
  final bool largeValue;

  const _InfoBox({
    required this.icon,
    required this.label,
    required this.value,
    required this.tone,
    this.largeValue = false,
  });

  @override
  Widget build(BuildContext context) {
    final (_, fg, _) = toneColors(tone);
    return AgriCard(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 16, color: fg),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  label.toUpperCase(),
                  style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: fg),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            value,
            style: TextStyle(
              fontSize: largeValue ? 16 : 13,
              fontWeight: largeValue ? FontWeight.w700 : FontWeight.w500,
              color: AppColors.heading,
              height: 1.45,
            ),
          ),
        ],
      ),
    );
  }
}

