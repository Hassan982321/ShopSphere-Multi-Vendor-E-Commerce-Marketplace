import 'enums.dart';

int asInt(Object? v, [int fallback = 0]) => v is num ? v.toInt() : (v is String ? int.tryParse(v) ?? fallback : fallback);
int? asIntOrNull(Object? v) => v is num ? v.toInt() : (v is String ? int.tryParse(v) : null);
double asDouble(Object? v) => v is num ? v.toDouble() : (v is String ? double.tryParse(v) ?? 0 : 0);
DateTime asDate(Object? v) => v is String ? DateTime.tryParse(v)?.toLocal() ?? DateTime.now() : DateTime.now();
DateTime? asDateOrNull(Object? v) => v is String ? DateTime.tryParse(v)?.toLocal() : null;
Map<String, dynamic> asMap(Object? v) => v is Map ? Map<String, dynamic>.from(v) : <String, dynamic>{};
List<Map<String, dynamic>> asMapList(Object? v) => v is List ? v.whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList() : const [];

class AppUser {
  const AppUser({required this.id, this.email, this.phone, this.emailConfirmed = false});
  final String id;
  final String? email;
  final String? phone;
  final bool emailConfirmed;
}

class Profile {
  const Profile({
    required this.id,
    this.fullName = '',
    this.email,
    this.phone,
    this.city,
    this.province,
    this.district,
    this.avatarUrl,
    this.role = AppRole.customer,
    this.referralCode,
    this.loyaltyPoints = 0,
    this.isBlocked = false,
    this.createdAt,
  });
  final String id;
  final String fullName;
  final String? email;
  final String? phone;
  final String? city;
  final String? province;
  final String? district;
  final String? avatarUrl;
  final AppRole role;
  final String? referralCode;
  final int loyaltyPoints;
  final bool isBlocked;
  final DateTime? createdAt;

  String get initials {
    final parts = fullName.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty).toList();
    if (parts.isEmpty) return (email ?? '?').substring(0, 1).toUpperCase();
    return parts.take(2).map((p) => p[0].toUpperCase()).join();
  }

  String get loyaltyTier => loyaltyPoints >= 5000 ? 'Platinum' : loyaltyPoints >= 2000 ? 'Gold' : loyaltyPoints >= 500 ? 'Silver' : 'Member';
  int get pointsToNextTier => loyaltyPoints >= 5000 ? 0 : (loyaltyPoints >= 2000 ? 5000 : loyaltyPoints >= 500 ? 2000 : 500) - loyaltyPoints;

  factory Profile.fromJson(Map<String, dynamic> j) => Profile(
        id: j['id'] as String,
        fullName: (j['full_name'] as String?) ?? '',
        email: j['email'] as String?,
        phone: j['phone'] as String?,
        city: j['city'] as String?,
        province: j['province'] as String?,
        district: j['district'] as String?,
        avatarUrl: j['avatar_url'] as String?,
        role: AppRole.from(j['role']),
        referralCode: j['referral_code'] as String?,
        loyaltyPoints: asInt(j['loyalty_points']),
        isBlocked: j['is_blocked'] == true,
        createdAt: asDateOrNull(j['created_at']),
      );

  Profile copyWith({String? fullName, String? phone, String? city, String? province, String? district, String? avatarUrl}) => Profile(
        id: id,
        fullName: fullName ?? this.fullName,
        email: email,
        phone: phone ?? this.phone,
        city: city ?? this.city,
        province: province ?? this.province,
        district: district ?? this.district,
        avatarUrl: avatarUrl ?? this.avatarUrl,
        role: role,
        referralCode: referralCode,
        loyaltyPoints: loyaltyPoints,
        isBlocked: isBlocked,
        createdAt: createdAt,
      );
}

class Category {
  const Category({required this.id, required this.name, required this.slug, this.icon, this.parentId, this.sortOrder = 0, this.commissionPercent, this.isActive = true});
  final String id;
  final String name;
  final String slug;
  final String? icon;
  final String? parentId;
  final int sortOrder;
  final double? commissionPercent;
  final bool isActive;

  factory Category.fromJson(Map<String, dynamic> j) => Category(
        id: j['id'] as String,
        name: j['name'] as String,
        slug: j['slug'] as String,
        icon: j['icon'] as String?,
        parentId: j['parent_id'] as String?,
        sortOrder: asInt(j['sort_order']),
        commissionPercent: j['commission_percent'] == null ? null : asDouble(j['commission_percent']),
        isActive: j['is_active'] != false,
      );
}

class Seller {
  const Seller({
    required this.id,
    required this.ownerId,
    required this.storeName,
    required this.city,
    this.description,
    this.address,
    this.phone,
    this.logoUrl,
    this.bannerUrl,
    this.status = SellerStatus.draft,
    this.cnicVerified = false,
    this.businessVerified = false,
    this.offersWarranty = false,
    this.authenticityGuarantee = false,
    this.shippingFee = 200,
    this.freeShippingThreshold,
    this.shipsWithinHours = 48,
    this.rating = 0,
    this.ratingCount = 0,
    this.followersCount = 0,
    this.positivePercent = 100,
    this.rejectionReason,
    this.createdAt,
    this.businessType = 'physical',
    this.categoryId,
    this.ownerName,
    this.supportEmail,
    this.supportPhone,
    this.whatsapp,
    this.couriers = const [],
    this.jazzcashStatus = 'disabled',
    this.jazzcashName,
    this.jazzcashNumber,
    this.easypaisaStatus = 'disabled',
    this.easypaisaName,
    this.easypaisaNumber,
    this.bankStatus = 'disabled',
    this.province,
    this.district,
    this.tehsil,
    this.isRestricted = false,
    this.restrictionReason,
    this.subscriptionPlan,
    this.subscriptionExpiresAt,
  });
  final String id;
  final String ownerId;
  final String storeName;
  final String city;
  final String? description;
  final String? address;
  final String? phone;
  final String? logoUrl;
  final String? bannerUrl;
  final SellerStatus status;
  final bool cnicVerified;
  final bool businessVerified;
  final bool offersWarranty;
  final bool authenticityGuarantee;
  final int shippingFee;
  final int? freeShippingThreshold;
  final int shipsWithinHours;
  final double rating;
  final int ratingCount;
  final int followersCount;
  final double positivePercent;
  final String? rejectionReason;
  final DateTime? createdAt;

  /// 'physical' or 'online'
  final String businessType;
  final String? categoryId;
  final String? ownerName;
  final String? supportEmail;
  final String? supportPhone;
  final String? whatsapp;
  final List<String> couriers;

  /// disabled | pending | approved | rejected
  final String jazzcashStatus;
  final String? jazzcashName;
  final String? jazzcashNumber;
  final String easypaisaStatus;
  final String? easypaisaName;
  final String? easypaisaNumber;
  final bool isRestricted;
  final String? restrictionReason;
  final String? subscriptionPlan;
  final DateTime? subscriptionExpiresAt;

  bool get isVerified => status == SellerStatus.verified;
  bool get isOnline => businessType == 'online';
  bool get acceptsJazzcash => jazzcashStatus == 'approved';
  bool get acceptsEasypaisa => easypaisaStatus == 'approved';
  bool get acceptsBankTransfer => bankStatus == 'approved';

  /// 'approved' when the seller has an active bank account (details are private, see [PaymentAccount]).
  final String bankStatus;
  final String? province;
  final String? district;
  final String? tehsil;
  bool get hasActiveSubscription => subscriptionExpiresAt != null && subscriptionExpiresAt!.isAfter(DateTime.now());
  String get locationLabel => isOnline
      ? 'Online store${city.isNotEmpty ? ' · ships from $city' : ''}'
      : [if (address != null && address!.isNotEmpty) address!, if (city.isNotEmpty) city].join(', ');
  String get initials => storeName.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty && RegExp(r'[A-Za-z0-9]').hasMatch(p[0])).take(2).map((p) => p[0].toUpperCase()).join();

  /// Payment methods a customer may choose at checkout for this seller.
  List<PaymentMethod> get checkoutMethods => [
        PaymentMethod.cod,
        if (acceptsJazzcash) PaymentMethod.jazzcash,
        if (acceptsEasypaisa) PaymentMethod.easypaisa,
        if (acceptsBankTransfer) PaymentMethod.bankTransfer,
      ];

  /// 0–100 score used on the Trust Passport.
  int get trustScore {
    var s = 40;
    if (isVerified) s += 15;
    if (cnicVerified) s += 10;
    if (businessVerified) s += 10;
    if (offersWarranty) s += 5;
    if (authenticityGuarantee) s += 5;
    s += ((positivePercent - 80).clamp(0, 20) / 20 * 15).round();
    return s.clamp(0, 100);
  }

  factory Seller.fromJson(Map<String, dynamic> j) => Seller(
        id: j['id'] as String,
        ownerId: (j['owner_id'] as String?) ?? '',
        storeName: (j['store_name'] as String?) ?? 'Store',
        city: (j['city'] as String?) ?? '',
        description: j['description'] as String?,
        address: j['address'] as String?,
        phone: j['phone'] as String?,
        logoUrl: j['logo_url'] as String?,
        bannerUrl: j['banner_url'] as String?,
        status: SellerStatus.from(j['status']),
        cnicVerified: j['cnic_verified'] == true,
        businessVerified: j['business_verified'] == true,
        offersWarranty: j['offers_warranty'] == true,
        authenticityGuarantee: j['authenticity_guarantee'] == true,
        shippingFee: asInt(j['shipping_fee'], 200),
        freeShippingThreshold: asIntOrNull(j['free_shipping_threshold']),
        shipsWithinHours: asInt(j['ships_within_hours'], 48),
        rating: asDouble(j['rating']),
        ratingCount: asInt(j['rating_count']),
        followersCount: asInt(j['followers_count']),
        positivePercent: j['positive_percent'] == null ? 100 : asDouble(j['positive_percent']),
        rejectionReason: j['rejection_reason'] as String?,
        createdAt: asDateOrNull(j['created_at']),
        businessType: (j['business_type'] as String?) ?? 'physical',
        categoryId: j['category_id'] as String?,
        ownerName: j['owner_name'] as String?,
        supportEmail: j['support_email'] as String?,
        supportPhone: j['support_phone'] as String?,
        whatsapp: j['whatsapp'] as String?,
        couriers: (j['couriers'] as List?)?.whereType<String>().toList() ?? const [],
        jazzcashStatus: (j['jazzcash_status'] as String?) ?? 'disabled',
        jazzcashName: j['jazzcash_name'] as String?,
        jazzcashNumber: j['jazzcash_number'] as String?,
        easypaisaStatus: (j['easypaisa_status'] as String?) ?? 'disabled',
        easypaisaName: j['easypaisa_name'] as String?,
        easypaisaNumber: j['easypaisa_number'] as String?,
        bankStatus: (j['bank_status'] as String?) ?? 'disabled',
        province: j['province'] as String?,
        district: j['district'] as String?,
        tehsil: j['tehsil'] as String?,
        isRestricted: j['is_restricted'] == true,
        restrictionReason: j['restriction_reason'] as String?,
        subscriptionPlan: j['subscription_plan'] as String?,
        subscriptionExpiresAt: asDateOrNull(j['subscription_expires_at']),
      );

  /// Columns the store owner may write (verification, wallet approval and restrictions are guarded in the database).
  Map<String, dynamic> toEditableJson() => {
        'store_name': storeName,
        'city': city,
        'description': description,
        'address': address,
        'phone': phone,
        'logo_url': logoUrl,
        'banner_url': bannerUrl,
        'offers_warranty': offersWarranty,
        'authenticity_guarantee': authenticityGuarantee,
        'shipping_fee': shippingFee,
        'free_shipping_threshold': freeShippingThreshold,
        'ships_within_hours': shipsWithinHours,
        'business_type': businessType,
        'category_id': categoryId,
        'owner_name': ownerName,
        'support_email': supportEmail,
        'support_phone': supportPhone,
        'whatsapp': whatsapp,
        'couriers': couriers,
        'province': province,
        'district': district,
        'tehsil': tehsil,
      };

  Map<String, dynamic> toFullJson() => {
        ...toEditableJson(),
        'id': id,
        'owner_id': ownerId,
        'status': status.db,
        'cnic_verified': cnicVerified,
        'business_verified': businessVerified,
        'rating': rating,
        'rating_count': ratingCount,
        'followers_count': followersCount,
        'positive_percent': positivePercent,
        'rejection_reason': rejectionReason,
        'created_at': createdAt?.toUtc().toIso8601String(),
        'is_restricted': isRestricted,
        'restriction_reason': restrictionReason,
        'subscription_plan': subscriptionPlan,
        'subscription_expires_at': subscriptionExpiresAt?.toUtc().toIso8601String(),
      };

  Seller copyWithJson(Map<String, dynamic> changes) => Seller.fromJson({...toFullJson(), ...changes});
}

class ProductVariant {
  const ProductVariant({required this.id, required this.name, required this.price, required this.stock, this.sku});
  final String id;
  final String name;
  final int price;
  final int stock;
  final String? sku;
  factory ProductVariant.fromJson(Map<String, dynamic> j) =>
      ProductVariant(id: j['id'] as String, name: j['name'] as String, price: asInt(j['price']), stock: asInt(j['stock']), sku: j['sku'] as String?);
  Map<String, dynamic> toJson() => {'id': id, 'name': name, 'price': price, 'stock': stock, 'sku': sku};
}

class Product {
  const Product({
    required this.id,
    required this.sellerId,
    required this.title,
    required this.price,
    this.categoryId,
    this.description = '',
    this.brand,
    this.catalogKey,
    this.compareAtPrice,
    this.stock = 0,
    this.images = const [],
    this.condition = ProductCondition.brandNew,
    this.warrantyMonths = 0,
    this.attributes = const {},
    this.isWholesale = false,
    this.wholesaleMinQty,
    this.wholesalePrice,
    this.status = ProductStatus.draft,
    this.rejectionReason,
    this.takedownReason,
    this.takenDownAt,
    this.rating = 0,
    this.reviewCount = 0,
    this.soldCount = 0,
    this.createdAt,
    this.seller,
    this.variants = const [],
  });
  final String id;
  final String sellerId;
  final String title;
  final int price;
  final String? categoryId;
  final String description;
  final String? brand;
  final String? catalogKey;
  final int? compareAtPrice;
  final int stock;
  final List<String> images;
  final ProductCondition condition;
  final int warrantyMonths;
  final Map<String, String> attributes;
  final bool isWholesale;
  final int? wholesaleMinQty;
  final int? wholesalePrice;
  final ProductStatus status;
  final String? rejectionReason;

  /// Set when ShopSphere took the product down; the seller cannot republish it until an admin reactivates it.
  final String? takedownReason;
  final DateTime? takenDownAt;
  bool get isTakenDown => takenDownAt != null;
  final double rating;
  final int reviewCount;
  final int soldCount;
  final DateTime? createdAt;
  final Seller? seller;
  final List<ProductVariant> variants;

  int get totalStock => variants.isEmpty ? stock : variants.fold(0, (a, v) => a + v.stock);
  bool get inStock => totalStock > 0;
  int get discountPercent => compareAtPrice != null && compareAtPrice! > price ? ((1 - price / compareAtPrice!) * 100).round() : 0;
  String? get imageUrl => images.isEmpty ? null : images.first;

  factory Product.fromJson(Map<String, dynamic> j) => Product(
        id: j['id'] as String,
        sellerId: j['seller_id'] as String,
        title: (j['title'] as String?) ?? '',
        price: asInt(j['price']),
        categoryId: j['category_id'] as String?,
        description: (j['description'] as String?) ?? '',
        brand: j['brand'] as String?,
        catalogKey: j['catalog_key'] as String?,
        compareAtPrice: asIntOrNull(j['compare_at_price']),
        stock: asInt(j['stock']),
        images: (j['images'] as List?)?.whereType<String>().toList() ?? const [],
        condition: ProductCondition.from(j['condition']),
        warrantyMonths: asInt(j['warranty_months']),
        attributes: asMap(j['attributes']).map((k, v) => MapEntry(k, '$v')),
        isWholesale: j['is_wholesale'] == true,
        wholesaleMinQty: asIntOrNull(j['wholesale_min_qty']),
        wholesalePrice: asIntOrNull(j['wholesale_price']),
        status: ProductStatus.from(j['status']),
        rejectionReason: j['rejection_reason'] as String?,
        takedownReason: j['takedown_reason'] as String?,
        takenDownAt: asDateOrNull(j['taken_down_at']),
        rating: asDouble(j['rating']),
        reviewCount: asInt(j['review_count']),
        soldCount: asInt(j['sold_count']),
        createdAt: asDateOrNull(j['created_at']),
        seller: j['seller'] is Map ? Seller.fromJson(asMap(j['seller'])) : null,
        variants: asMapList(j['variants']).map(ProductVariant.fromJson).toList(),
      );

  /// Columns a seller may write. Status is limited by the database trigger.
  Map<String, dynamic> toWriteJson() => {
        'title': title,
        'price': price,
        'category_id': categoryId,
        'description': description,
        'brand': brand,
        'catalog_key': catalogKey,
        'compare_at_price': compareAtPrice,
        'stock': stock,
        'images': images,
        'condition': condition.db,
        'warranty_months': warrantyMonths,
        'attributes': attributes,
        'is_wholesale': isWholesale,
        'wholesale_min_qty': wholesaleMinQty,
        'wholesale_price': wholesalePrice,
        'status': status.db,
      };

  /// Snapshot persisted with the local cart.
  Map<String, dynamic> toCartJson() => {
        'id': id,
        'seller_id': sellerId,
        'title': title,
        'price': price,
        'compare_at_price': compareAtPrice,
        'stock': stock,
        'images': images,
        'catalog_key': catalogKey,
        'seller': seller == null ? null : {'id': seller!.id, 'owner_id': seller!.ownerId, 'store_name': seller!.storeName, 'city': seller!.city, 'shipping_fee': seller!.shippingFee, 'free_shipping_threshold': seller!.freeShippingThreshold, 'status': seller!.status.db},
        'variants': variants.map((v) => v.toJson()).toList(),
      };
}

class PricePoint {
  const PricePoint(this.price, this.at);
  final int price;
  final DateTime at;
}

class Review {
  const Review({required this.id, required this.productId, required this.userName, required this.rating, this.comment, this.sellerReply, required this.createdAt, this.productTitle, this.isHidden = false, this.userId, this.updatedAt});
  final bool isHidden;
  final String? userId;
  final DateTime? updatedAt;
  bool get isEdited => updatedAt != null;
  final String id;
  final String productId;
  final String userName;
  final int rating;
  final String? comment;
  final String? sellerReply;
  final DateTime createdAt;
  final String? productTitle;
  factory Review.fromJson(Map<String, dynamic> j) => Review(
        id: j['id'] as String,
        productId: j['product_id'] as String,
        userName: (j['user_name'] as String?) ?? 'Customer',
        rating: asInt(j['rating'], 5),
        comment: j['comment'] as String?,
        sellerReply: j['seller_reply'] as String?,
        createdAt: asDate(j['created_at']),
        productTitle: asMap(j['products'])['title'] as String?,
        isHidden: j['is_hidden'] == true,
        userId: j['user_id'] as String?,
        updatedAt: asDateOrNull(j['updated_at']),
      );
}

class Question {
  const Question({required this.id, required this.productId, required this.question, this.answer, required this.createdAt, this.productTitle});
  final String id;
  final String productId;
  final String question;
  final String? answer;
  final DateTime createdAt;
  final String? productTitle;
  factory Question.fromJson(Map<String, dynamic> j) => Question(
        id: j['id'] as String,
        productId: j['product_id'] as String,
        question: j['question'] as String,
        answer: j['answer'] as String?,
        createdAt: asDate(j['created_at']),
        productTitle: asMap(j['products'])['title'] as String?,
      );
}

class Address {
  const Address({
    this.id,
    this.label = 'Home',
    required this.fullName,
    required this.phone,
    required this.line1,
    this.line2,
    required this.city,
    required this.province,
    this.district,
    this.tehsil,
    this.postalCode,
    this.isDefault = false,
  });
  final String? district;
  final String? tehsil;
  final String? id;
  final String label;
  final String fullName;
  final String phone;
  final String line1;
  final String? line2;
  final String city;
  final String province;
  final String? postalCode;
  final bool isDefault;

  String get singleLine => [line1, if (line2 != null && line2!.isNotEmpty) line2, if (tehsil != null && tehsil != city) tehsil, city].join(', ');

  factory Address.fromJson(Map<String, dynamic> j) => Address(
        id: j['id'] as String?,
        label: (j['label'] as String?) ?? 'Home',
        fullName: (j['full_name'] as String?) ?? '',
        phone: (j['phone'] as String?) ?? '',
        line1: (j['line1'] as String?) ?? '',
        line2: j['line2'] as String?,
        city: (j['city'] as String?) ?? '',
        province: (j['province'] as String?) ?? '',
        district: j['district'] as String?,
        tehsil: j['tehsil'] as String?,
        postalCode: j['postal_code'] as String?,
        isDefault: j['is_default'] == true,
      );
  Map<String, dynamic> toJson() => {
        'label': label,
        'full_name': fullName,
        'phone': phone,
        'line1': line1,
        'line2': line2,
        'city': city,
        'province': province,
        'district': district,
        'tehsil': tehsil,
        'postal_code': postalCode,
        'is_default': isDefault,
      };
}

class OrderItem {
  const OrderItem({required this.id, this.productId, this.variantId, required this.title, this.variantName, this.imageUrl, required this.unitPrice, required this.quantity, required this.lineTotal});
  final String id;
  final String? productId;
  final String? variantId;
  final String title;
  final String? variantName;
  final String? imageUrl;
  final int unitPrice;
  final int quantity;
  final int lineTotal;
  factory OrderItem.fromJson(Map<String, dynamic> j) => OrderItem(
        id: j['id'] as String,
        productId: j['product_id'] as String?,
        variantId: j['variant_id'] as String?,
        title: (j['title'] as String?) ?? '',
        variantName: j['variant_name'] as String?,
        imageUrl: j['image_url'] as String?,
        unitPrice: asInt(j['unit_price']),
        quantity: asInt(j['quantity'], 1),
        lineTotal: asInt(j['line_total']),
      );
}

class OrderEvent {
  const OrderEvent({required this.status, this.note, required this.at});
  final OrderStatus status;
  final String? note;
  final DateTime at;
  factory OrderEvent.fromJson(Map<String, dynamic> j) => OrderEvent(status: OrderStatus.from(j['status']), note: j['note'] as String?, at: asDate(j['created_at']));
}

class Order {
  const Order({
    required this.id,
    required this.number,
    required this.checkoutId,
    required this.customerId,
    required this.sellerId,
    this.sellerName,
    this.customerName,
    required this.status,
    required this.paymentMethod,
    required this.paymentStatus,
    required this.subtotal,
    required this.shippingFee,
    required this.discount,
    required this.total,
    this.commission = 0,
    this.couponCode,
    this.address = const {},
    this.courier,
    this.trackingNumber,
    this.cancelReason,
    required this.createdAt,
    this.updatedAt,
    this.items = const [],
    this.events = const [],
    this.commissionRate,
    this.preferredCourier,
    this.groupDealId,
  });

  /// Set when this order holds group-deal items (it ships only after the deal is successful).
  final String? groupDealId;
  final double? commissionRate;
  final String? preferredCourier;
  bool get isPrepaid => paymentMethod == PaymentMethod.jazzcash || paymentMethod == PaymentMethod.easypaisa || paymentMethod == PaymentMethod.bankTransfer;
  bool get awaitingPayment =>
      isPrepaid && (paymentStatus == PaymentStatus.pending || paymentStatus == PaymentStatus.failed) && status != OrderStatus.cancelled && status != OrderStatus.rejected;
  final String id;
  final String number;
  final String checkoutId;
  final String customerId;
  final String sellerId;
  final String? sellerName;
  final String? customerName;
  final OrderStatus status;
  final PaymentMethod paymentMethod;
  final PaymentStatus paymentStatus;
  final int subtotal;
  final int shippingFee;
  final int discount;
  final int total;
  final double commission;
  final String? couponCode;
  final Map<String, dynamic> address;
  final String? courier;
  final String? trackingNumber;
  final String? cancelReason;
  final DateTime createdAt;
  final DateTime? updatedAt;
  final List<OrderItem> items;
  final List<OrderEvent> events;

  int get itemCount => items.fold(0, (a, i) => a + i.quantity);
  String get city => (address['city'] as String?) ?? '';
  bool get canCancel => status == OrderStatus.pending || status == OrderStatus.accepted;
  bool get canReturn => status == OrderStatus.delivered && DateTime.now().difference(updatedAt ?? createdAt).inDays < 7;

  factory Order.fromJson(Map<String, dynamic> j) => Order(
        id: j['id'] as String,
        number: (j['order_number'] as String?) ?? '',
        checkoutId: (j['checkout_id'] as String?) ?? '',
        customerId: (j['customer_id'] as String?) ?? '',
        sellerId: (j['seller_id'] as String?) ?? '',
        sellerName: asMap(j['seller'])['store_name'] as String?,
        customerName: asMap(j['shipping_address'])['full_name'] as String?,
        status: OrderStatus.from(j['status']),
        paymentMethod: PaymentMethod.from(j['payment_method']),
        paymentStatus: PaymentStatus.from(j['payment_status']),
        subtotal: asInt(j['subtotal']),
        shippingFee: asInt(j['shipping_fee']),
        discount: asInt(j['discount']),
        total: asInt(j['total']),
        commission: asDouble(j['commission_amount']),
        couponCode: j['coupon_code'] as String?,
        address: asMap(j['shipping_address']),
        courier: j['courier'] as String?,
        trackingNumber: j['tracking_number'] as String?,
        cancelReason: j['cancel_reason'] as String?,
        createdAt: asDate(j['created_at']),
        updatedAt: asDateOrNull(j['updated_at']),
        items: asMapList(j['items']).map(OrderItem.fromJson).toList(),
        events: (asMapList(j['events']).map(OrderEvent.fromJson).toList()..sort((a, b) => a.at.compareTo(b.at))),
        commissionRate: j['commission_rate'] == null ? null : asDouble(j['commission_rate']),
        preferredCourier: j['preferred_courier'] as String?,
        groupDealId: j['group_deal_id'] as String?,
      );
}

class CheckoutResult {
  const CheckoutResult({required this.checkoutId, required this.total, required this.orderIds});
  final String checkoutId;
  final int total;
  final List<String> orderIds;
}

class CouponCheck {
  const CouponCheck({required this.valid, required this.message, this.code, this.discount = 0, this.sellerId});
  final bool valid;
  final String message;
  final String? code;
  final int discount;
  final String? sellerId;
  factory CouponCheck.fromJson(Map<String, dynamic> j) => CouponCheck(
        valid: j['valid'] == true,
        message: (j['message'] as String?) ?? '',
        code: j['code'] as String?,
        discount: asInt(j['discount']),
        sellerId: j['seller_id'] as String?,
      );
}

class ProductRequest {
  const ProductRequest({
    required this.id,
    required this.customerId,
    required this.title,
    this.description = '',
    this.categoryId,
    required this.budgetMax,
    this.quantity = 1,
    required this.city,
    this.status = RequestStatus.open,
    this.offerCount = 0,
    this.expiresAt,
    required this.createdAt,
  });
  final String id;
  final String customerId;
  final String title;
  final String description;
  final String? categoryId;
  final int budgetMax;
  final int quantity;
  final String city;
  final RequestStatus status;
  final int offerCount;
  final DateTime? expiresAt;
  final DateTime createdAt;
  factory ProductRequest.fromJson(Map<String, dynamic> j) => ProductRequest(
        id: j['id'] as String,
        customerId: (j['customer_id'] as String?) ?? '',
        title: (j['title'] as String?) ?? '',
        description: (j['description'] as String?) ?? '',
        categoryId: j['category_id'] as String?,
        budgetMax: asInt(j['budget_max']),
        quantity: asInt(j['quantity'], 1),
        city: (j['city'] as String?) ?? '',
        status: RequestStatus.from(j['status']),
        offerCount: asInt(j['offer_count']),
        expiresAt: asDateOrNull(j['expires_at']),
        createdAt: asDate(j['created_at']),
      );
}

class Offer {
  const Offer({required this.id, required this.requestId, required this.sellerId, this.sellerName, this.sellerCity, this.sellerRating = 0, this.productId, required this.price, this.deliveryDays = 3, this.message, this.status = OfferStatus.pending, required this.createdAt, this.requestTitle});
  final String id;
  final String requestId;
  final String sellerId;
  final String? sellerName;
  final String? sellerCity;
  final double sellerRating;
  final String? productId;
  final int price;
  final int deliveryDays;
  final String? message;
  final OfferStatus status;
  final DateTime createdAt;
  final String? requestTitle;
  factory Offer.fromJson(Map<String, dynamic> j) {
    final s = asMap(j['seller']);
    return Offer(
      id: j['id'] as String,
      requestId: j['request_id'] as String,
      sellerId: j['seller_id'] as String,
      sellerName: s['store_name'] as String?,
      sellerCity: s['city'] as String?,
      sellerRating: asDouble(s['rating']),
      productId: j['product_id'] as String?,
      price: asInt(j['price']),
      deliveryDays: asInt(j['delivery_days'], 3),
      message: j['message'] as String?,
      status: OfferStatus.from(j['status']),
      createdAt: asDate(j['created_at']),
      requestTitle: asMap(j['request'])['title'] as String?,
    );
  }
}

class GroupDeal {
  const GroupDeal({required this.id, required this.productId, required this.sellerId, required this.dealPrice, required this.targetCount, this.joinedCount = 0, required this.endsAt, this.status = DealStatus.active, this.product, this.closedAt, this.fallbackPrice, this.resultNote});
  final DateTime? closedAt;

  /// Optional alternative price offered to buyers if the deal is unsuccessful (they must accept it).
  final int? fallbackPrice;
  final String? resultNote;

  /// Past its end time but not settled yet (the backend closes it within minutes, or on the next checkout).
  bool get isClosing => closedAt == null && (status == DealStatus.active || status == DealStatus.succeeded) && !endsAt.isAfter(DateTime.now());

  /// Status for display: Active · Successful · Unsuccessful · Cancelled · Closing.
  String get statusLabel => isClosing ? (status == DealStatus.succeeded ? 'Successful' : 'Closing') : status.label;
  final String id;
  final String productId;
  final String sellerId;
  final int dealPrice;
  final int targetCount;
  final int joinedCount;
  final DateTime endsAt;
  final DealStatus status;
  final Product? product;
  double get progress => targetCount == 0 ? 0 : (joinedCount / targetCount).clamp(0, 1).toDouble();
  int get spotsLeft => (targetCount - joinedCount).clamp(0, targetCount);
  bool get isOpen => (status == DealStatus.active || status == DealStatus.succeeded) && endsAt.isAfter(DateTime.now());
  factory GroupDeal.fromJson(Map<String, dynamic> j) => GroupDeal(
        id: j['id'] as String,
        productId: j['product_id'] as String,
        sellerId: j['seller_id'] as String,
        dealPrice: asInt(j['deal_price']),
        targetCount: asInt(j['target_count'], 2),
        joinedCount: asInt(j['joined_count']),
        endsAt: asDate(j['ends_at']),
        status: DealStatus.from(j['status']),
        product: j['product'] is Map ? Product.fromJson(asMap(j['product'])) : null,
        closedAt: asDateOrNull(j['closed_at']),
        fallbackPrice: asIntOrNull(j['fallback_price']),
        resultNote: j['result_note'] as String?,
      );
}

/// Alternative-price offer after an unsuccessful group deal. Never charged without the customer's acceptance.
class GroupDealOffer {
  const GroupDealOffer({required this.dealId, required this.price, required this.status, required this.expiresAt});
  final String dealId;
  final int price;
  final String status; // pending · accepted · declined · used · expired
  final DateTime expiresAt;
  bool get isOpen => status == 'pending' && expiresAt.isAfter(DateTime.now());
  factory GroupDealOffer.fromJson(Map<String, dynamic> j) => GroupDealOffer(
        dealId: j['deal_id'] as String,
        price: asInt(j['price']),
        status: (j['status'] as String?) ?? 'pending',
        expiresAt: asDate(j['expires_at']),
      );
}

/// Refund owed for a cancelled order (e.g. an unsuccessful group deal). Completed with a transaction reference.
class OrderRefund {
  const OrderRefund({required this.id, required this.orderId, required this.amount, required this.method, required this.reason, required this.status, this.requiresVerification = false, this.reference, this.note, this.completedAt, required this.createdAt, this.orderNumber, this.customerName});
  final String id;
  final String orderId;
  final int amount;
  final PaymentMethod method;
  final String reason;
  final String status; // pending · completed · not_required
  final bool requiresVerification;
  final String? reference;
  final String? note;
  final DateTime? completedAt;
  final DateTime createdAt;
  final String? orderNumber;
  final String? customerName;
  bool get isPending => status == 'pending';
  String get statusLabel => switch (status) { 'completed' => 'Refunded', 'not_required' => 'No refund needed', _ => requiresVerification ? 'Check payment, then refund' : 'Refund due' };
  factory OrderRefund.fromJson(Map<String, dynamic> j) => OrderRefund(
        id: j['id'] as String,
        orderId: j['order_id'] as String,
        amount: asInt(j['amount']),
        method: PaymentMethod.from(j['method']),
        reason: (j['reason'] as String?) ?? '',
        status: (j['status'] as String?) ?? 'pending',
        requiresVerification: j['requires_verification'] == true,
        reference: j['reference'] as String?,
        note: j['note'] as String?,
        completedAt: asDateOrNull(j['completed_at']),
        createdAt: asDate(j['created_at']),
        orderNumber: asMap(j['order'])['order_number'] as String?,
        customerName: asMap(asMap(j['order'])['shipping_address'])['full_name'] as String?,
      );
}

class Coupon {
  const Coupon({required this.id, required this.code, this.sellerId, required this.kind, required this.value, this.minOrder = 0, this.maxDiscount, this.startsAt, this.endsAt, this.usageLimit, this.usedCount = 0, this.isActive = true});
  final String id;
  final String code;
  final String? sellerId;
  final String kind; // percent | fixed
  final int value;
  final int minOrder;
  final int? maxDiscount;
  final DateTime? startsAt;
  final DateTime? endsAt;
  final int? usageLimit;
  final int usedCount;
  final bool isActive;
  String get valueLabel => kind == 'percent' ? '$value% off' : 'Rs. $value off';
  factory Coupon.fromJson(Map<String, dynamic> j) => Coupon(
        id: j['id'] as String,
        code: j['code'] as String,
        sellerId: j['seller_id'] as String?,
        kind: (j['kind'] as String?) ?? 'percent',
        value: asInt(j['value']),
        minOrder: asInt(j['min_order']),
        maxDiscount: asIntOrNull(j['max_discount']),
        startsAt: asDateOrNull(j['starts_at']),
        endsAt: asDateOrNull(j['ends_at']),
        usageLimit: asIntOrNull(j['usage_limit']),
        usedCount: asInt(j['used_count']),
        isActive: j['is_active'] != false,
      );
  Map<String, dynamic> toWriteJson() => {
        'code': code.toUpperCase(),
        'kind': kind,
        'value': value,
        'min_order': minOrder,
        'max_discount': maxDiscount,
        'ends_at': endsAt?.toUtc().toIso8601String(),
        'usage_limit': usageLimit,
        'is_active': isActive,
      };
}

class AppNotification {
  const AppNotification({required this.id, required this.title, required this.body, this.kind = 'general', this.data = const {}, this.readAt, required this.createdAt});
  final String id;
  final String title;
  final String body;
  final String kind;
  final Map<String, dynamic> data;
  final DateTime? readAt;
  final DateTime createdAt;
  bool get isRead => readAt != null;
  factory AppNotification.fromJson(Map<String, dynamic> j) => AppNotification(
        id: j['id'] as String,
        title: (j['title'] as String?) ?? '',
        body: (j['body'] as String?) ?? '',
        kind: (j['kind'] as String?) ?? 'general',
        data: asMap(j['data']),
        readAt: asDateOrNull(j['read_at']),
        createdAt: asDate(j['created_at']),
      );
}

class Conversation {
  const Conversation({required this.id, required this.customerId, required this.sellerId, required this.title, this.avatarUrl, this.productId, this.productTitle, this.lastMessage, this.lastMessageAt, this.unread = 0});
  final String id;
  final String customerId;
  final String sellerId;
  final String title;
  final String? avatarUrl;
  final String? productId;
  final String? productTitle;
  final String? lastMessage;
  final DateTime? lastMessageAt;
  final int unread;
  factory Conversation.fromJson(Map<String, dynamic> j) => Conversation(
        id: j['id'] as String,
        customerId: (j['customer_id'] as String?) ?? '',
        sellerId: (j['seller_id'] as String?) ?? '',
        title: (j['title'] as String?) ?? 'Chat',
        avatarUrl: j['avatar_url'] as String?,
        productId: j['product_id'] as String?,
        productTitle: j['product_title'] as String?,
        lastMessage: j['last_message'] as String?,
        lastMessageAt: asDateOrNull(j['last_message_at']),
        unread: asInt(j['unread']),
      );
}

/// Header details for a chat: both sides see the store logo; the seller also sees the customer.
class ChatInfo {
  const ChatInfo({required this.storeName, this.storeLogoUrl, required this.customerName, this.customerAvatarUrl, this.productTitle});
  final String storeName;
  final String? storeLogoUrl;
  final String customerName;
  final String? customerAvatarUrl;
  final String? productTitle;
  factory ChatInfo.fromJson(Map<String, dynamic> j) => ChatInfo(
        storeName: (j['store_name'] as String?) ?? 'Store',
        storeLogoUrl: j['store_logo_url'] as String?,
        customerName: (j['customer_name'] as String?) ?? 'Customer',
        customerAvatarUrl: j['customer_avatar_url'] as String?,
        productTitle: j['product_title'] as String?,
      );
}

class ChatMessage {
  const ChatMessage({required this.id, required this.conversationId, required this.senderId, required this.body, required this.createdAt, this.imagePath, this.readAt});
  final String id;
  final String conversationId;
  final String senderId;
  final String body;
  final DateTime createdAt;
  final String? imagePath;
  final DateTime? readAt;
  factory ChatMessage.fromJson(Map<String, dynamic> j) => ChatMessage(
        id: j['id'] as String,
        conversationId: j['conversation_id'] as String,
        senderId: j['sender_id'] as String,
        body: (j['body'] as String?) ?? '',
        createdAt: asDate(j['created_at']),
        imagePath: j['image_path'] as String?,
        readAt: asDateOrNull(j['read_at']),
      );
}

class LoyaltyEntry {
  const LoyaltyEntry({required this.points, required this.reason, required this.createdAt});
  final int points;
  final String reason;
  final DateTime createdAt;
  factory LoyaltyEntry.fromJson(Map<String, dynamic> j) => LoyaltyEntry(points: asInt(j['points']), reason: (j['reason'] as String?) ?? '', createdAt: asDate(j['created_at']));
}

class SavedSearch {
  const SavedSearch({required this.id, required this.query, required this.createdAt});
  final String id;
  final String query;
  final DateTime createdAt;
  factory SavedSearch.fromJson(Map<String, dynamic> j) => SavedSearch(id: j['id'] as String, query: j['query'] as String, createdAt: asDate(j['created_at']));
}

class GiftList {
  const GiftList({required this.id, required this.name, this.occasion, this.productIds = const []});
  final String id;
  final String name;
  final String? occasion;
  final List<String> productIds;
  factory GiftList.fromJson(Map<String, dynamic> j) => GiftList(
        id: j['id'] as String,
        name: j['name'] as String,
        occasion: j['occasion'] as String?,
        productIds: asMapList(j['items']).map((e) => e['product_id'] as String).toList(),
      );
}

class PriceAlert {
  const PriceAlert({required this.productId, required this.targetPrice, this.product, this.notifiedAt});
  final String productId;
  final int targetPrice;
  final Product? product;
  final DateTime? notifiedAt;
  factory PriceAlert.fromJson(Map<String, dynamic> j) => PriceAlert(
        productId: j['product_id'] as String,
        targetPrice: asInt(j['target_price']),
        product: j['product'] is Map ? Product.fromJson(asMap(j['product'])) : null,
        notifiedAt: asDateOrNull(j['notified_at']),
      );
}

class ReturnRequest {
  const ReturnRequest({required this.id, required this.orderId, this.orderNumber, required this.reason, this.details, required this.status, this.refundAmount, required this.createdAt});
  final String id;
  final String orderId;
  final String? orderNumber;
  final String reason;
  final String? details;
  final ReturnStatus status;
  final int? refundAmount;
  final DateTime createdAt;
  factory ReturnRequest.fromJson(Map<String, dynamic> j) => ReturnRequest(
        id: j['id'] as String,
        orderId: j['order_id'] as String,
        orderNumber: asMap(j['order'])['order_number'] as String?,
        reason: (j['reason'] as String?) ?? '',
        details: j['details'] as String?,
        status: ReturnStatus.from(j['status']),
        refundAmount: asIntOrNull(j['refund_amount']),
        createdAt: asDate(j['created_at']),
      );
}

class Dispute {
  const Dispute({required this.id, this.orderId, required this.subject, required this.details, required this.status, this.resolution, required this.createdAt});
  final String id;
  final String? orderId;
  final String subject;
  final String details;
  final DisputeStatus status;
  final String? resolution;
  final DateTime createdAt;
  factory Dispute.fromJson(Map<String, dynamic> j) => Dispute(
        id: j['id'] as String,
        orderId: j['order_id'] as String?,
        subject: (j['subject'] as String?) ?? '',
        details: (j['details'] as String?) ?? '',
        status: DisputeStatus.from(j['status']),
        resolution: j['resolution'] as String?,
        createdAt: asDate(j['created_at']),
      );
}

class Payout {
  const Payout({required this.id, required this.sellerId, this.sellerName, required this.amount, required this.periodStart, required this.periodEnd, required this.status, this.reference, required this.createdAt, this.paidAt});
  final String id;
  final String sellerId;
  final String? sellerName;
  final int amount;
  final DateTime periodStart;
  final DateTime periodEnd;
  final PayoutStatus status;
  final String? reference;
  final DateTime createdAt;
  final DateTime? paidAt;
  factory Payout.fromJson(Map<String, dynamic> j) => Payout(
        id: j['id'] as String,
        sellerId: j['seller_id'] as String,
        sellerName: asMap(j['seller'])['store_name'] as String?,
        amount: asInt(j['amount']),
        periodStart: asDate(j['period_start']),
        periodEnd: asDate(j['period_end']),
        status: PayoutStatus.from(j['status']),
        reference: j['reference'] as String?,
        createdAt: asDate(j['created_at']),
        paidAt: asDateOrNull(j['paid_at']),
      );
}

class SellerDocument {
  const SellerDocument({required this.id, required this.type, required this.filePath, required this.status, this.note});
  final String id;
  final DocType type;
  final String filePath;
  final DocStatus status;
  final String? note;
  factory SellerDocument.fromJson(Map<String, dynamic> j) => SellerDocument(
        id: j['id'] as String,
        type: DocType.from(j['type']),
        filePath: j['file_path'] as String,
        status: DocStatus.from(j['status']),
        note: j['note'] as String?,
      );
}

class DailyValue {
  const DailyValue(this.day, this.value);
  final DateTime day;
  final int value;
}

class SellerStats {
  const SellerStats({this.returnedSales = 0, this.delivered = 0, this.sales = 0, this.orders = 0, this.pending = 0, this.toShip = 0, this.earnings = 0, this.daily = const [], this.lowStock = 0, this.openRequests = 0, this.followers = 0, this.paymentsToVerify = 0, this.outstandingCommission = 0, this.overdueCommission = 0});
  /// Net sales: delivered orders minus returns/refunds in the period.
  final int sales;
  final int returnedSales;
  final int delivered;
  final int orders;
  final int pending;
  final int toShip;
  final double earnings;
  final List<DailyValue> daily;
  final int lowStock;
  final int openRequests;
  final int followers;
  final int paymentsToVerify;
  final double outstandingCommission;
  final double overdueCommission;
  factory SellerStats.fromJson(Map<String, dynamic> j) => SellerStats(
        sales: asInt(j['sales']),
        returnedSales: asInt(j['returned_sales']),
        delivered: asInt(j['delivered']),
        orders: asInt(j['orders']),
        pending: asInt(j['pending']),
        toShip: asInt(j['to_ship']),
        earnings: asDouble(j['earnings']),
        daily: asMapList(j['daily']).map((d) => DailyValue(asDate(d['day']), asInt(d['sales']))).toList(),
        lowStock: asInt(j['low_stock']),
        openRequests: asInt(j['open_requests']),
        followers: asInt(j['followers']),
        paymentsToVerify: asInt(j['payments_to_verify']),
        outstandingCommission: asDouble(j['outstanding_commission']),
        overdueCommission: asDouble(j['overdue_commission']),
      );
}

class AdminStats {
  const AdminStats({
    this.gmv = 0,
    this.returnedSales = 0,
    this.returnedOrders = 0,
    this.orders = 0,
    this.commission = 0,
    this.daily = const [],
    this.dailySales = const [],
    this.customers = 0,
    this.activeSellers = 0,
    this.pendingSellers = 0,
    this.pendingProducts = 0,
    this.openDisputes = 0,
    this.pendingReturns = 0,
    this.sellers = 0,
    this.restrictedSellers = 0,
    this.activeSubscriptions = 0,
    this.products = 0,
    this.pendingOrders = 0,
    this.completedOrders = 0,
    this.cancelledOrders = 0,
    this.pendingPayments = 0,
    this.outstandingCommission = 0,
    this.commissionAllTime = 0,
    this.commissionPaid = 0,
  });
  /// Net delivered sales in the period (returns and refunds subtracted).
  final int gmv;
  final int returnedSales;
  final int returnedOrders;
  final int orders;
  final double commission;
  final List<DailyValue> daily;
  final List<DailyValue> dailySales;
  final int customers;
  final int activeSellers;
  final int pendingSellers;
  final int pendingProducts;
  final int openDisputes;
  final int pendingReturns;
  final int sellers;
  final int restrictedSellers;
  final int activeSubscriptions;
  final int products;
  final int pendingOrders;
  final int completedOrders;
  final int cancelledOrders;
  final int pendingPayments;
  final double outstandingCommission;
  final double commissionAllTime;
  final double commissionPaid;
  factory AdminStats.fromJson(Map<String, dynamic> j) => AdminStats(
        returnedSales: asInt(j['returned_sales']),
        returnedOrders: asInt(j['returned_orders']),
        gmv: asInt(j['gmv']),
        orders: asInt(j['orders']),
        commission: asDouble(j['commission']),
        daily: asMapList(j['daily']).map((d) => DailyValue(asDate(d['day']), asInt(d['orders']))).toList(),
        dailySales: asMapList(j['daily']).map((d) => DailyValue(asDate(d['day']), asInt(d['sales']))).toList(),
        customers: asInt(j['customers']),
        activeSellers: asInt(j['active_sellers']),
        pendingSellers: asInt(j['pending_sellers']),
        pendingProducts: asInt(j['pending_products']),
        openDisputes: asInt(j['open_disputes']),
        pendingReturns: asInt(j['pending_returns']),
        sellers: asInt(j['sellers']),
        restrictedSellers: asInt(j['restricted_sellers']),
        activeSubscriptions: asInt(j['active_subscriptions']),
        products: asInt(j['products']),
        pendingOrders: asInt(j['pending_orders']),
        completedOrders: asInt(j['completed_orders']),
        cancelledOrders: asInt(j['cancelled_orders']),
        pendingPayments: asInt(j['pending_payments']),
        outstandingCommission: asDouble(j['outstanding_commission']),
        commissionAllTime: asDouble(j['commission_all_time']),
        commissionPaid: asDouble(j['commission_paid']),
      );
}

class AuditLog {
  const AuditLog({required this.id, this.actorName, required this.action, required this.entity, this.entityId, this.details = const {}, required this.createdAt});
  final int id;
  final String? actorName;
  final String action;
  final String entity;
  final String? entityId;
  final Map<String, dynamic> details;
  final DateTime createdAt;
  factory AuditLog.fromJson(Map<String, dynamic> j) => AuditLog(
        id: asInt(j['id']),
        actorName: asMap(j['actor'])['full_name'] as String?,
        action: (j['action'] as String?) ?? '',
        entity: (j['entity'] as String?) ?? '',
        entityId: j['entity_id'] as String?,
        details: asMap(j['details']),
        createdAt: asDate(j['created_at']),
      );
}

class BasketCandidate {
  const BasketCandidate({required this.sourceProductId, required this.productId, required this.sellerId, required this.sellerName, this.sellerCity = '', required this.price, required this.stock, required this.shippingFee, this.freeShippingThreshold});
  final String sourceProductId;
  final String productId;
  final String sellerId;
  final String sellerName;
  final String sellerCity;
  final int price;
  final int stock;
  final int shippingFee;
  final int? freeShippingThreshold;
  factory BasketCandidate.fromJson(Map<String, dynamic> j) => BasketCandidate(
        sourceProductId: j['source_product_id'] as String,
        productId: j['product_id'] as String,
        sellerId: j['seller_id'] as String,
        sellerName: (j['seller_name'] as String?) ?? '',
        sellerCity: (j['seller_city'] as String?) ?? '',
        price: asInt(j['price']),
        stock: asInt(j['stock']),
        shippingFee: asInt(j['shipping_fee']),
        freeShippingThreshold: asIntOrNull(j['free_shipping_threshold']),
      );
}

/// Filters for catalogue queries.
class ProductQuery {
  const ProductQuery({this.search, this.categoryIds, this.sellerId, this.minPrice, this.maxPrice, this.condition, this.city, this.wholesaleOnly = false, this.inStockOnly = false, this.sort = ProductSort.relevance, this.ids, this.limit = 40, this.offset = 0, this.statuses});
  final String? search;
  final List<String>? categoryIds;
  final String? sellerId;
  final int? minPrice;
  final int? maxPrice;
  final ProductCondition? condition;
  final String? city;
  final bool wholesaleOnly;
  final bool inStockOnly;
  final ProductSort sort;
  final List<String>? ids;
  final int limit;
  final int offset;
  final List<ProductStatus>? statuses;

  ProductQuery copyWith({String? search, List<String>? categoryIds, int? minPrice, int? maxPrice, ProductCondition? condition, String? city, bool? wholesaleOnly, bool? inStockOnly, ProductSort? sort, bool clearPrice = false, bool clearCondition = false, bool clearCity = false}) => ProductQuery(
        search: search ?? this.search,
        categoryIds: categoryIds ?? this.categoryIds,
        sellerId: sellerId,
        minPrice: clearPrice ? null : (minPrice ?? this.minPrice),
        maxPrice: clearPrice ? null : (maxPrice ?? this.maxPrice),
        condition: clearCondition ? null : (condition ?? this.condition),
        city: clearCity ? null : (city ?? this.city),
        wholesaleOnly: wholesaleOnly ?? this.wholesaleOnly,
        inStockOnly: inStockOnly ?? this.inStockOnly,
        sort: sort ?? this.sort,
        ids: ids,
        limit: limit,
        offset: offset,
        statuses: statuses,
      );

  @override
  bool operator ==(Object other) =>
      other is ProductQuery &&
      other.search == search &&
      _listEq(other.categoryIds, categoryIds) &&
      other.sellerId == sellerId &&
      other.minPrice == minPrice &&
      other.maxPrice == maxPrice &&
      other.condition == condition &&
      other.city == city &&
      other.wholesaleOnly == wholesaleOnly &&
      other.inStockOnly == inStockOnly &&
      other.sort == sort &&
      _listEq(other.ids, ids) &&
      other.limit == limit &&
      other.offset == offset &&
      _listEq(other.statuses, statuses);

  @override
  int get hashCode => Object.hash(search, categoryIds?.join(), sellerId, minPrice, maxPrice, condition, city, wholesaleOnly, inStockOnly, sort, ids?.join(), limit, offset, statuses?.join());

  static bool _listEq(List? a, List? b) {
    if (a == null || b == null) return a == b;
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }
}

/// Cart line kept on the device (and synced at checkout).
class CartItem {
  const CartItem({required this.product, this.variant, this.quantity = 1, this.groupDealId, this.groupPrice});
  final Product product;
  final ProductVariant? variant;
  final int quantity;

  /// Set when the item is bought through a group deal the customer joined; checkout charges the group price.
  final String? groupDealId;
  final int? groupPrice;
  bool get isGroupDeal => groupDealId != null;
  String get key => '${product.id}:${variant?.id ?? ''}${isGroupDeal ? ':deal' : ''}';
  int get regularPrice => variant?.price ?? product.price;
  int get unitPrice => groupPrice != null && groupPrice! < regularPrice ? groupPrice! : regularPrice;
  int get lineTotal => unitPrice * quantity;
  int get maxQuantity => variant?.stock ?? product.stock;
  CartItem copyWith({int? quantity}) => CartItem(product: product, variant: variant, quantity: quantity ?? this.quantity, groupDealId: groupDealId, groupPrice: groupPrice);
  Map<String, dynamic> toJson() => {'product': product.toCartJson(), 'variant': variant?.toJson(), 'quantity': quantity, 'group_deal_id': ?groupDealId, 'group_price': ?groupPrice};
  factory CartItem.fromJson(Map<String, dynamic> j) => CartItem(
        product: Product.fromJson(asMap(j['product'])),
        variant: j['variant'] is Map ? ProductVariant.fromJson(asMap(j['variant'])) : null,
        quantity: asInt(j['quantity'], 1),
        groupDealId: j['group_deal_id'] as String?,
        groupPrice: asIntOrNull(j['group_price']),
      );
}
