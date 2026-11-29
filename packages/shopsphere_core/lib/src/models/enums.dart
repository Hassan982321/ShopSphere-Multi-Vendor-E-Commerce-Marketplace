import '../design/tokens.dart';

T _from<T extends DbEnum>(List<T> values, Object? v, T fallback) {
  for (final e in values) {
    if (e.db == v) return e;
  }
  return fallback;
}

/// Enums stored in Postgres as snake_case strings.
abstract interface class DbEnum {
  String get db;
  String get label;
}

enum AppRole implements DbEnum {
  customer('customer', 'Customer'),
  admin('admin', 'Admin'),
  superAdmin('super_admin', 'Super admin'),
  moderator('moderator', 'Moderator'),
  finance('finance', 'Finance'),
  support('support', 'Support');

  const AppRole(this.db, this.label);
  @override
  final String db;
  @override
  final String label;
  static AppRole from(Object? v) => _from(values, v, customer);
  bool get isStaff => this != customer;
}

enum SellerStatus implements DbEnum {
  draft('draft', 'Draft'),
  pending('pending', 'Under review'),
  verified('verified', 'Verified'),
  rejected('rejected', 'Rejected'),
  suspended('suspended', 'Suspended');

  const SellerStatus(this.db, this.label);
  @override
  final String db;
  @override
  final String label;
  static SellerStatus from(Object? v) => _from(values, v, draft);
  Tone get tone => switch (this) {
        verified => Tone.success,
        pending => Tone.info,
        rejected || suspended => Tone.error,
        draft => Tone.neutral,
      };
}

enum ProductStatus implements DbEnum {
  draft('draft', 'Draft'),
  pending('pending', 'In review'),
  active('active', 'Live'),
  rejected('rejected', 'Rejected'),
  archived('archived', 'Archived');

  const ProductStatus(this.db, this.label);
  @override
  final String db;
  @override
  final String label;
  static ProductStatus from(Object? v) => _from(values, v, draft);
  Tone get tone => switch (this) {
        active => Tone.success,
        pending => Tone.info,
        rejected => Tone.error,
        draft || archived => Tone.neutral,
      };
}

enum ProductCondition implements DbEnum {
  brandNew('new', 'New'),
  used('used', 'Used'),
  refurbished('refurbished', 'Refurbished');

  const ProductCondition(this.db, this.label);
  @override
  final String db;
  @override
  final String label;
  static ProductCondition from(Object? v) => _from(values, v, brandNew);
}

enum OrderStatus implements DbEnum {
  pending('pending', 'Pending'),
  accepted('accepted', 'Accepted'),
  rejected('rejected', 'Rejected'),
  packed('packed', 'Packed'),
  shipped('shipped', 'Shipped'),
  delivered('delivered', 'Delivered'),
  cancelled('cancelled', 'Cancelled'),
  returnRequested('return_requested', 'Return requested'),
  returned('returned', 'Returned'),
  refunded('refunded', 'Refunded');

  const OrderStatus(this.db, this.label);
  @override
  final String db;
  @override
  final String label;
  static OrderStatus from(Object? v) => _from(values, v, pending);
  Tone get tone => switch (this) {
        pending => Tone.warning,
        accepted || packed || shipped => Tone.info,
        delivered => Tone.success,
        rejected || cancelled => Tone.error,
        returnRequested || returned || refunded => Tone.neutral,
      };
  bool get isOpen => this == pending || this == accepted || this == packed || this == shipped;

  /// The forward path shown on the tracking timeline.
  static const trackingPath = [pending, accepted, packed, shipped, delivered];
}

enum PaymentMethod implements DbEnum {
  cod('cod', 'Cash on Delivery'),
  jazzcash('jazzcash', 'JazzCash'),
  easypaisa('easypaisa', 'Easypaisa'),
  card('card', 'Debit / credit card'),
  bankTransfer('bank_transfer', 'Bank transfer');

  const PaymentMethod(this.db, this.label);
  @override
  final String db;
  @override
  final String label;
  static PaymentMethod from(Object? v) => _from(values, v, cod);
  String get hint => switch (this) {
        cod => 'Pay when your order arrives',
        jazzcash || easypaisa => 'Mobile wallet',
        card => 'Visa, Mastercard, UnionPay',
        bankTransfer => 'Raast / IBFT',
      };
}

enum PaymentStatus implements DbEnum {
  unpaid('unpaid', 'Unpaid'),
  pending('pending', 'Pending'),
  paid('paid', 'Paid'),
  failed('failed', 'Failed'),
  refunded('refunded', 'Refunded');

  const PaymentStatus(this.db, this.label);
  @override
  final String db;
  @override
  final String label;
  static PaymentStatus from(Object? v) => _from(values, v, unpaid);
  Tone get tone => switch (this) { paid => Tone.success, failed => Tone.error, refunded => Tone.neutral, _ => Tone.warning };
}

enum RequestStatus implements DbEnum {
  open('open', 'Open'),
  closed('closed', 'Closed'),
  fulfilled('fulfilled', 'Offer accepted'),
  removed('removed', 'Removed');

  const RequestStatus(this.db, this.label);
  @override
  final String db;
  @override
  final String label;
  static RequestStatus from(Object? v) => _from(values, v, open);
  Tone get tone => switch (this) { open => Tone.info, fulfilled => Tone.success, removed => Tone.error, closed => Tone.neutral };
}

enum OfferStatus implements DbEnum {
  pending('pending', 'Pending'),
  accepted('accepted', 'Accepted'),
  rejected('rejected', 'Not selected'),
  withdrawn('withdrawn', 'Withdrawn');

  const OfferStatus(this.db, this.label);
  @override
  final String db;
  @override
  final String label;
  static OfferStatus from(Object? v) => _from(values, v, pending);
  Tone get tone => switch (this) { accepted => Tone.success, pending => Tone.info, _ => Tone.neutral };
}

enum DealStatus implements DbEnum {
  active('active', 'Active'),
  succeeded('succeeded', 'Successful'),
  failed('failed', 'Unsuccessful'),
  cancelled('cancelled', 'Cancelled');

  const DealStatus(this.db, this.label);
  @override
  final String db;
  @override
  final String label;
  static DealStatus from(Object? v) => _from(values, v, active);
  Tone get tone => switch (this) { active => Tone.info, succeeded => Tone.success, failed => Tone.error, _ => Tone.neutral };
}

enum ReturnStatus implements DbEnum {
  requested('requested', 'Requested'),
  approved('approved', 'Approved'),
  rejected('rejected', 'Rejected'),
  received('received', 'Item received'),
  refunded('refunded', 'Refunded');

  const ReturnStatus(this.db, this.label);
  @override
  final String db;
  @override
  final String label;
  static ReturnStatus from(Object? v) => _from(values, v, requested);
  Tone get tone => switch (this) { requested => Tone.warning, approved || received => Tone.info, refunded => Tone.success, rejected => Tone.error };
}

enum DisputeStatus implements DbEnum {
  open('open', 'Open'),
  investigating('investigating', 'Investigating'),
  resolved('resolved', 'Resolved'),
  closed('closed', 'Closed');

  const DisputeStatus(this.db, this.label);
  @override
  final String db;
  @override
  final String label;
  static DisputeStatus from(Object? v) => _from(values, v, open);
  Tone get tone => switch (this) { open => Tone.error, investigating => Tone.warning, resolved => Tone.success, closed => Tone.neutral };
}

enum PayoutStatus implements DbEnum {
  pending('pending', 'Pending'),
  processing('processing', 'Processing'),
  paid('paid', 'Paid'),
  failed('failed', 'Failed');

  const PayoutStatus(this.db, this.label);
  @override
  final String db;
  @override
  final String label;
  static PayoutStatus from(Object? v) => _from(values, v, pending);
  Tone get tone => switch (this) { paid => Tone.success, failed => Tone.error, processing => Tone.info, pending => Tone.warning };
}

enum DocType implements DbEnum {
  cnicFront('cnic_front', 'CNIC front'),
  cnicBack('cnic_back', 'CNIC back'),
  ntn('ntn', 'NTN certificate'),
  businessRegistration('business_registration', 'Business registration'),
  shopPhoto('shop_photo', 'Shop photo'),
  other('other', 'Other document');

  const DocType(this.db, this.label);
  @override
  final String db;
  @override
  final String label;
  static DocType from(Object? v) => _from(values, v, other);
}

enum DocStatus implements DbEnum {
  pending('pending', 'Pending'),
  approved('approved', 'Approved'),
  rejected('rejected', 'Rejected');

  const DocStatus(this.db, this.label);
  @override
  final String db;
  @override
  final String label;
  static DocStatus from(Object? v) => _from(values, v, pending);
  Tone get tone => switch (this) { approved => Tone.success, rejected => Tone.error, pending => Tone.warning };
}

enum ProductSort { relevance, newest, priceLow, priceHigh, rating, popular }

extension ProductSortLabel on ProductSort {
  String get label => switch (this) {
        ProductSort.relevance => 'Best match',
        ProductSort.newest => 'Newest',
        ProductSort.priceLow => 'Price: low to high',
        ProductSort.priceHigh => 'Price: high to low',
        ProductSort.rating => 'Top rated',
        ProductSort.popular => 'Popular',
      };
}
