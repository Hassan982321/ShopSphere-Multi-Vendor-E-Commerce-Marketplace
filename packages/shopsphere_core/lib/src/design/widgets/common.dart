import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../config/bootstrap.dart';
import '../../data/repositories.dart';
import '../tokens.dart';

enum AppButtonVariant { primary, secondary, text }

/// The single button component used across the apps. Shows a spinner while [loading].
class AppButton extends StatelessWidget {
  const AppButton({super.key, required this.label, this.onPressed, this.icon, this.variant = AppButtonVariant.primary, this.loading = false, this.expand = false, this.compact = false});
  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final AppButtonVariant variant;
  final bool loading;
  final bool expand;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final onTap = loading ? null : onPressed;
    final fg = variant == AppButtonVariant.primary ? Colors.white : AppColors.primary;
    final child = Row(
      mainAxisSize: MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        if (loading)
          SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: variant == AppButtonVariant.primary ? Colors.white : AppColors.primary))
        else if (icon != null)
          Icon(icon, size: compact ? 16 : 18, color: onTap == null && variant != AppButtonVariant.primary ? AppColors.disabledText : (onTap == null ? null : fg)),
        if (loading || icon != null) const SizedBox(width: 8),
        Flexible(child: Text(label, overflow: TextOverflow.ellipsis)),
      ],
    );
    final style = compact
        ? ButtonStyle(
            minimumSize: const WidgetStatePropertyAll(Size(40, 36)),
            padding: const WidgetStatePropertyAll(EdgeInsets.symmetric(horizontal: 14, vertical: 8)),
            textStyle: WidgetStatePropertyAll(Theme.of(context).textTheme.labelMedium),
            shape: WidgetStatePropertyAll(RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadius.sm))),
          )
        : null;
    final button = switch (variant) {
      AppButtonVariant.primary => FilledButton(onPressed: onTap, style: style, child: child),
      AppButtonVariant.secondary => OutlinedButton(onPressed: onTap, style: style, child: child),
      AppButtonVariant.text => TextButton(onPressed: onTap, style: style, child: child),
    };
    return expand ? SizedBox(width: double.infinity, child: button) : button;
  }
}

/// White rounded surface with the soft brand shadow.
class AppCard extends StatelessWidget {
  const AppCard({super.key, required this.child, this.padding = const EdgeInsets.all(AppSpace.md), this.onTap, this.tinted = false, this.flat = false, this.color});
  final Widget child;
  final EdgeInsetsGeometry padding;
  final VoidCallback? onTap;
  final bool tinted;
  final bool flat;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final bg = color ?? (tinted ? AppColors.lightBlue : AppColors.card);
    return Container(
      decoration: BoxDecoration(
        color: bg,
        borderRadius: AppRadius.card,
        boxShadow: tinted || flat || color != null ? null : AppShadows.soft,
        border: flat ? Border.all(color: AppColors.divider) : null,
      ),
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(borderRadius: AppRadius.card, onTap: onTap, child: Padding(padding: padding, child: child)),
      ),
    );
  }
}

class AppBadge extends StatelessWidget {
  const AppBadge(this.label, {super.key, this.tone = Tone.info, this.icon});
  final String label;
  final Tone tone;
  final IconData? icon;
  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
        decoration: BoxDecoration(color: tone.background, borderRadius: BorderRadius.circular(7)),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          if (icon != null) ...[Icon(icon, size: 11, color: tone.foreground), const SizedBox(width: 3)],
          Flexible(child: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700, color: tone.foreground, height: 1.2))),
        ]),
      );
}

/// Rounded square icon holder in light blue (or a tone).
class IconBox extends StatelessWidget {
  const IconBox(this.icon, {super.key, this.tone, this.size = 38, this.background});
  final IconData icon;
  final Tone? tone;
  final double size;
  final Color? background;
  @override
  Widget build(BuildContext context) => Container(
        width: size,
        height: size,
        decoration: BoxDecoration(color: background ?? tone?.background ?? AppColors.lightBlue, borderRadius: BorderRadius.circular(size * 0.32)),
        child: Icon(icon, size: size * 0.5, color: tone?.foreground ?? AppColors.primary),
      );
}

class SectionHeader extends StatelessWidget {
  const SectionHeader(this.title, {super.key, this.actionLabel = 'See All', this.onAction, this.trailing, this.padding = const EdgeInsets.fromLTRB(16, 22, 16, 10)});
  final String title;
  final String actionLabel;
  final VoidCallback? onAction;
  final Widget? trailing;
  final EdgeInsetsGeometry padding;
  @override
  Widget build(BuildContext context) => Padding(
        padding: padding,
        child: Row(children: [
          Expanded(child: Text(title, style: Theme.of(context).textTheme.titleMedium)),
          ?trailing,
          if (onAction != null)
            InkWell(
              onTap: onAction,
              borderRadius: BorderRadius.circular(8),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                child: Row(children: [
                  Text(actionLabel, style: const TextStyle(color: AppColors.primary, fontWeight: FontWeight.w600, fontSize: 13)),
                  const SizedBox(width: 2),
                  const Icon(Icons.arrow_forward_rounded, size: 15, color: AppColors.primary),
                ]),
              ),
            ),
        ]),
      );
}

/// A tappable list row with an icon box, used for menus and detail lines.
class InfoRow extends StatelessWidget {
  const InfoRow({super.key, required this.icon, required this.title, this.subtitle, this.trailing, this.onTap, this.tone, this.showChevron});
  final IconData icon;
  final String title;
  final String? subtitle;
  final Widget? trailing;
  final VoidCallback? onTap;
  final Tone? tone;
  final bool? showChevron;
  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 10),
        child: Row(children: [
          IconBox(icon, tone: tone, size: 36),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(title, style: t.bodyMedium!.copyWith(fontWeight: FontWeight.w600, color: tone == Tone.error ? AppColors.error : null)),
              if (subtitle != null) Text(subtitle!, style: t.bodySmall),
            ]),
          ),
          ?trailing,
          if (showChevron ?? onTap != null) const Padding(padding: EdgeInsets.only(left: 4), child: Icon(Icons.chevron_right_rounded, color: AppColors.textSecondary)),
        ]),
      ),
    );
  }
}

class EmptyState extends StatelessWidget {
  const EmptyState({super.key, required this.icon, required this.title, this.message, this.actionLabel, this.onAction});
  final IconData icon;
  final String title;
  final String? message;
  final String? actionLabel;
  final VoidCallback? onAction;
  @override
  Widget build(BuildContext context) => Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            IconBox(icon, size: 64),
            const SizedBox(height: 16),
            Text(title, textAlign: TextAlign.center, style: Theme.of(context).textTheme.titleMedium),
            if (message != null) ...[const SizedBox(height: 6), Text(message!, textAlign: TextAlign.center, style: Theme.of(context).textTheme.bodySmall)],
            if (actionLabel != null && onAction != null) ...[const SizedBox(height: 18), AppButton(label: actionLabel!, onPressed: onAction)],
          ]),
        ),
      );
}

String friendlyError(Object error) {
  if (error is AppException) return error.message;
  if (error is PreviewModeException) return error.message;
  final s = error.toString();
  if (s.contains('SocketException') || s.contains('Failed host lookup')) return 'No internet connection. Check your network and try again.';
  return 'Something went wrong. Please try again.';
}

class ErrorState extends StatelessWidget {
  const ErrorState({super.key, required this.error, this.onRetry});
  final Object error;
  final VoidCallback? onRetry;
  @override
  Widget build(BuildContext context) {
    final offline = friendlyError(error).startsWith('No internet');
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          IconBox(offline ? Icons.wifi_off_rounded : Icons.error_outline_rounded, tone: Tone.error, size: 64),
          const SizedBox(height: 16),
          Text(offline ? 'No connection' : 'Could not load this', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 6),
          Text(friendlyError(error), textAlign: TextAlign.center, style: Theme.of(context).textTheme.bodySmall),
          if (onRetry != null) ...[const SizedBox(height: 18), AppButton(label: 'Try again', icon: Icons.refresh_rounded, variant: AppButtonVariant.secondary, onPressed: onRetry)],
        ]),
      ),
    );
  }
}

class SkeletonBox extends StatefulWidget {
  const SkeletonBox({super.key, this.height = 16, this.width, this.radius = 10});
  final double height;
  final double? width;
  final double radius;
  @override
  State<SkeletonBox> createState() => _SkeletonBoxState();
}

class _SkeletonBoxState extends State<SkeletonBox> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 1100))..repeat(reverse: true);
  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => FadeTransition(
        opacity: Tween(begin: 0.45, end: 1.0).animate(_c),
        child: Container(height: widget.height, width: widget.width, decoration: BoxDecoration(color: const Color(0xFFEAEDF3), borderRadius: BorderRadius.circular(widget.radius))),
      );
}

class LoadingList extends StatelessWidget {
  const LoadingList({super.key, this.count = 5, this.itemHeight = 72});
  final int count;
  final double itemHeight;
  @override
  Widget build(BuildContext context) => ListView.separated(
        padding: const EdgeInsets.all(16),
        itemCount: count,
        physics: const NeverScrollableScrollPhysics(),
        shrinkWrap: true,
        separatorBuilder: (_, _) => const SizedBox(height: 12),
        itemBuilder: (_, _) => SkeletonBox(height: itemHeight, radius: 16),
      );
}

/// Renders an [AsyncValue] with consistent loading, error and data states.
class AsyncView<T> extends StatelessWidget {
  const AsyncView({super.key, required this.value, required this.data, this.onRetry, this.loading});
  final AsyncValue<T> value;
  final Widget Function(T data) data;
  final VoidCallback? onRetry;
  final Widget? loading;
  @override
  Widget build(BuildContext context) => value.when(
        data: data,
        error: (e, _) => ErrorState(error: e, onRetry: onRetry),
        loading: () => loading ?? const LoadingList(),
        skipLoadingOnRefresh: true,
      );
}

/// Thin banner shown on every screen while the app runs without a configured backend.
class PreviewBanner extends ConsumerWidget {
  const PreviewBanner({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (!ref.watch(isPreviewProvider)) return const SizedBox.shrink();
    return Material(
      color: AppColors.warningTint,
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 5),
          child: Row(children: [
            const Icon(Icons.visibility_outlined, size: 15, color: AppColors.warningInk),
            const SizedBox(width: 6),
            Expanded(
              child: Text('Preview mode · sample data · connect Supabase to go live',
                  maxLines: 1, overflow: TextOverflow.ellipsis, style: Theme.of(context).textTheme.labelSmall!.copyWith(color: AppColors.warningInk)),
            ),
          ]),
        ),
      ),
    );
  }
}

/// Wraps an app's router output so the preview banner sits above every screen.
class PreviewFrame extends ConsumerWidget {
  const PreviewFrame({super.key, required this.child});
  final Widget child;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (!ref.watch(isPreviewProvider)) return child;
    return Column(children: [
      const PreviewBanner(),
      Expanded(child: MediaQuery.removePadding(context: context, removeTop: true, child: child)),
    ]);
  }
}

void showAppSnack(BuildContext context, String message, {bool error = false}) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(
      content: Row(children: [
        Icon(error ? Icons.error_outline_rounded : Icons.check_circle_outline_rounded, color: Colors.white, size: 18),
        const SizedBox(width: 10),
        Expanded(child: Text(message)),
      ]),
      backgroundColor: error ? AppColors.error : AppColors.navy,
    ));
}

/// Runs an async action and reports success or a readable error.
Future<bool> runAction(BuildContext context, Future<void> Function() action, {String? success}) async {
  try {
    await action();
    if (context.mounted && success != null) showAppSnack(context, success);
    return true;
  } catch (e) {
    if (context.mounted) showAppSnack(context, friendlyError(e), error: true);
    return false;
  }
}

/// Centers content and limits its width on tablets and wide screens.
class ResponsiveCenter extends StatelessWidget {
  const ResponsiveCenter({super.key, required this.child, this.maxWidth = 720});
  final Widget child;
  final double maxWidth;
  @override
  Widget build(BuildContext context) => Center(child: ConstrainedBox(constraints: BoxConstraints(maxWidth: maxWidth), child: child));
}

/// Number of product grid columns for the current width.
int gridColumns(BuildContext context, {double minTile = 165}) {
  final w = MediaQuery.sizeOf(context).width;
  return (w / minTile).floor().clamp(2, 6);
}

class KpiCard extends StatelessWidget {
  const KpiCard({super.key, required this.label, required this.value, this.badge, this.badgeTone = Tone.success, this.icon, this.onTap});
  final String label;
  final String value;
  final String? badge;
  final Tone badgeTone;
  final IconData? icon;
  final VoidCallback? onTap;
  @override
  Widget build(BuildContext context) => AppCard(
        onTap: onTap,
        padding: const EdgeInsets.all(14),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Expanded(child: Text(label, style: Theme.of(context).textTheme.bodySmall, maxLines: 1, overflow: TextOverflow.ellipsis)),
            if (icon != null) IconBox(icon!, size: 30),
          ]),
          const SizedBox(height: 6),
          FittedBox(fit: BoxFit.scaleDown, alignment: Alignment.centerLeft, child: Text(value, style: Theme.of(context).textTheme.headlineSmall)),
          if (badge != null) ...[const SizedBox(height: 6), AppBadge(badge!, tone: badgeTone)],
        ]),
      );
}
