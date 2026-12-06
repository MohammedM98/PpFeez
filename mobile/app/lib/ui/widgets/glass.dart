import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';

/// Deep navy page with the blue glow at the top (SPEC §9 bgGlow).
class GlowBackground extends StatelessWidget {
  const GlowBackground({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: const BoxDecoration(
      color: AppColors.bgDeep,
      gradient: RadialGradient(
        center: Alignment(0, -1.25),
        radius: 1.1,
        colors: [AppColors.glowTop, AppColors.glowMid, AppColors.bgDeep],
        stops: [0, 0.45, 1],
      ),
    ),
    child: child,
  );
}

/// A screen: glow background, transparent scaffold.
class AppPage extends StatelessWidget {
  const AppPage({
    super.key,
    required this.body,
    this.title,
    this.actions,
    this.bottom,
  });
  final Widget body;
  final String? title;
  final List<Widget>? actions;
  final Widget? bottom;

  @override
  Widget build(BuildContext context) => GlowBackground(
    child: Scaffold(
      backgroundColor: Colors.transparent,
      appBar: title == null
          ? null
          : AppBar(title: Text(title!), actions: actions),
      body: body,
      bottomNavigationBar: bottom,
    ),
  );
}

/// Dark glass card: translucent surface, hairline border, large radius.
class GlassCard extends StatelessWidget {
  const GlassCard({
    super.key,
    required this.child,
    this.onTap,
    this.onLongPress,
    this.padding = const EdgeInsets.all(16),
    this.radius = AppRadius.card,
    this.borderColor = AppColors.border,
    this.color = AppColors.surface,
  });
  final Widget child;
  final VoidCallback? onTap, onLongPress;
  final EdgeInsetsGeometry padding;
  final double radius;
  final Color borderColor, color;

  @override
  Widget build(BuildContext context) {
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(radius),
      side: BorderSide(
        color: borderColor,
        width: borderColor == AppColors.border ? 1 : 1.5,
      ),
    );
    return Material(
      color: color,
      shape: shape,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        onLongPress: onLongPress,
        child: Padding(padding: padding, child: child),
      ),
    );
  }
}

/// "Latest transfers ........ See all"
class SectionHeader extends StatelessWidget {
  const SectionHeader(this.title, {super.key, this.action, this.onAction});
  final String title;
  final String? action;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(4, 20, 4, 8),
    child: Row(
      children: [
        Expanded(
          child: Text(
            title,
            style: Theme.of(context).textTheme.titleMedium,
            semanticsLabel: title,
          ),
        ),
        if (action != null)
          TextButton(onPressed: onAction, child: Text(action!)),
      ],
    ),
  );
}

class EmptyState extends StatelessWidget {
  const EmptyState({
    super.key,
    required this.icon,
    required this.title,
    this.hint,
  });
  final IconData icon;
  final String title;
  final String? hint;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 40, horizontal: 24),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        IconCircle(icon, size: 64),
        const SizedBox(height: 16),
        Text(
          title,
          style: Theme.of(context).textTheme.titleMedium,
          textAlign: TextAlign.center,
        ),
        if (hint != null) ...[
          const SizedBox(height: 6),
          Text(
            hint!,
            style: Theme.of(context).textTheme.bodySmall,
            textAlign: TextAlign.center,
          ),
        ],
      ],
    ),
  );
}

/// Thin line icon inside a surface circle (SPEC §9 icons).
class IconCircle extends StatelessWidget {
  const IconCircle(
    this.icon, {
    super.key,
    this.size = 44,
    this.color = AppColors.textPrimary,
    this.fill,
  });
  final IconData icon;
  final double size;
  final Color color;
  final Color? fill;

  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    decoration: BoxDecoration(
      shape: BoxShape.circle,
      color: fill ?? AppColors.surfaceHigh,
      border: Border.all(color: AppColors.border),
    ),
    child: Icon(icon, size: size * 0.45, color: color),
  );
}
