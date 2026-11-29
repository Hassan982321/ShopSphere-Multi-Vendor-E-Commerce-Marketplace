import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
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
import 'package:shopsphere_customer/application/state.dart';

/// Renders each main screen at a typical Android phone size with preview data and fails on any
/// framework error (overflow, layout exception, null error). Uses the default test font, which is
/// wider than Inter/Poppins, so passing here leaves extra room on real devices.
void main() {
  late SharedPreferences prefs;
  setUp(() async {
    SharedPreferences.setMockInitialValues({'onboarded': true});
    prefs = await SharedPreferences.getInstance();
  });

  Future<void> pump(WidgetTester tester, Widget screen, {Backend? backend, bool signIn = true}) async {
    tester.view.physicalSize = const Size(1080, 2340);
    tester.view.devicePixelRatio = 2.75;
    addTearDown(tester.view.reset);
    final b = backend ?? createPreviewBackend();
    if (signIn) await b.auth.enterPreview();
    await tester.pumpWidget(ProviderScope(
      overrides: [backendProvider.overrideWithValue(b), prefsProvider.overrideWithValue(prefs)],
      child: MaterialApp(theme: ThemeData(useMaterial3: true), home: screen),
    ));
    for (var i = 0; i < 8; i++) {
      await tester.pump(const Duration(milliseconds: 200));
    }
  }

  final screens = <String, Widget>{
    'home': const HomeScreen(),
    'categories': const CategoriesScreen(),
    'listing': const ProductListScreen(title: 'Electronics', initial: ProductQuery()),
    'product details': const ProductDetailsScreen(id: 'p-1'),
    'out-of-stock product': const ProductDetailsScreen(id: 'p-8'),
    'orders': const OrdersScreen(),
    'order details': const OrderDetailsScreen(orderId: 'o-1'),
    'profile': const ProfileScreen(),
    'need based': const NeedBasedScreen(),
    'requests': const RequestsScreen(),
    'request detail': const RequestDetailScreen(requestId: 'r-1'),
    'group deals': const GroupDealsScreen(),
    'store': const StoreScreen(sellerId: 's-1'),
    'compare (empty)': const CompareScreen(),
    'loyalty': const LoyaltyScreen(),
    'onboarding': const OnboardingScreen(),
    'welcome': const WelcomeScreen(),
    'wallet payment screen': const PayOrderScreen(orderId: 'o-1'),
    'support': const SupportScreen(),
    'about': const AboutScreen(description: 'Compare sellers, pay safely, shop with confidence.', features: [(Icons.compare_arrows_rounded, 'Compare prices')]),
    'account settings': const AccountSecurityScreen(),
    'check email': CheckEmailScreen(email: 'a@b.pk', onContinue: () {}),
    'forgot password': ForgotPasswordScreen(onDone: () {}),
    'reset link sent': ResetLinkSentScreen(email: 'ayesha.khan@example.pk', onResend: () async {}, onChangeEmail: () {}, onBackToSignIn: () {}),
    'set new password': ResetPasswordScreen(signOutAfter: true, onDone: () {}),
    'sign in after reset': SignInScreen(title: 'Welcome back', subtitle: 'Sign in', notice: 'Password updated. Sign in with your new password.', onForgotPassword: () {}, onSignedIn: () {}),
    'messages': ConversationsScreen(asSeller: false, onOpen: (_) {}),
    'chat': const ChatScreen(conversationId: 'cv-1', title: 'TechHub (sample)'),
    'wishlist': const WishlistScreen(),
    'add address (province, district, city, tehsil)': const AddressFormScreen(),
    'sign up (searchable city)': SignUpScreen(onRegistered: (_) {}, onSignIn: () {}),
  };

  for (final e in screens.entries) {
    testWidgets('renders ${e.key} without layout errors', (tester) async {
      await pump(tester, e.value);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('cart with items and Smart Basket renders', (tester) async {
    final b = createPreviewBackend();
    // Preview data uses real timers, so load it outside the fake-async test zone.
    final items = (await tester.runAsync(() => b.catalog.products(const ProductQuery(ids: ['p-1', 'p-4']))))!;
    await pump(tester, const CartScreen(), backend: b);
    final container = ProviderScope.containerOf(tester.element(find.byType(CartScreen)));
    for (final p in items) {
      container.read(cartProvider.notifier).add(p, variant: p.variants.isEmpty ? null : p.variants.first);
    }
    for (var i = 0; i < 8; i++) {
      await tester.pump(const Duration(milliseconds: 200));
    }
    expect(tester.takeException(), isNull);
    expect(find.text('Smart Basket'), findsOneWidget);
  });
}
