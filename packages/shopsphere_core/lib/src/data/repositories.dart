import 'dart:typed_data';

import '../models/enums.dart';
import '../models/models.dart';
import '../models/payments.dart';
import '../models/pk_payments.dart';

/// Thrown by the preview data source for actions that need a real backend.
class PreviewModeException implements Exception {
  const PreviewModeException(this.action);
  final String action;
  String get message => 'Preview mode: connect your Supabase project to $action.';
  @override
  String toString() => message;
}

/// A readable error raised by repositories (validation, permissions, business rules).
class AppException implements Exception {
  const AppException(this.message);
  final String message;
  @override
  String toString() => message;
}

abstract interface class AuthRepository {
  AppUser? get currentUser;
  Stream<AppUser?> authChanges();
  Future<void> signIn(String email, String password);
  Future<void> signUp({required String fullName, required String email, required String password, String? phone, String? city, String? district, String? province, String? referralCode});

  /// Seller registration: creates the account and the store draft (business details travel in the sign-up metadata).
  Future<void> signUpSeller(SellerRegistration registration);

  /// Emits when the user opens a password-reset link; the app then shows the "new password" screen.
  Stream<void> passwordRecovery();

  /// Readable messages for email links that could not sign the user in (expired, already used, opened on another phone).
  Stream<String> authLinkErrors();
  Future<void> verifyEmailCode(String email, String code);
  Future<void> resendEmailConfirmation(String email);
  Future<void> sendPhoneOtp(String phone);
  Future<void> verifyPhoneOtp(String phone, String code);
  Future<void> sendPasswordReset(String email);
  Future<void> verifyRecoveryCode(String email, String code);
  Future<void> updatePassword(String password);
  Future<void> signOut();
  Future<Profile?> profile();
  Future<void> updateProfile(Profile profile);

  /// Preview only: browse with sample data as a labelled preview user.
  Future<void> enterPreview();
}

abstract interface class CatalogRepository {
  Future<List<Category>> categories({bool includeInactive = false});

  /// Categories that update live when an admin adds, edits or deletes one.
  Stream<List<Category>> watchCategories();
  Future<List<Product>> products(ProductQuery query);
  Future<Product> product(String id);
  Future<List<Product>> sameItemOffers(Product product);
  Future<List<PricePoint>> priceHistory(String productId);
  Future<List<Review>> reviews(String productId);
  Future<void> addReview(String productId, int rating, String comment);

  /// The signed-in customer's own review of a product, or null.
  Future<Review?> myReview(String productId);
  Future<List<Question>> questions(String productId);
  Future<void> askQuestion(String productId, String text);
  Future<Seller> seller(String id);
  Future<List<Seller>> sellers({String? city, int limit = 20});
  Future<List<GroupDeal>> groupDeals({String? productId});
  /// dealId → 'joined' | 'ordered' | 'confirmed' for the signed-in customer.
  Future<Map<String, String>> myGroupDealMemberships();
  Future<void> joinGroupDeal(String dealId);
  Future<void> leaveGroupDeal(String dealId);

  /// Deals by id in any status (e.g. the ones the customer joined, including closed ones).
  Future<List<GroupDeal>> groupDealsByIds(Iterable<String> ids);
  Future<List<GroupDealOffer>> myGroupDealOffers();
  Future<void> respondGroupDealOffer(String dealId, {required bool accept});

  /// Settles deals whose end time has passed (idempotent; also run by the scheduled Edge Function).
  Future<Map<String, dynamic>> closeExpiredGroupDeals();
  Future<List<BasketCandidate>> basketCandidates(List<String> productIds);
  Future<CouponCheck> validateCoupon(String code, int subtotal);
  Future<PlatformSettings> settings();

  /// Settings that update live when an admin saves them.
  Stream<PlatformSettings> watchSettings();
  Future<List<BusinessReview>> businessReviews(String sellerId);
  Future<void> addBusinessReview({required String orderId, required String sellerId, required int rating, required String comment});

  /// The customer's single review of a store, or null.
  Future<BusinessReview?> myBusinessReview(String sellerId);
  Future<void> updateBusinessReview(String reviewId, {required int rating, required String comment});
}

abstract interface class CustomerRepository {
  Future<Set<String>> wishlistIds();
  Future<List<Product>> wishlist();
  Future<void> setWishlisted(String productId, bool value);
  Future<Set<String>> followedSellerIds();
  Future<void> setFollowing(String sellerId, bool value);
  Future<List<PriceAlert>> priceAlerts();
  Future<void> setPriceAlert(String productId, int targetPrice);
  Future<void> removePriceAlert(String productId);
  Future<void> setStockAlert(String productId);
  Future<List<SavedSearch>> savedSearches();
  Future<void> saveSearch(String query);
  Future<void> deleteSavedSearch(String id);
  Future<List<GiftList>> giftLists();
  Future<void> createGiftList(String name, String? occasion);
  Future<void> deleteGiftList(String id);
  Future<void> addToGiftList(String listId, String productId);
  Future<void> removeFromGiftList(String listId, String productId);

  /// The signed-in user's notifications, updated live (Supabase Realtime).
  Stream<List<AppNotification>> watchNotifications();
  Future<void> markNotificationsRead();
  Future<void> markNotificationRead(String id);
  Future<List<LoyaltyEntry>> loyalty();
  Future<int> referralCount();
  Future<List<Address>> addresses();
  Future<Address> saveAddress(Address address);
  Future<void> deleteAddress(String id);
  Future<void> raiseDispute({String? orderId, String? sellerId, required String subject, required String details});
}

abstract interface class OrderRepository {
  Future<bool> onlinePaymentsEnabled();
  Future<CheckoutResult> placeOrder({
    required List<CartItem> items,
    required String addressId,
    required PaymentMethod method,
    String? couponCode,
    Map<String, PaymentMethod>? methodsBySeller,
    Map<String, String>? couriersBySeller,
    String? clientRef,
  });
  Future<void> submitOrderPayment({required String orderId, required String transactionId, Uint8List? proof, String? fileName});
  Future<List<PaymentSubmission>> paymentSubmissions(String orderId);

  /// The seller's account for a prepaid order (visible only to customers with such an order).
  Future<PaymentAccount?> sellerPaymentAccount(String sellerId, PaymentMethod method);
  Future<OrderRefund?> refundForOrder(String orderId);
  Future<List<Order>> myOrders();
  Future<Order> order(String id);
  Future<List<Order>> ordersForCheckout(String checkoutId);
  Future<void> cancelOrder(String id, String reason);
  Future<void> requestReturn(String orderId, String reason, String? details);
  Future<List<ReturnRequest>> myReturns();
}

abstract interface class RequestRepository {
  Future<List<ProductRequest>> myRequests();
  Future<ProductRequest> createRequest({required String title, required String description, String? categoryId, required int budgetMax, required int quantity, required String city});
  Future<List<Offer>> offersFor(String requestId);
  Future<String> acceptOffer(String offerId);
  Future<void> closeRequest(String id);
  Future<List<ProductRequest>> openRequests();
  Future<void> makeOffer({required String requestId, required int price, required int deliveryDays, String? message, String? productId});
  Future<List<Offer>> myOffers();
  Future<void> withdrawOffer(String offerId);
}

abstract interface class MessagingRepository {
  String? get myUserId;
  Future<List<Conversation>> conversations({required bool asSeller});
  Stream<List<ChatMessage>> messages(String conversationId);
  Future<void> send(String conversationId, String body, {Uint8List? image, String? fileName});
  Future<void> markRead(String conversationId);
  Stream<int> unreadCount({required bool asSeller});
  Future<String> startConversation(String sellerId, {String? productId});
  Future<ChatInfo?> conversationInfo(String conversationId);
}

abstract interface class SellerRepository {
  Future<Seller?> mySeller();

  /// The seller's store record, updated live (verification, restriction, payment flags, settings).
  Stream<Seller?> watchMySeller();
  Future<List<PaymentAccount>> myPaymentAccounts();
  Future<void> savePaymentAccount(PaymentAccount account);
  Future<void> deletePaymentAccount(PaymentMethod method);
  Future<List<ModerationEvent>> productHistory(String productId);
  Future<Seller> saveStore(Seller store);
  Future<void> submitForReview();
  Future<List<SellerDocument>> documents();
  Future<void> uploadDocument(DocType type, Uint8List bytes, String fileName);
  Future<String> uploadImage(Uint8List bytes, String fileName, {String bucket = 'product-images'});
  Future<SellerStats> stats(int days);
  Future<List<Product>> myProducts({ProductStatus? status});
  Future<Product> saveProduct(Product product, {required List<ProductVariant> variants});
  Future<void> deleteProduct(String id);
  Future<void> updateStock(String productId, int stock);
  Future<List<Order>> orders({List<OrderStatus>? statuses});
  Future<Order> order(String id);
  Future<void> updateOrderStatus(String id, OrderStatus status, {String? note, String? courier, String? tracking});
  Future<List<Review>> reviews();
  Future<void> replyReview(String reviewId, String reply);
  Future<List<Question>> questions();
  Future<void> answerQuestion(String questionId, String answer);
  Future<List<Coupon>> coupons();
  Future<void> saveCoupon(Coupon coupon);
  Future<void> deleteCoupon(String id);
  Future<List<GroupDeal>> groupDeals();
  Future<void> createGroupDeal({required String productId, required int dealPrice, required int targetCount, required DateTime endsAt, int? fallbackPrice});
  Future<List<OrderRefund>> refunds();
  Future<void> completeRefund(String refundId, String reference);
  Future<void> closeRefundNotReceived(String refundId, String note);
  Future<void> cancelGroupDeal(String id);
  Future<List<ReturnRequest>> returns();
  Future<void> updateReturn(String id, ReturnStatus status);
  Future<List<Payout>> payouts();
  Future<void> submitApplication();
  Future<List<Follower>> followers();
  Future<List<BusinessReview>> businessReviews();
  Future<void> replyBusinessReview(String reviewId, String reply);
  Future<CommissionSummary> commissionSummary();
  Future<List<CommissionEntry>> commissionLedger();
  Future<List<SellerPayment>> commissionPayments();
  Future<void> submitCommissionPayment({required num amount, required PaymentMethod method, required String transactionId, Uint8List? proof, String? fileName});
  Future<List<SellerPayment>> subscriptionPayments();
  Future<void> submitSubscriptionPayment({required String planId, required PaymentMethod method, required String transactionId, Uint8List? proof, String? fileName});
  Future<List<PaymentSubmission>> orderPayments(String orderId);
  Future<List<PaymentSubmission>> paymentsToVerify();
  Future<void> reviewOrderPayment(String submissionId, {required bool approve, String? reason});
}

abstract interface class AdminRepository {
  Future<AdminStats> stats(int days);
  Future<List<Profile>> users({String? search, bool staffOnly = false});
  Future<void> setBlocked(String userId, bool blocked);
  Future<void> setRole(String userId, AppRole role);
  Future<List<Seller>> sellers({SellerStatus? status, String? search});
  Future<List<SellerDocument>> sellerDocuments(String sellerId);
  Future<String> documentUrl(String path);
  Future<void> setSellerStatus(String sellerId, SellerStatus status, {String? reason, bool? cnicVerified, bool? businessVerified});
  Future<List<Product>> products({ProductStatus? status, String? search});
  Future<void> moderateProduct(String productId, ProductStatus status, {String? reason});
  Future<void> restoreProduct(String productId, {String? note});
  Future<List<ModerationEvent>> productHistory(String productId);
  Future<void> saveCategory(Category category);
  /// Deletes a category; products, requests and subcategories move to [moveTo] (or the parent).
  Future<Map<String, dynamic>> deleteCategory(String id, {String? moveTo});
  Future<List<Order>> orders({OrderStatus? status, PaymentStatus? paymentStatus, String? search});
  Future<void> updateOrderStatus(String id, OrderStatus status, {String? note});
  Future<List<ReturnRequest>> returns();
  Future<void> updateReturn(String id, ReturnStatus status, {int? refund});
  Future<Map<String, Map<String, dynamic>>> settings();
  Future<void> saveSetting(String key, Map<String, dynamic> value);
  Future<List<Payout>> payouts();
  Future<int> createPayouts(DateTime from, DateTime to);
  Future<void> markPayout(String id, PayoutStatus status, {String? reference});
  Future<List<ProductRequest>> requests();
  Future<void> removeRequest(String id);
  Future<List<GroupDeal>> groupDeals();
  Future<void> cancelGroupDeal(String id);
  Future<Map<String, dynamic>> closeExpiredGroupDeals();
  Future<List<OrderRefund>> refunds({bool pendingOnly = false});
  Future<void> completeRefund(String refundId, String reference);
  Future<List<Coupon>> coupons();
  Future<void> saveCoupon(Coupon coupon);
  Future<void> setCouponActive(String id, bool active);
  Future<List<Dispute>> disputes();
  Future<void> updateDispute(String id, DisputeStatus status, {String? resolution});
  Future<String> exportOrdersCsv(DateTime from, DateTime to);
  Future<int> broadcast(String title, String body, String audience);
  Future<List<AuditLog>> auditLogs();
  Future<List<SellerCommissionRow>> commissionOverview();
  Future<CommissionSummary> sellerCommission(String sellerId);
  Future<List<CommissionEntry>> commissionLedger({String? sellerId});
  Future<void> addCommissionAdjustment(String sellerId, num amount, String note);
  Future<List<SellerPayment>> commissionPayments({ReviewStatus? status});
  Future<void> reviewCommissionPayment(String id, {required bool approve, String? reason});
  Future<List<SellerPayment>> subscriptionPayments({ReviewStatus? status});
  Future<void> reviewSubscriptionPayment(String id, {required bool approve, String? reason});
  Future<List<PaymentSubmission>> orderPaymentSubmissions({ReviewStatus? status});
  Future<void> reviewOrderPayment(String id, {required bool approve, String? reason});
  Future<void> setRestriction(String sellerId, {required bool restricted, String? reason});
  Future<void> setWalletStatus(String sellerId, String method, String status, {String? reason});
  Future<List<PaymentAccount>> sellerPaymentAccounts(String sellerId);
  Future<Map<String, dynamic>> enforcePolicy();
  Future<List<Review>> productReviews();
  Future<List<BusinessReview>> allBusinessReviews();
  Future<void> setReviewHidden(String kind, String id, bool hidden);
}

/// Private files (payment proofs, chat photos, seller documents).
abstract interface class FileRepository {
  Future<String> signedUrl(String bucket, String path, {int seconds = 600});
}

/// Everything a seller fills in on the registration form.
class SellerRegistration {
  const SellerRegistration({
    required this.ownerName,
    required this.email,
    required this.password,
    required this.phone,
    required this.storeName,
    required this.city,
    required this.businessType,
    this.address,
    this.description,
    this.categoryId,
    this.jazzcashName,
    this.jazzcashNumber,
    this.easypaisaName,
    this.easypaisaNumber,
    this.province,
    this.district,
    this.tehsil,
  });
  final String? province;
  final String? district;
  final String? tehsil;
  final String ownerName;
  final String email;
  final String password;
  final String phone;
  final String storeName;
  final String city;
  final String businessType;
  final String? address;
  final String? description;
  final String? categoryId;
  final String? jazzcashName;
  final String? jazzcashNumber;
  final String? easypaisaName;
  final String? easypaisaNumber;

  Map<String, dynamic> toMetadata() => {
        'account_type': 'seller',
        'full_name': ownerName,
        'phone': phone,
        'store_name': storeName,
        'city': city,
        if (province != null) 'province': province,
        if (district != null) 'district': district,
        if (tehsil != null) 'tehsil': tehsil,
        'business_type': businessType,
        if (address != null && address!.isNotEmpty) 'address': address,
        if (description != null && description!.isNotEmpty) 'description': description,
        if (categoryId != null) 'category_id': categoryId,
        if (jazzcashNumber != null && jazzcashNumber!.isNotEmpty) ...{'jazzcash_name': jazzcashName, 'jazzcash_number': jazzcashNumber},
        if (easypaisaNumber != null && easypaisaNumber!.isNotEmpty) ...{'easypaisa_name': easypaisaName, 'easypaisa_number': easypaisaNumber},
      };
}

/// Everything an app needs from the backend. Built once at start-up.
class Backend {
  const Backend({
    required this.isPreview,
    required this.auth,
    required this.catalog,
    required this.customer,
    required this.orders,
    required this.requests,
    required this.messaging,
    required this.seller,
    required this.admin,
    required this.files,
  });
  final FileRepository files;
  final bool isPreview;
  final AuthRepository auth;
  final CatalogRepository catalog;
  final CustomerRepository customer;
  final OrderRepository orders;
  final RequestRepository requests;
  final MessagingRepository messaging;
  final SellerRepository seller;
  final AdminRepository admin;
}
