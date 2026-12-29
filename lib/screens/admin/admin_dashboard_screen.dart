import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../state/app_state.dart';
import '../../theme/app_theme.dart';
import '../../widgets/agri_widgets.dart';
import '../shared/account_profile_screen.dart';
import 'admin_content_screen.dart';
import 'admin_users_screen.dart';

class AdminDashboardScreen extends StatefulWidget {
  const AdminDashboardScreen({super.key});

  @override
  State<AdminDashboardScreen> createState() => _AdminDashboardScreenState();
}

class _AdminDashboardScreenState extends State<AdminDashboardScreen> {
  Map<String, dynamic> _stats = {};
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final res = await context.read<AppState>().api.get('/api/admin/overview');
      if (mounted && res?['stats'] is Map) {
        setState(() => _stats = Map<String, dynamic>.from(res['stats'] as Map));
      }
    } catch (_) {} finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _openSubScreen(Widget page) async {
    await Navigator.of(context).push(agriFadeRoute(page));
    if (mounted) {
      await _load();
    }
  }

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    final pendingSellers = (_stats['seller_pending_count'] as num?)?.toInt() ?? 0;

    return Scaffold(
      appBar: AgriGlassAppBar(
        title: 'Workspace Admin',
        actions: [
          IconButton(
            onPressed: () => app.logoutAuth(),
            icon: const Icon(Icons.logout_rounded, color: AppColors.roseText),
            tooltip: 'Keluar',
          ),
        ],
      ),
      body: RefreshIndicator(
        color: AppColors.primary,
        onRefresh: _load,
        child: ListView(
          padding: EdgeInsets.fromLTRB(16, 14, 16, AgriLayout.bottomNavInset(context)),
          children: [
            AgriCard(
              padding: const EdgeInsets.all(16),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 46,
                    height: 46,
                    decoration: BoxDecoration(
                      color: AppColors.primarySoft,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: const Icon(Icons.admin_panel_settings_outlined, color: AppColors.primary, size: 24),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          app.user?['nama']?.toString() ?? 'Admin',
                          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: AppColors.heading),
                        ),
                        Text(
                          app.user?['email']?.toString() ?? '-',
                          style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
                        ),
                        const SizedBox(height: 6),
                        const AgriStatusBadge(label: 'ADMIN', tone: AgriTone.green),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 14),
            const Text(
              'Menu Admin',
              style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.w700, color: AppColors.heading),
            ),
            const SizedBox(height: 10),

            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: _AdminActionCard(
                    icon: Icons.people_outline_rounded,
                    title: 'Kelola Pengguna',
                    sub: '$pendingSellers pending',
                    tone: AgriTone.amber,
                    onTap: () => _openSubScreen(const AdminUsersScreen()),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _AdminActionCard(
                    icon: Icons.library_books_outlined,
                    title: 'Konten & Forum',
                    sub: 'Modul, berita & tanya',
                    tone: AgriTone.sky,
                    onTap: () => _openSubScreen(const AdminContentScreen()),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            AgriCard(
              onTap: () => _openSubScreen(const AccountProfileScreen(title: 'Profil Admin')),
              padding: const EdgeInsets.all(14),
              child: const Row(
                children: [
                  Icon(Icons.verified_user_outlined, color: AppColors.primary),
                  SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Profil & Keamanan',
                      style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: AppColors.heading),
                    ),
                  ),
                  Icon(Icons.chevron_right_rounded, color: AppColors.textSecondary),
                ],
              ),
            ),

            const SizedBox(height: 14),
            const Text(
              'Statistik Platform',
              style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.w700, color: AppColors.heading),
            ),
            const SizedBox(height: 10),

            if (_loading) ...[
              const AgriSkeletonBox(height: 92),
              const SizedBox(height: 10),
              const AgriSkeletonBox(height: 92),
            ] else ...[
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: AgriStatCard(
                      label: 'Total Pengguna',
                      value: '${_stats['users_total'] ?? 0}',
                      sub: '${_stats['users_buyer'] ?? 0} Buyer • ${_stats['seller_approved_count'] ?? 0} Seller',
                      icon: Icons.people_outline_rounded,
                      tone: AgriTone.green,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: AgriStatCard(
                      label: 'Seller Pending',
                      value: '$pendingSellers',
                      sub: 'Perlu verifikasi',
                      icon: Icons.schedule_rounded,
                      tone: AgriTone.amber,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: AgriStatCard(
                      label: 'Modul Edukasi',
                      value: '${_stats['modules_total'] ?? 0}',
                      icon: Icons.menu_book_outlined,
                      tone: AgriTone.sky,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: AgriStatCard(
                      label: 'Berita & Forum',
                      value: '${((_stats['news_total'] as num?)?.toInt() ?? 0) + ((_stats['discussions_total'] as num?)?.toInt() ?? 0)}',
                      sub: '${_stats['news_total'] ?? 0} Berita • ${_stats['discussions_total'] ?? 0} Forum',
                      icon: Icons.forum_outlined,
                      tone: AgriTone.indigo,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              AgriCard(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Distribusi Akun',
                      style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: AppColors.heading),
                    ),
                    const SizedBox(height: 12),
                    _BarRow(label: 'Buyer', value: (_stats['users_buyer'] as num?)?.toInt() ?? 0, total: (_stats['users_total'] as num?)?.toInt() ?? 1),
                    _BarRow(label: 'Seller Aktif', value: (_stats['seller_approved_count'] as num?)?.toInt() ?? 0, total: (_stats['users_total'] as num?)?.toInt() ?? 1),
                    _BarRow(label: 'Seller Pending', value: pendingSellers, total: (_stats['users_total'] as num?)?.toInt() ?? 1),
                    _BarRow(label: 'Seller Ditolak', value: (_stats['seller_rejected_count'] as num?)?.toInt() ?? 0, total: (_stats['users_total'] as num?)?.toInt() ?? 1),
                    _BarRow(label: 'Admin', value: (_stats['users_admin'] as num?)?.toInt() ?? 0, total: (_stats['users_total'] as num?)?.toInt() ?? 1),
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

class _AdminActionCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String sub;
  final AgriTone tone;
  final VoidCallback onTap;

  const _AdminActionCard({
    required this.icon,
    required this.title,
    required this.sub,
    required this.tone,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final (bg, fg, _) = toneColors(tone);
    return AgriCard(
      onTap: onTap,
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(11)),
            child: Icon(icon, color: fg, size: 20),
          ),
          const SizedBox(height: 10),
          Text(title, style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700, color: AppColors.heading)),
          const SizedBox(height: 2),
          Text(sub, style: const TextStyle(fontSize: 11, color: AppColors.textSecondary)),
        ],
      ),
    );
  }
}

class _BarRow extends StatelessWidget {
  final String label;
  final int value;
  final int total;

  const _BarRow({required this.label, required this.value, required this.total});

  @override
  Widget build(BuildContext context) {
    final maxVal = total > 0 ? total : 1;
    final pct = (value / maxVal).clamp(0.0, 1.0);
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(label, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.heading)),
              ),
              const SizedBox(width: 8),
              Text('$value', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: AppColors.primary)),
            ],
          ),
          const SizedBox(height: 5),
          ClipRRect(
            borderRadius: BorderRadius.circular(99),
            child: LinearProgressIndicator(
              value: pct,
              minHeight: 7,
              backgroundColor: AppColors.background,
              color: AppColors.primary,
            ),
          ),
        ],
      ),
    );
  }
}

