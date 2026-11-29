import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shopsphere_core/shopsphere_core.dart';
import 'package:shopsphere_customer/presentation/screens/features.dart';
import 'package:shopsphere_customer/application/state.dart';

void main() {
  test('need-based scoring prefers in-budget, warranted, top-rated items', () {
    const seller = Seller(id: 's', ownerId: 'o', storeName: 'S', city: 'Lahore', status: SellerStatus.verified, shipsWithinHours: 24);
    const a = Product(id: 'a', sellerId: 's', title: 'A', price: 9000, rating: 4.6, warrantyMonths: 12, seller: seller);
    const b = Product(id: 'b', sellerId: 's', title: 'B', price: 11500, rating: 3.9, seller: seller);
    final pr = {NeedPriority.topRated, NeedPriority.warranty};
    expect(scoreForNeed(a, 10000, pr, 'Lahore').$1, greaterThan(scoreForNeed(b, 10000, pr, 'Lahore').$1));
  });

  testWidgets('cart adds, merges and caps quantity by stock', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final container = ProviderContainer(overrides: [prefsProvider.overrideWithValue(prefs)]);
    addTearDown(container.dispose);
    const p = Product(id: 'p', sellerId: 's', title: 'Kettle', price: 5000, stock: 3);
    final cart = container.read(cartProvider.notifier);
    expect(cart.add(p), isNull);
    expect(cart.add(p, quantity: 5), isNull);
    expect(container.read(cartProvider).single.quantity, 3);
    expect(cart.add(const Product(id: 'x', sellerId: 's', title: 'X', price: 1, stock: 0)), isNotNull);
    expect(prefs.getString('cart_v1'), isNotNull);
  });

  testWidgets('preview banner renders above content in preview mode', (tester) async {
    await tester.pumpWidget(ProviderScope(
      overrides: [backendProvider.overrideWithValue(createPreviewBackend())],
      child: MaterialApp(theme: ThemeData(), home: const PreviewFrame(child: Scaffold(body: Text('content')))),
    ));
    expect(find.textContaining('Preview mode'), findsOneWidget);
    expect(find.text('content'), findsOneWidget);
  });
}

