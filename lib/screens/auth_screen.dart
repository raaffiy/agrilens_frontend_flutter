import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';
import '../widgets/agri_widgets.dart';

class AuthScreen extends StatefulWidget {
  final bool redirectPopOnSuccess;

  const AuthScreen({super.key, this.redirectPopOnSuccess = false});

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  final ImagePicker _picker = ImagePicker();
  String _mode = 'login'; // 'login' | 'register'
  String _role = 'buyer'; // 'buyer' | 'seller'
  bool _showPassword = false;
  bool _submitting = false;
  String _error = '';

  final _namaCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  final _storeNameCtrl = TextEditingController();
  final _addressCtrl = TextEditingController();
  final _bioCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();
  File? _logoFile;

  @override
  void dispose() {
    _namaCtrl.dispose();
    _phoneCtrl.dispose();
    _storeNameCtrl.dispose();
    _addressCtrl.dispose();
    _bioCtrl.dispose();
    _emailCtrl.dispose();
    _passwordCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickLogo() async {
    final picked = await _picker.pickImage(
      source: ImageSource.gallery,
      maxWidth: 1024,
      maxHeight: 1024,
      imageQuality: 85,
    );
    if (picked != null && mounted) {
      setState(() => _logoFile = File(picked.path));
    }
  }

  Future<void> _submitLogin() async {
    setState(() => _error = '');
    final email = _emailCtrl.text.trim();
    if (email.isEmpty || !email.contains('@')) {
      setState(() => _error = 'Masukkan alamat email yang valid.');
      return;
    }
    if (_passwordCtrl.text.length < 8) {
      setState(() => _error = 'Password minimal 8 karakter.');
      return;
    }

    final app = context.read<AppState>();
    setState(() => _submitting = true);
    try {
      final res = await app.api.postJson('/api/login', {
        'email': email,
        'password': _passwordCtrl.text,
      });

      if (res is! Map || res['token'] == null || res['user'] is! Map) {
        throw Exception('Respons login tidak valid.');
      }

      await app.loginAuth(
        res['token'].toString(),
        Map<String, dynamic>.from(res['user'] as Map),
      );
      if (!mounted) return;
      showAgriToast(context, 'Selamat datang kembali, ${app.user?['nama']}!');
      if (widget.redirectPopOnSuccess) {
        Navigator.of(context).pop();
      }
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  Future<void> _submitRegister() async {
    setState(() => _error = '');
    final nama = _namaCtrl.text.trim();
    final email = _emailCtrl.text.trim();
    if (nama.isEmpty) {
      setState(() => _error = 'Nama lengkap wajib diisi.');
      return;
    }
    if (email.isEmpty || !email.contains('@')) {
      setState(() => _error = 'Masukkan alamat email yang valid.');
      return;
    }
    if (_passwordCtrl.text.length < 8) {
      setState(() => _error = 'Password minimal 8 karakter.');
      return;
    }

    if (_role == 'seller') {
      if (_phoneCtrl.text.trim().isEmpty ||
          _storeNameCtrl.text.trim().isEmpty ||
          _addressCtrl.text.trim().isEmpty ||
          _bioCtrl.text.trim().isEmpty) {
        setState(() => _error = 'Seluruh data wajib pendaftaran akun Seller harus diisi.');
        return;
      }
      if (_logoFile == null) {
        setState(() => _error = 'Logo / foto toko wajib diunggah untuk pengajuan akun Seller.');
        return;
      }
    }

    final app = context.read<AppState>();
    setState(() => _submitting = true);
    try {
      dynamic res;
      if (_role == 'seller') {
        res = await app.api.postMultipart(
          '/api/register',
          fields: {
            'nama': nama,
            'email': email,
            'password': _passwordCtrl.text,
            'role': 'seller',
            'phone': _phoneCtrl.text.trim(),
            'store_name': _storeNameCtrl.text.trim(),
            'address': _addressCtrl.text.trim(),
            'bio': _bioCtrl.text.trim(),
          },
          filePaths: {'logo': _logoFile!.path},
        );
      } else {
        res = await app.api.postJson('/api/register', {
          'nama': nama,
          'email': email,
          'password': _passwordCtrl.text,
          'role': 'buyer',
          if (_phoneCtrl.text.trim().isNotEmpty) 'phone': _phoneCtrl.text.trim(),
        });
      }

      if (res is! Map || res['token'] == null || res['user'] is! Map) {
        throw Exception('Respons pendaftaran tidak valid.');
      }

      await app.loginAuth(
        res['token'].toString(),
        Map<String, dynamic>.from(res['user'] as Map),
      );
      if (!mounted) return;
      showAgriToast(
        context,
        _role == 'seller'
            ? 'Pengajuan akun Seller dikirim! Menunggu verifikasi Admin.'
            : 'Akun Buyer berhasil dibuat!',
        tone: _role == 'seller' ? AgriTone.sky : AgriTone.green,
      );
      if (widget.redirectPopOnSuccess) {
        Navigator.of(context).pop();
      }
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: widget.redirectPopOnSuccess ? const AgriGlassAppBar(title: 'Akun AgriLens') : null,
      body: SafeArea(
        bottom: widget.redirectPopOnSuccess,
        child: ListView(
          padding: EdgeInsets.fromLTRB(
            16,
            20,
            16,
            widget.redirectPopOnSuccess ? 30 : AgriLayout.bottomNavInset(context),
          ),
          children: [
            AgriCard(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Center(
                    child: Container(
                      width: 52,
                      height: 52,
                      decoration: BoxDecoration(
                        color: AppColors.primary,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: const Icon(Icons.eco_rounded, color: Colors.white, size: 28),
                    ),
                  ),
                  const SizedBox(height: 12),
                  RichText(
                    textAlign: TextAlign.center,
                    text: const TextSpan(
                      style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700, color: AppColors.heading),
                      children: [
                        TextSpan(text: 'Agri'),
                        TextSpan(text: 'Lens', style: TextStyle(color: AppColors.primary)),
                        TextSpan(text: ' Account'),
                      ],
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    _mode == 'login'
                        ? 'Masuk sesuai role akun'
                        : _role == 'seller'
                            ? 'Isi data toko untuk verifikasi'
                            : 'Daftar akun Buyer',
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontSize: 12.5, color: AppColors.textSecondary),
                  ),
                  const SizedBox(height: 16),

                  // Mode switcher
                  Container(
                    padding: const EdgeInsets.all(4),
                    decoration: BoxDecoration(
                      color: AppColors.background,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: _SegmentButton(
                            active: _mode == 'login',
                            label: 'Masuk',
                            onTap: () => setState(() {
                              _mode = 'login';
                              _error = '';
                            }),
                          ),
                        ),
                        Expanded(
                          child: _SegmentButton(
                            active: _mode == 'register',
                            label: 'Daftar / Ajukan',
                            onTap: () => setState(() {
                              _mode = 'register';
                              _error = '';
                            }),
                          ),
                        ),
                      ],
                    ),
                  ),

                  if (_error.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: AppColors.roseBg,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: AppColors.roseBorder),
                      ),
                      child: Text(
                        _error,
                        style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: AppColors.roseText),
                      ),
                    ),
                  ],

                  const SizedBox(height: 16),

                  if (_mode == 'login') ...[
                    TextField(
                      controller: _emailCtrl,
                      keyboardType: TextInputType.emailAddress,
                      textInputAction: TextInputAction.next,
                      decoration: const InputDecoration(
                        labelText: 'Email',
                        hintText: 'nama@email.com',
                        prefixIcon: Icon(Icons.email_outlined, size: 19),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: _passwordCtrl,
                      obscureText: !_showPassword,
                      textInputAction: TextInputAction.done,
                      onSubmitted: (_) {
                        if (!_submitting) _submitLogin();
                      },
                      decoration: InputDecoration(
                        labelText: 'Password',
                        hintText: 'Minimal 8 karakter',
                        prefixIcon: const Icon(Icons.lock_outline_rounded, size: 19),
                        suffixIcon: IconButton(
                          onPressed: () => setState(() => _showPassword = !_showPassword),
                          icon: Icon(_showPassword ? Icons.visibility_off : Icons.visibility, size: 19),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    ElevatedButton(
                      onPressed: _submitting ? null : _submitLogin,
                      child: Text(_submitting ? 'Memproses...' : 'Masuk Sekarang'),
                    ),
                    const SizedBox(height: 16),
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: AppColors.background,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: AppColors.border),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Akun Demo (Tap untuk isi):',
                            style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: AppColors.heading),
                          ),
                          const SizedBox(height: 6),
                          _DemoFillTile(
                            role: 'Admin',
                            email: 'mraafi122@gmail.com',
                            pass: 'qweqweqwe',
                            color: AppColors.amberText,
                            onTap: () => setState(() {
                              _emailCtrl.text = 'mraafi122@gmail.com';
                              _passwordCtrl.text = 'qweqweqwe';
                              _error = '';
                            }),
                          ),
                          _DemoFillTile(
                            role: 'Seller',
                            email: 'seller@agrilens.test',
                            pass: 'password123',
                            color: AppColors.primary,
                            onTap: () => setState(() {
                              _emailCtrl.text = 'seller@agrilens.test';
                              _passwordCtrl.text = 'password123';
                              _error = '';
                            }),
                          ),
                          _DemoFillTile(
                            role: 'Buyer',
                            email: 'buyer@agrilens.test',
                            pass: 'password123',
                            color: AppColors.skyText,
                            onTap: () => setState(() {
                              _emailCtrl.text = 'buyer@agrilens.test';
                              _passwordCtrl.text = 'password123';
                              _error = '';
                            }),
                          ),
                        ],
                      ),
                    ),
                  ] else ...[
                    const Text(
                      'Pilih Jenis Akun',
                      style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.textSecondary),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: _RoleOptionCard(
                            selected: _role == 'buyer',
                            icon: Icons.shopping_bag_outlined,
                            title: 'Buyer',
                            subtitle: 'Belanja COD kampus',
                            onTap: () => setState(() {
                              _role = 'buyer';
                              _error = '';
                            }),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: _RoleOptionCard(
                            selected: _role == 'seller',
                            icon: Icons.park_outlined,
                            title: 'Seller',
                            subtitle: 'Kelola kebun & jual',
                            onTap: () => setState(() {
                              _role = 'seller';
                              _error = '';
                            }),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    if (_role == 'seller')
                      const Padding(
                        padding: EdgeInsets.only(bottom: 12),
                        child: AgriInfoBanner(
                          icon: Icons.verified_user_outlined,
                          title: 'Menunggu Admin',
                          subtitle: 'Toko aktif setelah disetujui.',
                          tone: AgriTone.sky,
                        ),
                      ),
                    TextField(
                      controller: _namaCtrl,
                      decoration: const InputDecoration(labelText: 'Nama Lengkap *'),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: _phoneCtrl,
                      keyboardType: TextInputType.phone,
                      decoration: InputDecoration(
                        labelText: _role == 'seller' ? 'Nomor HP / WhatsApp *' : 'Nomor HP (Opsional)',
                      ),
                    ),
                    if (_role == 'seller') ...[
                      const SizedBox(height: 10),
                      TextField(
                        controller: _storeNameCtrl,
                        decoration: const InputDecoration(labelText: 'Nama Toko *'),
                      ),
                      const SizedBox(height: 10),
                      TextField(
                        controller: _addressCtrl,
                        decoration: const InputDecoration(labelText: 'Alamat Toko *'),
                      ),
                      const SizedBox(height: 10),
                      TextField(
                        controller: _bioCtrl,
                        maxLines: 3,
                        decoration: const InputDecoration(labelText: 'Deskripsi Toko *'),
                      ),
                      const SizedBox(height: 12),
                      const Text(
                        'Logo Toko *',
                        style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.textSecondary),
                      ),
                      const SizedBox(height: 6),
                      InkWell(
                        onTap: _pickLogo,
                        borderRadius: BorderRadius.circular(14),
                        child: Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: AppColors.background,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: AppColors.border),
                          ),
                          child: Row(
                            children: [
                              if (_logoFile != null)
                                ClipRRect(
                                  borderRadius: BorderRadius.circular(10),
                                  child: Image.file(_logoFile!, width: 52, height: 52, fit: BoxFit.cover),
                                )
                              else
                                Container(
                                  width: 52,
                                  height: 52,
                                  decoration: BoxDecoration(
                                    color: AppColors.primarySoft,
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  child: const Icon(Icons.add_photo_alternate_outlined, color: AppColors.primary),
                                ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Text(
                                  _logoFile != null ? 'Logo terpilih — tap untuk ganti' : 'Tap untuk pilih logo / foto toko',
                                  style: const TextStyle(fontSize: 12.5, color: AppColors.heading, fontWeight: FontWeight.w600),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                    const SizedBox(height: 10),
                    TextField(
                      controller: _emailCtrl,
                      keyboardType: TextInputType.emailAddress,
                      decoration: const InputDecoration(labelText: 'Email *'),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: _passwordCtrl,
                      obscureText: !_showPassword,
                      decoration: InputDecoration(
                        labelText: 'Password *',
                        hintText: 'Minimal 8 karakter',
                        suffixIcon: IconButton(
                          onPressed: () => setState(() => _showPassword = !_showPassword),
                          icon: Icon(_showPassword ? Icons.visibility_off : Icons.visibility, size: 19),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    ElevatedButton(
                      onPressed: _submitting ? null : _submitRegister,
                      child: Text(
                        _submitting
                            ? 'Mengirim...'
                            : _role == 'seller'
                                ? 'Ajukan Akun'
                                : 'Daftar Sebagai Buyer',
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SegmentButton extends StatelessWidget {
  final bool active;
  final String label;
  final VoidCallback onTap;

  const _SegmentButton({required this.active, required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(11),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(
          color: active ? AppColors.primary : Colors.transparent,
          borderRadius: BorderRadius.circular(11),
        ),
        child: Text(
          label,
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w700,
            color: active ? Colors.white : AppColors.textSecondary,
          ),
        ),
      ),
    );
  }
}

class _RoleOptionCard extends StatelessWidget {
  final bool selected;
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _RoleOptionCard({
    required this.selected,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: selected ? AppColors.primarySoft.withValues(alpha: 0.7) : AppColors.background,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: selected ? AppColors.primary : AppColors.border),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: AppColors.primary, size: 22),
            const SizedBox(height: 6),
            Text(title, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: AppColors.heading)),
            const SizedBox(height: 2),
            Text(subtitle, style: const TextStyle(fontSize: 11, color: AppColors.textSecondary)),
          ],
        ),
      ),
    );
  }
}

class _DemoFillTile extends StatelessWidget {
  final String role;
  final String email;
  final String pass;
  final Color color;
  final VoidCallback onTap;

  const _DemoFillTile({
    required this.role,
    required this.email,
    required this.pass,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Container(
        margin: const EdgeInsets.only(top: 6),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: AppColors.border),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(999),
              ),
              child: Text(
                role,
                style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700, color: color),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                '$email • $pass',
                style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600, color: AppColors.heading),
              ),
            ),
            Icon(Icons.touch_app_outlined, size: 15, color: color),
          ],
        ),
      ),
    );
  }
}

