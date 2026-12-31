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
      body: AgriBottomNavScope(
        hasFloatingBottomNav: true,
        child: _AnimatedTabStack(currentIndex: idx, children: pages),
      ),
      bottomNavigationBar: _LiquidGlassBottomNav(
        currentIndex: idx,
        isLoggedIn: app.isLoggedIn,
        onSelect: app.setNavIndex,
      ),
    );
  }
}

class _AnimatedTabStack extends StatefulWidget {
  final int currentIndex;
  final List<Widget> children;

  const _AnimatedTabStack({
    required this.currentIndex,
    required this.children,
  });

  @override
  State<_AnimatedTabStack> createState() => _AnimatedTabStackState();
}

class _AnimatedTabStackState extends State<_AnimatedTabStack>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final CurvedAnimation _curve;
  int? _previousIndex;
  int _direction = 1;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 220),
      value: 1.0,
    );
    _curve = CurvedAnimation(parent: _controller, curve: Curves.easeOutCubic);
    _controller.addStatusListener((status) {
      if (status == AnimationStatus.completed && mounted && _previousIndex != null) {
        setState(() => _previousIndex = null);
      }
    });
  }

  @override
  void didUpdateWidget(covariant _AnimatedTabStack oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.currentIndex != oldWidget.currentIndex) {
      _previousIndex = oldWidget.currentIndex;
      _direction = widget.currentIndex > oldWidget.currentIndex ? 1 : -1;
      _controller.forward(from: 0.0);
    }
  }

  @override
  void dispose() {
    _curve.dispose();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: List.generate(widget.children.length, (i) {
        final isActive = i == widget.currentIndex;
        final isPrevious = i == _previousIndex && _controller.isAnimating;
        final isVisible = isActive || isPrevious;

        Widget child = KeyedSubtree(
          key: ValueKey('tab_$i'),
          child: widget.children[i],
        );

        if (isPrevious) {
          child = IgnorePointer(
            ignoring: true,
            child: FadeTransition(
              opacity: Tween<double>(begin: 1.0, end: 0.0).animate(_curve),
              child: SlideTransition(
                position: Tween<Offset>(
                  begin: Offset.zero,
                  end: Offset(-0.025 * _direction, 0),
                ).animate(_curve),
                child: child,
              ),
            ),
          );
        } else if (isActive && _previousIndex != null) {
          child = FadeTransition(
            opacity: _curve,
            child: SlideTransition(
              position: Tween<Offset>(
                begin: Offset(0.03 * _direction, 0),
                end: Offset.zero,
              ).animate(_curve),
              child: child,
            ),
          );
        }

        return Offstage(
          offstage: !isVisible,
          child: TickerMode(
            enabled: isVisible,
            child: child,
          ),
        );
      }),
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
      child: RepaintBoundary(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 0, 14, 8),
          child: Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(26),
              boxShadow: [
                BoxShadow(
                  color: AppColors.heading.withValues(alpha: 0.10),
                  blurRadius: 18,
                  offset: const Offset(0, 6),
                ),
              ],
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(26),
              child: BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 14, sigmaY: 14),
                child: Container(
                  height: 62,
                  padding: const EdgeInsets.all(4.5),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(26),
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        Colors.white.withValues(alpha: 0.84),
                        AppColors.primarySoft.withValues(alpha: 0.42),
                        Colors.white.withValues(alpha: 0.78),
                      ],
                    ),
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.90),
                      width: 1.2,
                    ),
                  ),
                  child: Stack(
                    children: [
                      AnimatedAlign(
                        duration: const Duration(milliseconds: 210),
                        curve: Curves.easeOutCubic,
                        alignment: Alignment(alignmentX, 0),
                        child: FractionallySizedBox(
                          widthFactor: 1 / items.length,
                          heightFactor: 1,
                          child: Container(
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(21),
                              gradient: LinearGradient(
                                begin: Alignment.topCenter,
                                end: Alignment.bottomCenter,
                                colors: [
                                  Colors.white.withValues(alpha: 0.94),
                                  AppColors.primarySoft.withValues(alpha: 0.88),
                                ],
                              ),
                              border: Border.all(
                                color: Colors.white.withValues(alpha: 0.96),
                                width: 1.0,
                              ),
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
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                AnimatedScale(
                  scale: selected ? 1.06 : 1.0,
                  duration: const Duration(milliseconds: 150),
                  curve: Curves.easeOut,
                  child: Icon(icon, size: 21, color: color),
                ),
                const SizedBox(height: 2),
                Text(
                  label,
                  maxLines: 1,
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
      ),
    );
  }
}

class _AccountWorkspaceTab extends StatelessWidget {
  const _AccountWorkspaceTab();

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    final String stateKey;
    final Widget screen;

    if (!app.isLoggedIn) {
      stateKey = 'auth';
      screen = const AuthScreen();
    } else if (app.isAdmin) {
      stateKey = 'admin';
      screen = const AdminDashboardScreen();
    } else if (app.isSeller) {
      if (app.isVerifiedSeller) {
        stateKey = 'seller_verified';
        screen = const SellerDashboardScreen();
      } else {
        stateKey = 'seller_pending';
        screen = const SellerVerificationScreen();
      }
    } else {
      stateKey = 'buyer';
      screen = const _BuyerWorkspaceHome();
    }

    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 220),
      switchInCurve: Curves.easeOutCubic,
      switchOutCurve: Curves.easeInCubic,
      child: KeyedSubtree(
        key: ValueKey(stateKey),
        child: screen,
      ),
    );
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
              crossAxisAlignment: CrossAxisAlignment.start,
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
                      const SizedBox(height: 6),
                      const AgriStatusBadge(label: 'BUYER', tone: AgriTone.sky),
                    ],
                  ),
                ),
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
                      Text('Pantau pesanan & kode temu COD', style: TextStyle(fontSize: 12, color: AppColors.textSecondary)),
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
                      Text('Profil & Keamanan', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: AppColors.heading)),
                      Text('Ubah nama, nomor HP & password', style: TextStyle(fontSize: 12, color: AppColors.textSecondary)),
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

