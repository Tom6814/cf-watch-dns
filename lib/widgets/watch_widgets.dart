import 'package:material_ui/material_ui.dart';

import '../theme.dart';

class WatchScaffold extends StatelessWidget {
  const WatchScaffold({
    super.key,
    required this.title,
    required this.child,
    this.subtitle,
    this.actions = const [],
    this.bottom,
    this.showBack = true,
  });

  final String title;
  final String? subtitle;
  final Widget child;
  final List<Widget> actions;
  final Widget? bottom;
  final bool showBack;

  @override
  Widget build(BuildContext context) {
    final canPop = Navigator.of(context).canPop();
    final width = MediaQuery.sizeOf(context).width;
    final keyboardOpen = MediaQuery.viewInsetsOf(context).bottom > 0;
    final horizontalPadding = width < 320 ? 14.0 : 22.0;
    final compact = width < 320;
    final verticalPadding = compact ? 10.0 : 18.0;
    return SwipeBack(
      child: Scaffold(
        resizeToAvoidBottomInset: true,
        body: SafeArea(
          child: Padding(
            padding: EdgeInsets.fromLTRB(
              horizontalPadding,
              verticalPadding,
              horizontalPadding,
              verticalPadding,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    if (showBack && canPop) ...[
                      WatchIconButton(
                        icon: Icons.arrow_back_rounded,
                        tooltip: '返回',
                        onPressed: () => Navigator.of(context).maybePop(),
                      ),
                      const SizedBox(width: 10),
                    ],
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: Theme.of(context).textTheme.headlineSmall
                                ?.copyWith(fontSize: compact ? 22 : null),
                          ),
                          if (subtitle != null) ...[
                            const SizedBox(height: 3),
                            Text(
                              subtitle!,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: Theme.of(context).textTheme.bodyMedium
                                  ?.copyWith(fontSize: compact ? 14 : null),
                            ),
                          ],
                        ],
                      ),
                    ),
                    ...actions,
                  ],
                ),
                SizedBox(height: compact ? 10 : 16),
                Expanded(child: child),
                if (bottom != null && !keyboardOpen) ...[
                  SizedBox(height: compact ? 8 : 12),
                  bottom!,
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class SwipeBack extends StatefulWidget {
  const SwipeBack({super.key, required this.child});

  final Widget child;

  @override
  State<SwipeBack> createState() => _SwipeBackState();
}

class _SwipeBackState extends State<SwipeBack> {
  double? _startX;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.translucent,
      onHorizontalDragStart: (details) => _startX = details.globalPosition.dx,
      onHorizontalDragEnd: (details) {
        final velocity = details.primaryVelocity ?? 0;
        final startX = _startX ?? 999;
        final leftSwipe = velocity < -430;
        final leftEdgeRightSwipe = velocity > 650 && startX < 48;
        if ((leftSwipe || leftEdgeRightSwipe) &&
            Navigator.of(context).canPop()) {
          Navigator.of(context).maybePop();
        }
        _startX = null;
      },
      child: widget.child,
    );
  }
}

enum WatchButtonKind { primary, secondary, danger, ghost }

class WatchButton extends StatelessWidget {
  const WatchButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.kind = WatchButtonKind.primary,
    this.loading = false,
    this.height,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final WatchButtonKind kind;
  final bool loading;
  final double? height;

  @override
  Widget build(BuildContext context) {
    final compact = MediaQuery.sizeOf(context).width < 320;
    final effectiveHeight = height ?? (compact ? 48.0 : 58.0);
    final enabled = onPressed != null && !loading;
    final isPrimary = kind == WatchButtonKind.primary;
    final isDanger = kind == WatchButtonKind.danger;
    final isGhost = kind == WatchButtonKind.ghost;

    final foreground = isPrimary
        ? const Color(0xFF201200)
        : isDanger
        ? Colors.white
        : WatchColors.text;
    final background = isDanger
        ? WatchColors.danger
        : isGhost
        ? Colors.transparent
        : WatchColors.surfaceBright;

    return AnimatedOpacity(
      duration: const Duration(milliseconds: 120),
      opacity: enabled || loading ? 1 : 0.48,
      child: Material(
        color: isPrimary ? Colors.transparent : background,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(21),
          side: BorderSide(
            color: isGhost
                ? WatchColors.border
                : isPrimary
                ? Colors.transparent
                : isDanger
                ? WatchColors.danger
                : WatchColors.border,
          ),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(21),
          onTap: enabled ? onPressed : null,
          child: Ink(
            height: effectiveHeight,
            decoration: isPrimary
                ? BoxDecoration(
                    borderRadius: BorderRadius.circular(21),
                    gradient: const LinearGradient(
                      colors: [WatchColors.yellow, WatchColors.primaryDark],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                  )
                : null,
            child: Center(
              child: loading
                  ? SizedBox(
                      width: 25,
                      height: 25,
                      child: CircularProgressIndicator(
                        strokeWidth: 3,
                        color: foreground,
                      ),
                    )
                  : Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (icon != null) ...[
                          Icon(
                            icon,
                            color: foreground,
                            size: compact ? 21 : 24,
                          ),
                          const SizedBox(width: 8),
                        ],
                        Flexible(
                          child: Text(
                            label,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: Theme.of(context).textTheme.labelLarge
                                ?.copyWith(
                                  color: foreground,
                                  fontSize: compact ? 16 : null,
                                ),
                          ),
                        ),
                      ],
                    ),
            ),
          ),
        ),
      ),
    );
  }
}

class WatchIconButton extends StatelessWidget {
  const WatchIconButton({
    super.key,
    required this.icon,
    required this.tooltip,
    required this.onPressed,
    this.color = WatchColors.text,
    this.background = WatchColors.surfaceBright,
    this.size,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback? onPressed;
  final Color color;
  final Color background;
  final double? size;

  @override
  Widget build(BuildContext context) {
    final effectiveSize =
        size ?? (MediaQuery.sizeOf(context).width < 320 ? 42.0 : 46.0);
    return Tooltip(
      message: tooltip,
      child: Material(
        color: background,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: WatchColors.border),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: onPressed,
          child: SizedBox(
            width: effectiveSize,
            height: effectiveSize,
            child: Icon(icon, color: color, size: effectiveSize * 0.55),
          ),
        ),
      ),
    );
  }
}

class WatchCard extends StatelessWidget {
  const WatchCard({
    super.key,
    required this.child,
    this.onTap,
    this.padding = const EdgeInsets.all(16),
  });

  final Widget child;
  final VoidCallback? onTap;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: WatchColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(23),
        side: const BorderSide(color: WatchColors.border),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(23),
        onTap: onTap,
        child: Padding(padding: padding, child: child),
      ),
    );
  }
}

class TypeBadge extends StatelessWidget {
  const TypeBadge(this.type, {super.key});

  final String type;

  @override
  Widget build(BuildContext context) {
    final color = switch (type) {
      'A' => WatchColors.yellow,
      'AAAA' => WatchColors.primary,
      'CNAME' => const Color(0xFFFFC107),
      'MX' => const Color(0xFF8BE9FD),
      'TXT' => const Color(0xFFD8C7FF),
      'NS' => const Color(0xFF91F2B3),
      'SRV' => const Color(0xFFFF9E9E),
      'CAA' => const Color(0xFFFFB68A),
      _ => WatchColors.muted,
    };
    return Container(
      width: 58,
      height: 36,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.16),
        borderRadius: BorderRadius.circular(13),
        border: Border.all(color: color.withValues(alpha: 0.75)),
      ),
      child: Text(
        type,
        maxLines: 1,
        style: TextStyle(
          color: color,
          fontSize: type.length > 4 ? 12 : 14,
          fontWeight: FontWeight.w900,
        ),
      ),
    );
  }
}

class StateMessage extends StatelessWidget {
  const StateMessage({
    super.key,
    required this.icon,
    required this.title,
    this.message,
    this.action,
  });

  final IconData icon;
  final String title;
  final String? message;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 10),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 58, color: WatchColors.primary),
            const SizedBox(height: 14),
            Text(
              title,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.titleLarge,
            ),
            if (message != null) ...[
              const SizedBox(height: 8),
              Text(
                message!,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodyMedium,
              ),
            ],
            if (action != null) ...[const SizedBox(height: 18), action!],
          ],
        ),
      ),
    );
  }
}

void showWatchMessage(
  BuildContext context,
  String message, {
  bool error = false,
}) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: error
            ? const Color(0xFF5A2525)
            : WatchColors.surfaceBright,
        duration: Duration(seconds: error ? 4 : 2),
      ),
    );
}

Future<bool> confirmWatchAction(
  BuildContext context, {
  required String title,
  required String message,
  required String confirmLabel,
  IconData icon = Icons.delete_outline_rounded,
}) async {
  final result = await showDialog<bool>(
    context: context,
    builder: (dialogContext) => Dialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 26, vertical: 28),
      child: Padding(
        padding: const EdgeInsets.all(22),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(title, style: Theme.of(dialogContext).textTheme.titleLarge),
            const SizedBox(height: 10),
            Text(message, style: Theme.of(dialogContext).textTheme.bodyMedium),
            const SizedBox(height: 20),
            WatchButton(
              label: confirmLabel,
              icon: icon,
              kind: WatchButtonKind.danger,
              onPressed: () => Navigator.of(dialogContext).pop(true),
            ),
            const SizedBox(height: 10),
            WatchButton(
              label: '取消',
              kind: WatchButtonKind.secondary,
              onPressed: () => Navigator.of(dialogContext).pop(false),
            ),
          ],
        ),
      ),
    ),
  );
  return result == true;
}
