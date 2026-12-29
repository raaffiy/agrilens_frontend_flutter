import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import '../../config/app_config.dart';
import '../../state/app_state.dart';
import '../../theme/app_theme.dart';
import '../../widgets/agri_widgets.dart';

class SellerProductsScreen extends StatefulWidget {
  const SellerProductsScreen({super.key});

  @override
  State<SellerProductsScreen> createState() => _SellerProductsScreenState();
}

class _SellerProductsScreenState extends State<SellerProductsScreen> {
  final ImagePicker _picker = ImagePicker();
  List<Map<String, dynamic>> _products = [];
  List<Map<String, dynamic>> _plants = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    final app = context.read<AppState>();
    setState(() => _loading = true);
    try {
      final results = await Future.wait([
        app.api.get('/api/seller/products'),
        app.api.get('/api/greenhouses?with_plants=1').catchError((_) => {'greenhouses': []}),
      ]);
      if (!mounted) return;
      final listP = (results[0]?['products'] as List? ?? [])
          .map((e) => Map<String, dynamic>.from(e as Map))
          .toList();
      final ghPlants = <Map<String, dynamic>>[];
      for (final g in (results[1]?['greenhouses'] as List? ?? [])) {
        for (final p in (g['plants'] as List? ?? [])) {
          ghPlants.add({
            'id': (p['id'] as num?)?.toInt() ?? 0,
            'label': '${g['name']} — ${p['name']}',
          });
        }
      }
      setState(() {
        _products = listP;
        _plants = ghPlants;
      });
    } catch (e) {
      if (mounted) showAgriToast(context, e.toString(), tone: AgriTone.rose);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _openForm({Map<String, dynamic>? editing}) {
    final nameCtrl = TextEditingController(text: editing?['name']?.toString() ?? '');
    String category = editing?['category']?.toString() ?? 'Bibit Sayuran';
    int? plantId = (editing?['greenhouse_plant_id'] as num?)?.toInt();
    final priceCtrl = TextEditingController(text: (editing?['price'] ?? 15000).toString());
    final stockCtrl = TextEditingController(text: (editing?['stock'] ?? 20).toString());
    final unitCtrl = TextEditingController(text: editing?['unit']?.toString() ?? 'pot');
    final descCtrl = TextEditingController(text: editing?['description']?.toString() ?? '');
    bool isActive = editing?['is_active'] != false;
    File? imageFile;
    bool saving = false;
    String? sheetError;

    const cats = ['Bibit Sayuran', 'Sayuran Segar', 'Tanaman Hias', 'Tanaman Buah', 'Media Tanam & Pupuk'];
    if (!cats.contains(category)) category = cats.first;

    showAgriFormSheet(
      context,
      title: editing != null ? 'Edit Produk' : 'Tambah Produk',
      subtitle: 'Isi detail produk tanaman',
      builder: (sheetCtx) => StatefulBuilder(
        builder: (_, setModalState) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AgriSheetErrorBanner(error: sheetError),
            TextField(
              controller: nameCtrl,
              decoration: const InputDecoration(
                labelText: 'Nama Tanaman *',
                hintText: 'Contoh: Selada Romaine Hidroponik',
              ),
            ),
            const SizedBox(height: 10),
            DropdownButtonFormField<String>(
              initialValue: category,
              isExpanded: true,
              decoration: const InputDecoration(labelText: 'Kategori'),
              items: cats.map((c) => DropdownMenuItem(value: c, child: Text(c))).toList(),
              onChanged: (v) => setModalState(() => category = v ?? cats.first),
            ),
            const SizedBox(height: 10),
            DropdownButtonFormField<int?>(
              initialValue: _plants.any((p) => p['id'] == plantId) ? plantId : null,
              isExpanded: true,
              decoration: const InputDecoration(labelText: 'Tanaman Greenhouse (Opsional)'),
              items: [
                const DropdownMenuItem<int?>(value: null, child: Text('-- Opsional --')),
                ..._plants.map((p) => DropdownMenuItem<int?>(
                      value: p['id'] as int,
                      child: Text(p['label'].toString(), overflow: TextOverflow.ellipsis),
                    )),
              ],
              onChanged: (v) => setModalState(() => plantId = v),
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
                Expanded(
                  child: TextField(
                    controller: unitCtrl,
                    decoration: const InputDecoration(labelText: 'Unit'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            OutlinedButton.icon(
              onPressed: () async {
                final picked = await _picker.pickImage(source: ImageSource.gallery, maxWidth: 1200, imageQuality: 85);
                if (picked != null) setModalState(() => imageFile = File(picked.path));
              },
              icon: const Icon(Icons.photo_library_outlined, color: AppColors.primary),
              label: Text(imageFile != null ? 'Foto Baru Terpilih' : 'Pilih Foto Produk (Opsional)'),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: descCtrl,
              maxLines: 3,
              decoration: const InputDecoration(labelText: 'Deskripsi Produk *'),
            ),
            const SizedBox(height: 8),
            SwitchListTile.adaptive(
              contentPadding: EdgeInsets.zero,
              title: const Text('Tampilkan di Marketplace', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
              value: isActive,
              activeThumbColor: AppColors.primary,
              onChanged: (v) => setModalState(() => isActive = v),
            ),
            const SizedBox(height: 12),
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
                        setModalState(() => sheetError = 'Harga produk harus berupa angka lebih dari 0.');
                        return;
                      }
                      if (parsedStock == null || parsedStock < 0) {
                        setModalState(() => sheetError = 'Stok produk harus berupa angka 0 atau lebih.');
                        return;
                      }
                      setModalState(() {
                        saving = true;
                        sheetError = null;
                      });
                      try {
                        final app = context.read<AppState>();
                        final fields = <String, String>{
                          'name': nameCtrl.text.trim(),
                          'category': category,
                          'description': descCtrl.text.trim(),
                          'price': '$parsedPrice',
                          'stock': '$parsedStock',
                          'unit': unitCtrl.text.trim().isEmpty ? 'pot' : unitCtrl.text.trim(),
                          'is_active': isActive ? '1' : '0',
                          if (plantId != null) 'greenhouse_plant_id': '$plantId',
                        };

                        await app.api.postMultipart(
                          editing != null ? '/api/seller/products/${editing['id']}' : '/api/seller/products',
                          methodOverride: editing != null ? 'PUT' : '',
                          fields: fields,
                          filePaths: imageFile != null ? {'image': imageFile!.path} : null,
                        );
                        app.notifyDataChanged();
                        if (!sheetCtx.mounted) return;
                        Navigator.of(sheetCtx).pop();
                        if (mounted) {
                          showAgriToast(context, editing != null ? 'Produk diperbarui!' : 'Produk ditambahkan!');
                          _loadData();
                        }
                      } catch (e) {
                        setModalState(() {
                          saving = false;
                          sheetError = e.toString();
                        });
                      }
                    },
              child: Text(saving ? 'Menyimpan...' : 'Simpan Produk'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _deleteProduct(int id) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Hapus Produk?'),
        content: const Text('Produk yang dihapus tidak dapat dikembalikan.'),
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
      await app.api.delete('/api/seller/products/$id');
      app.notifyDataChanged();
      if (!mounted) return;
      setState(() => _products.removeWhere((p) => (p['id'] as num?)?.toInt() == id));
      showAgriToast(context, 'Produk dihapus.', tone: AgriTone.sky);
    } catch (e) {
      if (mounted) showAgriToast(context, e.toString(), tone: AgriTone.rose);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AgriGlassAppBar(
        title: 'Produk Toko',
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 10),
            child: IconButton.filled(
              onPressed: () => _openForm(),
              style: IconButton.styleFrom(backgroundColor: AppColors.primary, foregroundColor: Colors.white),
              icon: const Icon(Icons.add_rounded),
              tooltip: 'Tambah Produk',
            ),
          ),
        ],
      ),
      body: RefreshIndicator(
        color: AppColors.primary,
        onRefresh: _loadData,
        child: _loading
            ? ListView(padding: const EdgeInsets.all(16), children: const [AgriSkeletonBox(height: 120)])
            : _products.isEmpty
                ? ListView(
                    padding: const EdgeInsets.all(16),
                    children: [
                      AgriEmptyState(
                        icon: Icons.inventory_2_outlined,
                        title: 'Belum ada produk di etalase',
                        description: 'Tambah tanaman siap jual atau hasil panen.',
                        action: ElevatedButton.icon(
                          onPressed: () => _openForm(),
                          icon: const Icon(Icons.add_rounded),
                          label: const Text('Tambah Produk Pertama'),
                        ),
                      ),
                    ],
                  )
                : ListView.builder(
                    padding: const EdgeInsets.fromLTRB(16, 14, 16, 28),
                    itemCount: _products.length,
                    itemBuilder: (_, i) {
                      final p = _products[i];
                      final active = p['is_active'] != false;
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: AgriCard(
                          padding: const EdgeInsets.all(12),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              AgriNetworkImage(
                                urlOrPath: p['image']?.toString(),
                                width: 84,
                                height: 92,
                                borderRadius: BorderRadius.circular(14),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Wrap(
                                      spacing: 6,
                                      runSpacing: 6,
                                      children: [
                                        AgriStatusBadge(
                                          label: p['category']?.toString() ?? '-',
                                          tone: AgriTone.slate,
                                        ),
                                        AgriStatusBadge(
                                          label: active ? 'Aktif' : 'Nonaktif',
                                          tone: active ? AgriTone.green : AgriTone.rose,
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 6),
                                    Text(
                                      p['name']?.toString() ?? '-',
                                      style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w700, color: AppColors.heading),
                                    ),
                                    if (p['greenhouse_plant'] is Map)
                                      Text(
                                        'Terkait: ${p['greenhouse_plant']['name']}',
                                        style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: AppColors.primary),
                                      ),
                                    const SizedBox(height: 4),
                                    Text(
                                      '${AppConfig.formatRupiah(p['price'] as num?)} • Stok: ${p['stock']} ${p['unit'] ?? 'pot'}',
                                      style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: AppColors.primary),
                                    ),
                                    const SizedBox(height: 8),
                                    Wrap(
                                      alignment: WrapAlignment.end,
                                      spacing: 8,
                                      runSpacing: 6,
                                      children: [
                                        OutlinedButton.icon(
                                          onPressed: () => _openForm(editing: p),
                                          style: OutlinedButton.styleFrom(
                                            minimumSize: const Size(0, 36),
                                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                                          ),
                                          icon: const Icon(Icons.edit_outlined, size: 15),
                                          label: const Text('Edit', style: TextStyle(fontSize: 12)),
                                        ),
                                        OutlinedButton.icon(
                                          onPressed: () => _deleteProduct((p['id'] as num).toInt()),
                                          style: OutlinedButton.styleFrom(
                                            foregroundColor: AppColors.roseText,
                                            side: const BorderSide(color: AppColors.roseBorder),
                                            minimumSize: const Size(0, 36),
                                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                                          ),
                                          icon: const Icon(Icons.delete_outline_rounded, size: 15),
                                          label: const Text('Hapus', style: TextStyle(fontSize: 12)),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
      ),
    );
  }
}

