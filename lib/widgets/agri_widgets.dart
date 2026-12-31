import 'dart:ui';

import 'package:flutter/material.dart';
import '../config/app_config.dart';
import '../theme/app_theme.dart';

/// Helper utilities for spacing around floating Liquid Glass chrome.
class AgriLayout {
  static double bottomNavInset(BuildContext context, {double extra = 8}) {
    return MediaQuery.paddingOf(context).bottom + 78 + extra;
  }
}

/// Marks descendants rendered inside [MainShell]'s floating bottom navigation bar
/// so floating toasts automatically clear the bar.
class AgriBottomNavScope extends InheritedWidget {
  final bool hasFloatingBottomNav;

  const AgriBottomNavScope({
    super.key,
    required this.hasFloatingBottomNav,
    required super.child,
  });

  static bool of(BuildContext context) {
    return context.dependOnInheritedWidgetOfExactType<AgriBottomNavScope>()?.hasFloatingBottomNav ?? false;
  }

  @override
  bool updateShouldNotify(AgriBottomNavScope oldWidget) =>
      hasFloatingBottomNav != oldWidget.hasFloatingBottomNav;
}

/// Reusable Liquid Glass surface with lightweight backdrop blur, subtle translucent gradient,
/// crisp specular border highlight, and soft ambient shadow.
class AgriGlassContainer extends StatelessWidget {
  final Widget child;
  final BorderRadiusGeometry borderRadius;
  final EdgeInsetsGeometry? padding;
  final EdgeInsetsGeometry? margin;
  final double blurSigma;
  final double opacity;
  final Color? tintColor;
  final Color? borderColor;
  final double borderWidth;
  final List<BoxShadow>? boxShadow;

  const AgriGlassContainer({
    super.key,
    required this.child,
    this.borderRadius = const BorderRadius.all(Radius.circular(24)),
    this.padding,
    this.margin,
    this.blurSigma = 12,
    this.opacity = 0.80,
    this.tintColor,
    this.borderColor,
    this.borderWidth = 1.1,
    this.boxShadow,
  });

  @override
  Widget build(BuildContext context) {
    final tint = tintColor ?? AppColors.primarySoft;
    return RepaintBoundary(
      child: Container(
        margin: margin,
        decoration: BoxDecoration(
          borderRadius: borderRadius,
          boxShadow: boxShadow ??
              [
                BoxShadow(
                  color: AppColors.heading.withValues(alpha: 0.06),
                  blurRadius: 16,
                  offset: const Offset(0, 6),
                ),
              ],
        ),
        child: ClipRRect(
          borderRadius: borderRadius,
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: blurSigma, sigmaY: blurSigma),
            child: Container(
              padding: padding,
              decoration: BoxDecoration(
                borderRadius: borderRadius,
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    Colors.white.withValues(alpha: opacity),
                    tint.withValues(alpha: 0.30),
                    Colors.white.withValues(alpha: (opacity - 0.05).clamp(0.50, 0.96)),
                  ],
                ),
                border: Border.all(
                  color: borderColor ?? Colors.white.withValues(alpha: 0.85),
                  width: borderWidth,
                ),
              ),
              child: child,
            ),
          ),
        ),
      ),
    );
  }
}

/// Translucent frosted glass AppBar preserving Material toolbar geometry.
class AgriGlassAppBar extends StatelessWidget implements PreferredSizeWidget {
  final String? title;
  final Widget? titleWidget;
  final List<Widget>? actions;
  final Widget? leading;
  final bool automaticallyImplyLeading;
  final PreferredSizeWidget? bottom;
  final bool centerTitle;

  const AgriGlassAppBar({
    super.key,
    this.title,
    this.titleWidget,
    this.actions,
    this.leading,
    this.automaticallyImplyLeading = true,
    this.bottom,
    this.centerTitle = false,
  });

  @override
  Size get preferredSize => Size.fromHeight(
        kToolbarHeight + (bottom?.preferredSize.height ?? 0),
      );

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: ClipRect(
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
          child: Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Colors.white.withValues(alpha: 0.88),
                  AppColors.background.withValues(alpha: 0.80),
                ],
              ),
              border: Border(
                bottom: BorderSide(color: AppColors.border.withValues(alpha: 0.8)),
              ),
            ),
            child: AppBar(
              backgroundColor: Colors.transparent,
              surfaceTintColor: Colors.transparent,
              elevation: 0,
              scrolledUnderElevation: 0,
              centerTitle: centerTitle,
              automaticallyImplyLeading: automaticallyImplyLeading,
              leading: leading,
              title: titleWidget ?? (title != null ? Text(title!) : null),
              actions: actions,
              bottom: bottom,
            ),
          ),
        ),
      ),
    );
  }
}

void showAgriToast(
  BuildContext context,
  String message, {
  AgriTone tone = AgriTone.green,
}) {
  if (!context.mounted) return;
  final (bg, fg, icon) = switch (tone) {
    AgriTone.rose => (AppColors.roseBg, AppColors.roseText, Icons.error_outline_rounded),
    AgriTone.amber => (AppColors.amberBg, AppColors.amberText, Icons.warning_amber_rounded),
    AgriTone.sky => (AppColors.skyBg, AppColors.skyText, Icons.info_outline_rounded),
    _ => (AppColors.primarySoft, AppColors.primary, Icons.check_circle_rounded),
  };

  final bottomMargin = AgriBottomNavScope.of(context)
      ? AgriLayout.bottomNavInset(context, extra: 4)
      : 14.0;

  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        duration: const Duration(milliseconds: 2400),
        backgroundColor: Colors.transparent,
        elevation: 0,
        padding: EdgeInsets.zero,
        margin: EdgeInsets.fromLTRB(16, 0, 16, bottomMargin),
        content: AgriGlassContainer(
          borderRadius: BorderRadius.circular(18),
          blurSigma: 12,
          opacity: 0.90,
          tintColor: bg,
          borderColor: fg.withValues(alpha: 0.35),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Row(
            children: [
              Container(
                width: 30,
                height: 30,
                decoration: BoxDecoration(
                  color: bg.withValues(alpha: 0.9),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: fg.withValues(alpha: 0.2)),
                ),
                child: Icon(icon, color: fg, size: 18),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  message,
                  style: const TextStyle(
                    color: AppColors.heading,
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
}

Route<T> agriFadeRoute<T>(Widget page) {
  return MaterialPageRoute<T>(builder: (_) => page);
}

(Color bg, Color fg, Color border) toneColors(AgriTone tone) {
  return switch (tone) {
    AgriTone.green => (AppColors.primarySoft, AppColors.primary, AppColors.primarySoftBorder),
    AgriTone.amber => (AppColors.amberBg, AppColors.amberText, AppColors.amberBorder),
    AgriTone.sky => (AppColors.skyBg, AppColors.skyText, AppColors.skyBorder),
    AgriTone.indigo => (AppColors.indigoBg, AppColors.indigoText, AppColors.indigoBorder),
    AgriTone.teal => (AppColors.tealBg, AppColors.tealText, AppColors.tealBorder),
    AgriTone.rose => (AppColors.roseBg, AppColors.roseText, AppColors.roseBorder),
    AgriTone.slate => (AppColors.background, AppColors.textSecondary, AppColors.border),
  };
}

class AgriPressScale extends StatefulWidget {
  final Widget child;
  final VoidCallback? onTap;
  final BorderRadius borderRadius;

  const AgriPressScale({
    super.key,
    required this.child,
    this.onTap,
    this.borderRadius = const BorderRadius.all(Radius.circular(18)),
  });

  @override
  State<AgriPressScale> createState() => _AgriPressScaleState();
}

class _AgriPressScaleState extends State<AgriPressScale> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    return AnimatedScale(
      scale: _pressed ? 0.985 : 1.0,
      duration: const Duration(milliseconds: 95),
      curve: Curves.easeOut,
      child: Material(
        color: Colors.transparent,
        borderRadius: widget.borderRadius,
        child: InkWell(
          borderRadius: widget.borderRadius,
          onTap: widget.onTap,
          onHighlightChanged: (v) {
            if (mounted) setState(() => _pressed = v);
          },
          child: widget.child,
        ),
      ),
    );
  }
}

class AgriCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry? padding;
  final Color? color;
  final Color? borderColor;
  final VoidCallback? onTap;
  final BorderRadius borderRadius;

  const AgriCard({
    super.key,
    required this.child,
    this.padding,
    this.color,
    this.borderColor,
    this.onTap,
    this.borderRadius = const BorderRadius.all(Radius.circular(18)),
  });

  @override
  Widget build(BuildContext context) {
    final container = Container(
      padding: padding,
      decoration: BoxDecoration(
        color: color ?? AppColors.surface,
        borderRadius: borderRadius,
        border: Border.all(color: borderColor ?? AppColors.border),
        boxShadow: [
          BoxShadow(
            color: AppColors.heading.withValues(alpha: 0.035),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: child,
    );

    if (onTap == null) return container;
    return AgriPressScale(onTap: onTap, borderRadius: borderRadius, child: container);
  }
}

class AgriStatusBadge extends StatelessWidget {
  final String label;
  final AgriTone tone;
  final IconData? icon;
  final int? maxLines;

  const AgriStatusBadge({
    super.key,
    required this.label,
    this.tone = AgriTone.green,
    this.icon,
    this.maxLines,
  });

  @override
  Widget build(BuildContext context) {
    final (bg, fg, border) = toneColors(tone);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 13, color: fg),
            const SizedBox(width: 5),
          ],
          Flexible(
            child: Text(
              label,
              maxLines: maxLines,
              overflow: maxLines != null ? TextOverflow.ellipsis : null,
              softWrap: maxLines == null,
              style: TextStyle(color: fg, fontSize: 11.5, fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }
}

/// Compact modern visual tile (tinted card with icon badge + concise label)
/// used instead of vertical bullet lists.
class AgriMiniFeatureTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String? subtitle;
  final AgriTone tone;
  final VoidCallback? onTap;

  const AgriMiniFeatureTile({
    super.key,
    required this.icon,
    required this.title,
    this.subtitle,
    this.tone = AgriTone.green,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final (bg, fg, border) = toneColors(tone);
    final child = Container(
      constraints: const BoxConstraints(minHeight: 84),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
      decoration: BoxDecoration(
        color: bg.withValues(alpha: 0.65),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: border.withValues(alpha: 0.8)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 30,
            height: 30,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.9),
              borderRadius: BorderRadius.circular(9),
            ),
            child: Icon(icon, size: 16, color: fg),
          ),
          const SizedBox(height: 8),
          Text(
            title,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: AppColors.heading,
              height: 1.2,
            ),
          ),
          if (subtitle != null && subtitle!.isNotEmpty) ...[
            const SizedBox(height: 2),
            Text(
              subtitle!,
              style: const TextStyle(
                fontSize: 10.5,
                color: AppColors.textSecondary,
                height: 1.25,
              ),
            ),
          ],
        ],
      ),
    );
    if (onTap == null) return child;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: child,
    );
  }
}

/// Clean visual callout card banner replacing plain bulleted notices.
class AgriInfoBanner extends StatelessWidget {
  final IconData icon;
  final String title;
  final String? subtitle;
  final AgriTone tone;

  const AgriInfoBanner({
    super.key,
    required this.icon,
    required this.title,
    this.subtitle,
    this.tone = AgriTone.green,
  });

  @override
  Widget build(BuildContext context) {
    final (bg, fg, border) = toneColors(tone);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: bg.withValues(alpha: 0.75),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: border),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.88),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, size: 18, color: fg),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: fg,
                    height: 1.25,
                  ),
                ),
                if (subtitle != null && subtitle!.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(
                    subtitle!,
                    style: const TextStyle(
                      fontSize: 11.5,
                      color: AppColors.heading,
                      height: 1.3,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class AgriStatCard extends StatelessWidget {
  final String label;
  final String value;
  final String? sub;
  final IconData icon;
  final AgriTone tone;
  final VoidCallback? onTap;
  final bool expandHeight;

  const AgriStatCard({
    super.key,
    required this.label,
    required this.value,
    this.sub,
    required this.icon,
    this.tone = AgriTone.green,
    this.onTap,
    this.expandHeight = false,
  });

  Widget _buildIconBadge(Color bg, Color fg, {double size = 34}) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Colors.white.withValues(alpha: 0.85),
            bg,
          ],
        ),
        borderRadius: BorderRadius.circular(11),
        border: Border.all(color: Colors.white.withValues(alpha: 0.9)),
        boxShadow: [
          BoxShadow(
            color: fg.withValues(alpha: 0.20),
            blurRadius: 12,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Icon(icon, color: fg, size: size * 0.53),
    );
  }

  @override
  Widget build(BuildContext context) {
    final (bg, fg, _) = toneColors(tone);
    final hasSub = sub != null && sub!.isNotEmpty;

    if (!expandHeight) {
      return AgriCard(
        onTap: onTap,
        padding: const EdgeInsets.all(13),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    label.toUpperCase(),
                    style: const TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.3,
                      color: AppColors.textSecondary,
                      height: 1.25,
                    ),
                  ),
                  const SizedBox(height: 4),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Text(
                      value,
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w700,
                        color: AppColors.heading,
                      ),
                    ),
                  ),
                  if (hasSub) ...[
                    const SizedBox(height: 3),
                    Text(
                      sub!,
                      style: const TextStyle(
                        fontSize: 11,
                        color: AppColors.textSecondary,
                        height: 1.25,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(width: 10),
            _buildIconBadge(bg, fg, size: 40),
          ],
        ),
      );
    }

    return AgriCard(
      onTap: onTap,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Text(
                  label.toUpperCase(),
                  style: const TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.3,
                    color: AppColors.textSecondary,
                    height: 1.2,
                  ),
                ),
              ),
              const SizedBox(width: 6),
              _buildIconBadge(bg, fg, size: 32),
            ],
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(
                  value,
                  style: const TextStyle(
                    fontSize: 19.5,
                    fontWeight: FontWeight.w700,
                    color: AppColors.heading,
                    height: 1.15,
                  ),
                ),
              ),
              if (hasSub) ...[
                const SizedBox(height: 2),
                Text(
                  sub!,
                  style: const TextStyle(
                    fontSize: 10.5,
                    color: AppColors.textSecondary,
                    height: 1.2,
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}

/// Renders a 2-column grid of [AgriStatCard]s with uniform width and height
/// across every row, scaled safely for accessibility text scaling.
class AgriStatGrid extends StatelessWidget {
  final List<AgriStatCard> cards;
  final double spacing;

  const AgriStatGrid({
    super.key,
    required this.cards,
    this.spacing = 10,
  });

  static double computeTileHeight(BuildContext context, double maxWidth) {
    final textScale = MediaQuery.textScalerOf(context).scale(14.0) / 14.0;
    final baseHeight = maxWidth < 330 ? 142.0 : 126.0;
    return (baseHeight * textScale.clamp(1.0, 2.0)).ceilToDouble();
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final tileHeight = computeTileHeight(context, constraints.maxWidth);
        final rows = <Widget>[];
        for (int i = 0; i < cards.length; i += 2) {
          final left = cards[i];
          final right = i + 1 < cards.length ? cards[i + 1] : null;
          if (rows.isNotEmpty) rows.add(SizedBox(height: spacing));
          rows.add(
            Row(
              children: [
                Expanded(
                  child: SizedBox(
                    height: tileHeight,
                    child: AgriStatCard(
                      key: left.key,
                      label: left.label,
                      value: left.value,
                      sub: left.sub,
                      icon: left.icon,
                      tone: left.tone,
                      onTap: left.onTap,
                      expandHeight: true,
                    ),
                  ),
                ),
                SizedBox(width: spacing),
                Expanded(
                  child: right != null
                      ? SizedBox(
                          height: tileHeight,
                          child: AgriStatCard(
                            key: right.key,
                            label: right.label,
                            value: right.value,
                            sub: right.sub,
                            icon: right.icon,
                            tone: right.tone,
                            onTap: right.onTap,
                            expandHeight: true,
                          ),
                        )
                      : const SizedBox.shrink(),
                ),
              ],
            ),
          );
        }
        return Column(mainAxisSize: MainAxisSize.min, children: rows);
      },
    );
  }
}

/// Matching 2-column skeleton grid so stat cards do not jump after loading.
class AgriStatGridSkeleton extends StatelessWidget {
  final int count;
  final double spacing;

  const AgriStatGridSkeleton({
    super.key,
    this.count = 4,
    this.spacing = 10,
  });

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final tileHeight = AgriStatGrid.computeTileHeight(context, constraints.maxWidth);
        final rows = <Widget>[];
        for (int i = 0; i < count; i += 2) {
          if (rows.isNotEmpty) rows.add(SizedBox(height: spacing));
          rows.add(
            Row(
              children: [
                Expanded(child: AgriSkeletonBox(height: tileHeight)),
                SizedBox(width: spacing),
                Expanded(
                  child: i + 1 < count
                      ? AgriSkeletonBox(height: tileHeight)
                      : const SizedBox.shrink(),
                ),
              ],
            ),
          );
        }
        return Column(mainAxisSize: MainAxisSize.min, children: rows);
      },
    );
  }
}

class AgriFilterOption<T> {
  final T value;
  final String label;
  final IconData? icon;

  const AgriFilterOption({required this.value, required this.label, this.icon});
}

class AgriFilterChips<T> extends StatelessWidget {
  final List<AgriFilterOption<T>> options;
  final T value;
  final ValueChanged<T> onChanged;

  const AgriFilterChips({
    super.key,
    required this.options,
    required this.value,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: options.map((opt) {
          final active = opt.value == value;
          return Padding(
            padding: const EdgeInsets.only(right: 8),
            child: InkWell(
              onTap: () => onChanged(opt.value),
              borderRadius: BorderRadius.circular(12),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 140),
                padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 9),
                decoration: BoxDecoration(
                  color: active ? AppColors.primarySoft : Colors.white.withValues(alpha: 0.90),
                  borderRadius: BorderRadius.circular(13),
                  border: Border.all(
                    color: active ? AppColors.primarySoftBorder : AppColors.border,
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (opt.icon != null) ...[
                      Icon(
                        opt.icon,
                        size: 15,
                        color: active ? AppColors.primary : AppColors.textSecondary,
                      ),
                      const SizedBox(width: 6),
                    ],
                    Text(
                      opt.label,
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        color: active ? AppColors.primary : AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }
}

class AgriEmptyState extends StatelessWidget {
  final IconData icon;
  final String title;
  final String description;
  final Widget? action;

  const AgriEmptyState({
    super.key,
    required this.icon,
    required this.title,
    required this.description,
    this.action,
  });

  @override
  Widget build(BuildContext context) {
    return AgriCard(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              color: AppColors.primarySoft,
              borderRadius: BorderRadius.circular(18),
              boxShadow: [
                BoxShadow(
                  color: AppColors.primary.withValues(alpha: 0.18),
                  blurRadius: 16,
                  offset: const Offset(0, 6),
                ),
              ],
            ),
            child: Icon(icon, color: AppColors.primary, size: 28),
          ),
          const SizedBox(height: 14),
          Text(
            title,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: AppColors.heading),
          ),
          const SizedBox(height: 6),
          Text(
            description,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 12.5, color: AppColors.textSecondary, height: 1.5),
          ),
          if (action != null) ...[
            const SizedBox(height: 16),
            action!,
          ],
        ],
      ),
    );
  }
}

class AgriSkeletonBox extends StatefulWidget {
  final double height;
  final double? width;
  final double radius;

  const AgriSkeletonBox({super.key, this.height = 100, this.width, this.radius = 18});

  @override
  State<AgriSkeletonBox> createState() => _AgriSkeletonBoxState();
}

class _AgriSkeletonBoxState extends State<AgriSkeletonBox> with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1100),
  )..repeat(reverse: true);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: Tween<double>(begin: 0.45, end: 0.9).animate(_controller),
      child: Container(
        width: widget.width ?? double.infinity,
        height: widget.height,
        decoration: BoxDecoration(
          color: AppColors.border,
          borderRadius: BorderRadius.circular(widget.radius),
        ),
      ),
    );
  }
}

class AgriNetworkImage extends StatelessWidget {
  final String? urlOrPath;
  final double height;
  final double? width;
  final BoxFit fit;
  final BorderRadius? borderRadius;
  final IconData fallbackIcon;

  const AgriNetworkImage({
    super.key,
    required this.urlOrPath,
    this.height = 160,
    this.width,
    this.fit = BoxFit.cover,
    this.borderRadius,
    this.fallbackIcon = Icons.eco_rounded,
  });

  @override
  Widget build(BuildContext context) {
    final resolved = AppConfig.resolveAssetUrl(urlOrPath);
    final widgetContent = resolved.isEmpty
        ? _fallback()
        : Image.network(
            resolved,
            width: width ?? double.infinity,
            height: height,
            fit: fit,
            loadingBuilder: (_, child, progress) {
              if (progress == null) return child;
              return Container(
                width: width ?? double.infinity,
                height: height,
                color: AppColors.background,
                child: const Center(
                  child: SizedBox(
                    width: 22,
                    height: 22,
                    child: CircularProgressIndicator(strokeWidth: 2.2, color: AppColors.primary),
                  ),
                ),
              );
            },
            errorBuilder: (_, _, _) => _fallback(),
          );

    if (borderRadius != null) {
      return ClipRRect(borderRadius: borderRadius!, child: widgetContent);
    }
    return widgetContent;
  }

  Widget _fallback() => Container(
        width: width ?? double.infinity,
        height: height,
        color: AppColors.background,
        child: Icon(fallbackIcon, size: 36, color: AppColors.primary.withValues(alpha: 0.45)),
      );
}

class AgriOrderStepper extends StatelessWidget {
  final String status;

  const AgriOrderStepper({super.key, required this.status});

  static const _steps = [
    ('pending', 'Menunggu', Icons.schedule_rounded),
    ('confirmed', 'Dikonfirmasi', Icons.check_rounded),
    ('preparing', 'Disiapkan', Icons.inventory_2_outlined),
    ('ready_at_gate', 'Siap Gate', Icons.location_on_outlined),
    ('completed', 'Selesai', Icons.verified_rounded),
  ];

  @override
  Widget build(BuildContext context) {
    if (status == 'cancelled') {
      return const AgriStatusBadge(
        label: 'Pesanan Dibatalkan',
        tone: AgriTone.rose,
        icon: Icons.cancel_outlined,
      );
    }

    final currentStep = AppConfig.getOrderStatusMeta(status).step;
    return LayoutBuilder(
      builder: (context, constraints) {
        return Stack(
          alignment: Alignment.topCenter,
          children: [
            Positioned(
              top: 14,
              left: constraints.maxWidth / (_steps.length * 2),
              right: constraints.maxWidth / (_steps.length * 2),
              child: Row(
                children: List.generate(_steps.length - 1, (i) {
                  final stepNum = i + 1;
                  final passed = currentStep > stepNum;
                  return Expanded(
                    child: Container(
                      height: 2,
                      color: passed ? AppColors.primary : AppColors.border,
                    ),
                  );
                }),
              ),
            ),
            Row(
              children: List.generate(_steps.length, (idx) {
                final stepNum = idx + 1;
                final (_, label, icon) = _steps[idx];
                final isDone = currentStep >= stepNum;
                final isCurrent = currentStep == stepNum;

                return Expanded(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 30,
                        height: 30,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: isCurrent
                              ? AppColors.primary
                              : isDone
                                  ? AppColors.primarySoft
                                  : AppColors.background,
                          border: Border.all(
                            color: isCurrent || isDone ? AppColors.primary : AppColors.border,
                          ),
                        ),
                        child: Icon(
                          icon,
                          size: 15,
                          color: isCurrent
                              ? Colors.white
                              : isDone
                                  ? AppColors.primary
                                  : AppColors.textSecondary,
                        ),
                      ),
                      const SizedBox(height: 5),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 2),
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            label,
                            maxLines: 1,
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w600,
                              color: isCurrent
                                  ? AppColors.heading
                                  : isDone
                                      ? AppColors.primary
                                      : AppColors.textSecondary,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              }),
            ),
          ],
        );
      },
    );
  }
}

/// Inline error callout used inside modal sheets so errors are never hidden behind the sheet.
class AgriSheetErrorBanner extends StatelessWidget {
  final String? error;

  const AgriSheetErrorBanner({super.key, required this.error});

  @override
  Widget build(BuildContext context) {
    if (error == null || error!.trim().isEmpty) return const SizedBox.shrink();
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.roseBg,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.roseBorder),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.error_outline_rounded, size: 17, color: AppColors.roseText),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              error!,
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: AppColors.roseText,
                height: 1.35,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

Future<T?> showAgriFormSheet<T>(
  BuildContext context, {
  required String title,
  String? subtitle,
  required Widget Function(BuildContext sheetContext) builder,
}) {
  return showModalBottomSheet<T>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    barrierColor: AppColors.heading.withValues(alpha: 0.34),
    backgroundColor: Colors.transparent,
    builder: (sheetCtx) {
      final media = MediaQuery.of(sheetCtx);
      final availableHeight = (media.size.height - media.viewInsets.bottom - media.padding.top)
          .clamp(160.0, media.size.height);
      return Padding(
        padding: EdgeInsets.only(bottom: media.viewInsets.bottom),
        child: ClipRRect(
          borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 14, sigmaY: 14),
            child: Container(
              constraints: BoxConstraints(
                maxHeight: availableHeight * 0.92,
              ),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.92),
                borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
                border: Border(
                  top: BorderSide(color: Colors.white.withValues(alpha: 0.9), width: 1.5),
                ),
                boxShadow: [
                  BoxShadow(
                    color: AppColors.heading.withValues(alpha: 0.14),
                    blurRadius: 28,
                    offset: const Offset(0, -6),
                  ),
                ],
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: double.infinity,
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [
                          Colors.white.withValues(alpha: 0.85),
                          AppColors.primarySoft.withValues(alpha: 0.32),
                        ],
                      ),
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const SizedBox(height: 10),
                        Container(
                          width: 44,
                          height: 4.5,
                          decoration: BoxDecoration(
                            color: AppColors.primary.withValues(alpha: 0.25),
                            borderRadius: BorderRadius.circular(99),
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.fromLTRB(20, 14, 14, 12),
                          child: Row(
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      title,
                                      style: const TextStyle(
                                        fontSize: 17,
                                        fontWeight: FontWeight.w700,
                                        color: AppColors.heading,
                                      ),
                                    ),
                                    if (subtitle != null && subtitle.isNotEmpty) ...[
                                      const SizedBox(height: 2),
                                      Text(
                                        subtitle,
                                        style: const TextStyle(
                                          fontSize: 12,
                                          color: AppColors.textSecondary,
                                        ),
                                      ),
                                    ],
                                  ],
                                ),
                              ),
                              IconButton(
                                onPressed: () => Navigator.of(sheetCtx).pop(),
                                icon: const Icon(
                                  Icons.close_rounded,
                                  color: AppColors.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Divider(height: 1),
                  Flexible(
                    child: Material(
                      color: AppColors.surface.withValues(alpha: 0.96),
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
                        child: builder(sheetCtx),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    },
  );
}

Future<void> showAgriImageLightbox(
  BuildContext context, {
  required String urlOrPath,
  String? title,
  String? subtitle,
  String? badge,
}) {
  final resolved = AppConfig.resolveAssetUrl(urlOrPath);
  if (resolved.isEmpty) return Future.value();

  return showGeneralDialog<void>(
    context: context,
    barrierDismissible: true,
    barrierLabel: 'Tutup pratinjau gambar',
    barrierColor: Colors.transparent,
    transitionDuration: const Duration(milliseconds: 180),
    pageBuilder: (dialogCtx, _, _) {
      return Material(
        color: Colors.transparent,
        child: Stack(
          fit: StackFit.expand,
          children: [
            GestureDetector(
              onTap: () => Navigator.of(dialogCtx).pop(),
              child: BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 14, sigmaY: 14),
                child: Container(
                  color: AppColors.heading.withValues(alpha: 0.72),
                ),
              ),
            ),
            SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 20),
                child: Column(
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              if (badge != null && badge.isNotEmpty)
                                Container(
                                  margin: const EdgeInsets.only(bottom: 6),
                                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                  decoration: BoxDecoration(
                                    color: Colors.white.withValues(alpha: 0.16),
                                    borderRadius: BorderRadius.circular(999),
                                    border: Border.all(color: Colors.white.withValues(alpha: 0.30)),
                                  ),
                                  child: Text(
                                    badge,
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 11,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                              if (title != null && title.isNotEmpty)
                                Text(
                                  title,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 15.5,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              if (subtitle != null && subtitle.isNotEmpty)
                                Text(
                                  subtitle,
                                  style: TextStyle(
                                    color: Colors.white.withValues(alpha: 0.8),
                                    fontSize: 12,
                                  ),
                                ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 10),
                        ElevatedButton.icon(
                          onPressed: () => Navigator.of(dialogCtx).pop(),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.white.withValues(alpha: 0.92),
                            foregroundColor: AppColors.heading,
                            elevation: 6,
                            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
                          ),
                          icon: const Icon(Icons.close_rounded, size: 17),
                          label: const Text(
                            'Tutup',
                            style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    Expanded(
                      child: Center(
                        child: InteractiveViewer(
                          minScale: 1,
                          maxScale: 4,
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(22),
                            child: Image.network(
                              resolved,
                              fit: BoxFit.contain,
                              loadingBuilder: (_, child, progress) {
                                if (progress == null) return child;
                                return const SizedBox(
                                  width: 48,
                                  height: 48,
                                  child: CircularProgressIndicator(color: Colors.white),
                                );
                              },
                              errorBuilder: (_, _, _) => Container(
                                padding: const EdgeInsets.all(24),
                                decoration: BoxDecoration(
                                  color: Colors.white.withValues(alpha: 0.14),
                                  borderRadius: BorderRadius.circular(20),
                                ),
                                child: const Icon(Icons.broken_image_outlined, color: Colors.white, size: 42),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      );
    },
    transitionBuilder: (_, animation, _, child) {
      final curved = CurvedAnimation(parent: animation, curve: Curves.easeOutCubic);
      return FadeTransition(
        opacity: curved,
        child: ScaleTransition(
          scale: Tween<double>(begin: 0.96, end: 1.0).animate(curved),
          child: child,
        ),
      );
    },
  );
}

