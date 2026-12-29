import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../config/app_config.dart';
import '../../state/app_state.dart';
import '../../theme/app_theme.dart';
import '../../widgets/agri_widgets.dart';
import 'greenhouse_workspace_screen.dart';
import 'seller_orders_screen.dart';
import 'seller_products_screen.dart';
import 'seller_profile_screen.dart';

class SellerDashboardScreen extends StatefulWidget {
  const SellerDashboardScreen({super.key});

  @override
  State<SellerDashboardScreen> createState() => _SellerDashboardScreenState();
}

class _SellerDashboardScreenState extends State<SellerDashboardScreen> {
  List<Map<String, dynamic>> _greenhouses = [];
  List<Map<String, dynamic>> _products = [];
  List<Map<String, dynamic>> _orders = [];
  bool _loading = true;
  int _activeGhIndex = 0;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final app = context.read<AppState>();
    setState(() => _loading = true);
    try {
      final results = await Future.wait([
        app.api.get('/api/greenhouses').catchError((_) => {'greenhouses': []}),
        app.api.get('/api/seller/products').catchError((_) => {'products': []}),
        app.api.get('/api/seller/orders').catchError((_) => {'orders': []}),
      ]);
      if (!mounted) return;
      setState(() {
        _greenhouses = (results[0]?['greenhouses'] as List? ?? [])
            .map((e) => Map<String, dynamic>.from(e as Map))
            .toList();
        _products = (results[1]?['products'] as List? ?? [])
            .map((e) => Map<String, dynamic>.from(e as Map))
            .toList();
        _orders = (results[2]?['orders'] as List? ?? [])
            .map((e) => Map<String, dynamic>.from(e as Map))
            .toList();
      });
    } finally {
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
    final totalPlants = _greenhouses.fold<int>(0, (s, g) => s + ((g['plants_count'] as num?)?.toInt() ?? 0));
    final totalAlerts = _greenhouses.fold<int>(0, (s, g) => s + ((g['unresolved_recommendations_count'] as num?)?.toInt() ?? 0));
    final activeOrders = _orders.where((o) => !['completed', 'cancelled'].contains(o['status'])).toList();
    final revenue = _orders
        .where((o) => o['status'] == 'completed')
        .fold<int>(0, (s, o) => s + ((o['total_amount'] as num?)?.toInt() ?? 0));
    final safeGhIndex = _greenhouses.isEmpty ? 0 : _activeGhIndex.clamp(0, _greenhouses.length - 1);
    final activeGh = _greenhouses.isEmpty ? null : _greenhouses[safeGhIndex];

    return Scaffold(
      appBar: AgriGlassAppBar(
        title: 'Workspace Seller',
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
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: AppColors.primarySoft,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: const Icon(Icons.storefront_rounded, color: AppColors.primary, size: 24),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          app.user?['seller_profile']?['store_name']?.toString() ??
                              app.user?['nama']?.toString() ??
                              'Seller',
                          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: AppColors.heading),
                        ),
                        Text(
                          app.user?['email']?.toString() ?? '-',
                          style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
                        ),
                        const SizedBox(height: 6),
                        const AgriStatusBadge(label: 'Terverifikasi', tone: AgriTone.green),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 14),

            // Quick Menu Grid
            const Text(
              'Menu Seller',
              style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.w700, color: AppColors.heading),
            ),
            const SizedBox(height: 10),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: _MenuTile(
                    icon: Icons.park_outlined,
                    title: 'Greenhouse Saya',
                    sub: 'Tanaman & IoT',
                    tone: AgriTone.green,
                    onTap: () => _openSubScreen(const GreenhouseWorkspaceScreen()),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _MenuTile(
                    icon: Icons.inventory_2_outlined,
                    title: 'Produk Tanaman',
                    sub: '${_products.length} produk aktif',
                    tone: AgriTone.sky,
                    onTap: () => _openSubScreen(const SellerProductsScreen()),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: _MenuTile(
                    icon: Icons.assignment_outlined,
                    title: 'Pesanan COD',
                    sub: '${activeOrders.length} pesanan',
                    tone: AgriTone.indigo,
                    onTap: () => _openSubScreen(const SellerOrdersScreen()),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _MenuTile(
                    icon: Icons.person_outline_rounded,
                    title: 'Profil Akun',
                    sub: 'Akun & toko',
                    tone: AgriTone.teal,
                    onTap: () => _openSubScreen(const SellerProfileScreen()),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 14),
            const Text(
              'Ringkasan Seller',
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
                      label: 'Unit Greenhouse',
                      value: '${_greenhouses.length}',
                      sub: 'Unit aktif',
                      icon: Icons.park_outlined,
                      tone: AgriTone.green,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: AgriStatCard(
                      label: 'Batch Tanaman',
                      value: '$totalPlants',
                      sub: 'Total batch',
                      icon: Icons.eco_outlined,
                      tone: AgriTone.teal,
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
                      label: 'Peringatan',
                      value: '$totalAlerts',
                      sub: 'Perlu tindakan',
                      icon: Icons.warning_amber_rounded,
                      tone: AgriTone.amber,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Expanded(
                    child: AgriStatCard(
                      label: 'Produk Toko',
                      value: '${_products.length}',
                      sub: 'Di etalase',
                      icon: Icons.inventory_2_outlined,
                      tone: AgriTone.sky,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              AgriStatCard(
                label: 'Pesanan COD Aktif',
                value: '${activeOrders.length}',
                sub: 'Menunggu serah terima COD',
                icon: Icons.assignment_outlined,
                tone: AgriTone.indigo,
              ),
              const SizedBox(height: 10),
              AgriStatCard(
                label: 'Pendapatan COD',
                value: AppConfig.formatRupiah(revenue),
                sub: 'Total transaksi lunas',
                icon: Icons.payments_outlined,
                tone: AgriTone.green,
              ),
              const SizedBox(height: 14),
              AgriCard(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 34,
                          height: 34,
                          decoration: BoxDecoration(
                            color: AppColors.primarySoft,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: const Icon(Icons.videocam_outlined, color: AppColors.primary, size: 18),
                        ),
                        const SizedBox(width: 10),
                        const Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Unit Greenhouse',
                                style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w700, color: AppColors.heading),
                              ),
                              Text(
                                'Preview unit & live stream',
                                style: TextStyle(fontSize: 11, color: AppColors.textSecondary),
                              ),
                            ],
                          ),
                        ),
                        if (_greenhouses.length > 1) ...[
                          IconButton(
                            onPressed: () => setState(() {
                              _activeGhIndex = (safeGhIndex - 1 + _greenhouses.length) % _greenhouses.length;
                            }),
                            icon: const Icon(Icons.chevron_left_rounded, color: AppColors.heading),
                            visualDensity: VisualDensity.compact,
                            padding: EdgeInsets.zero,
                            constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                            decoration: BoxDecoration(
                              color: AppColors.primarySoft,
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Text(
                              '${safeGhIndex + 1} / ${_greenhouses.length}',
                              style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: AppColors.primary),
                            ),
                          ),
                          IconButton(
                            onPressed: () => setState(() {
                              _activeGhIndex = (safeGhIndex + 1) % _greenhouses.length;
                            }),
                            icon: const Icon(Icons.chevron_right_rounded, color: AppColors.heading),
                            visualDensity: VisualDensity.compact,
                            padding: EdgeInsets.zero,
                            constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 12),
                    if (activeGh == null)
                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: 16),
                        child: Center(
                          child: Text(
                            'Belum ada unit greenhouse.',
                            style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
                          ),
                        ),
                      )
                    else ...[
                      if (activeGh['image'] != null && activeGh['image'].toString().isNotEmpty)
                        InkWell(
                          onTap: () => showAgriImageLightbox(
                            context,
                            urlOrPath: activeGh['image'].toString(),
                            title: activeGh['name']?.toString(),
                            subtitle: activeGh['location']?.toString(),
                            badge: 'Preview Kondisi • Siap Live Stream',
                          ),
                          borderRadius: BorderRadius.circular(16),
                          child: Stack(
                            children: [
                              AgriNetworkImage(
                                urlOrPath: activeGh['image'].toString(),
                                height: 175,
                                borderRadius: BorderRadius.circular(16),
                                fallbackIcon: Icons.park_outlined,
                              ),
                              Positioned.fill(
                                child: DecoratedBox(
                                  decoration: BoxDecoration(
                                    borderRadius: BorderRadius.circular(16),
                                    gradient: LinearGradient(
                                      begin: Alignment.topCenter,
                                      end: Alignment.bottomCenter,
                                      colors: [
                                        Colors.black.withValues(alpha: 0.08),
                                        Colors.transparent,
                                        AppColors.heading.withValues(alpha: 0.70),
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
                                        style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: AppColors.heading),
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
                                      activeGh['name']?.toString() ?? '-',
                                      style: const TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.w700),
                                    ),
                                    Text(
                                      activeGh['location']?.toString() ?? '-',
                                      style: TextStyle(color: Colors.white.withValues(alpha: 0.85), fontSize: 11),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        )
                      else
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 14),
                          decoration: BoxDecoration(
                            color: AppColors.background,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: AppColors.primarySoftBorder),
                          ),
                          child: Column(
                            children: [
                              const Icon(Icons.park_outlined, color: AppColors.primary, size: 28),
                              const SizedBox(height: 6),
                              Text(
                                activeGh['name']?.toString() ?? '-',
                                style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700, color: AppColors.heading),
                              ),
                              const SizedBox(height: 2),
                              const Text(
                                'Belum ada foto unit.',
                                textAlign: TextAlign.center,
                                style: TextStyle(fontSize: 11.5, color: AppColors.textSecondary),
                              ),
                            ],
                          ),
                        ),
                      if (_greenhouses.length > 1) ...[
                        const SizedBox(height: 10),
                        AgriFilterChips<int>(
                          value: safeGhIndex,
                          onChanged: (idx) => setState(() => _activeGhIndex = idx),
                          options: List.generate(
                            _greenhouses.length,
                            (idx) => AgriFilterOption<int>(
                              value: idx,
                              label: _greenhouses[idx]['name']?.toString() ?? 'Blok ${idx + 1}',
                              icon: Icons.park_outlined,
                            ),
                          ),
                        ),
                      ],
                    ],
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

class _MenuTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String sub;
  final AgriTone tone;
  final VoidCallback onTap;

  const _MenuTile({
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
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(10)),
            child: Icon(icon, color: fg, size: 19),
          ),
          const SizedBox(height: 10),
          Text(title, style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700, color: AppColors.heading, height: 1.2)),
          const SizedBox(height: 2),
          Text(sub, style: const TextStyle(fontSize: 11, color: AppColors.textSecondary, height: 1.25)),
        ],
      ),
    );
  }
}

