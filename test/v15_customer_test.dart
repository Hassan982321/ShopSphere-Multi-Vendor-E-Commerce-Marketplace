import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shopsphere_core/shopsphere_core.dart';
import 'package:shopsphere_customer/presentation/screens/checkout.dart';
import 'package:shopsphere_customer/presentation/screens/orders.dart';
import 'package:shopsphere_customer/presentation/screens/product.dart';
import 'package:shopsphere_customer/presentation/widgets/widgets.dart';
import 'package:shopsphere_customer/application/state.dart';

void main() {
  late SharedPreferences prefs;
  setUp(() async {
    SharedPreferences.setMockInitialValues({'onboarded': true});
    prefs = await SharedPreferences.getInstance();
  });

  Future<(ProviderContainer, Backend)> container() async {
    final b = createPreviewBackend();
    await b.auth.enterPreview();
    final c = ProviderContainer(overrides: [backendProvider.overrideWithValue(b), prefsProvider.overrideWithValue(prefs)]);
    addTearDown(c.dispose);
    return (c, b);
  }

  void phone(WidgetTester tester) {
    tester.view.physicalSize = const Size(1080, 2340);
    tester.view.devicePixelRatio = 2.75;
    addTearDown(tester.view.reset);
  }

  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 8; i++) {
      await tester.pump(const Duration(milliseconds: 200));
    }
  }

  group('Price alerts', () {
    test('target must be a price below the current price', () {
      expect(priceAlertError('abc', 1000), 'Enter a price in rupees');
      expect(priceAlertError('0', 1000), 'Enter a price in rupees');
      expect(priceAlertError('1000', 1000), contains('below the current price'));
      expect(priceAlertError('1,200', 1000), contains('below the current price'));
      expect(priceAlertError('950', 1000), isNull);
    });
  });

  group('Group deal Buy now', () {
    testWidgets('choosing quantity opens checkout with only the deal item at the group price; cart unchanged', (tester) async {
      phone(tester);
      final (c, b) = await container();
      final deal = (await b.catalog.groupDeals()).firstWhere((d) => d.id == 'g-2');
      final router = GoRouter(routes: [
        GoRoute(path: '/', builder: (_, _) => Scaffold(body: GroupDealBuySheet(deal: deal, price: deal.dealPrice))),
        GoRoute(path: '/checkout', builder: (_, s) => CheckoutScreen(buyNow: s.uri.queryParameters['buy'] == '1')),
      ]);
      await tester.pumpWidget(UncontrolledProviderScope(container: c, child: MaterialApp.router(routerConfig: router)));
      await settle(tester);
      expect(find.text('Group price'), findsOneWidget);
      await tester.tap(find.byIcon(Icons.add_rounded).first);
      await tester.pump();
      await tester.tap(find.textContaining('Checkout ·'));
      await settle(tester);
      final items = c.read(buyNowProvider);
      expect(items, hasLength(1));
      expect(items.single.groupDealId, 'g-2');
      expect(items.single.quantity, 2);
      expect(items.single.unitPrice, deal.dealPrice);
      expect(c.read(cartProvider), isEmpty, reason: 'Buy now must not go through the cart');
      expect(find.byType(CheckoutScreen), findsOneWidget);
      expect(find.text('Your cart is empty'), findsNothing);
      expect(find.text('Group price'), findsOneWidget);
      expect(find.textContaining(formatPkr(deal.dealPrice * 2)), findsWidgets);
    });

    testWidgets('product page Buy now skips the cart', (tester) async {
      phone(tester);
      final (c, _) = await container();
      final router = GoRouter(routes: [
        GoRoute(path: '/', builder: (_, _) => const ProductDetailsScreen(id: 'p-1')),
        GoRoute(path: '/checkout', builder: (_, s) => CheckoutScreen(buyNow: s.uri.queryParameters['buy'] == '1')),
        GoRoute(path: '/cart', builder: (_, _) => const Scaffold(body: Text('CART TAB'))),
      ]);
      await tester.pumpWidget(UncontrolledProviderScope(container: c, child: MaterialApp.router(routerConfig: router)));
      await settle(tester);
      await tester.tap(find.text('Buy Now').last);
      await settle(tester);
      expect(find.text('CART TAB'), findsNothing);
      expect(c.read(buyNowProvider), hasLength(1));
      expect(c.read(cartProvider), isEmpty);
    });
  });

  group('Store review', () {
    final order = Order(
      id: 'o-9', number: 'SS-9', checkoutId: 'c', customerId: 'u', sellerId: 's-1', sellerName: 'TechHub', status: OrderStatus.delivered,
      paymentMethod: PaymentMethod.cod, paymentStatus: PaymentStatus.pending, subtotal: 1000, shippingFee: 0, discount: 0, total: 1000, createdAt: DateTime(2026, 11, 1),
    );

    Future<void> pumpCard(WidgetTester tester, BusinessReview? existing) async {
      phone(tester);
      final b = createPreviewBackend();
      await b.auth.enterPreview();
      await tester.pumpWidget(ProviderScope(
        overrides: [
          backendProvider.overrideWithValue(b),
          prefsProvider.overrideWithValue(prefs),
          myStoreReviewProvider.overrideWith((ref, sellerId) async => existing),
        ],
        child: MaterialApp(home: Scaffold(body: StoreReviewCard(order: order))),
      ));
      await settle(tester);
    }

    testWidgets('no review yet: invites a review', (tester) async {
      await pumpCard(tester, null);
      expect(find.text('How was TechHub?'), findsOneWidget);
      expect(find.text('Edit review'), findsNothing);
    });

    testWidgets('already reviewed (from any order of this store): shows Edit review, not a second review', (tester) async {
      await pumpCard(tester, BusinessReview(id: 'br1', sellerId: 's-1', orderId: 'o-1', userName: 'Ayesha', rating: 4, comment: 'Good packing', createdAt: DateTime(2026, 10, 1)));
      expect(find.text('How was TechHub?'), findsNothing);
      expect(find.text('Edit review'), findsOneWidget);
      expect(find.text('Good packing'), findsOneWidget);
      await tester.tap(find.text('Edit review'));
      await tester.pumpAndSettle();
      expect(find.text('Edit your review of TechHub'), findsOneWidget);
      expect(find.text('Save changes'), findsOneWidget);
    });
  });
}
