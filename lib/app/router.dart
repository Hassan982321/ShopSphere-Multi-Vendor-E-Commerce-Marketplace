import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:shopsphere_core/shopsphere_core.dart';

import 'package:shopsphere_customer/presentation/screens/account.dart';
import 'package:shopsphere_customer/presentation/screens/cart.dart';
import 'package:shopsphere_customer/presentation/screens/catalog.dart';
import 'package:shopsphere_customer/presentation/screens/checkout.dart';
import 'package:shopsphere_customer/presentation/screens/features.dart';
import 'package:shopsphere_customer/presentation/screens/home.dart';
import 'package:shopsphere_customer/presentation/screens/onboarding.dart';
import 'package:shopsphere_customer/presentation/screens/orders.dart';
import 'package:shopsphere_customer/presentation/screens/payment.dart';
import 'package:shopsphere_customer/presentation/screens/product.dart';
import 'package:shopsphere_customer/presentation/screens/shell.dart';
import 'package:shopsphere_customer/application/state.dart';

const _protected = [
  '/checkout', '/addresses', '/address-form', '/orders', '/order-confirmation', '/requests', '/notifications', '/messages', '/chat',
  '/loyalty', '/referral', '/price-alerts', '/saved-searches', '/gift-lists', '/edit-profile', '/security', '/returns', '/pay',
];
const _authOnly = ['/welcome', '/sign-in', '/sign-up', '/forgot'];

const customerFaqs = [
  ('How does Cash on Delivery work?', 'Pay the courier in cash when your order arrives. The seller ships after confirming your order.'),
  ('How do I pay with JazzCash or Easypaisa?', 'Choose it at checkout if the seller accepts it. Send the amount to the seller account shown, then enter the transaction ID and a screenshot. The seller verifies it before shipping.'),
  ('When can I return an item?', 'Within the return window after delivery (7 days by default). Open the order and tap "Return or refund".'),
  ('What is the Trust Passport?', 'A summary of each seller\'s checks: identity, business registration, warranty, authenticity guarantee and ratings.'),
  ('How does Smart Basket save money?', 'It checks whether the same items are cheaper from other verified sellers, counting each seller\'s delivery fee, and suggests the cheapest total.'),
  ('What is Reverse Shopping?', 'Post what you want with your budget. Verified sellers send offers; you pick the best one.'),
];

final routerProvider = Provider<GoRouter>((ref) {
  final refresh = ValueNotifier(0);
  ref.listen(authStateProvider, (_, _) => refresh.value++);
  ref.onDispose(refresh.dispose);

  late final GoRouter router;
  // Password-reset links open the app; show the "new password" screen.
  final sub = ref.read(backendProvider).auth.passwordRecovery().listen((_) => router.go('/reset-password'));
  ref.onDispose(sub.cancel);

  router = GoRouter(
    initialLocation: '/splash',
    refreshListenable: refresh,
    redirect: (context, state) {
      final loc = state.matchedLocation;
      if (state.uri.path == '/' || state.uri.path.isEmpty) return '/home';
      final signedIn = ref.read(authStateProvider).value != null;
      final onboarded = ref.read(prefsProvider).getBool('onboarded') ?? false;
      if (loc == '/splash' || loc == '/reset-password') return null;
      if (!onboarded && loc != '/onboarding') return '/onboarding';
      if (!signedIn && _protected.any((p) => loc == p || loc.startsWith('$p/'))) return '/welcome';
      if (signedIn && (_authOnly.contains(loc) || loc == '/check-email')) return '/home';
      return null;
    },
    routes: [
      GoRoute(path: '/splash', builder: (_, _) => const SplashScreen()),
      GoRoute(path: '/onboarding', builder: (_, _) => const OnboardingScreen()),
      GoRoute(path: '/welcome', builder: (_, _) => const WelcomeScreen()),
      GoRoute(
        path: '/sign-in',
        builder: (context, st) => SignInScreen(
          notice: st.uri.queryParameters['reset'] == '1' ? 'Password updated. Sign in with your new password.' : null,
          title: 'Welcome back',
          subtitle: 'Sign in to track orders, save items and check out faster.',
          onForgotPassword: () => context.push('/forgot'),
          onCreateAccount: () => context.pushReplacement('/sign-up'),
          onSignedIn: () => context.go('/home'),
        ),
      ),
      GoRoute(
        path: '/sign-up',
        builder: (context, _) => SignUpScreen(
          // accounts are active immediately (no email confirmation step)
          onRegistered: (_) => context.go('/home'),
          onSignIn: () => context.pushReplacement('/sign-in'),
        ),
      ),
      GoRoute(
        path: '/check-email',
        builder: (context, s) => CheckEmailScreen(email: s.uri.queryParameters['email'] ?? '', onContinue: () => context.go('/sign-in')),
      ),
      GoRoute(path: '/forgot', builder: (context, _) => ForgotPasswordScreen(onDone: () => context.go('/sign-in'))),
      GoRoute(path: '/reset-password', builder: (context, _) => ResetPasswordScreen(signOutAfter: true, onDone: () => context.go('/sign-in?reset=1'))),
      StatefulShellRoute.indexedStack(
        builder: (_, _, shell) => HomeShell(shell: shell),
        branches: [
          StatefulShellBranch(routes: [GoRoute(path: '/home', builder: (_, _) => const HomeScreen())]),
          StatefulShellBranch(routes: [GoRoute(path: '/categories', builder: (_, _) => const CategoriesScreen())]),
          StatefulShellBranch(routes: [GoRoute(path: '/cart', builder: (_, _) => const CartScreen())]),
          StatefulShellBranch(routes: [GoRoute(path: '/wishlist', builder: (_, _) => const WishlistScreen())]),
          StatefulShellBranch(routes: [GoRoute(path: '/profile', builder: (_, _) => const ProfileScreen())]),
        ],
      ),
      GoRoute(path: '/search', builder: (_, s) => SearchScreen(initialQuery: s.uri.queryParameters['q'])),
      GoRoute(
        path: '/products',
        builder: (_, s) {
          final q = s.uri.queryParameters;
          return ProductListScreen(
            title: q['title'] ?? 'Products',
            initial: ProductQuery(
              search: q['q'],
              categoryIds: q['category']?.split(','),
              sort: ProductSort.values.firstWhere((e) => e.name == q['sort'], orElse: () => ProductSort.relevance),
              condition: q['condition'] == null ? null : ProductCondition.from(q['condition']),
              wholesaleOnly: q['wholesale'] == '1',
              maxPrice: int.tryParse(q['max'] ?? ''),
              city: q['city'],
            ),
          );
        },
      ),
      GoRoute(path: '/product/:id', builder: (_, s) => ProductDetailsScreen(id: s.pathParameters['id']!)),
      GoRoute(path: '/product/:id/reviews', builder: (_, s) => ReviewsScreen(productId: s.pathParameters['id']!)),
      GoRoute(path: '/product/:id/questions', builder: (_, s) => QuestionsScreen(productId: s.pathParameters['id']!)),
      GoRoute(path: '/compare', builder: (_, _) => const CompareScreen()),
      GoRoute(path: '/store/:id', builder: (_, s) => StoreScreen(sellerId: s.pathParameters['id']!)),
      GoRoute(path: '/checkout', builder: (_, s) => CheckoutScreen(buyNow: s.uri.queryParameters['buy'] == '1')),
      GoRoute(path: '/addresses', builder: (_, _) => const AddressesScreen()),
      GoRoute(path: '/address-form', builder: (_, s) => AddressFormScreen(address: s.extra as Address?)),
      GoRoute(path: '/order-confirmation/:checkout', builder: (_, s) => OrderConfirmationScreen(checkoutId: s.pathParameters['checkout']!)),
      GoRoute(path: '/orders', builder: (_, _) => const OrdersScreen()),
      GoRoute(path: '/orders/:id', builder: (_, s) => OrderDetailsScreen(orderId: s.pathParameters['id']!)),
      GoRoute(path: '/pay/:orderId', builder: (_, s) => PayOrderScreen(orderId: s.pathParameters['orderId']!)),
      GoRoute(path: '/returns', builder: (_, _) => const ReturnsScreen()),
      GoRoute(path: '/need', builder: (_, _) => const NeedBasedScreen()),
      GoRoute(path: '/requests', builder: (_, _) => const RequestsScreen()),
      GoRoute(path: '/requests/new', builder: (_, _) => const CreateRequestScreen()),
      GoRoute(path: '/requests/:id', builder: (_, s) => RequestDetailScreen(requestId: s.pathParameters['id']!, request: s.extra as ProductRequest?)),
      GoRoute(path: '/group-deals', builder: (_, _) => const GroupDealsScreen()),
      GoRoute(path: '/nearby', builder: (_, _) => const NearbyShopsScreen()),
      GoRoute(
        path: '/notifications',
        builder: (context, _) => NotificationsScreen(app: NotificationApp.customer, onOpen: (route) => context.push(route)),
      ),
      GoRoute(path: '/messages', builder: (context, _) => ConversationsScreen(asSeller: false, onOpen: (c) => context.push('/chat/${c.id}?title=${Uri.encodeComponent(c.title)}${c.productTitle != null ? '&sub=${Uri.encodeComponent(c.productTitle!)}' : ''}'))),
      GoRoute(path: '/chat/:id', builder: (_, s) => ChatScreen(conversationId: s.pathParameters['id']!, title: s.uri.queryParameters['title'] ?? 'Chat', subtitle: s.uri.queryParameters['sub'])),
      GoRoute(path: '/loyalty', builder: (_, _) => const LoyaltyScreen()),
      GoRoute(path: '/referral', builder: (_, _) => const ReferralScreen()),
      GoRoute(path: '/price-alerts', builder: (_, _) => const PriceAlertsScreen()),
      GoRoute(path: '/saved-searches', builder: (_, _) => const SavedSearchesScreen()),
      GoRoute(path: '/gift-lists', builder: (_, _) => const GiftListsScreen()),
      GoRoute(path: '/edit-profile', builder: (_, _) => const EditProfileScreen()),
      GoRoute(path: '/security', builder: (context, _) => AccountSecurityScreen(onEditProfile: () => context.push('/edit-profile'))),
      GoRoute(path: '/help', builder: (_, _) => const SupportScreen(faqs: customerFaqs)),
      GoRoute(path: '/support', builder: (_, _) => const SupportScreen(faqs: customerFaqs)),
      GoRoute(
        path: '/about',
        builder: (context, _) => AboutScreen(
          description: 'Compare sellers, pay safely, shop with confidence.',
          features: const [
            (Icons.compare_arrows_rounded, 'Compare prices across verified sellers'),
            (Icons.verified_user_outlined, 'Trust Passport for every store'),
            (Icons.shopping_basket_outlined, 'Smart Basket finds the cheapest total'),
            (Icons.campaign_outlined, 'Request products and get seller offers'),
            (Icons.payments_outlined, 'Cash on Delivery, JazzCash and Easypaisa'),
          ],
          onSupport: () => context.push('/support'),
        ),
      ),
    ],
    errorBuilder: (context, s) => Scaffold(
      appBar: AppBar(),
      body: EmptyState(icon: Icons.explore_off_outlined, title: 'Page not found', message: 'This link may be out of date.', actionLabel: 'Go home', onAction: () => context.go('/home')),
    ),
  );
  return router;
});

