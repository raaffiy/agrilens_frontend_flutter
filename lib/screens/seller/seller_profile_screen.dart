import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import '../../config/app_config.dart';
import '../../state/app_state.dart';
import '../../theme/app_theme.dart';
import '../../widgets/agri_widgets.dart';
import '../shared/account_profile_screen.dart';

class SellerProfileScreen extends StatefulWidget {
  const SellerProfileScreen({super.key});

  @override
  State<SellerProfileScreen> createState() => _SellerProfileScreenState();
}

class _SellerProfileScreenState extends State<SellerProfileScreen> {
  final ImagePicker _picker = ImagePicker();
  bool _loading = true;
  bool _saving = false;
  File? _logoFile;
  String _logoUrl = '';
  Set<String> _supportedGates = AppConfig.gateOptions.map((g) => g.code).toSet();

  late final TextEditingController _namaCtrl;
  late final TextEditingController _phoneCtrl;
  late final TextEditingController _storeCtrl;
  late final TextEditingController _addressCtrl;
  late final TextEditingController _bioCtrl;

  @override
  void initState() {
    super.initState();
    final user = context.read<AppState>().user;
    final p = user?['seller_profile'];
    _namaCtrl = TextEditingController(text: user?['nama']?.toString() ?? '');
    _phoneCtrl = TextEditingController(text: user?['phone']?.toString() ?? p?['phone']?.toString() ?? '');
    _storeCtrl = TextEditingController(text: p?['store_name']?.toString() ?? '');
    _addressCtrl = TextEditingController(text: p?['address']?.toString() ?? '');
    _bioCtrl = TextEditingController(text: p?['bio']?.toString() ?? '');
    _logoUrl = p?['logo']?.toString() ?? '';
    if (p?['supported_gates'] is List) {
      _supportedGates = (p['supported_gates'] as List).map((e) => e.toString()).toSet();
    }
    _fetchProfile();
  }

  @override
  void dispose() {
    _namaCtrl.dispose();
    _phoneCtrl.dispose();
    _storeCtrl.dispose();
    _addressCtrl.dispose();
    _bioCtrl.dispose();
    super.dispose();
  }

  Future<void> _fetchProfile() async {
    try {
      final res = await context.read<AppState>().api.get('/api/seller/profile');
      if (!mounted) return;
      final p = res?['seller_profile'];
      if (p is Map) {
        setState(() {
          if (_phoneCtrl.text.isEmpty) _phoneCtrl.text = p['phone']?.toString() ?? '';
          _storeCtrl.text = p['store_name']?.toString() ?? '';
          _addressCtrl.text = p['address']?.toString() ?? '';
          _bioCtrl.text = p['bio']?.toString() ?? '';
          _logoUrl = p['logo']?.toString() ?? '';
          if (p['supported_gates'] is List) {
            _supportedGates = (p['supported_gates'] as List).map((e) => e.toString()).toSet();
          }
        });
      }
    } catch (_) {} finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _save() async {
    if (_namaCtrl.text.trim().isEmpty ||
        _phoneCtrl.text.trim().isEmpty ||
        _storeCtrl.text.trim().isEmpty ||
        _addressCtrl.text.trim().isEmpty ||
        _bioCtrl.text.trim().isEmpty) {
      showAgriToast(context, 'Seluruh data pemilik dan toko wajib diisi.', tone: AgriTone.amber);
      return;
    }

    final app = context.read<AppState>();
    setState(() => _saving = true);
    try {
      final userRes = await app.api.postJson('/api/update-profile', {
        'nama': _namaCtrl.text.trim(),
        'phone': _phoneCtrl.text.trim(),
      });

      final storeRes = await app.api.postMultipart(
        '/api/seller/profile',
        methodOverride: 'PUT',
        fields: {
          'store_name': _storeCtrl.text.trim(),
          'phone': _phoneCtrl.text.trim(),
          'address': _addressCtrl.text.trim(),
          'bio': _bioCtrl.text.trim(),
        },
        listFields: _supportedGates.map((g) => MapEntry('supported_gates[]', g)).toList(),
        filePaths: _logoFile != null ? {'logo': _logoFile!.path} : null,
      );

      if (userRes is Map && userRes['user'] is Map) {
        final mergedUser = Map<String, dynamic>.from(userRes['user'] as Map);
        if (storeRes is Map && storeRes['seller_profile'] != null) {
          mergedUser['seller_profile'] = storeRes['seller_profile'];
        }
        await app.updateUser(mergedUser);
        if (mounted && storeRes?['seller_profile']?['logo'] != null) {
          setState(() {
            _logoUrl = storeRes['seller_profile']['logo'].toString();
            _logoFile = null;
          });
        }
      }
      if (mounted) {
        app.notifyDataChanged();
        setState(() {});
        showAgriToast(context, 'Profil akun & toko Seller berhasil disimpan.');
      }
    } catch (e) {
      if (mounted) showAgriToast(context, e.toString(), tone: AgriTone.rose);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    return Scaffold(
      appBar: const AgriGlassAppBar(title: 'Profil Akun & Toko'),
      body: _loading
          ? ListView(padding: const EdgeInsets.all(16), children: const [AgriSkeletonBox(height: 160)])
          : ListView(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 28),
              children: [
                AgriCard(
                  padding: const EdgeInsets.all(18),
                  child: Column(
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(18),
                        child: _logoFile != null
                            ? Image.file(_logoFile!, width: 84, height: 84, fit: BoxFit.cover)
                            : AgriNetworkImage(
                                urlOrPath: _logoUrl,
                                width: 84,
                                height: 84,
                                fallbackIcon: Icons.storefront_rounded,
                              ),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        _namaCtrl.text,
                        style: const TextStyle(fontSize: 16.5, fontWeight: FontWeight.w700, color: AppColors.heading),
                      ),
                      Text(
                        _storeCtrl.text,
                        style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.primary),
                      ),
                      Text(
                        app.user?['email']?.toString() ?? '-',
                        style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
                      ),
                      const SizedBox(height: 8),
                      const AgriStatusBadge(label: 'Seller Terverifikasi', tone: AgriTone.green),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                AgriCard(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const Text(
                        'Informasi Pemilik & Toko',
                        style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: AppColors.heading),
                      ),
                      const SizedBox(height: 12),
                      TextField(controller: _namaCtrl, decoration: const InputDecoration(labelText: 'Nama Lengkap Pemilik')),
                      const SizedBox(height: 10),
                      TextField(
                        controller: _phoneCtrl,
                        keyboardType: TextInputType.phone,
                        decoration: const InputDecoration(labelText: 'Nomor HP / WhatsApp'),
                      ),
                      const SizedBox(height: 10),
                      TextField(controller: _storeCtrl, decoration: const InputDecoration(labelText: 'Nama Toko')),
                      const SizedBox(height: 10),
                      TextField(controller: _addressCtrl, decoration: const InputDecoration(labelText: 'Alamat Greenhouse / Toko')),
                      const SizedBox(height: 10),
                      TextField(controller: _bioCtrl, maxLines: 3, decoration: const InputDecoration(labelText: 'Biografi / Deskripsi Toko')),
                      const SizedBox(height: 12),
                      OutlinedButton.icon(
                        onPressed: () async {
                          final picked = await _picker.pickImage(source: ImageSource.gallery, maxWidth: 1024, imageQuality: 85);
                          if (picked != null && mounted) setState(() => _logoFile = File(picked.path));
                        },
                        icon: const Icon(Icons.image_outlined, color: AppColors.primary),
                        label: const Text('Ubah Logo / Foto Toko'),
                      ),
                      const SizedBox(height: 16),
                      const Text(
                        'Titik COD Tersedia',
                        style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.textSecondary),
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: AppConfig.gateOptions.map((g) {
                          final selected = _supportedGates.contains(g.code);
                          return FilterChip(
                            selected: selected,
                            label: Text(g.label, style: const TextStyle(fontSize: 11.5)),
                            selectedColor: AppColors.primarySoft,
                            checkmarkColor: AppColors.primary,
                            onSelected: (val) {
                              setState(() {
                                if (val) {
                                  _supportedGates.add(g.code);
                                } else if (_supportedGates.length > 1) {
                                  _supportedGates.remove(g.code);
                                }
                              });
                            },
                          );
                        }).toList(),
                      ),
                      const SizedBox(height: 16),
                      ElevatedButton.icon(
                        onPressed: _saving ? null : _save,
                        icon: const Icon(Icons.save_outlined, size: 18),
                        label: Text(_saving ? 'Menyimpan...' : 'Simpan Profil'),
                      ),
                      const SizedBox(height: 10),
                      OutlinedButton.icon(
                        onPressed: () => showChangePasswordSheet(context),
                        icon: const Icon(Icons.lock_reset_rounded, size: 18),
                        label: const Text('Ubah Password'),
                      ),
                      const SizedBox(height: 10),
                      OutlinedButton.icon(
                        onPressed: () async {
                          await app.logoutAuth();
                          if (context.mounted && Navigator.of(context).canPop()) {
                            Navigator.of(context).pop();
                          }
                        },
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppColors.roseText,
                          side: const BorderSide(color: AppColors.roseBorder),
                        ),
                        icon: const Icon(Icons.logout_rounded, size: 18),
                        label: const Text('Keluar Akun'),
                      ),
                    ],
                  ),
                ),
              ],
            ),
    );
  }
}

