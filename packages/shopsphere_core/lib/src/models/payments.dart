import 'enums.dart';
import 'models.dart';
import 'pk_payments.dart';

/// Status of a manually verified payment (customer wallet payment, commission payment, subscription payment).
enum ReviewStatus implements DbEnum {
  submitted('submitted', 'Waiting for verification'),
  approved('approved', 'Verified'),
  rejected('rejected', 'Rejected');

  const ReviewStatus(this.db, this.label);
  @override
  final String db;
  @override
  final String label;
  static ReviewStatus from(Object? v) => values.firstWhere((e) => e.db == v, orElse: () => submitted);
}

/// A customer's JazzCash/Easypaisa transfer to a seller, waiting for the seller to check it.
class PaymentSubmission {
  const PaymentSubmission({required this.id, required this.orderId, this.orderNumber, required this.sellerId, this.sellerName, required this.method, required this.amount, required this.transactionId, this.proofPath, required this.status, this.rejectionReason, required this.createdAt, this.reviewedAt});
  final String id;
  final String orderId;
  final String? orderNumber;
  final String sellerId;
  final String? sellerName;
  final PaymentMethod method;
  final int amount;
  final String transactionId;
  final String? proofPath;
  final ReviewStatus status;
  final String? rejectionReason;
  final DateTime createdAt;
  final DateTime? reviewedAt;
  factory PaymentSubmission.fromJson(Map<String, dynamic> j) => PaymentSubmission(
        id: j['id'] as String,
        orderId: j['order_id'] as String,
        orderNumber: asMap(j['order'])['order_number'] as String?,
        sellerId: (j['seller_id'] as String?) ?? '',
        sellerName: asMap(j['seller'])['store_name'] as String?,
        method: PaymentMethod.from(j['method']),
        amount: asInt(j['amount']),
        transactionId: (j['transaction_id'] as String?) ?? '',
        proofPath: j['proof_path'] as String?,
        status: ReviewStatus.from(j['status']),
        rejectionReason: j['rejection_reason'] as String?,
        createdAt: asDate(j['created_at']),
        reviewedAt: asDateOrNull(j['reviewed_at']),
      );
}

/// Seller → platform payment (commission or subscription).
class SellerPayment {
  const SellerPayment({required this.id, required this.sellerId, this.sellerName, required this.amount, required this.method, required this.transactionId, this.proofPath, required this.status, this.rejectionReason, required this.createdAt, this.plan, this.periodEnd});
  final String id;
  final String sellerId;
  final String? sellerName;
  final double amount;
  final PaymentMethod method;
  final String transactionId;
  final String? proofPath;
  final ReviewStatus status;
  final String? rejectionReason;
  final DateTime createdAt;
  final String? plan;
  final DateTime? periodEnd;
  factory SellerPayment.fromJson(Map<String, dynamic> j) => SellerPayment(
        id: j['id'] as String,
        sellerId: (j['seller_id'] as String?) ?? '',
        sellerName: asMap(j['seller'])['store_name'] as String?,
        amount: asDouble(j['amount']),
        method: PaymentMethod.from(j['method']),
        transactionId: (j['transaction_id'] as String?) ?? '',
        proofPath: j['proof_path'] as String?,
        status: ReviewStatus.from(j['status']),
        rejectionReason: j['rejection_reason'] as String?,
        createdAt: asDate(j['created_at']),
        plan: j['plan'] as String?,
        periodEnd: asDateOrNull(j['period_end']),
      );
}

class CommissionEntry {
  const CommissionEntry({required this.id, required this.sellerId, this.orderId, required this.entryType, this.orderNumber, this.paymentMethod, this.orderTotal, this.commissionableAmount, this.rate, required this.amount, this.dueDate, this.note, required this.createdAt, this.sellerName});
  final String id;
  final String sellerId;
  final String? orderId;
  final String entryType; // commission | reversal | adjustment
  final String? orderNumber;
  final PaymentMethod? paymentMethod;
  final int? orderTotal;
  final int? commissionableAmount;
  final double? rate;
  final double amount;
  final DateTime? dueDate;
  final String? note;
  final DateTime createdAt;
  final String? sellerName;
  bool get isOverdue => amount > 0 && dueDate != null && dueDate!.isBefore(DateTime.now());
  factory CommissionEntry.fromJson(Map<String, dynamic> j) => CommissionEntry(
        id: j['id'] as String,
        sellerId: (j['seller_id'] as String?) ?? '',
        orderId: j['order_id'] as String?,
        entryType: (j['entry_type'] as String?) ?? 'commission',
        orderNumber: j['order_number'] as String?,
        paymentMethod: j['payment_method'] == null ? null : PaymentMethod.from(j['payment_method']),
        orderTotal: asIntOrNull(j['order_total']),
        commissionableAmount: asIntOrNull(j['commissionable_amount']),
        rate: j['rate'] == null ? null : asDouble(j['rate']),
        amount: asDouble(j['amount']),
        dueDate: asDateOrNull(j['due_date']),
        note: j['note'] as String?,
        createdAt: asDate(j['created_at']),
        sellerName: asMap(j['seller'])['store_name'] as String?,
      );
}

class CommissionSummary {
  const CommissionSummary({this.totalSales = 0, this.deliveredOrders = 0, this.totalCommission = 0, this.paid = 0, this.pendingPayments = 0, this.outstanding = 0, this.overdue = 0, this.nextDueDate, this.isRestricted = false, this.restrictionReason, this.restrictable = 0, this.restrictLimit = 0, this.restrictBasis = 'overdue'});
  final int totalSales;
  final int deliveredOrders;
  final double totalCommission;
  final double paid;
  final double pendingPayments;
  final double outstanding;
  final double overdue;
  final DateTime? nextDueDate;
  final bool isRestricted;
  final String? restrictionReason;
  /// What the seller can still pay now (outstanding minus payments waiting for approval).
  double get payable => (outstanding - pendingPayments) < 0 ? 0 : double.parse((outstanding - pendingPayments).toStringAsFixed(2));

  /// The amount the restriction limit is compared with, the limit, and the basis ('overdue' | 'unpaid').
  final double restrictable;
  final double restrictLimit;
  final String restrictBasis;
  factory CommissionSummary.fromJson(Map<String, dynamic> j) => CommissionSummary(
        totalSales: asInt(j['total_sales']),
        deliveredOrders: asInt(j['delivered_orders']),
        totalCommission: asDouble(j['total_commission']),
        paid: asDouble(j['paid']),
        pendingPayments: asDouble(j['pending_payments']),
        outstanding: asDouble(j['outstanding']),
        overdue: asDouble(j['overdue']),
        nextDueDate: asDateOrNull(j['next_due_date']),
        isRestricted: j['is_restricted'] == true,
        restrictionReason: j['restriction_reason'] as String?,
        restrictable: asDouble(j['restrictable']),
        restrictLimit: asDouble(j['restrict_limit']),
        restrictBasis: (j['restrict_basis'] as String?) ?? 'overdue',
      );
}

class SellerCommissionRow {
  const SellerCommissionRow({required this.sellerId, required this.storeName, this.city = '', this.totalSales = 0, this.totalCommission = 0, this.paid = 0, this.pendingPayments = 0, this.outstanding = 0, this.overdue = 0, this.nextDueDate, this.isRestricted = false});
  final String sellerId;
  final String storeName;
  final String city;
  final int totalSales;
  final double totalCommission;
  final double paid;
  final double pendingPayments;
  final double outstanding;
  final double overdue;
  final DateTime? nextDueDate;
  final bool isRestricted;
  factory SellerCommissionRow.fromJson(Map<String, dynamic> j) => SellerCommissionRow(
        sellerId: j['seller_id'] as String,
        storeName: (j['store_name'] as String?) ?? '',
        city: (j['city'] as String?) ?? '',
        totalSales: asInt(j['total_sales']),
        totalCommission: asDouble(j['total_commission']),
        paid: asDouble(j['paid']),
        pendingPayments: asDouble(j['pending_payments']),
        outstanding: asDouble(j['outstanding']),
        overdue: asDouble(j['overdue']),
        nextDueDate: asDateOrNull(j['next_due_date']),
        isRestricted: j['is_restricted'] == true,
      );
}

class BusinessReview {
  const BusinessReview({required this.id, required this.sellerId, required this.orderId, required this.userName, required this.rating, this.comment, this.sellerReply, this.isHidden = false, required this.createdAt, this.sellerName});
  final String id;
  final String sellerId;
  final String orderId;
  final String userName;
  final int rating;
  final String? comment;
  final String? sellerReply;
  final bool isHidden;
  final DateTime createdAt;
  final String? sellerName;
  factory BusinessReview.fromJson(Map<String, dynamic> j) => BusinessReview(
        id: j['id'] as String,
        sellerId: (j['seller_id'] as String?) ?? '',
        orderId: (j['order_id'] as String?) ?? '',
        userName: (j['user_name'] as String?) ?? 'Customer',
        rating: asInt(j['rating'], 5),
        comment: j['comment'] as String?,
        sellerReply: j['seller_reply'] as String?,
        isHidden: j['is_hidden'] == true,
        createdAt: asDate(j['created_at']),
        sellerName: asMap(j['seller'])['store_name'] as String?,
      );
}

class Follower {
  const Follower({required this.firstName, this.city, required this.followedAt});
  final String firstName;
  final String? city;
  final DateTime followedAt;
  factory Follower.fromJson(Map<String, dynamic> j) => Follower(firstName: (j['first_name'] as String?) ?? 'Customer', city: j['city'] as String?, followedAt: asDate(j['followed_at']));
}

class SubscriptionPlan {
  const SubscriptionPlan({required this.id, required this.name, required this.price, required this.days});
  final String id;
  final String name;
  final int price;
  final int days;
  factory SubscriptionPlan.fromJson(Map<String, dynamic> j) => SubscriptionPlan(id: '${j['id']}', name: '${j['name'] ?? j['id']}', price: asInt(j['price']), days: asInt(j['days'], 30));
  Map<String, dynamic> toJson() => {'id': id, 'name': name, 'price': price, 'days': days};
}

/// Typed view of the admin-editable platform_settings rows. Every app reads this.
class PlatformSettings {
  const PlatformSettings(this.raw);
  final Map<String, Map<String, dynamic>> raw;
  Map<String, dynamic> _g(String k) => raw[k] ?? const {};

  // support
  String get supportEmail => '${_g('support_contact')['email'] ?? ''}';
  String get supportPhone => '${_g('support_contact')['phone'] ?? ''}';
  String get supportWhatsapp => '${_g('support_contact')['whatsapp'] ?? ''}';
  String get supportAvailability => '${_g('support_contact')['availability'] ?? ''}';
  String get supportDescription => '${_g('support_contact')['description'] ?? ''}';
  bool get hasSupportContact => supportEmail.isNotEmpty || supportPhone.isNotEmpty || supportWhatsapp.isNotEmpty;

  // commission
  double get defaultCommission => asDouble(_g('default_commission')['percent'] ?? 10);
  int get dueDays => asInt(_g('commission_policy')['due_days'], 15);
  int get graceDays => asInt(_g('commission_policy')['grace_days'], 7);
  bool get autoRestrict => _g('commission_policy')['auto_restrict'] == true;
  double get minRestrictAmount => asDouble(_g('commission_policy')['min_restrict_amount'] ?? 1000);

  /// 'overdue': unpaid commission past its due date plus the grace days; 'unpaid': all unpaid commission.
  String get restrictBasis => '${_g('commission_policy')['restrict_basis'] ?? 'overdue'}';

  // subscriptions
  bool get subscriptionRequired => _g('subscription')['required'] == true;
  int get subscriptionReminderDays => asInt(_g('subscription')['reminder_days'], 5);
  List<SubscriptionPlan> get plans => asMapList(_g('subscription')['plans']).map(SubscriptionPlan.fromJson).toList();

  // where sellers pay the platform
  Map<String, dynamic> get _acc => _g('admin_payment_accounts');

  /// ShopSphere's account for a method, or null when it has not been set up.
  PaymentAccount? adminAccount(PaymentMethod m) => switch (m) {
        PaymentMethod.jazzcash => PaymentAccount.fromSetting(m, _acc['jazzcash']),
        PaymentMethod.easypaisa => PaymentAccount.fromSetting(m, _acc['easypaisa']),
        PaymentMethod.bankTransfer => PaymentAccount.fromSetting(m, _acc['bank']),
        _ => null,
      };
  List<PaymentAccount> get adminAccounts => [
        for (final m in const [PaymentMethod.jazzcash, PaymentMethod.easypaisa, PaymentMethod.bankTransfer])
          if (adminAccount(m) != null) adminAccount(m)!,
      ];
  List<PaymentMethod> get adminMethods => adminAccounts.map((a) => a.method).toList();

  // general
  String get marketplaceName => '${_g('general')['marketplace_name'] ?? 'ShopSphere'}';
  bool get requireProductReview => _g('general')['require_product_review'] != false;
  int get lowStockThreshold => asInt(_g('general')['low_stock_threshold'], 3);
  bool get guestBrowsing => _g('general')['guest_browsing'] != false;
  int get returnWindowDays => asInt(_g('return_window_days')['days'], 7);
  List<String> get couriers => (_g('couriers')['list'] as List?)?.map((e) => '$e').toList() ?? const ['TCS', 'Leopards Courier', 'M&P', 'PostEx', 'Trax', 'Call Courier'];
  bool get sellerDocumentsRequired => _g('security')['seller_documents_required'] != false;
  bool get notifyStaffPayments => _g('notifications')['notify_staff_payments'] != false;
  bool get notifyStaffNewSellers => _g('notifications')['notify_staff_new_sellers'] != false;
}

/// One entry in a product's moderation history (approve, reject, take down, reactivate).
class ModerationEvent {
  const ModerationEvent({required this.action, this.reason, this.fromStatus, this.toStatus, required this.createdAt});
  final String action;
  final String? reason;
  final ProductStatus? fromStatus;
  final ProductStatus? toStatus;
  final DateTime createdAt;
  String get label => switch (action) {
        'take_down' => 'Taken down',
        'reactivate' => 'Reactivated',
        'approve' => 'Approved',
        'reject' => 'Changes requested',
        _ => action.replaceAll('_', ' '),
      };
  factory ModerationEvent.fromJson(Map<String, dynamic> j) => ModerationEvent(
        action: (j['action'] as String?) ?? '',
        reason: j['reason'] as String?,
        fromStatus: j['from_status'] == null ? null : ProductStatus.from(j['from_status']),
        toStatus: j['to_status'] == null ? null : ProductStatus.from(j['to_status']),
        createdAt: asDate(j['created_at']),
      );
}
