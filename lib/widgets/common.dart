import 'package:material_ui/material_ui.dart';

import '../models/opening_hours.dart';
import '../models/restaurant.dart';
import '../state/app_state.dart';
import '../theme/brand_colors.dart';
import '../theme/tokens.dart';
import '../l10n/lang.dart';

/// 小标签（折扣、学生价、营业状态等）。
class Tag extends StatelessWidget {
  const Tag({
    super.key,
    required this.label,
    required this.background,
    required this.foreground,
    this.icon,
  });

  final String label;
  final Color background;
  final Color foreground;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final style = Theme.of(context).textTheme.labelSmall?.copyWith(
          color: foreground,
        );
    return DecoratedBox(
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(Radii.pill),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: Space.sm,
          vertical: Space.xxs + 1,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) ...[
              Icon(icon, size: 12, color: foreground),
              const SizedBox(width: Space.xs),
            ],
            Text(label, style: style),
          ],
        ),
      ),
    );
  }
}

/// 营业状态标签。
class OpenStatusTag extends StatelessWidget {
  const OpenStatusTag({super.key, required this.status});

  final OpenStatus status;

  @override
  Widget build(BuildContext context) {
    final brand = context.brand;
    final (bg, fg, icon) = switch (status.state) {
      OpenState.open => (brand.openBg, brand.openFg, Icons.schedule),
      OpenState.closingSoon => (brand.dealBg, brand.dealFg, Icons.timelapse),
      OpenState.closed => (
          brand.closedBg,
          brand.closedFg,
          Icons.bedtime_outlined,
        ),
      OpenState.unknown => (brand.closedBg, brand.closedFg, Icons.help_outline),
    };
    return Tag(label: status.label, background: bg, foreground: fg, icon: icon);
  }
}

/// 折扣标签。
class DealTag extends StatelessWidget {
  const DealTag({super.key, this.label});

  /// 不传时显示"有折扣"。
  final String? label;

  @override
  Widget build(BuildContext context) {
    final brand = context.brand;
    return Tag(
      label: label ?? tr('有折扣', 'Deals'),
      background: brand.dealBg,
      foreground: brand.dealFg,
      icon: Icons.local_offer,
    );
  }
}

/// 学生价标签。
class StudentTag extends StatelessWidget {
  const StudentTag({super.key});

  @override
  Widget build(BuildContext context) {
    final brand = context.brand;
    return Tag(
      label: tr('学生价', 'Student deals'),
      background: brand.studentBg,
      foreground: brand.studentFg,
      icon: Icons.school,
    );
  }
}

/// 菜系图标块。
class CuisineAvatar extends StatelessWidget {
  const CuisineAvatar({super.key, required this.cuisine, this.size = 48});

  final Cuisine cuisine;
  final double size;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return SizedBox.square(
      dimension: size,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: scheme.primaryContainer,
          borderRadius: BorderRadius.circular(size * 0.28),
        ),
        child: Icon(
          cuisine.icon,
          size: size * 0.5,
          color: scheme.onPrimaryContainer,
          semanticLabel: cuisine.label,
        ),
      ),
    );
  }
}

/// 收藏按钮：心形切换时缩放回弹。
class FavoriteButton extends StatelessWidget {
  const FavoriteButton({
    super.key,
    required this.isFavorite,
    required this.onPressed,
    this.size = 22,
    this.compact = false,
  });

  final bool isFavorite;
  final VoidCallback onPressed;
  final double size;

  /// 紧凑模式：去掉 IconButton 默认的 48px 点击区，放进卡片标题行。
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final brand = context.brand;
    final muted = Theme.of(context).colorScheme.onSurfaceVariant;
    return IconButton(
      onPressed: onPressed,
      tooltip: isFavorite ? tr('取消收藏', 'Remove from saved') : tr('收藏', 'Saved'),
      visualDensity: VisualDensity.compact,
      style: compact
          ? IconButton.styleFrom(
              minimumSize: const Size(32, 32),
              padding: EdgeInsets.zero,
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            )
          : null,
      icon: AnimatedSwitcher(
        duration: Motion.normal,
        transitionBuilder: (child, animation) => ScaleTransition(
          scale: CurvedAnimation(parent: animation, curve: Motion.emphasized),
          child: FadeTransition(opacity: animation, child: child),
        ),
        child: Icon(
          isFavorite ? Icons.favorite : Icons.favorite_border,
          key: ValueKey(isFavorite),
          size: size,
          color: isFavorite ? brand.favorite : muted,
        ),
      ),
    );
  }
}

/// 品牌标识。
class BrandMark extends StatelessWidget {
  const BrandMark({super.key, this.size = 40});

  final double size;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return SizedBox.square(
      dimension: size,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: scheme.primary,
          borderRadius: BorderRadius.circular(size * 0.3),
        ),
        child: Icon(
          Icons.ramen_dining,
          size: size * 0.55,
          color: scheme.onPrimary,
        ),
      ),
    );
  }
}

/// 空状态 / 错误状态。
class EmptyState extends StatelessWidget {
  const EmptyState({
    super.key,
    required this.icon,
    required this.title,
    this.message,
    this.actionLabel,
    this.onAction,
  });

  final IconData icon;
  final String title;
  final String? message;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 320),
        child: Padding(
          padding: const EdgeInsets.all(Space.xxl),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox.square(
                dimension: 64,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: scheme.surfaceContainerHigh,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(icon, size: 30, color: scheme.onSurfaceVariant),
                ),
              ),
              const SizedBox(height: Space.lg),
              Text(
                title,
                style: theme.textTheme.titleMedium,
                textAlign: TextAlign.center,
              ),
              if (message != null) ...[
                const SizedBox(height: Space.xs),
                Text(
                  message!,
                  style: theme.textTheme.bodySmall,
                  textAlign: TextAlign.center,
                ),
              ],
              if (actionLabel != null && onAction != null) ...[
                const SizedBox(height: Space.lg),
                OutlinedButton(onPressed: onAction, child: Text(actionLabel!)),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// 骨架屏卡片：透明度循环呼吸，表示正在加载。
class SkeletonCard extends StatefulWidget {
  const SkeletonCard({super.key});

  @override
  State<SkeletonCard> createState() => _SkeletonCardState();
}

class _SkeletonCardState extends State<SkeletonCard>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  )..repeat(reverse: true);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    Widget block(double width, double height) => Container(
          width: width,
          height: height,
          decoration: BoxDecoration(
            color: scheme.surfaceContainerHighest,
            borderRadius: BorderRadius.circular(Radii.sm),
          ),
        );

    return FadeTransition(
      opacity: Tween<double>(begin: 0.45, end: 1).animate(_controller),
      child: Container(
        padding: const EdgeInsets.all(Space.md),
        decoration: BoxDecoration(
          color: scheme.surface,
          borderRadius: BorderRadius.circular(Radii.lg),
          border: Border.all(color: scheme.outlineVariant),
        ),
        child: Row(
          children: [
            block(48, 48),
            const SizedBox(width: Space.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  block(140, 14),
                  const SizedBox(height: Space.sm),
                  block(90, 10),
                  const SizedBox(height: Space.sm),
                  block(120, 16),
                ],
              ),
            ),
            block(40, 20),
          ],
        ),
      ),
    );
  }
}

/// 底部面板顶部的拖动条。
class Grabber extends StatelessWidget {
  const Grabber({super.key});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Container(
        width: 36,
        height: 4,
        margin: const EdgeInsets.symmetric(vertical: Space.sm),
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.outline,
          borderRadius: BorderRadius.circular(Radii.pill),
        ),
      ),
    );
  }
}

/// 列表项的入场动画：淡入 + 上移 12px，按序号错开（最多延迟 240ms）。
class FadeSlideIn extends StatelessWidget {
  const FadeSlideIn({super.key, required this.index, required this.child});

  final int index;
  final Widget child;

  static const int _baseMs = 260;

  @override
  Widget build(BuildContext context) {
    final delayMs = ((index % AppState.pageSize) * 30).clamp(0, 240);
    final totalMs = _baseMs + delayMs;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: Duration(milliseconds: totalMs),
      curve: Interval(delayMs / totalMs, 1, curve: Motion.curve),
      builder: (context, t, child) => Opacity(
        opacity: t,
        child: Transform.translate(
          offset: Offset(0, (1 - t) * 12),
          child: child,
        ),
      ),
      child: child,
    );
  }
}
