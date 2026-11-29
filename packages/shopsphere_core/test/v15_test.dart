import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shopsphere_core/shopsphere_core.dart';

AppNotification n(String kind, Map<String, dynamic> data) => AppNotification(id: 'n1', title: 't', body: 'b', kind: kind, data: data, createdAt: DateTime(2026, 11, 10));

void main() {
  group('Category icons', () {
    // icon values found in the live categories table
    const live = [
      'checkroom', 'devices', 'home', 'spa', 'fitness-center', 'toys', 'directions-car', 'menu-book', 'baby-changing-station', 'child-friendly',
      'school', 'extension', 'draw', 'auto-stories', 'book', 'work', 'smartphone', 'camera-alt', 'cable', 'laptop', 'watch', 'sports-esports',
      'headphones', 'bed', 'chair', 'blender', 'palette', 'lightbulb', 'inventory-2', 'monitor-heart', 'exercise', 'directions-run', 'hiking',
      'sports', 'car-repair', 'two-wheeler', 'local-car-wash', 'minor-crash', 'man', 'diamond', 'shopping-bag', 'woman', 'child-care', 'steps',
      'face-retouching-natural', 'air-freshener', 'brush', 'content-cut', 'self-care',
    ];

    test('every icon value from the database maps to a real icon (hyphens or underscores)', () {
      for (final id in live) {
        expect(CategoryIcons.find(id), isNotNull, reason: id);
        expect(CategoryIcons.find(id.replaceAll('-', '_')), isNotNull, reason: id);
      }
    });

    test('ids are unique and each id shows a different icon', () {
      final ids = CategoryIcons.all.map((c) => c.id).toList();
      expect(ids.toSet().length, ids.length);
      final glyphs = CategoryIcons.all.map((c) => c.icon.codePoint).toList();
      expect(glyphs.toSet().length, glyphs.length);
    });

    test('Watches and Smart Watches look different', () {
      expect(CategoryIcons.iconFor('watch'), isNot(CategoryIcons.iconFor('watch_later')));
    });

    test('normalize and fallback', () {
      expect(CategoryIcons.normalize(' Fitness-Center '), 'fitness_center');
      expect(iconFor(null), CategoryIcons.fallback);
      expect(iconFor('not-an-icon'), CategoryIcons.fallback);
      expect(iconFor('menu-book'), Icons.menu_book_outlined);
    });

    testWidgets('picker shows a live preview and returns the chosen id', (tester) async {
      String? picked;
      await tester.pumpWidget(MaterialApp(
        home: Scaffold(
          body: StatefulBuilder(
            builder: (context, set) => CategoryIconField(value: picked ?? 'devices', usedBy: const {'laptop': 'Laptops'}, onChanged: (v) => set(() => picked = v)),
          ),
        ),
      ));
      expect(find.text('Electronics'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('category-icon-field')));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), 'laptop');
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('icon-laptop')));
      await tester.pumpAndSettle();
      expect(find.textContaining('also used by Laptops'), findsOneWidget);
      await tester.tap(find.text('Use icon'));
      await tester.pumpAndSettle();
      expect(picked, 'laptop');
      expect(find.textContaining('Also used by Laptops'), findsOneWidget);
    });
  });

  group('Notification routes', () {
    test('customer', () {
      expect(notificationRoute(n('order', {'order_id': 'o1'}), NotificationApp.customer), '/orders/o1');
      expect(notificationRoute(n('price_drop', {'product_id': 'p1', 'price': 900}), NotificationApp.customer), '/product/p1');
      expect(notificationRoute(n('offer', {'request_id': 'r1', 'conversation_id': 'c1'}), NotificationApp.customer), '/requests/r1');
      expect(notificationRoute(n('message', {'conversation_id': 'c1'}), NotificationApp.customer), '/chat/c1?title=Chat');
      expect(notificationRoute(n('group', {'deal_id': 'd1'}), NotificationApp.customer), '/group-deals');
      expect(notificationRoute(n('loyalty', {}), NotificationApp.customer), '/loyalty');
      expect(notificationRoute(n('general', {}), NotificationApp.customer), isNull);
    });
    test('seller', () {
      expect(notificationRoute(n('order', {'order_id': 'o1'}), NotificationApp.seller), '/orders/o1');
      expect(notificationRoute(n('seller', {'route': 'commission'}), NotificationApp.seller), '/commission');
      expect(notificationRoute(n('payment', {'commission_payment_id': 'x'}), NotificationApp.seller), '/commission');
      expect(notificationRoute(n('payment', {'route': 'payments'}), NotificationApp.seller), '/payments');
      expect(notificationRoute(n('subscription', {}), NotificationApp.seller), '/subscription');
      expect(notificationRoute(n('payout', {'payout_id': 'p'}), NotificationApp.seller), '/earnings');
      expect(notificationRoute(n('product', {'product_id': 'p'}), NotificationApp.seller), '/products');
    });
    test('admin', () {
      expect(notificationRoute(n('payment', {'commission_payment_id': 'x'}), NotificationApp.admin), '/payments');
      expect(notificationRoute(n('seller', {'seller_id': 's'}), NotificationApp.admin), '/sellers');
      expect(notificationRoute(n('payout', {'payout_id': 'p'}), NotificationApp.admin), '/payouts');
      expect(notificationRoute(n('order', {'order_id': 'o'}), NotificationApp.admin), '/orders');
    });
  });

  group('Money with paisa', () {
    test('formatPkr2', () {
      expect(formatPkr2(13090.25), 'Rs. 13,090.25');
      expect(formatPkr2(13000), 'Rs. 13,000.00');
      expect(formatPkr2(-5.5), '-Rs. 5.50');
    });
    test('commission summary keeps paisa and restriction fields', () {
      final s = CommissionSummary.fromJson({
        'total_commission': '13090.25', 'paid': 0, 'pending_payments': '90.25', 'outstanding': '13090.25', 'overdue': '13090.25',
        'restrictable': '13090.25', 'restrict_limit': 10000, 'restrict_basis': 'overdue',
      });
      expect(s.outstanding, 13090.25);
      expect(s.overdue, s.outstanding);
      expect(s.payable, 13000.0);
      expect(s.restrictable >= s.restrictLimit, isTrue);
    });
  });

  group('Sales summary', () {
    test('total, average, best day and trend', () {
      final pts = [for (var i = 0; i < 6; i++) DailyValue(DateTime(2026, 11, i + 1), [100, 0, 200, 300, 0, 600][i])];
      final s = SalesSummary(pts);
      expect(s.total, 1200);
      expect(s.dailyAverage, 200);
      expect(s.best!.day, DateTime(2026, 11, 6));
      expect(s.activeDays, 4);
      expect(s.trendPercent, 200); // 900 vs 300
    });
    test('empty series', () {
      final s = SalesSummary(const []);
      expect(s.total, 0);
      expect(s.best, isNull);
      expect(s.trendPercent, isNull);
    });
    testWidgets('chart shows the best day and exact values, tap selects a day', (tester) async {
      final pts = [DailyValue(DateTime(2026, 11, 1), 1000), DailyValue(DateTime(2026, 11, 2), 13090), DailyValue(DateTime(2026, 11, 3), 500)];
      await tester.pumpWidget(MaterialApp(home: Scaffold(body: SingleChildScrollView(child: SalesChartCard(title: 'Sales', points: pts)))));
      expect(find.textContaining('best day'), findsOneWidget);
      expect(find.textContaining('Rs. 14,590.00'), findsOneWidget); // total
      await tester.tap(find.bySemanticsLabel(RegExp('Rs. 500.00')));
      await tester.pump();
      expect(find.textContaining('best day'), findsNothing);
    });
  });

  group('Group deal cart item', () {
    test('uses the group price, keeps a separate cart line and survives saving', () {
      const p = Product(id: 'p1', sellerId: 's1', title: 'Blender', price: 5000, stock: 10);
      const item = CartItem(product: p, quantity: 2, groupDealId: 'd1', groupPrice: 4200);
      expect(item.unitPrice, 4200);
      expect(item.lineTotal, 8400);
      expect(item.key, isNot(const CartItem(product: p).key));
      final back = CartItem.fromJson(item.toJson());
      expect(back.groupDealId, 'd1');
      expect(back.unitPrice, 4200);
    });
  });
}
