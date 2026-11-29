import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:shopsphere_core/shopsphere_core.dart';

Product _p(String id, String seller, int price, {int fee = 200, int? free}) => Product(
      id: id,
      sellerId: seller,
      title: id,
      price: price,
      stock: 10,
      seller: Seller(id: seller, ownerId: 'o-$seller', storeName: seller, city: 'Lahore', shippingFee: fee, freeShippingThreshold: free, status: SellerStatus.verified),
    );

BasketCandidate _c(String source, Product p) => BasketCandidate(
      sourceProductId: source,
      productId: p.id,
      sellerId: p.sellerId,
      sellerName: p.seller!.storeName,
      price: p.price,
      stock: p.stock,
      shippingFee: p.seller!.shippingFee,
      freeShippingThreshold: p.seller!.freeShippingThreshold,
    );

void main() {
  group('Smart Basket', () {
    test('keeps the current cart when nothing is cheaper', () {
      final a = _p('a', 's1', 1000);
      final r = computeSmartBasket([CartItem(product: a)], [_c('a', a)]);
      expect(r.hasSavings, isFalse);
      expect(r.best.total, 1200);
    });

    test('consolidates sellers to save delivery fees', () {
      final a1 = _p('a1', 's1', 1000, fee: 250);
      final b2 = _p('b2', 's2', 2000, fee: 250);
      final b1 = _p('b1', 's1', 2050, fee: 250); // same item as b2, sold by s1
      final cart = [CartItem(product: a1), CartItem(product: b2)];
      final r = computeSmartBasket(cart, [_c('a1', a1), _c('b2', b2), _c('b2', b1)]);
      expect(r.current.total, 1000 + 2000 + 250 + 250);
      expect(r.best.total, 1000 + 2050 + 250);
      expect(r.savings, 200);
      expect(r.best.sellerCount, 1);
    });

    test('accounts for free delivery thresholds', () {
      final a = _p('a', 's1', 4000, fee: 300, free: 5000);
      final b = _p('b', 's2', 1200, fee: 300);
      final bAlt = _p('b-alt', 's1', 1250, fee: 300, free: 5000);
      final r = computeSmartBasket([CartItem(product: a), CartItem(product: b)], [_c('a', a), _c('b', b), _c('b', bAlt)]);
      expect(r.best.total, 4000 + 1250); // s1 subtotal 5250 >= 5000, free delivery
      expect(r.savings, (4000 + 300 + 1200 + 300) - 5250);
    });

    test('items with a chosen variant are never switched', () {
      final a = _p('a', 's1', 1000);
      final alt = _p('a2', 's2', 500, fee: 0);
      final item = CartItem(product: a, variant: const ProductVariant(id: 'v', name: 'Blue', price: 1000, stock: 3));
      final r = computeSmartBasket([item], [_c('a', a), _c('a', alt)]);
      expect(r.best.choices.single.isSwitch, isFalse);
    });
  });

  group('Validators', () {
    test('Pakistani mobile numbers', () {
      expect(Validators.normalisePkPhone('0300 1234567'), '+923001234567');
      expect(Validators.normalisePkPhone('+92 300 1234567'), '+923001234567');
      expect(Validators.pkPhone('12345'), isNotNull);
      expect(Validators.pkPhone('', optional: true), isNull);
    });
    test('password strength', () {
      expect(Validators.password('short1'), isNotNull);
      expect(Validators.password('longpassword'), isNotNull);
      expect(Validators.password('goodpass123'), isNull);
    });
    test('email and OTP', () {
      expect(Validators.email('name@gmail.com'), isNull);
      expect(Validators.email('name@gmail'), isNotNull);
      expect(Validators.otp('123456'), isNull);
      expect(Validators.otp('12345'), isNotNull);
    });
  });

  group('Formatting', () {
    test('PKR amounts', () {
      expect(formatPkr(12999), 'Rs. 12,999');
      expect(formatPkr(1842000), 'Rs. 1,842,000');
      expect(formatPkrCompact(482000), 'Rs. 4.8 Lac');
      expect(formatPkrCompact(18400000), 'Rs. 1.8 Cr');
    });
  });

  group('Models', () {
    test('order parses nested rows and sorts events', () {
      final o = Order.fromJson({
        'id': 'o1',
        'order_number': 'SS-10001',
        'checkout_id': 'c1',
        'customer_id': 'u1',
        'seller_id': 's1',
        'status': 'return_requested',
        'payment_method': 'bank_transfer',
        'payment_status': 'paid',
        'subtotal': 100,
        'shipping_fee': 20,
        'discount': 0,
        'total': 120,
        'shipping_address': {'city': 'Karachi', 'full_name': 'A'},
        'created_at': '2026-11-01T10:00:00Z',
        'seller': {'store_name': 'S'},
        'items': [
          {'id': 'i1', 'title': 'Item', 'unit_price': 50, 'quantity': 2, 'line_total': 100}
        ],
        'events': [
          {'status': 'delivered', 'created_at': '2026-11-03T10:00:00Z'},
          {'status': 'pending', 'created_at': '2026-11-01T10:00:00Z'},
        ],
      });
      expect(o.status, OrderStatus.returnRequested);
      expect(o.paymentMethod, PaymentMethod.bankTransfer);
      expect(o.itemCount, 2);
      expect(o.city, 'Karachi');
      expect(o.events.first.status, OrderStatus.pending);
    });

    test('product discount and condition', () {
      final p = Product.fromJson({'id': 'p', 'seller_id': 's', 'title': 't', 'price': 750, 'compare_at_price': 1000, 'condition': 'new'});
      expect(p.discountPercent, 25);
      expect(p.condition, ProductCondition.brandNew);
    });
  });

  group('Pakistani payment accounts', () {
    test('IBAN checksum (mod-97) and format', () {
      expect(PkAccountValidators.iban('PK13 HABB 0000 0011 2345 6702'), isNull);
      expect(PkAccountValidators.iban('PK14HABB0000001123456702'), isNotNull); // wrong check digits
      expect(PkAccountValidators.iban('PK13HBL00000001123456702'), isNotNull); // bank code must be letters
      expect(PkAccountValidators.iban(''), isNotNull);
    });
    test('wallet numbers are normalised and validated', () {
      expect(PkAccountValidators.normaliseWallet('+92 300 1234567'), '03001234567');
      expect(PkAccountValidators.wallet('0300-1234567'), isNull);
      expect(PkAccountValidators.wallet('0300123'), isNotNull);
      expect(formatWalletNumber('03001234567'), '0300 1234567');
    });
    test('bank account numbers', () {
      expect(PkAccountValidators.accountNumber('1234 5678 9012'), isNull);
      expect(PkAccountValidators.accountNumber('12ab'), isNotNull);
    });
    test('ShopSphere accounts read old and new setting shapes', () {
      final s = PlatformSettings({
        'admin_payment_accounts': {
          'jazzcash': {'name': 'ShopSphere', 'number': '03001234567'},
          'easypaisa': {'name': '', 'number': ''},
          'bank': {'provider_code': 'MEEZAN', 'provider_name': 'Meezan Bank', 'title': 'ShopSphere Pvt Ltd', 'number': '0101234567', 'iban': 'PK13HABB0000001123456702'},
        },
      });
      expect(s.adminMethods, [PaymentMethod.jazzcash, PaymentMethod.bankTransfer]);
      expect(s.adminAccount(PaymentMethod.bankTransfer)!.provider.code, 'MEEZAN');
      expect(s.adminAccount(PaymentMethod.jazzcash)!.accountTitle, 'ShopSphere');
      final old = PlatformSettings({'admin_payment_accounts': {'bank': {'title': 'Old', 'bank': 'HBL', 'iban': 'PK13HABB0000001123456702'}}});
      expect(old.adminAccount(PaymentMethod.bankTransfer)!.providerName, 'HBL');
    });
    test('bank list covers the major Pakistani banks', () {
      for (final code in ['HBL', 'UBL', 'MCB', 'MEEZAN', 'ALFALAH', 'ABL', 'BOP', 'FAYSAL', 'ASKARI', 'SCB', 'NBP', 'BAHL']) {
        expect(PkProviders.byCode(code).code, code);
      }
    });
    test('sellers with an active bank account offer bank transfer', () {
      final seller = Seller.fromJson({'id': 's', 'owner_id': 'o', 'store_name': 'X', 'city': 'Lahore', 'bank_status': 'approved', 'jazzcash_status': 'approved'});
      expect(seller.checkoutMethods, [PaymentMethod.cod, PaymentMethod.jazzcash, PaymentMethod.bankTransfer]);
    });
    test('taken-down product and edited review parse', () {
      final p = Product.fromJson({'id': 'p', 'seller_id': 's', 'title': 't', 'price': 1, 'status': 'archived', 'takedown_reason': 'Fake logo', 'taken_down_at': '2026-11-09T10:00:00Z'});
      expect(p.isTakenDown, isTrue);
      expect(p.takedownReason, 'Fake logo');
      final r = Review.fromJson({'id': 'r', 'product_id': 'p', 'rating': 4, 'created_at': '2026-11-01T10:00:00Z', 'updated_at': '2026-11-02T10:00:00Z'});
      expect(r.isEdited, isTrue);
    });
  });

  group('Pakistan locations', () {
    final locs = PkLocations.fromJson(jsonDecode(File('assets/pk_locations.json').readAsStringSync()) as Map<String, dynamic>);
    test('all provinces and territories with districts, cities and tehsils', () {
      expect(locs.provinceNames, containsAll(['Punjab', 'Sindh', 'Khyber Pakhtunkhwa', 'Balochistan', 'Islamabad Capital Territory', 'Gilgit-Baltistan', 'Azad Jammu and Kashmir']));
      final districts = locs.provinces.values.expand((d) => d).toList();
      expect(districts.length, greaterThanOrEqualTo(160));
      for (final d in districts) {
        expect(d.tehsils, isNotEmpty, reason: d.name);
        expect(d.cities, isNotEmpty, reason: d.name);
      }
      expect(districts.expand((d) => d.tehsils).length, greaterThanOrEqualTo(550));
    });
    test('dependent lookups and resolving saved addresses', () {
      final rwp = locs.district('Punjab', 'Rawalpindi')!;
      expect(rwp.tehsils, contains('Gujar Khan'));
      expect(locs.districtsOf('Sindh').map((d) => d.name), contains('Karachi South'));
      final r = locs.resolve(city: 'Gujar Khan');
      expect([r.province, r.district, r.city, r.tehsil], ['Punjab', 'Rawalpindi', 'Gujar Khan', 'Gujar Khan']);
      expect(locs.findCity('karachi')!.province, 'Sindh');
      expect(locs.allCities.where((c) => c.city == 'Lahore').length, 1);
    });
  });
}
