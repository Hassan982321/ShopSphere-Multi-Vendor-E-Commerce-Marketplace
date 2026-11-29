import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:shopsphere_core/shopsphere_core.dart';

import 'package:shopsphere_customer/application/state.dart';

class SplashScreen extends ConsumerStatefulWidget {
  const SplashScreen({super.key});
  @override
  ConsumerState<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends ConsumerState<SplashScreen> {
  @override
  void initState() {
    super.initState();
    Future<void>.delayed(const Duration(milliseconds: 900), () {
      if (!mounted) return;
      final onboarded = ref.read(prefsProvider).getBool('onboarded') ?? false;
      context.go(onboarded ? '/home' : '/onboarding');
    });
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: Colors.white,
        body: Center(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            const BrandMark(size: 64, showName: false),
            const SizedBox(height: 18),
            Text('ShopSphere', style: Theme.of(context).textTheme.headlineMedium),
            const SizedBox(height: 4),
            Text('Shop Smarter. Compare Better. Buy with Confidence.', style: Theme.of(context).textTheme.bodySmall),
          ]),
        ),
      );
}

class OnboardingScreen extends ConsumerStatefulWidget {
  const OnboardingScreen({super.key});
  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen> {
  final _page = PageController();
  int _index = 0;
  static const _slides = [
    (Icons.compare_arrows_rounded, Icons.sell_outlined, 'Compare before you buy', 'See the same product from different sellers with price history, so you always know a good price.'),
    (Icons.verified_user_outlined, Icons.workspace_premium_outlined, 'Shop verified sellers', 'Every store has a Trust Passport: identity checks, warranty and authenticity details at a glance.'),
    (Icons.payments_outlined, Icons.local_shipping_outlined, 'Pay your way', 'Cash on Delivery, JazzCash or Easypaisa. Track every order from packing to your door.'),
  ];

  Future<void> _finish(String route) async {
    await ref.read(prefsProvider).setBool('onboarded', true);
    if (mounted) context.go(route);
  }

  @override
  void dispose() {
    _page.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final last = _index == _slides.length - 1;
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: ResponsiveCenter(
          maxWidth: 520,
          child: Column(children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 8, 0),
              child: Row(children: [
                const BrandMark(size: 34),
                const Spacer(),
                if (!last) TextButton(onPressed: () => _finish('/welcome'), child: const Text('Skip')),
              ]),
            ),
            Expanded(
              child: PageView.builder(
                controller: _page,
                itemCount: _slides.length,
                onPageChanged: (i) => setState(() => _index = i),
                itemBuilder: (_, i) {
                  final sl = _slides[i];
                  return Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 32),
                    child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                      _Illustration(main: sl.$1, accent: sl.$2),
                      const SizedBox(height: 44),
                      Text(sl.$3, textAlign: TextAlign.center, style: t.headlineSmall),
                      const SizedBox(height: 12),
                      Text(sl.$4, textAlign: TextAlign.center, style: t.bodyLarge!.copyWith(color: AppColors.textSecondary)),
                    ]),
                  );
                },
              ),
            ),
            Row(mainAxisAlignment: MainAxisAlignment.center, children: [
              for (var i = 0; i < _slides.length; i++)
                AnimatedContainer(
                  duration: const Duration(milliseconds: 250),
                  curve: Curves.easeOut,
                  margin: const EdgeInsets.symmetric(horizontal: 3),
                  width: i == _index ? 24 : 8,
                  height: 8,
                  decoration: BoxDecoration(color: i == _index ? AppColors.primary : const Color(0xFFCBD3E3), borderRadius: BorderRadius.circular(9)),
                ),
            ]),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 24, 24, 20),
              child: AppButton(
                label: last ? 'Get started' : 'Next',
                icon: last ? Icons.arrow_forward_rounded : null,
                expand: true,
                onPressed: () => last ? _finish('/welcome') : _page.nextPage(duration: const Duration(milliseconds: 320), curve: Curves.easeOutCubic),
              ),
            ),
          ]),
        ),
      ),
    );
  }
}

/// Layered circles with a main icon and a floating accent badge.
class _Illustration extends StatelessWidget {
  const _Illustration({required this.main, required this.accent});
  final IconData main;
  final IconData accent;
  @override
  Widget build(BuildContext context) => SizedBox(
        width: 230,
        height: 230,
        child: Stack(alignment: Alignment.center, children: [
          Container(width: 230, height: 230, decoration: const BoxDecoration(color: Color(0xFFF2F6FE), shape: BoxShape.circle)),
          Container(width: 170, height: 170, decoration: const BoxDecoration(color: AppColors.lightBlue, shape: BoxShape.circle)),
          Container(
            width: 112,
            height: 112,
            decoration: BoxDecoration(
              gradient: const LinearGradient(colors: [AppColors.primary, Color(0xFF1E3F96)], begin: Alignment.topLeft, end: Alignment.bottomRight),
              borderRadius: BorderRadius.circular(32),
              boxShadow: const [BoxShadow(color: Color(0x332457D6), blurRadius: 24, offset: Offset(0, 12))],
            ),
            child: Icon(main, color: Colors.white, size: 54),
          ),
          Positioned(
            right: 18,
            top: 34,
            child: Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16), boxShadow: AppShadows.soft),
              child: Icon(accent, color: AppColors.primary, size: 26),
            ),
          ),
          Positioned(left: 24, bottom: 40, child: Container(width: 14, height: 14, decoration: const BoxDecoration(color: AppColors.warning, shape: BoxShape.circle))),
        ]),
      );
}

class WelcomeScreen extends ConsumerWidget {
  const WelcomeScreen({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = Theme.of(context).textTheme;
    final preview = ref.watch(isPreviewProvider);
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: ResponsiveCenter(
          maxWidth: 480,
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              const SizedBox(height: 8),
              const Align(alignment: Alignment.centerLeft, child: BrandMark(size: 38)),
              const Spacer(),
              Container(
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(28),
                  gradient: const LinearGradient(colors: [AppColors.primary, Color(0xFF1E3F96), AppColors.navy], begin: Alignment.topLeft, end: Alignment.bottomRight),
                ),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  const Wrap(spacing: 8, runSpacing: 8, children: [
                    _Chip(icon: Icons.verified_rounded, label: 'Verified sellers'),
                    _Chip(icon: Icons.payments_outlined, label: 'COD'),
                  ]),
                  const SizedBox(height: 28),
                  Text('Pakistan\'s smarter marketplace', style: t.headlineSmall!.copyWith(color: Colors.white)),
                  const SizedBox(height: 8),
                  Text('Honest prices, trusted stores and delivery to your door across the country.', style: t.bodyMedium!.copyWith(color: Colors.white.withValues(alpha: 0.85))),
                ]),
              ),
              const Spacer(),
              AppButton(label: 'Sign in', expand: true, onPressed: () => context.push('/sign-in')),
              const SizedBox(height: 12),
              AppButton(label: 'Create account', variant: AppButtonVariant.secondary, expand: true, onPressed: preview ? null : () => context.push('/sign-up')),
              const SizedBox(height: 6),
              TextButton.icon(onPressed: () => context.go('/home'), icon: const Icon(Icons.travel_explore_rounded, size: 18), label: const Text('Browse as guest')),
              if (preview) Text('Preview mode: account creation is available once Supabase is connected.', textAlign: TextAlign.center, style: t.bodySmall),
            ]),
          ),
        ),
      ),
    );
  }
}

class _Chip extends StatelessWidget {
  const _Chip({required this.icon, required this.label});
  final IconData icon;
  final String label;
  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.16), borderRadius: BorderRadius.circular(999)),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Icon(icon, size: 14, color: Colors.white),
          const SizedBox(width: 5),
          Text(label, style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w600)),
        ]),
      );
}
