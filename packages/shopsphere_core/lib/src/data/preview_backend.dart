import 'dart:async';
import 'dart:typed_data';

import '../models/enums.dart';
import '../models/models.dart';
import '../models/payments.dart';
import '../models/pk_payments.dart';
import 'repositories.dart';

/// PREVIEW MODE ONLY.
/// Used when the app is built without SUPABASE_URL / SUPABASE_PUBLISHABLE_KEY so the interface can be
/// reviewed on a phone. Every screen shows a "Preview mode · sample data" banner. Browsing works with
/// the sample catalogue below; anything that would create real records (orders, payments, offers,
/// moderation) throws [PreviewModeException] instead of pretending to succeed.
Backend createPreviewBackend({AppRole previewRole = AppRole.customer}) {
  final store = _PreviewStore()..previewRole = previewRole;
  return Backend(
    isPreview: true,
    auth: _PreviewAuth(store),
    catalog: _PreviewCatalog(store),
    customer: _PreviewCustomer(store),
    orders: _PreviewOrders(store),
    requests: _PreviewRequests(store),
    messaging: _PreviewMessaging(store),
    seller: _PreviewSeller(store),
    admin: _PreviewAdmin(store),
    files: _PreviewFiles(),
  );
}

Never _blocked(String action) => throw PreviewModeException(action);
Future<void> _delay() => Future<void>.delayed(const Duration(milliseconds: 250));

class _PreviewStore {
  _PreviewStore() {
    final now = DateTime.now();
    categories = const [
      Category(id: 'c-electronics', name: 'Electronics', slug: 'electronics', icon: 'devices', sortOrder: 1),
      Category(id: 'c-mobiles', name: 'Mobiles & Tablets', slug: 'mobiles', icon: 'tablet', sortOrder: 2),
      Category(id: 'c-fashion', name: 'Fashion', slug: 'fashion', icon: 'checkroom', sortOrder: 3),
      Category(id: 'c-home', name: 'Home & Kitchen', slug: 'home-kitchen', icon: 'home', sortOrder: 4),
      Category(id: 'c-beauty', name: 'Beauty & Care', slug: 'beauty', icon: 'spa', sortOrder: 5),
      Category(id: 'c-grocery', name: 'Grocery', slug: 'grocery', icon: 'local_grocery_store', sortOrder: 6),
      Category(id: 'c-kids', name: 'Kids & Toys', slug: 'kids', icon: 'toys', sortOrder: 7),
      Category(id: 'c-sports', name: 'Sports & Outdoors', slug: 'sports', icon: 'sports_cricket', sortOrder: 8),
      Category(id: 'c-audio', name: 'Headphones & Audio', slug: 'audio', icon: 'headphones', parentId: 'c-electronics', sortOrder: 1),
      Category(id: 'c-watches', name: 'Smart Watches', slug: 'smart-watches', icon: 'watch', parentId: 'c-electronics', sortOrder: 2),
      Category(id: 'c-phones', name: 'Smartphones', slug: 'smartphones', icon: 'smartphone', parentId: 'c-mobiles', sortOrder: 1),
      Category(id: 'c-footwear', name: 'Footwear', slug: 'footwear', icon: 'sneaker', parentId: 'c-fashion', sortOrder: 1),
      Category(id: 'c-kitchen', name: 'Kitchen Appliances', slug: 'kitchen-appliances', icon: 'blender', parentId: 'c-home', sortOrder: 1),
    ];
    sellers = [
      Seller(id: 's-1', ownerId: 'preview-seller', storeName: 'TechHub (sample)', city: 'Lahore', address: 'Hall Road', description: 'Sample store used in preview mode.', status: SellerStatus.verified, jazzcashStatus: 'approved', jazzcashName: 'TechHub (sample)', jazzcashNumber: '0300 0000000', couriers: const ['TCS', 'Leopards Courier'], supportPhone: '0300 0000000', ownerName: 'Preview seller', subscriptionPlan: 'monthly', subscriptionExpiresAt: now.add(const Duration(days: 21)), cnicVerified: true, businessVerified: true, offersWarranty: true, authenticityGuarantee: true, shippingFee: 0, shipsWithinHours: 24, rating: 4.8, ratingCount: 320, followersCount: 1240, positivePercent: 98, createdAt: now.subtract(const Duration(days: 900))),
      Seller(id: 's-2', ownerId: 'o-2', storeName: 'Saddar Gadgets (sample)', city: 'Karachi', businessType: 'online', couriers: const ['PostEx'], status: SellerStatus.verified, cnicVerified: true, shippingFee: 250, freeShippingThreshold: 10000, rating: 4.5, ratingCount: 180, followersCount: 640, positivePercent: 95),
      Seller(id: 's-3', ownerId: 'o-3', storeName: 'HomeMart (sample)', city: 'Rawalpindi', status: SellerStatus.verified, cnicVerified: true, businessVerified: true, shippingFee: 200, rating: 4.6, ratingCount: 210, followersCount: 520, positivePercent: 96),
      Seller(id: 's-4', ownerId: 'o-4', storeName: 'Noor Textiles (sample)', city: 'Faisalabad', status: SellerStatus.pending, cnicVerified: false, shippingFee: 150, rating: 0, ratingCount: 0),
    ];
    Product p(String id, String seller, String cat, String title, int price, int? was, String icon, {int stock = 12, double rating = 4.5, int reviews = 120, int sold = 300, String? key, String? brand, int warranty = 0, ProductCondition cond = ProductCondition.brandNew, List<ProductVariant> variants = const [], ProductStatus status = ProductStatus.active, Map<String, String> attrs = const {}}) {
      return Product(
        id: id,
        sellerId: seller,
        categoryId: cat,
        title: title,
        price: price,
        compareAtPrice: was,
        stock: stock,
        images: ['preview:$icon'],
        rating: rating,
        reviewCount: reviews,
        soldCount: sold,
        catalogKey: key,
        brand: brand,
        warrantyMonths: warranty,
        condition: cond,
        status: status,
        attributes: attrs,
        description: 'Sample product shown in preview mode. Real listings, photos and prices come from sellers once Supabase is connected.',
        seller: sellers.firstWhere((s) => s.id == seller),
        variants: variants,
        createdAt: now.subtract(Duration(days: id.hashCode % 60)),
      );
    }

    products = [
      p('p-1', 's-1', 'c-audio', 'SoundMax ANC wireless headphones', 15499, 19999, 'headphones', key: 'soundmax-anc', brand: 'SoundMax', warranty: 12, rating: 4.7, reviews: 2104, sold: 5300, attrs: {'Battery': '40 hours', 'Bluetooth': '5.3', 'Noise cancelling': 'Active'}, variants: const [
        ProductVariant(id: 'v-1a', name: 'Champagne gold', price: 15499, stock: 6),
        ProductVariant(id: 'v-1b', name: 'Midnight black', price: 15499, stock: 9),
      ]),
      p('p-2', 's-2', 'c-audio', 'SoundMax ANC wireless headphones', 14999, 19999, 'headphones', key: 'soundmax-anc', brand: 'SoundMax', warranty: 12, rating: 4.6, reviews: 410, sold: 900),
      p('p-3', 's-1', 'c-watches', 'FitBand Pro smartwatch, AMOLED', 12999, 21665, 'watch', key: 'fitband-pro', brand: 'FitBand', warranty: 12, rating: 4.6, reviews: 1200, sold: 3100),
      p('p-4', 's-2', 'c-audio', 'SoundPods Pro wireless earbuds', 6499, 8999, 'earbuds', key: 'soundpods-pro', brand: 'SoundPods', warranty: 6, rating: 4.4, reviews: 640, sold: 2200),
      p('p-5', 's-3', 'c-audio', 'SoundPods Pro wireless earbuds', 5899, 8999, 'earbuds', key: 'soundpods-pro', brand: 'SoundPods', warranty: 6, rating: 4.3, reviews: 120, sold: 400),
      p('p-6', 's-1', 'c-phones', 'Nova X5 5G · 8GB/256GB · PTA approved', 89999, 99999, 'smartphone', key: 'nova-x5-256', brand: 'Nova', warranty: 12, rating: 4.7, reviews: 1240, sold: 980),
      p('p-7', 's-3', 'c-kitchen', 'Digital air fryer 5.5 L, 8 presets', 18500, 22000, 'kitchen', brand: 'HomeChef', warranty: 12, rating: 4.6, reviews: 1018, sold: 2600),
      p('p-8', 's-3', 'c-kitchen', 'Steel electric kettle 1.8 L', 5499, null, 'coffee', rating: 4.3, reviews: 298, sold: 1400, stock: 0),
      p('p-9', 's-2', 'c-footwear', 'AeroRun running sneakers', 7499, 9999, 'sneaker', rating: 4.5, reviews: 860, sold: 1900),
      p('p-10', 's-1', 'c-electronics', 'Campus laptop backpack, water-resistant', 3950, null, 'backpack', rating: 4.5, reviews: 677, sold: 2100),
      p('p-11', 's-2', 'c-phones', 'Nova X3 · 6GB/128GB · refurbished', 38999, 52999, 'smartphone', cond: ProductCondition.refurbished, warranty: 3, rating: 4.2, reviews: 88, sold: 140),
      p('p-12', 's-3', 'c-home', 'Ceramic dinner set, 32 pieces', 9800, 12500, 'dinner', rating: 4.7, reviews: 205, sold: 610),
    ];
    for (final pr in products) {
      final base = pr.compareAtPrice ?? (pr.price * 1.15).round();
      history[pr.id] = List.generate(12, (i) => PricePoint((base - (base - pr.price) * i / 11 + ((i % 3) - 1) * pr.price * 0.01).round(), now.subtract(Duration(days: 88 - i * 8))));
    }
    deals = [
      GroupDeal(id: 'g-1', productId: 'p-7', sellerId: 's-3', dealPrice: 15900, targetCount: 5, joinedCount: 3, endsAt: now.add(const Duration(hours: 6)), product: products[6]),
      GroupDeal(id: 'g-2', productId: 'p-1', sellerId: 's-1', dealPrice: 13999, targetCount: 3, joinedCount: 2, endsAt: now.add(const Duration(hours: 20)), product: products[0]),
    ];
    final addr = {'label': 'Home', 'full_name': 'Preview customer', 'phone': '0300 0000000', 'line1': 'House 1, Street 1', 'city': 'Lahore', 'province': 'Punjab'};
    orders = [
      Order(id: 'o-1', number: 'SS-10012', checkoutId: 'ck-1', customerId: 'preview-user', sellerId: 's-1', sellerName: 'TechHub (sample)', customerName: 'Preview customer', status: OrderStatus.shipped, paymentMethod: PaymentMethod.cod, paymentStatus: PaymentStatus.unpaid, subtotal: 15499, shippingFee: 0, discount: 0, total: 15499, commission: 1550, address: addr, courier: 'Leopards', trackingNumber: 'LP-SAMPLE-001', createdAt: now.subtract(const Duration(days: 2)), items: const [OrderItem(id: 'i-1', productId: 'p-1', title: 'SoundMax ANC wireless headphones', variantName: 'Champagne gold', imageUrl: 'preview:headphones', unitPrice: 15499, quantity: 1, lineTotal: 15499)], events: [
        OrderEvent(status: OrderStatus.pending, note: 'Order placed', at: now.subtract(const Duration(days: 2))),
        OrderEvent(status: OrderStatus.accepted, at: now.subtract(const Duration(days: 2, hours: -2))),
        OrderEvent(status: OrderStatus.packed, at: now.subtract(const Duration(days: 1, hours: 6))),
        OrderEvent(status: OrderStatus.shipped, note: 'Leopards · LP-SAMPLE-001', at: now.subtract(const Duration(hours: 20))),
      ]),
      Order(id: 'o-2', number: 'SS-10009', checkoutId: 'ck-2', customerId: 'preview-user', sellerId: 's-1', sellerName: 'TechHub (sample)', customerName: 'Preview customer', status: OrderStatus.delivered, paymentMethod: PaymentMethod.cod, paymentStatus: PaymentStatus.paid, subtotal: 3950, shippingFee: 0, discount: 0, total: 3950, commission: 395, address: addr, createdAt: now.subtract(const Duration(days: 9)), updatedAt: now.subtract(const Duration(days: 5)), items: const [OrderItem(id: 'i-2', productId: 'p-10', title: 'Campus laptop backpack, water-resistant', imageUrl: 'preview:backpack', unitPrice: 3950, quantity: 1, lineTotal: 3950)], events: [
        OrderEvent(status: OrderStatus.pending, at: now.subtract(const Duration(days: 9))),
        OrderEvent(status: OrderStatus.delivered, at: now.subtract(const Duration(days: 5))),
      ]),
      Order(id: 'o-3', number: 'SS-10014', checkoutId: 'ck-3', customerId: 'c-2', sellerId: 's-1', sellerName: 'TechHub (sample)', customerName: 'Sample buyer', status: OrderStatus.pending, paymentMethod: PaymentMethod.cod, paymentStatus: PaymentStatus.unpaid, subtotal: 12999, shippingFee: 0, discount: 0, total: 12999, commission: 1300, address: {...addr, 'full_name': 'Sample buyer', 'city': 'Karachi'}, createdAt: now.subtract(const Duration(hours: 2)), items: const [OrderItem(id: 'i-3', productId: 'p-3', title: 'FitBand Pro smartwatch, AMOLED', imageUrl: 'preview:watch', unitPrice: 12999, quantity: 1, lineTotal: 12999)], events: [OrderEvent(status: OrderStatus.pending, note: 'Order placed', at: now.subtract(const Duration(hours: 2)))]),
      Order(id: 'o-4', number: 'SS-10013', checkoutId: 'ck-4', customerId: 'c-3', sellerId: 's-1', sellerName: 'TechHub (sample)', customerName: 'Sample buyer 2', status: OrderStatus.accepted, paymentMethod: PaymentMethod.cod, paymentStatus: PaymentStatus.unpaid, subtotal: 89999, shippingFee: 0, discount: 0, total: 89999, commission: 9000, address: {...addr, 'full_name': 'Sample buyer 2', 'city': 'Multan'}, createdAt: now.subtract(const Duration(hours: 7)), items: const [OrderItem(id: 'i-4', productId: 'p-6', title: 'Nova X5 5G · 8GB/256GB · PTA approved', imageUrl: 'preview:smartphone', unitPrice: 89999, quantity: 1, lineTotal: 89999)], events: [OrderEvent(status: OrderStatus.pending, at: now.subtract(const Duration(hours: 7)))]),
    ];
    requests = [
      ProductRequest(id: 'r-1', customerId: 'preview-user', title: 'Study laptop under Rs. 150,000', description: 'Core i5 or Ryzen 5, 16GB RAM, SSD. For university.', budgetMax: 150000, city: 'Lahore', offerCount: 2, createdAt: now.subtract(const Duration(days: 1))),
      ProductRequest(id: 'r-2', customerId: 'c-2', title: 'Nova X5 · 256GB · PTA approved', description: 'Black colour preferred.', budgetMax: 85000, city: 'Karachi', offerCount: 0, createdAt: now.subtract(const Duration(hours: 5))),
    ];
    offers = [
      Offer(id: 'f-1', requestId: 'r-1', sellerId: 's-1', sellerName: 'TechHub (sample)', sellerCity: 'Lahore', sellerRating: 4.8, price: 139000, deliveryDays: 2, message: 'Ryzen 5, 16GB, 512GB SSD with 1-year warranty.', createdAt: now.subtract(const Duration(hours: 18)), requestTitle: 'Study laptop under Rs. 150,000'),
      Offer(id: 'f-2', requestId: 'r-1', sellerId: 's-2', sellerName: 'Saddar Gadgets (sample)', sellerCity: 'Karachi', sellerRating: 4.5, price: 144500, deliveryDays: 4, message: 'Core i5 12th gen, 16GB, 512GB SSD.', createdAt: now.subtract(const Duration(hours: 10)), requestTitle: 'Study laptop under Rs. 150,000'),
    ];
    reviews = [
      Review(id: 'rv-1', productId: 'p-1', userName: 'Sana', rating: 5, comment: 'Noise cancelling works well on my commute. Delivered in two days with the warranty card.', createdAt: now.subtract(const Duration(days: 4)), productTitle: 'SoundMax ANC wireless headphones'),
      Review(id: 'rv-2', productId: 'p-1', userName: 'Bilal', rating: 4, comment: 'Good sound. The case could be smaller.', sellerReply: 'Thank you for the feedback!', createdAt: now.subtract(const Duration(days: 12)), productTitle: 'SoundMax ANC wireless headphones'),
    ];
    questions = [
      Question(id: 'q-1', productId: 'p-1', question: 'Does it support two phones at once?', answer: 'Yes, multipoint pairing with two devices.', createdAt: now.subtract(const Duration(days: 6)), productTitle: 'SoundMax ANC wireless headphones'),
      Question(id: 'q-2', productId: 'p-3', question: 'Is it water resistant for swimming?', createdAt: now.subtract(const Duration(hours: 9)), productTitle: 'FitBand Pro smartwatch, AMOLED'),
    ];
    notifications = [
      AppNotification(id: 'n-1', title: 'Order SS-10012 shipped', body: 'Leopards · tracking LP-SAMPLE-001', kind: 'order', createdAt: now.subtract(const Duration(hours: 20))),
      AppNotification(id: 'n-2', title: 'New offer received', body: 'A seller offered Rs. 139,000 for your request', kind: 'offer', createdAt: now.subtract(const Duration(hours: 18))),
      AppNotification(id: 'n-3', title: 'Price drop', body: 'FitBand Pro smartwatch is now Rs. 12,999', kind: 'price_drop', createdAt: now.subtract(const Duration(days: 2)), readAt: now),
    ];
    coupons = [
      Coupon(id: 'cp-1', code: 'WELCOME10', kind: 'percent', value: 10, minOrder: 2000, maxDiscount: 1000, usageLimit: 1000, usedCount: 214),
      Coupon(id: 'cp-2', code: 'TECH500', sellerId: 's-1', kind: 'fixed', value: 500, minOrder: 5000, usedCount: 31),
    ];
    payouts = [
      Payout(id: 'po-1', sellerId: 's-1', sellerName: 'TechHub (sample)', amount: 182300, periodStart: now.subtract(const Duration(days: 21)), periodEnd: now.subtract(const Duration(days: 14)), status: PayoutStatus.paid, reference: 'IBFT-SAMPLE', createdAt: now.subtract(const Duration(days: 13)), paidAt: now.subtract(const Duration(days: 12))),
      Payout(id: 'po-2', sellerId: 's-1', sellerName: 'TechHub (sample)', amount: 96400, periodStart: now.subtract(const Duration(days: 14)), periodEnd: now.subtract(const Duration(days: 7)), status: PayoutStatus.pending, createdAt: now.subtract(const Duration(days: 6))),
    ];
    users = [
      Profile(id: 'preview-user', fullName: 'Preview customer', email: 'preview@example.com', city: 'Lahore', loyaltyPoints: 1250, referralCode: 'PREVIEW1', createdAt: now.subtract(const Duration(days: 200))),
      Profile(id: 'c-2', fullName: 'Sample buyer', email: 'buyer@example.com', city: 'Karachi', loyaltyPoints: 300, createdAt: now.subtract(const Duration(days: 40))),
      Profile(id: 'a-1', fullName: 'Preview admin', email: 'admin@example.com', role: AppRole.superAdmin, createdAt: now.subtract(const Duration(days: 400))),
      Profile(id: 'a-2', fullName: 'Sample moderator', email: 'mod@example.com', role: AppRole.moderator, createdAt: now.subtract(const Duration(days: 100))),
    ];
    disputes = [Dispute(id: 'd-1', orderId: 'o-2', subject: 'Item different from photos', details: 'Sample dispute shown in preview mode.', status: DisputeStatus.open, createdAt: now.subtract(const Duration(days: 1)))];
    returns = [ReturnRequest(id: 'rt-1', orderId: 'o-2', orderNumber: 'SS-10009', reason: 'Zip is faulty', status: ReturnStatus.requested, refundAmount: 3950, createdAt: now.subtract(const Duration(hours: 30)))];
    audit = [
      AuditLog(id: 3, actorName: 'Preview admin', action: 'seller.verified', entity: 'sellers', entityId: 's-3', createdAt: now.subtract(const Duration(hours: 3))),
      AuditLog(id: 2, actorName: 'Sample moderator', action: 'product.active', entity: 'products', entityId: 'p-12', createdAt: now.subtract(const Duration(hours: 8))),
      AuditLog(id: 1, actorName: 'Preview admin', action: 'payout.paid', entity: 'payouts', entityId: 'po-1', createdAt: now.subtract(const Duration(days: 12))),
    ];
    messages['cv-1'] = [
      ChatMessage(id: 'm-1', conversationId: 'cv-1', senderId: 'preview-user', body: 'Is the gold colour in stock?', createdAt: now.subtract(const Duration(hours: 3))),
      ChatMessage(id: 'm-2', conversationId: 'cv-1', senderId: 'preview-seller', body: 'Yes, 6 pieces available. Ships today.', createdAt: now.subtract(const Duration(hours: 2))),
    ];
  }

  late final List<Category> categories;
  late final List<Seller> sellers;
  late final List<Product> products;
  final Map<String, List<PricePoint>> history = {};
  late final List<GroupDeal> deals;
  late final List<Order> orders;
  late final List<ProductRequest> requests;
  late final List<Offer> offers;
  late final List<Review> reviews;
  late final List<Question> questions;
  late List<AppNotification> notifications;
  late final List<Coupon> coupons;
  late final List<Payout> payouts;
  late final List<Profile> users;
  late final List<Dispute> disputes;
  late final List<ReturnRequest> returns;
  late final List<AuditLog> audit;
  final Map<String, List<ChatMessage>> messages = {};
  final Set<String> wishlist = {'p-3'};
  final Set<String> follows = {};
  final List<SavedSearch> saved = [SavedSearch(id: 'ss-1', query: 'air fryer', createdAt: DateTime.now())];
  final List<GiftList> giftLists = [const GiftList(id: 'gl-1', name: 'Eid gifts', occasion: 'Eid', productIds: ['p-3'])];

  final auth = StreamController<AppUser?>.broadcast();
  AppUser? user;
  AppRole previewRole = AppRole.customer;
}

class _PreviewAuth implements AuthRepository {
  _PreviewAuth(this.s);
  final _PreviewStore s;
  static const _msg = 'sign in';

  @override
  AppUser? get currentUser => s.user;
  @override
  Stream<AppUser?> authChanges() async* {
    yield s.user;
    yield* s.auth.stream;
  }

  @override
  Future<void> enterPreview() async {
    s.user = const AppUser(id: 'preview-user', email: 'preview@example.com', emailConfirmed: true);
    s.auth.add(s.user);
  }

  @override
  Future<void> signOut() async {
    s.user = null;
    s.auth.add(null);
  }

  @override
  Future<Profile?> profile() async {
    if (s.user == null) return null;
    return s.previewRole.isStaff ? s.users.firstWhere((u) => u.role == AppRole.superAdmin) : s.users.first;
  }
  @override
  Future<void> signIn(String email, String password) async => _blocked(_msg);
  @override
  Future<void> signUp({required String fullName, required String email, required String password, String? phone, String? city, String? district, String? province, String? referralCode}) async => _blocked('create accounts');
  @override
  Future<void> verifyEmailCode(String email, String code) async => _blocked('verify email');
  @override
  Future<void> resendEmailConfirmation(String email) async => _blocked('send emails');
  @override
  Future<void> sendPhoneOtp(String phone) async => _blocked('send SMS codes');
  @override
  Future<void> verifyPhoneOtp(String phone, String code) async => _blocked('verify phone numbers');
  @override
  Future<void> sendPasswordReset(String email) async => _blocked('reset passwords');
  @override
  Future<void> verifyRecoveryCode(String email, String code) async => _blocked('reset passwords');
  @override
  Future<void> updatePassword(String password) async => _blocked('change passwords');
  @override
  Future<void> updateProfile(Profile profile) async => _blocked('save your profile');

  @override
  Future<void> signUpSeller(SellerRegistration registration) async => _blocked('register sellers');
  @override
  Stream<void> passwordRecovery() => const Stream.empty();

  @override
  Stream<String> authLinkErrors() => const Stream.empty();
}

class _PreviewCatalog implements CatalogRepository {
  _PreviewCatalog(this.s);
  final _PreviewStore s;

  @override
  Future<List<Category>> categories({bool includeInactive = false}) async => s.categories;
  @override
  Stream<List<Category>> watchCategories() => Stream.value(s.categories);

  @override
  Future<List<Product>> products(ProductQuery q) async {
    await _delay();
    final statuses = q.statuses ?? [ProductStatus.active];
    var list = s.products.where((p) => statuses.contains(p.status)).toList();
    if (q.search != null && q.search!.trim().isNotEmpty) {
      final words = q.search!.toLowerCase().split(RegExp(r'\s+'));
      list = list.where((p) => words.every((w) => '${p.title} ${p.brand ?? ''}'.toLowerCase().contains(w))).toList();
    }
    if (q.categoryIds != null && q.categoryIds!.isNotEmpty) list = list.where((p) => q.categoryIds!.contains(p.categoryId)).toList();
    if (q.sellerId != null) list = list.where((p) => p.sellerId == q.sellerId).toList();
    if (q.minPrice != null) list = list.where((p) => p.price >= q.minPrice!).toList();
    if (q.maxPrice != null) list = list.where((p) => p.price <= q.maxPrice!).toList();
    if (q.condition != null) list = list.where((p) => p.condition == q.condition).toList();
    if (q.city != null && q.city!.isNotEmpty) list = list.where((p) => p.seller?.city.toLowerCase() == q.city!.toLowerCase()).toList();
    if (q.inStockOnly) list = list.where((p) => p.inStock).toList();
    if (q.ids != null) list = list.where((p) => q.ids!.contains(p.id)).toList();
    switch (q.sort) {
      case ProductSort.priceLow:
        list.sort((a, b) => a.price.compareTo(b.price));
      case ProductSort.priceHigh:
        list.sort((a, b) => b.price.compareTo(a.price));
      case ProductSort.rating:
        list.sort((a, b) => b.rating.compareTo(a.rating));
      case ProductSort.popular:
        list.sort((a, b) => b.soldCount.compareTo(a.soldCount));
      case ProductSort.newest:
      case ProductSort.relevance:
        break;
    }
    return list.skip(q.offset).take(q.limit).toList();
  }

  @override
  Future<Product> product(String id) async => s.products.firstWhere((p) => p.id == id, orElse: () => throw const AppException('Product not found'));
  @override
  Future<List<Product>> sameItemOffers(Product product) async =>
      product.catalogKey == null ? [] : s.products.where((p) => p.catalogKey == product.catalogKey && p.id != product.id).toList();
  @override
  Future<List<PricePoint>> priceHistory(String productId) async => s.history[productId] ?? [];
  @override
  Future<List<Review>> reviews(String productId) async => s.reviews.where((r) => r.productId == productId).toList();
  @override
  Future<void> addReview(String productId, int rating, String comment) async => _blocked('post reviews');
  @override
  Future<Review?> myReview(String productId) async => null;
  @override
  Future<List<Question>> questions(String productId) async => s.questions.where((q) => q.productId == productId).toList();
  @override
  Future<void> askQuestion(String productId, String text) async => _blocked('ask questions');
  @override
  Future<Seller> seller(String id) async => s.sellers.firstWhere((x) => x.id == id);
  @override
  Future<List<Seller>> sellers({String? city, int limit = 20}) async =>
      s.sellers.where((x) => x.isVerified && (city == null || x.city.toLowerCase() == city.toLowerCase())).take(limit).toList();
  @override
  Future<List<GroupDeal>> groupDeals({String? productId}) async => s.deals.where((d) => productId == null || d.productId == productId).toList();
  @override
  Future<Map<String, String>> myGroupDealMemberships() async => {};
  @override
  Future<void> joinGroupDeal(String dealId) async => _blocked('join group deals');
  @override
  Future<void> leaveGroupDeal(String dealId) async => _blocked('leave group deals');
  @override
  Future<List<GroupDeal>> groupDealsByIds(Iterable<String> ids) async => s.deals.where((d) => ids.contains(d.id)).toList();
  @override
  Future<List<GroupDealOffer>> myGroupDealOffers() async => [];
  @override
  Future<void> respondGroupDealOffer(String dealId, {required bool accept}) async => _blocked('answer offers');
  @override
  Future<Map<String, dynamic>> closeExpiredGroupDeals() async => {};
  @override
  Stream<PlatformSettings> watchSettings() async* {
    yield await settings();
  }
  @override
  Future<List<BasketCandidate>> basketCandidates(List<String> productIds) async {
    final out = <BasketCandidate>[];
    for (final id in productIds) {
      final src = s.products.firstWhere((p) => p.id == id, orElse: () => s.products.first);
      for (final p in s.products.where((p) => p.id == src.id || (src.catalogKey != null && p.catalogKey == src.catalogKey))) {
        if (!p.inStock) continue;
        final seller = s.sellers.firstWhere((x) => x.id == p.sellerId);
        out.add(BasketCandidate(sourceProductId: id, productId: p.id, sellerId: seller.id, sellerName: seller.storeName, sellerCity: seller.city, price: p.price, stock: p.totalStock, shippingFee: seller.shippingFee, freeShippingThreshold: seller.freeShippingThreshold));
      }
    }
    return out;
  }

  @override
  Future<CouponCheck> validateCoupon(String code, int subtotal) async {
    final c = s.coupons.where((c) => c.code == code.trim().toUpperCase() && c.isActive).firstOrNull;
    if (c == null) return const CouponCheck(valid: false, message: 'This coupon is invalid or expired');
    if (subtotal < c.minOrder) return CouponCheck(valid: false, message: 'Minimum order is Rs. ${c.minOrder}');
    var d = c.kind == 'percent' ? subtotal * c.value ~/ 100 : c.value;
    if (c.maxDiscount != null && d > c.maxDiscount!) d = c.maxDiscount!;
    return CouponCheck(valid: true, message: 'Coupon applied (preview)', code: c.code, discount: d, sellerId: c.sellerId);
  }

  @override
  Future<PlatformSettings> settings() async => const PlatformSettings({
        'support_contact': {'email': 'support@example.com', 'phone': '0300 0000000', 'whatsapp': '923000000000', 'availability': 'Mon–Sat, 10am–7pm (sample)', 'description': 'Sample support details shown in preview mode.'},
        'default_commission': {'percent': 10},
        'commission_policy': {'due_days': 15, 'grace_days': 7, 'auto_restrict': false, 'min_restrict_amount': 1000},
        'subscription': {
          'required': false,
          'reminder_days': 5,
          'plans': [
            {'id': 'monthly', 'name': 'Monthly', 'price': 1000, 'days': 30},
            {'id': 'yearly', 'name': 'Yearly', 'price': 10000, 'days': 365},
          ],
        },
        'admin_payment_accounts': {
          'jazzcash': {'name': 'ShopSphere (sample)', 'number': '0300 0000000'},
          'easypaisa': {'name': '', 'number': ''},
          'bank': {'title': '', 'bank': '', 'iban': ''},
        },
        'couriers': {'list': ['TCS', 'Leopards Courier', 'M&P', 'PostEx', 'Trax', 'Call Courier']},
        'general': {'marketplace_name': 'ShopSphere', 'require_product_review': true, 'low_stock_threshold': 3, 'guest_browsing': true},
        'return_window_days': {'days': 7},
        'notifications': {'notify_staff_payments': true, 'notify_staff_new_sellers': true},
        'security': {'seller_documents_required': true},
      });
  @override
  Future<List<BusinessReview>> businessReviews(String sellerId) async =>
      sellerId == 's-1' ? [BusinessReview(id: 'br-1', sellerId: 's-1', orderId: 'o-2', userName: 'Sana', rating: 5, comment: 'Packed well and delivered on time (sample review).', createdAt: DateTime.now().subtract(const Duration(days: 3)))] : [];
  @override
  Future<void> addBusinessReview({required String orderId, required String sellerId, required int rating, required String comment}) async => _blocked('post reviews');
  @override
  Future<BusinessReview?> myBusinessReview(String sellerId) async => null;
  @override
  Future<void> updateBusinessReview(String reviewId, {required int rating, required String comment}) async => _blocked('edit reviews');
}

class _PreviewCustomer implements CustomerRepository {
  _PreviewCustomer(this.s);
  final _PreviewStore s;
  @override
  Future<Set<String>> wishlistIds() async => {...s.wishlist};
  @override
  Future<List<Product>> wishlist() async => s.products.where((p) => s.wishlist.contains(p.id)).toList();
  @override
  Future<void> setWishlisted(String productId, bool value) async {
    value ? s.wishlist.add(productId) : s.wishlist.remove(productId);
  }
  @override
  Future<Set<String>> followedSellerIds() async => {...s.follows};
  @override
  Future<void> setFollowing(String sellerId, bool value) async {
    value ? s.follows.add(sellerId) : s.follows.remove(sellerId);
  }
  @override
  Future<List<PriceAlert>> priceAlerts() async => [PriceAlert(productId: 'p-6', targetPrice: 85000, product: s.products[5])];
  @override
  Future<void> setPriceAlert(String productId, int targetPrice) async => _blocked('save price alerts');
  @override
  Future<void> removePriceAlert(String productId) async => _blocked('change price alerts');
  @override
  Future<void> setStockAlert(String productId) async => _blocked('save stock alerts');
  @override
  Future<List<SavedSearch>> savedSearches() async => s.saved;
  @override
  Future<void> saveSearch(String query) async => s.saved.insert(0, SavedSearch(id: 'ss-${s.saved.length + 1}', query: query, createdAt: DateTime.now()));
  @override
  Future<void> deleteSavedSearch(String id) async => s.saved.removeWhere((x) => x.id == id);
  @override
  Future<List<GiftList>> giftLists() async => s.giftLists;
  @override
  Future<void> createGiftList(String name, String? occasion) async => _blocked('create gift lists');
  @override
  Future<void> deleteGiftList(String id) async => _blocked('delete gift lists');
  @override
  Future<void> addToGiftList(String listId, String productId) async => _blocked('change gift lists');
  @override
  Future<void> removeFromGiftList(String listId, String productId) async => _blocked('change gift lists');
  @override
  Stream<List<AppNotification>> watchNotifications() => Stream.value(s.notifications);
  @override
  Future<void> markNotificationRead(String id) async {
    s.notifications = [for (final n in s.notifications) n.id == id ? AppNotification(id: n.id, title: n.title, body: n.body, kind: n.kind, data: n.data, readAt: DateTime.now(), createdAt: n.createdAt) : n];
  }
  @override
  Future<void> markNotificationsRead() async {
    s.notifications = s.notifications.map((n) => AppNotification(id: n.id, title: n.title, body: n.body, kind: n.kind, data: n.data, readAt: DateTime.now(), createdAt: n.createdAt)).toList();
  }

  @override
  Future<List<LoyaltyEntry>> loyalty() async => [
        LoyaltyEntry(points: 39, reason: 'Order SS-10009 delivered (sample)', createdAt: DateTime.now().subtract(const Duration(days: 5))),
        LoyaltyEntry(points: 200, reason: 'Referral reward (sample)', createdAt: DateTime.now().subtract(const Duration(days: 30))),
      ];
  @override
  Future<int> referralCount() async => 1;
  @override
  Future<List<Address>> addresses() async => const [Address(id: 'ad-1', fullName: 'Preview customer', phone: '0300 0000000', line1: 'House 1, Street 1', city: 'Lahore', province: 'Punjab', isDefault: true)];
  @override
  Future<Address> saveAddress(Address address) async => _blocked('save addresses');
  @override
  Future<void> deleteAddress(String id) async => _blocked('delete addresses');
  @override
  Future<void> raiseDispute({String? orderId, String? sellerId, required String subject, required String details}) async => _blocked('open disputes');
}

class _PreviewOrders implements OrderRepository {
  _PreviewOrders(this.s);
  final _PreviewStore s;
  @override
  Future<bool> onlinePaymentsEnabled() async => false;
  @override
  Future<CheckoutResult> placeOrder({
    required List<CartItem> items,
    required String addressId,
    required PaymentMethod method,
    String? couponCode,
    Map<String, PaymentMethod>? methodsBySeller,
    Map<String, String>? couriersBySeller,
    String? clientRef,
  }) async =>
      _blocked('place orders');
  @override
  Future<void> submitOrderPayment({required String orderId, required String transactionId, Uint8List? proof, String? fileName}) async => _blocked('submit payments');
  @override
  Future<List<PaymentSubmission>> paymentSubmissions(String orderId) async => [];
  @override
  Future<OrderRefund?> refundForOrder(String orderId) async => null;
  @override
  Future<PaymentAccount?> sellerPaymentAccount(String sellerId, PaymentMethod method) async => method == PaymentMethod.jazzcash
      ? const PaymentAccount(method: PaymentMethod.jazzcash, providerCode: 'JAZZCASH', providerName: 'JazzCash', accountTitle: 'TechHub (sample)', accountNumber: '03000000000')
      : null;
  @override
  Future<List<Order>> myOrders() async => s.orders.where((o) => o.customerId == 'preview-user').toList();
  @override
  Future<Order> order(String id) async => s.orders.firstWhere((o) => o.id == id);
  @override
  Future<List<Order>> ordersForCheckout(String checkoutId) async => s.orders.where((o) => o.checkoutId == checkoutId).toList();
  @override
  Future<void> cancelOrder(String id, String reason) async => _blocked('cancel orders');
  @override
  Future<void> requestReturn(String orderId, String reason, String? details) async => _blocked('request returns');
  @override
  Future<List<ReturnRequest>> myReturns() async => s.returns;
}

class _PreviewRequests implements RequestRepository {
  _PreviewRequests(this.s);
  final _PreviewStore s;
  @override
  Future<List<ProductRequest>> myRequests() async => s.requests.where((r) => r.customerId == 'preview-user').toList();
  @override
  Future<ProductRequest> createRequest({required String title, required String description, String? categoryId, required int budgetMax, required int quantity, required String city}) async => _blocked('post requests');
  @override
  Future<List<Offer>> offersFor(String requestId) async => s.offers.where((o) => o.requestId == requestId).toList();
  @override
  Future<String> acceptOffer(String offerId) async => _blocked('accept offers');
  @override
  Future<void> closeRequest(String id) async => _blocked('close requests');
  @override
  Future<List<ProductRequest>> openRequests() async => s.requests;
  @override
  Future<void> makeOffer({required String requestId, required int price, required int deliveryDays, String? message, String? productId}) async => _blocked('send offers');
  @override
  Future<List<Offer>> myOffers() async => s.offers.where((o) => o.sellerId == 's-1').toList();
  @override
  Future<void> withdrawOffer(String offerId) async => _blocked('withdraw offers');
}

class _PreviewMessaging implements MessagingRepository {
  _PreviewMessaging(this.s);
  final _PreviewStore s;
  @override
  String? get myUserId => s.user?.id ?? 'preview-user';
  @override
  Future<List<Conversation>> conversations({required bool asSeller}) async => [
        Conversation(id: 'cv-1', customerId: 'preview-user', sellerId: 's-1', title: asSeller ? 'Preview customer' : 'TechHub (sample)', productTitle: 'SoundMax ANC wireless headphones', lastMessage: 'Yes, 6 pieces available. Ships today.', lastMessageAt: DateTime.now().subtract(const Duration(hours: 2)), unread: 1),
      ];
  @override
  Stream<List<ChatMessage>> messages(String conversationId) async* {
    yield s.messages[conversationId] ?? [];
  }

  @override
  Future<void> send(String conversationId, String body, {Uint8List? image, String? fileName}) async => _blocked('send messages');
  @override
  Future<void> markRead(String conversationId) async {}
  @override
  Stream<int> unreadCount({required bool asSeller}) => Stream.value(1);
  @override
  Future<String> startConversation(String sellerId, {String? productId}) async => 'cv-1';
  @override
  Future<ChatInfo?> conversationInfo(String conversationId) async => const ChatInfo(storeName: 'TechHub (sample)', customerName: 'Preview customer', productTitle: 'SoundMax ANC wireless headphones');
}

class _PreviewSeller implements SellerRepository {
  _PreviewSeller(this.s);
  final _PreviewStore s;
  @override
  Future<Seller?> mySeller() async => s.sellers.first;
  @override
  Stream<Seller?> watchMySeller() => Stream.value(s.sellers.first);
  @override
  Future<List<PaymentAccount>> myPaymentAccounts() async => const [
        PaymentAccount(method: PaymentMethod.jazzcash, providerCode: 'JAZZCASH', providerName: 'JazzCash', accountTitle: 'TechHub (sample)', accountNumber: '03000000000'),
      ];
  @override
  Future<void> savePaymentAccount(PaymentAccount account) async => _blocked('save payment methods');
  @override
  Future<void> deletePaymentAccount(PaymentMethod method) async => _blocked('remove payment methods');
  @override
  Future<List<ModerationEvent>> productHistory(String productId) async => [];
  @override
  Future<Seller> saveStore(Seller store) async => _blocked('save your store');
  @override
  Future<void> submitForReview() async => _blocked('submit your store');
  @override
  Future<List<SellerDocument>> documents() async => const [
        SellerDocument(id: 'sd-1', type: DocType.cnicFront, filePath: 'sample', status: DocStatus.approved),
        SellerDocument(id: 'sd-2', type: DocType.ntn, filePath: 'sample', status: DocStatus.approved),
      ];
  @override
  Future<void> uploadDocument(DocType type, Uint8List bytes, String fileName) async => _blocked('upload documents');
  @override
  Future<String> uploadImage(Uint8List bytes, String fileName, {String bucket = 'product-images'}) async => _blocked('upload images');
  @override
  Future<SellerStats> stats(int days) async {
    final now = DateTime.now();
    const values = [52000, 61000, 48000, 74000, 83000, 96000, 68000, 57000, 63000, 71000, 66000, 88000, 92000, 79000];
    return SellerStats(
      sales: values.take(days.clamp(1, 14)).fold(0, (a, b) => a + b),
      orders: 64,
      pending: 1,
      toShip: 1,
      earnings: 278700,
      lowStock: 2,
      openRequests: 1,
      daily: List.generate(days.clamp(1, 14), (i) => DailyValue(now.subtract(Duration(days: days.clamp(1, 14) - 1 - i)), values[i])),
    );
  }

  @override
  Future<List<Product>> myProducts({ProductStatus? status}) async => s.products.where((p) => p.sellerId == 's-1' && (status == null || p.status == status)).toList();
  @override
  Future<Product> saveProduct(Product product, {required List<ProductVariant> variants}) async => _blocked('save products');
  @override
  Future<void> deleteProduct(String id) async => _blocked('delete products');
  @override
  Future<void> updateStock(String productId, int stock) async => _blocked('update stock');
  @override
  Future<List<Order>> orders({List<OrderStatus>? statuses}) async => s.orders.where((o) => o.sellerId == 's-1' && (statuses == null || statuses.contains(o.status))).toList();
  @override
  Future<Order> order(String id) async => s.orders.firstWhere((o) => o.id == id);
  @override
  Future<void> updateOrderStatus(String id, OrderStatus status, {String? note, String? courier, String? tracking}) async => _blocked('update orders');
  @override
  Future<List<Review>> reviews() async => s.reviews;
  @override
  Future<void> replyReview(String reviewId, String reply) async => _blocked('reply to reviews');
  @override
  Future<List<Question>> questions() async => s.questions;
  @override
  Future<void> answerQuestion(String questionId, String answer) async => _blocked('answer questions');
  @override
  Future<List<Coupon>> coupons() async => s.coupons.where((c) => c.sellerId == 's-1').toList();
  @override
  Future<void> saveCoupon(Coupon coupon) async => _blocked('save coupons');
  @override
  Future<void> deleteCoupon(String id) async => _blocked('delete coupons');
  @override
  Future<List<GroupDeal>> groupDeals() async => s.deals.where((d) => d.sellerId == 's-1').toList();
  @override
  Future<void> createGroupDeal({required String productId, required int dealPrice, required int targetCount, required DateTime endsAt, int? fallbackPrice}) async => _blocked('create group deals');
  @override
  Future<List<OrderRefund>> refunds() async => [];
  @override
  Future<void> completeRefund(String refundId, String reference) async => _blocked('record refunds');
  @override
  Future<void> closeRefundNotReceived(String refundId, String note) async => _blocked('record refunds');
  @override
  Future<void> cancelGroupDeal(String id) async => _blocked('cancel group deals');
  @override
  Future<List<ReturnRequest>> returns() async => s.returns;
  @override
  Future<void> updateReturn(String id, ReturnStatus status) async => _blocked('update returns');
  @override
  Future<List<Payout>> payouts() async => s.payouts;

  @override
  Future<void> submitApplication() async => _blocked('submit your application');
  @override
  Future<List<Follower>> followers() async => [Follower(firstName: 'Ayesha', city: 'Lahore', followedAt: DateTime.now().subtract(const Duration(days: 4)))];
  @override
  Future<List<BusinessReview>> businessReviews() async => [BusinessReview(id: 'br-1', sellerId: 's-1', orderId: 'o-2', userName: 'Sana', rating: 5, comment: 'Packed well and delivered on time (sample review).', createdAt: DateTime.now().subtract(const Duration(days: 3)))];
  @override
  Future<void> replyBusinessReview(String reviewId, String reply) async => _blocked('reply to reviews');
  @override
  Future<CommissionSummary> commissionSummary() async => CommissionSummary(totalSales: 184500, deliveredOrders: 12, totalCommission: 18450, paid: 15000, outstanding: 3450, overdue: 0, nextDueDate: DateTime.now().add(const Duration(days: 9)));
  @override
  Future<List<CommissionEntry>> commissionLedger() async => [
        CommissionEntry(id: 'cl-1', sellerId: 's-1', entryType: 'commission', orderNumber: 'SS-10009', paymentMethod: PaymentMethod.cod, orderTotal: 3950, commissionableAmount: 3950, rate: 10, amount: 395, dueDate: DateTime.now().add(const Duration(days: 9)), note: 'Sample entry', createdAt: DateTime.now().subtract(const Duration(days: 5))),
      ];
  @override
  Future<List<SellerPayment>> commissionPayments() async => [
        SellerPayment(id: 'cp-1', sellerId: 's-1', amount: 15000, method: PaymentMethod.jazzcash, transactionId: 'SAMPLE123', status: ReviewStatus.approved, createdAt: DateTime.now().subtract(const Duration(days: 20))),
      ];
  @override
  Future<void> submitCommissionPayment({required num amount, required PaymentMethod method, required String transactionId, Uint8List? proof, String? fileName}) async => _blocked('submit payments');
  @override
  Future<List<SellerPayment>> subscriptionPayments() async => [
        SellerPayment(id: 'sp-1', sellerId: 's-1', amount: 1000, method: PaymentMethod.jazzcash, transactionId: 'SAMPLESUB', status: ReviewStatus.approved, plan: 'monthly', createdAt: DateTime.now().subtract(const Duration(days: 9)), periodEnd: DateTime.now().add(const Duration(days: 21))),
      ];
  @override
  Future<void> submitSubscriptionPayment({required String planId, required PaymentMethod method, required String transactionId, Uint8List? proof, String? fileName}) async => _blocked('submit payments');
  @override
  Future<List<PaymentSubmission>> orderPayments(String orderId) async => [];
  @override
  Future<List<PaymentSubmission>> paymentsToVerify() async => [];
  @override
  Future<void> reviewOrderPayment(String submissionId, {required bool approve, String? reason}) async => _blocked('verify payments');
}

class _PreviewAdmin implements AdminRepository {
  _PreviewAdmin(this.s);
  final _PreviewStore s;
  @override
  Future<AdminStats> stats(int days) async {
    final now = DateTime.now();
    final n = days.clamp(1, 30);
    return AdminStats(
      gmv: 1842000,
      orders: 412,
      commission: 168000,
      customers: 2310,
      activeSellers: 3,
      pendingSellers: 1,
      pendingProducts: 0,
      openDisputes: 1,
      pendingReturns: 1,
      daily: List.generate(n, (i) => DailyValue(now.subtract(Duration(days: n - 1 - i)), 8 + (i * 7 % 11) + i ~/ 3)),
    );
  }

  @override
  Future<List<Profile>> users({String? search, bool staffOnly = false}) async =>
      s.users.where((u) => (!staffOnly || u.role.isStaff) && (search == null || u.fullName.toLowerCase().contains(search.toLowerCase()))).toList();
  @override
  Future<void> setBlocked(String userId, bool blocked) async => _blocked('block users');
  @override
  Future<void> setRole(String userId, AppRole role) async => _blocked('change roles');
  @override
  Future<List<Seller>> sellers({SellerStatus? status, String? search}) async =>
      s.sellers.where((x) => (status == null || x.status == status) && (search == null || x.storeName.toLowerCase().contains(search.toLowerCase()))).toList();
  @override
  Future<List<SellerDocument>> sellerDocuments(String sellerId) async => const [SellerDocument(id: 'sd-9', type: DocType.cnicFront, filePath: 'sample', status: DocStatus.pending)];
  @override
  Future<String> documentUrl(String path) async => _blocked('open documents');
  @override
  Future<void> setSellerStatus(String sellerId, SellerStatus status, {String? reason, bool? cnicVerified, bool? businessVerified}) async => _blocked('verify sellers');
  @override
  Future<List<Product>> products({ProductStatus? status, String? search}) async =>
      s.products.where((p) => (status == null || p.status == status) && (search == null || p.title.toLowerCase().contains(search.toLowerCase()))).toList();
  @override
  Future<void> moderateProduct(String productId, ProductStatus status, {String? reason}) async => _blocked('moderate products');
  @override
  Future<void> restoreProduct(String productId, {String? note}) async => _blocked('reactivate products');
  @override
  Future<List<ModerationEvent>> productHistory(String productId) async => [];
  @override
  Future<void> saveCategory(Category category) async => _blocked('edit categories');
  @override
  Future<Map<String, dynamic>> deleteCategory(String id, {String? moveTo}) async => _blocked('edit categories');
  @override
  Future<List<Order>> orders({OrderStatus? status, PaymentStatus? paymentStatus, String? search}) async =>
      s.orders.where((o) => (status == null || o.status == status) && (paymentStatus == null || o.paymentStatus == paymentStatus) && (search == null || o.number.contains(search.toUpperCase()))).toList();
  @override
  Future<void> updateOrderStatus(String id, OrderStatus status, {String? note}) async => _blocked('update orders');
  @override
  Future<List<ReturnRequest>> returns() async => s.returns;
  @override
  Future<void> updateReturn(String id, ReturnStatus status, {int? refund}) async => _blocked('process returns');
  @override
  Future<Map<String, Map<String, dynamic>>> settings() async => {
        'default_commission': {'percent': 10},
        'online_payments': {'enabled': false},
        'return_window_days': {'days': 7},
        'support_contact': {'email': '', 'phone': ''},
      };
  @override
  Future<void> saveSetting(String key, Map<String, dynamic> value) async => _blocked('save settings');
  @override
  Future<List<Payout>> payouts() async => s.payouts;
  @override
  Future<int> createPayouts(DateTime from, DateTime to) async => _blocked('create payouts');
  @override
  Future<void> markPayout(String id, PayoutStatus status, {String? reference}) async => _blocked('update payouts');
  @override
  Future<List<ProductRequest>> requests() async => s.requests;
  @override
  Future<void> removeRequest(String id) async => _blocked('moderate requests');
  @override
  Future<List<GroupDeal>> groupDeals() async => s.deals;
  @override
  Future<Map<String, dynamic>> closeExpiredGroupDeals() async => {};
  @override
  Future<List<OrderRefund>> refunds({bool pendingOnly = false}) async => [];
  @override
  Future<void> completeRefund(String refundId, String reference) async => _blocked('record refunds');
  @override
  Future<void> cancelGroupDeal(String id) async => _blocked('cancel group deals');
  @override
  Future<List<Coupon>> coupons() async => s.coupons.where((c) => c.sellerId == null).toList();
  @override
  Future<void> saveCoupon(Coupon coupon) async => _blocked('save coupons');
  @override
  Future<void> setCouponActive(String id, bool active) async => _blocked('change coupons');
  @override
  Future<List<Dispute>> disputes() async => s.disputes;
  @override
  Future<void> updateDispute(String id, DisputeStatus status, {String? resolution}) async => _blocked('update disputes');
  @override
  Future<String> exportOrdersCsv(DateTime from, DateTime to) async => _blocked('export reports');
  @override
  Future<int> broadcast(String title, String body, String audience) async => _blocked('send notifications');
  @override
  Future<List<AuditLog>> auditLogs() async => s.audit;

  @override
  Future<List<SellerCommissionRow>> commissionOverview() async => const [
        SellerCommissionRow(sellerId: 's-1', storeName: 'TechHub (sample)', city: 'Lahore', totalSales: 184500, totalCommission: 18450, paid: 15000, outstanding: 3450),
        SellerCommissionRow(sellerId: 's-3', storeName: 'HomeMart (sample)', city: 'Rawalpindi', totalSales: 92000, totalCommission: 9200, paid: 6000, outstanding: 3200, overdue: 1200),
      ];
  @override
  Future<CommissionSummary> sellerCommission(String sellerId) async => const CommissionSummary(totalSales: 184500, totalCommission: 18450, paid: 15000, outstanding: 3450);
  @override
  Future<List<CommissionEntry>> commissionLedger({String? sellerId}) async => [
        CommissionEntry(id: 'cl-1', sellerId: 's-1', sellerName: 'TechHub (sample)', entryType: 'commission', orderNumber: 'SS-10009', paymentMethod: PaymentMethod.cod, orderTotal: 3950, commissionableAmount: 3950, rate: 10, amount: 395, dueDate: DateTime.now().add(const Duration(days: 9)), createdAt: DateTime.now().subtract(const Duration(days: 5))),
      ];
  @override
  Future<void> addCommissionAdjustment(String sellerId, num amount, String note) async => _blocked('adjust commission');
  @override
  Future<List<SellerPayment>> commissionPayments({ReviewStatus? status}) async => [
        SellerPayment(id: 'cp-2', sellerId: 's-3', sellerName: 'HomeMart (sample)', amount: 2000, method: PaymentMethod.easypaisa, transactionId: 'SAMPLE-EP-1', status: ReviewStatus.submitted, createdAt: DateTime.now().subtract(const Duration(hours: 5))),
      ].where((p) => status == null || p.status == status).toList();
  @override
  Future<void> reviewCommissionPayment(String id, {required bool approve, String? reason}) async => _blocked('approve payments');
  @override
  Future<List<SellerPayment>> subscriptionPayments({ReviewStatus? status}) async => [
        SellerPayment(id: 'sp-2', sellerId: 's-4', sellerName: 'Noor Textiles (sample)', amount: 10000, method: PaymentMethod.jazzcash, transactionId: 'SAMPLE-JC-9', status: ReviewStatus.submitted, plan: 'yearly', createdAt: DateTime.now().subtract(const Duration(hours: 2))),
      ].where((p) => status == null || p.status == status).toList();
  @override
  Future<void> reviewSubscriptionPayment(String id, {required bool approve, String? reason}) async => _blocked('approve payments');
  @override
  Future<List<PaymentSubmission>> orderPaymentSubmissions({ReviewStatus? status}) async => [];
  @override
  Future<void> reviewOrderPayment(String id, {required bool approve, String? reason}) async => _blocked('verify payments');
  @override
  Future<void> setRestriction(String sellerId, {required bool restricted, String? reason}) async => _blocked('restrict sellers');
  @override
  Future<void> setWalletStatus(String sellerId, String method, String status, {String? reason}) async => _blocked('change payment methods');
  @override
  Future<List<PaymentAccount>> sellerPaymentAccounts(String sellerId) async => [];
  @override
  Future<Map<String, dynamic>> enforcePolicy() async => _blocked('run the commission policy');
  @override
  Future<List<Review>> productReviews() async => s.reviews;
  @override
  Future<List<BusinessReview>> allBusinessReviews() async => [BusinessReview(id: 'br-1', sellerId: 's-1', sellerName: 'TechHub (sample)', orderId: 'o-2', userName: 'Sana', rating: 5, comment: 'Packed well (sample review).', createdAt: DateTime.now().subtract(const Duration(days: 3)))];
  @override
  Future<void> setReviewHidden(String kind, String id, bool hidden) async => _blocked('moderate reviews');
}

class _PreviewFiles implements FileRepository {
  @override
  Future<String> signedUrl(String bucket, String path, {int seconds = 600}) async => _blocked('open private files');
}
