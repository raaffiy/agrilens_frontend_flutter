import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../state/app_state.dart';
import '../../theme/app_theme.dart';
import '../../widgets/agri_widgets.dart';

void showChangePasswordSheet(BuildContext context) {
  final oldCtrl = TextEditingController();
  final newCtrl = TextEditingController();
  bool submitting = false;
  String? sheetError;

  showAgriFormSheet(
    context,
    title: 'Ubah Password',
    subtitle: 'Gunakan minimal 8 karakter untuk keamanan akun Anda',
    builder: (sheetCtx) => StatefulBuilder(
      builder: (_, setModalState) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AgriSheetErrorBanner(error: sheetError),
          TextField(
            controller: oldCtrl,
            obscureText: true,
            decoration: const InputDecoration(labelText: 'Password Lama'),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: newCtrl,
            obscureText: true,
            decoration: const InputDecoration(
              labelText: 'Password Baru',
              hintText: 'Minimal 8 karakter',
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
                          if (oldCtrl.text.isEmpty) {
                            setModalState(() => sheetError = 'Password lama wajib diisi.');
                            return;
                          }
                          if (newCtrl.text.length < 8) {
                            setModalState(() => sheetError = 'Password baru minimal 8 karakter.');
                            return;
                          }
                          setModalState(() {
                            submitting = true;
                            sheetError = null;
                          });
                          try {
                            await context.read<AppState>().api.postJson('/api/update-password', {
                              'old_password': oldCtrl.text,
                              'new_password': newCtrl.text,
                            });
                            if (!sheetCtx.mounted) return;
                            Navigator.of(sheetCtx).pop();
                            if (context.mounted) showAgriToast(context, 'Password berhasil diperbarui.');
                          } catch (e) {
                            setModalState(() {
                              submitting = false;
                              sheetError = e.toString();
                            });
                          }
                        },
                  child: Text(submitting ? 'Menyimpan...' : 'Simpan Password'),
                ),
              ),
            ],
          ),
        ],
      ),
    ),
  );
}

class AccountProfileScreen extends StatefulWidget {
  final String title;
  const AccountProfileScreen({super.key, this.title = 'Profil Akun'});

  @override
  State<AccountProfileScreen> createState() => _AccountProfileScreenState();
}

class _AccountProfileScreenState extends State<AccountProfileScreen> {
  late final TextEditingController _namaCtrl;
  late final TextEditingController _phoneCtrl;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final user = context.read<AppState>().user;
    _namaCtrl = TextEditingController(text: user?['nama']?.toString() ?? '');
    _phoneCtrl = TextEditingController(text: user?['phone']?.toString() ?? '');
  }

  @override
  void dispose() {
    _namaCtrl.dispose();
    _phoneCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_namaCtrl.text.trim().isEmpty) {
      showAgriToast(context, 'Nama lengkap wajib diisi.', tone: AgriTone.amber);
      return;
    }
    final app = context.read<AppState>();
    setState(() => _saving = true);
    try {
      final res = await app.api.postJson('/api/update-profile', {
        'nama': _namaCtrl.text.trim(),
        'phone': _phoneCtrl.text.trim(),
      });
      if (res is Map && res['user'] is Map) {
        await app.updateUser(Map<String, dynamic>.from(res['user'] as Map));
      }
      if (mounted) showAgriToast(context, 'Profil akun berhasil diperbarui.');
    } catch (e) {
      if (mounted) showAgriToast(context, e.toString(), tone: AgriTone.rose);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    final user = app.user;
    final initial = (user?['nama']?.toString() ?? 'U').isNotEmpty
        ? user!['nama'].toString()[0].toUpperCase()
        : 'U';

    return Scaffold(
      appBar: AgriGlassAppBar(title: widget.title),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 28),
        children: [
          AgriCard(
            padding: const EdgeInsets.all(20),
            child: Column(
              children: [
                Container(
                  width: 72,
                  height: 72,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: AppColors.primarySoft,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    initial,
                    style: const TextStyle(fontSize: 30, fontWeight: FontWeight.w700, color: AppColors.primary),
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  user?['nama']?.toString() ?? '-',
                  style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: AppColors.heading),
                ),
                const SizedBox(height: 2),
                Text(
                  user?['email']?.toString() ?? '-',
                  style: const TextStyle(fontSize: 12.5, color: AppColors.textSecondary),
                ),
                const SizedBox(height: 10),
                AgriStatusBadge(
                  label: 'Role: ${(user?['role'] ?? '-').toString().toUpperCase()}',
                  tone: AgriTone.green,
                  icon: Icons.verified_user_outlined,
                ),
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
                  'Informasi Akun & Keamanan',
                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: AppColors.heading),
                ),
                const SizedBox(height: 14),
                TextField(
                  controller: _namaCtrl,
                  decoration: const InputDecoration(labelText: 'Nama Lengkap'),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _phoneCtrl,
                  keyboardType: TextInputType.phone,
                  decoration: const InputDecoration(
                    labelText: 'Nomor HP / WhatsApp',
                    hintText: '0812xxxxxxxx',
                  ),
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

