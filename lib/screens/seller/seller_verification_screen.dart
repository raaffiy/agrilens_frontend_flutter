import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import '../../state/app_state.dart';
import '../../theme/app_theme.dart';
import '../../widgets/agri_widgets.dart';

class SellerVerificationScreen extends StatefulWidget {
  const SellerVerificationScreen({super.key});

  @override
  State<SellerVerificationScreen> createState() => _SellerVerificationScreenState();
}

class _SellerVerificationScreenState extends State<SellerVerificationScreen> {
  final ImagePicker _picker = ImagePicker();
  bool _refreshing = false;
  bool _submitting = false;
  File? _logoFile;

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
    _syncApplication();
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

  Future<void> _syncApplication() async {
    final app = context.read<AppState>();
    setState(() => _refreshing = true);
    try {
      final res = await app.api.get('/api/seller/application');
      if (res is Map && res['user'] is Map) {
        final u = Map<String, dynamic>.from(res['user'] as Map);
        await app.updateUser(u);
        if (!mounted) return;
        final p = u['seller_profile'];
        _namaCtrl.text = u['nama']?.toString() ?? '';
        _phoneCtrl.text = u['phone']?.toString() ?? p?['phone']?.toString() ?? '';
        _storeCtrl.text = p?['store_name']?.toString() ?? '';
        _addressCtrl.text = p?['address']?.toString() ?? '';
        _bioCtrl.text = p?['bio']?.toString() ?? '';
      }
    } catch (_) {} finally {
      if (mounted) setState(() => _refreshing = false);
    }
  }

  Future<void> _resubmit() async {
    if (_namaCtrl.text.trim().isEmpty ||
        _phoneCtrl.text.trim().isEmpty ||
        _storeCtrl.text.trim().isEmpty ||
        _addressCtrl.text.trim().isEmpty ||
        _bioCtrl.text.trim().isEmpty) {
      showAgriToast(context, 'Seluruh data wajib pengajuan Seller harus diisi.', tone: AgriTone.amber);
      return;
    }

    final app = context.read<AppState>();
    setState(() => _submitting = true);
    try {
      final res = await app.api.postMultipart(
        '/api/seller/application',
        fields: {
          'nama': _namaCtrl.text.trim(),
          'phone': _phoneCtrl.text.trim(),
          'store_name': _storeCtrl.text.trim(),
          'address': _addressCtrl.text.trim(),
          'bio': _bioCtrl.text.trim(),
        },
        filePaths: _logoFile != null ? {'logo': _logoFile!.path} : null,
      );
      if (res is Map && res['user'] is Map) {
        await app.updateUser(Map<String, dynamic>.from(res['user'] as Map));
      }
      if (!mounted) return;
      setState(() => _logoFile = null);
      showAgriToast(context, 'Pengajuan ulang berhasil dikirim dan menunggu verifikasi Admin.');
    } catch (e) {
      if (mounted) showAgriToast(context, e.toString(), tone: AgriTone.rose);
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    final profile = app.user?['seller_profile'];
    final status = profile?['verification_status']?.toString() ?? 'pending';
    final isRejected = status == 'rejected';

    return Scaffold(
      appBar: AgriGlassAppBar(
        title: 'Verifikasi Akun Seller',
        actions: [
          IconButton(
            onPressed: _refreshing ? null : _syncApplication,
            icon: _refreshing
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.primary),
                  )
                : const Icon(Icons.refresh_rounded),
            tooltip: 'Periksa Status',
          ),
          IconButton(
            onPressed: () => app.logoutAuth(),
            icon: const Icon(Icons.logout_rounded, color: AppColors.roseText),
            tooltip: 'Keluar',
          ),
        ],
      ),
      body: RefreshIndicator(
        color: AppColors.primary,
        onRefresh: _syncApplication,
        child: ListView(
          padding: EdgeInsets.fromLTRB(16, 14, 16, AgriLayout.bottomNavInset(context)),
          children: [
            AgriCard(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  AgriStatusBadge(
                    label: isRejected ? 'Ditolak' : 'Menunggu Verifikasi',
                    tone: isRejected ? AgriTone.rose : AgriTone.amber,
                    icon: isRejected ? Icons.cancel_outlined : Icons.schedule_rounded,
                  ),
                  const SizedBox(height: 10),
                  Text(
                    isRejected ? 'Perbaiki Pengajuan' : 'Sedang Diperiksa',
                    style: const TextStyle(fontSize: 17.5, fontWeight: FontWeight.w700, color: AppColors.heading),
                  ),
                  const SizedBox(height: 10),
                  AgriInfoBanner(
                    icon: isRejected ? Icons.edit_note_rounded : Icons.lock_clock_outlined,
                    tone: isRejected ? AgriTone.rose : AgriTone.amber,
                    title: isRejected ? 'Perlu Revisi' : 'Dalam Antrean',
                    subtitle: isRejected
                        ? 'Perbaiki data lalu kirim ulang.'
                        : 'Aktif setelah disetujui Admin.',
                  ),
                  if (isRejected && (profile?['rejection_reason']?.toString() ?? '').isNotEmpty) ...[
                    const SizedBox(height: 12),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: AppColors.roseBg,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: AppColors.roseBorder),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'ALASAN PENOLAKAN ADMIN',
                            style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700, color: AppColors.roseText),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            profile['rejection_reason'].toString(),
                            style: const TextStyle(fontSize: 13, color: AppColors.roseText),
                          ),
                        ],
                      ),
                    ),
                  ],
                  const SizedBox(height: 14),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppColors.background,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: Row(
                      children: [
                        if ((profile?['logo']?.toString() ?? '').isNotEmpty)
                          AgriNetworkImage(
                            urlOrPath: profile['logo'].toString(),
                            width: 58,
                            height: 58,
                            borderRadius: BorderRadius.circular(12),
                          )
                        else
                          Container(
                            width: 58,
                            height: 58,
                            decoration: BoxDecoration(
                              color: AppColors.primarySoft,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: const Icon(Icons.storefront_rounded, color: AppColors.primary),
                          ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                profile?['store_name']?.toString() ?? '-',
                                style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w700, color: AppColors.heading),
                              ),
                              Text(
                                '${app.user?['nama'] ?? ''} • ${app.user?['email'] ?? ''}',
                                style: const TextStyle(fontSize: 11.5, color: AppColors.textSecondary),
                              ),
                              if ((profile?['address']?.toString() ?? '').isNotEmpty)
                                Text(
                                  profile['address'].toString(),
                                  style: const TextStyle(fontSize: 11.5, color: AppColors.textSecondary),
                                ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            if (isRejected) ...[
              const SizedBox(height: 14),
              AgriCard(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Text(
                      'Perbaiki & Ajukan Ulang Akun Seller',
                      style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.w700, color: AppColors.heading),
                    ),
                    const SizedBox(height: 12),
                    TextField(controller: _namaCtrl, decoration: const InputDecoration(labelText: 'Nama Lengkap')),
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
                    const SizedBox(height: 10),
                    OutlinedButton.icon(
                      onPressed: () async {
                        final picked = await _picker.pickImage(source: ImageSource.gallery, maxWidth: 1024, imageQuality: 85);
                        if (picked != null && mounted) setState(() => _logoFile = File(picked.path));
                      },
                      icon: const Icon(Icons.image_outlined, color: AppColors.primary),
                      label: Text(_logoFile != null ? 'Logo Baru Dipilih' : 'Ganti Logo Toko (Opsional)'),
                    ),
                    const SizedBox(height: 14),
                    ElevatedButton.icon(
                      onPressed: _submitting ? null : _resubmit,
                      icon: const Icon(Icons.send_rounded, size: 18),
                      label: Text(_submitting ? 'Mengirim Ulang...' : 'Kirim Ulang Pengajuan'),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

