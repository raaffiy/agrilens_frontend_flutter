import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';
import '../widgets/agri_widgets.dart';
import 'admin/admin_dashboard_screen.dart';
import 'auth_screen.dart';
import 'buyer/buyer_orders_screen.dart';
import 'home_screen.dart';
import 'knowledge_hub_screen.dart';
import 'lens_ai_screen.dart';
import 'marketplace_screen.dart';
import 'seller/seller_dashboard_screen.dart';
import 'seller/seller_verification_screen.dart';
import 'shared/account_profile_screen.dart';

class MainShell extends StatelessWidget {
  const MainShell({super.key});

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    final idx = app.navIndex;

    final pages = const [
      HomeScreen(),
      MarketplaceScreen(),
      LensAiScreen(),
      KnowledgeHubScreen(),
      _AccountWorkspaceTab(),
    ];

    return Scaffold(
      extendBody: true,
      body: IndexedStack(index: idx, children: pages),
      bottomNavigationBar: _LiquidGlassBottomNav(
        currentIndex: idx,
        isLoggedIn: app.isLoggedIn,
        onSelect: app.setNavIndex,
      ),
    );
  }
}

class _LiquidGlassBottomNav extends StatelessWidget {
  final int currentIndex;
  final bool isLoggedIn;
  final ValueChanged<int> onSelect;

  const _LiquidGlassBottomNav({
    required this.currentIndex,
    required this.isLoggedIn,
    required this.onSelect,
  });

  @override
  Widget build(BuildContext context) {
    final items = [
      (
        icon: Icons.home_outlined,
        activeIcon: Icons.home_rounded,
        label: 'Beranda',
      ),
      (
        icon: Icons.storefront_outlined,
        activeIcon: Icons.storefront_rounded,
        label: 'Pasar',
      ),
      (
        icon: Icons.camera_alt_outlined,
        activeIcon: Icons.camera_alt_rounded,
        label: 'AI Lens',
      ),
      (
        icon: Icons.menu_book_outlined,
        activeIcon: Icons.menu_book_rounded,
        label: 'Edukasi',
      ),
      (
        icon: isLoggedIn ? Icons.dashboard_outlined : Icons.person_outline_rounded,
        activeIcon: isLoggedIn ? Icons.dashboard_rounded : Icons.person_rounded,
        label: isLoggedIn ? 'Workspace' : 'Akun',
      ),
    ];

    final alignmentX = -1.0 + (2.0 * currentIndex / (items.length - 1));

    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 0, 14, 10),
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(28),
            boxShadow: [
              BoxShadow(
                color: AppColors.heading.withValues(alpha: 0.12),
                blurRadius: 28,
                offset: const Offset(0, 10),
              ),
              BoxShadow(
                color: AppColors.primary.withValues(alpha: 0.10),
                blurRadius: 16,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(28),
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 24, sigmaY: 24),
              child: Container(
                height: 66,
                padding: const EdgeInsets.all(5),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(28),
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      Colors.white.withValues(alpha: 0.80),
                      AppColors.primarySoft.withValues(alpha: 0.44),
                      Colors.white.withValues(alpha: 0.72),
                    ],
                  ),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.90),
                    width: 1.25,
                  ),
                ),
                child: Stack(
                  children: [
                    AnimatedAlign(
                      duration: const Duration(milliseconds: 280),
                      curve: Curves.easeOutCubic,
                      alignment: Alignment(alignmentX, 0),
                      child: FractionallySizedBox(
                        widthFactor: 1 / items.length,
                        heightFactor: 1,
                        child: Container(
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(22),
                            gradient: LinearGradient(
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                              colors: [
                                Colors.white.withValues(alpha: 0.92),
                                AppColors.primarySoft.withValues(alpha: 0.88),
                              ],
                            ),
                            border: Border.all(
                              color: Colors.white.withValues(alpha: 0.96),
                              width: 1.1,
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: AppColors.primary.withValues(alpha: 0.16),
                                blurRadius: 12,
                                offset: const Offset(0, 3),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    Row(
                      children: List.generate(items.length, (i) {
                        final item = items[i];
                        final selected = i == currentIndex;
                        return Expanded(
                          child: _LiquidGlassNavButton(
                            icon: selected ? item.activeIcon : item.icon,
                            label: item.label,
                            selected: selected,
                            onTap: () => onSelect(i),
                          ),
                        );
                      }),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _LiquidGlassNavButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _LiquidGlassNavButton({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final color = selected
        ? AppColors.primary
        : AppColors.heading.withValues(alpha: 0.64);

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(22),
        splashColor: AppColors.primary.withValues(alpha: 0.08),
        highlightColor: Colors.white.withValues(alpha: 0.25),
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              AnimatedScale(
                scale: selected ? 1.08 : 1.0,
                duration: const Duration(milliseconds: 220),
                curve: Curves.easeOutBack,
                child: Icon(icon, size: 22, color: color),
              ),
              const SizedBox(height: 2),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 10.5,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
                  color: color,
                  letterSpacing: selected ? 0.1 : 0,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _AccountWorkspaceTab extends StatelessWidget {
  const _AccountWorkspaceTab();

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    if (!app.isLoggedIn) {
      return const AuthScreen();
    }
    if (app.isAdmin) {
      return const AdminDashboardScreen();
    }
    if (app.isSeller) {
      if (app.isVerifiedSeller) {
        return const SellerDashboardScreen();
      }
      return const SellerVerificationScreen();
    }
    return const _BuyerWorkspaceHome();
  }
}

class _BuyerWorkspaceHome extends StatelessWidget {
  const _BuyerWorkspaceHome();

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    final user = app.user;

    return Scaffold(
      appBar: AgriGlassAppBar(
        title: 'Workspace Buyer',
        actions: [
          IconButton(
            onPressed: () => app.logoutAuth(),
            icon: const Icon(Icons.logout_rounded, color: AppColors.roseText),
            tooltip: 'Keluar',
          ),
        ],
      ),
      body: ListView(
        padding: EdgeInsets.fromLTRB(16, 14, 16, AgriLayout.bottomNavInset(context)),
        children: [
          AgriCard(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Container(
                  width: 48,
                  height: 48,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: AppColors.primarySoft,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Text(
                    (user?['nama']?.toString() ?? 'B')[0].toUpperCase(),
                    style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700, color: AppColors.primary),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        user?['nama']?.toString() ?? 'Buyer',
                        style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: AppColors.heading),
                      ),
                      Text(
                        user?['email']?.toString() ?? '-',
                        style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
                      ),
                    ],
                  ),
                ),
                const AgriStatusBadge(label: 'BUYER', tone: AgriTone.sky),
              ],
            ),
          ),
          const SizedBox(height: 14),
          AgriCard(
            onTap: () => Navigator.of(context).push(agriFadeRoute(const BuyerOrdersScreen())),
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    color: AppColors.primarySoft,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(Icons.assignment_outlined, color: AppColors.primary),
                ),
                const SizedBox(width: 12),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Pesanan COD Saya', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: AppColors.heading)),
                      Text('Pantau kesiapan tanaman & Kode Temu lokasi COD', style: TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                    ],
                  ),
                ),
                const Icon(Icons.chevron_right_rounded, color: AppColors.textSecondary),
              ],
            ),
          ),
          const SizedBox(height: 10),
          AgriCard(
            onTap: () => Navigator.of(context).push(
              agriFadeRoute(const AccountProfileScreen(title: 'Profil Akun Buyer')),
            ),
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    color: AppColors.skyBg,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(Icons.person_outline_rounded, color: AppColors.skyText),
                ),
                const SizedBox(width: 12),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Profil Akun & Keamanan', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: AppColors.heading)),
                      Text('Perbarui nama, nomor HP & kata sandi akun', style: TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                    ],
                  ),
                ),
                const Icon(Icons.chevron_right_rounded, color: AppColors.textSecondary),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

