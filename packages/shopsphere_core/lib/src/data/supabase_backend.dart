import 'dart:async';
import 'dart:typed_data';

import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:uuid/uuid.dart';

import '../models/enums.dart';
import '../config/bootstrap.dart';
import '../models/models.dart';
import '../models/payments.dart';
import '../models/pk_payments.dart';
import 'repositories.dart';

const _productSelect = '*, seller:sellers(*), variants:product_variants(*)';
const _orderSelect = '*, seller:sellers(store_name), items:order_items(*), events:order_events(*)';

/// Converts Supabase errors into readable [AppException]s. Database functions raise
/// customer-friendly messages, so those are passed through as they are.
Future<T> _guard<T>(Future<T> Function() run) async {
  try {
    return await run();
  } on AuthException catch (e) {
    throw AppException(_authMessage(e.message));
  } on PostgrestException catch (e) {
    if (e.code == '42501') throw const AppException('You do not have permission to do that.');
    if (e.code == '23505') throw const AppException('This already exists.');
    throw AppException(e.message);
  } on StorageException catch (e) {
    throw AppException('Upload failed: ${e.message}');
  } on FunctionException catch (e) {
    final details = e.details;
    throw AppException(details is Map && details['error'] != null ? '${details['error']}' : 'Server function failed (${e.status}).');
  } on AppException {
    rethrow;
  } catch (e) {
    final s = e.toString();
    if (s.contains('SocketException') || s.contains('ClientException') || s.contains('Failed host lookup')) {
      throw const AppException('No internet connection. Check your network and try again.');
    }
    rethrow;
  }
}

String _authMessage(String m) {
  final l = m.toLowerCase();
  if (l.contains('invalid login')) return 'Email or password is incorrect.';
  if (l.contains('email not confirmed')) return 'Please verify your email first. Check your inbox for the code.';
  if (l.contains('already registered')) return 'An account with this email already exists. Sign in instead.';
  if (l.contains('token has expired') || l.contains('invalid')) return 'The code is invalid or has expired. Request a new one.';
  return m;
}

SupabaseClient get _db => Supabase.instance.client;

Backend createSupabaseBackend() => Backend(
      isPreview: false,
      auth: SupabaseAuthRepository(),
      catalog: SupabaseCatalogRepository(),
      customer: SupabaseCustomerRepository(),
      orders: SupabaseOrderRepository(),
      requests: SupabaseRequestRepository(),
      messaging: SupabaseMessagingRepository(),
      seller: SupabaseSellerRepository(),
      admin: SupabaseAdminRepository(),
      files: SupabaseFileRepository(),
    );

String _uid() {
  final id = _db.auth.currentUser?.id;
  if (id == null) throw const AppException('Please sign in to continue.');
  return id;
}

AppUser? _toAppUser(User? u) => u == null ? null : AppUser(id: u.id, email: u.email, phone: u.phone, emailConfirmed: u.emailConfirmedAt != null);

class SupabaseAuthRepository implements AuthRepository {
  @override
  AppUser? get currentUser => _toAppUser(_db.auth.currentUser);

  @override
  Stream<AppUser?> authChanges() async* {
    yield currentUser;
    // A failed email link is reported as a stream error; keep it out of the signed-in state (see [authLinkErrors]).
    yield* _db.auth.onAuthStateChange
        .transform(StreamTransformer<AuthState, AuthState>.fromHandlers(handleError: (_, _, _) {}))
        .map((s) => _toAppUser(s.session?.user));
  }

  @override
  Stream<String> authLinkErrors() => _db.auth.onAuthStateChange.transform(StreamTransformer<AuthState, String>.fromHandlers(
        handleData: (_, _) {},
        handleError: (e, _, sink) => sink.add(_linkErrorMessage(e)),
      ));

  static String _linkErrorMessage(Object e) {
    final m = (e is AuthException ? '${e.code ?? ''} ${e.message}' : '$e').toLowerCase();
    if (m.contains('verifier') || m.contains('code challenge')) {
      return 'Open the link on the same phone and app where you requested it, or sign in and request a new link.';
    }
    if (m.contains('expired') || m.contains('invalid') || m.contains('already') || m.contains('not found')) {
      return 'This link has expired or was already used. Sign in, or request a new link.';
    }
    return 'We could not complete sign-in from that link. Please sign in, or request a new link.';
  }

  @override
  Future<void> signIn(String email, String password) => _guard(() => _db.auth.signInWithPassword(email: email.trim(), password: password));

  @override
  Future<void> signUp({required String fullName, required String email, required String password, String? phone, String? city, String? district, String? province, String? referralCode}) =>
      _guard(() async {
        final res = await _db.auth.signUp(
          email: email.trim(),
          password: password,
          emailRedirectTo: AppConfig.authCallback,
          data: {
            'full_name': fullName.trim(),
            if (phone != null && phone.isNotEmpty) 'phone': phone,
            if (city != null && city.isNotEmpty) 'city': city,
            if (district != null && district.isNotEmpty) 'district': district,
            if (province != null && province.isNotEmpty) 'province': province,
            if (referralCode != null && referralCode.trim().isNotEmpty) 'referral_code': referralCode.trim().toUpperCase(),
          },
        );
        await _enterAfterSignUp(res, email, password);
      });

  @override
  Future<void> signUpSeller(SellerRegistration r) => _guard(() async {
        final res = await _db.auth.signUp(email: r.email.trim(), password: r.password, emailRedirectTo: AppConfig.authCallback, data: r.toMetadata());
        await _enterAfterSignUp(res, r.email, r.password);
      });

  /// Accounts are confirmed at creation (migration 0006), so a new user goes straight into the app.
  /// When the project still has "Confirm email" switched on, Supabase returns no session; sign in directly.
  Future<void> _enterAfterSignUp(AuthResponse res, String email, String password) async {
    if (res.session != null) return;
    if (res.user != null && (res.user!.identities?.isEmpty ?? false)) {
      throw const AppException('An account with this email already exists. Sign in instead.');
    }
    try {
      await _db.auth.signInWithPassword(email: email.trim(), password: password);
    } on AuthException catch (e) {
      if (e.message.toLowerCase().contains('confirm')) {
        throw const AppException('Your account was created, but this ShopSphere project still requires email confirmation. Ask the admin to switch off "Confirm email" in Supabase, or open the link we emailed you.');
      }
      rethrow;
    }
  }

  @override
  Stream<void> passwordRecovery() => _db.auth.onAuthStateChange.where((s) => s.event == AuthChangeEvent.passwordRecovery).map((_) {});

  @override
  Future<void> verifyEmailCode(String email, String code) => _guard(() => _db.auth.verifyOTP(type: OtpType.email, email: email.trim(), token: code.trim()));

  @override
  Future<void> resendEmailConfirmation(String email) => _guard(() => _db.auth.resend(type: OtpType.signup, email: email.trim(), emailRedirectTo: AppConfig.authCallback));

  @override
  Future<void> sendPhoneOtp(String phone) => _guard(() => _db.auth.signInWithOtp(phone: phone));

  @override
  Future<void> verifyPhoneOtp(String phone, String code) => _guard(() => _db.auth.verifyOTP(type: OtpType.sms, phone: phone, token: code.trim()));

  @override
  Future<void> sendPasswordReset(String email) => _guard(() => _db.auth.resetPasswordForEmail(email.trim(), redirectTo: AppConfig.authCallback));

  @override
  Future<void> verifyRecoveryCode(String email, String code) => _guard(() => _db.auth.verifyOTP(type: OtpType.recovery, email: email.trim(), token: code.trim()));

  @override
  Future<void> updatePassword(String password) => _guard(() => _db.auth.updateUser(UserAttributes(password: password)));

  @override
  Future<void> signOut() => _guard(() => _db.auth.signOut());

  @override
  Future<Profile?> profile() => _guard(() async {
        final id = _db.auth.currentUser?.id;
        if (id == null) return null;
        final row = await _db.from('profiles').select().eq('id', id).maybeSingle();
        return row == null ? null : Profile.fromJson(row);
      });

  @override
  Future<void> updateProfile(Profile p) => _guard(() => _db.from('profiles').update({
        'full_name': p.fullName,
        'phone': p.phone,
        'city': p.city,
        'province': p.province,
        'district': p.district,
        'avatar_url': p.avatarUrl,
      }).eq('id', _uid()));

  @override
  Future<void> enterPreview() async => throw const AppException('Preview is only available when no backend is configured.');
}

class SupabaseCatalogRepository implements CatalogRepository {
  @override
  Future<List<Category>> categories({bool includeInactive = false}) => _guard(() async {
        var q = _db.from('categories').select();
        if (!includeInactive) q = q.eq('is_active', true);
        final rows = await q.order('sort_order');
        return rows.map(Category.fromJson).toList();
      });

  @override
  Stream<List<Category>> watchCategories() => _db.from('categories').stream(primaryKey: ['id']).order('sort_order', ascending: true).map((rows) => rows.map(Category.fromJson).toList());

  @override
  Future<List<Product>> products(ProductQuery query) => _guard(() async {
        var q = _db.from('products').select(_productSelect);
        final statuses = query.statuses ?? [ProductStatus.active];
        q = q.inFilter('status', statuses.map((s) => s.db).toList());
        if (query.search != null && query.search!.trim().isNotEmpty) {
          q = q.textSearch('search', query.search!.trim(), config: 'simple', type: TextSearchType.websearch);
        }
        if (query.categoryIds != null && query.categoryIds!.isNotEmpty) q = q.inFilter('category_id', query.categoryIds!);
        if (query.sellerId != null) q = q.eq('seller_id', query.sellerId!);
        if (query.minPrice != null) q = q.gte('price', query.minPrice!);
        if (query.maxPrice != null) q = q.lte('price', query.maxPrice!);
        if (query.condition != null) q = q.eq('condition', query.condition!.db);
        if (query.wholesaleOnly) q = q.eq('is_wholesale', true);
        if (query.inStockOnly) q = q.gt('stock', 0);
        if (query.ids != null) q = q.inFilter('id', query.ids!);
        final ordered = switch (query.sort) {
          ProductSort.newest || ProductSort.relevance => q.order('created_at', ascending: false),
          ProductSort.priceLow => q.order('price', ascending: true),
          ProductSort.priceHigh => q.order('price', ascending: false),
          ProductSort.rating => q.order('rating', ascending: false),
          ProductSort.popular => q.order('sold_count', ascending: false),
        };
        final rows = await ordered.range(query.offset, query.offset + query.limit - 1);
        var list = rows.map(Product.fromJson).toList();
        if (query.city != null && query.city!.isNotEmpty) {
          list = list.where((p) => p.seller?.city.toLowerCase() == query.city!.toLowerCase()).toList();
        }
        return list;
      });

  @override
  Future<Product> product(String id) => _guard(() async => Product.fromJson(await _db.from('products').select(_productSelect).eq('id', id).single()));

  @override
  Future<List<Product>> sameItemOffers(Product product) => _guard(() async {
        if (product.catalogKey == null || product.catalogKey!.isEmpty) return <Product>[];
        final rows = await _db.from('products').select(_productSelect).eq('catalog_key', product.catalogKey!).eq('status', 'active').neq('id', product.id).order('price');
        return rows.map(Product.fromJson).toList();
      });

  @override
  Future<List<PricePoint>> priceHistory(String productId) => _guard(() async {
        final since = DateTime.now().subtract(const Duration(days: 90)).toUtc().toIso8601String();
        final rows = await _db.from('price_history').select('price, recorded_at').eq('product_id', productId).gte('recorded_at', since).order('recorded_at');
        return rows.map((r) => PricePoint(asInt(r['price']), asDate(r['recorded_at']))).toList();
      });

  @override
  Future<List<Review>> reviews(String productId) => _guard(() async {
        final rows = await _db.from('reviews').select().eq('product_id', productId).order('created_at', ascending: false).limit(50);
        return rows.map(Review.fromJson).toList();
      });

  @override
  Future<void> addReview(String productId, int rating, String comment) => _guard(() async {
        try {
          await _db.from('reviews').upsert({'product_id': productId, 'user_id': _uid(), 'rating': rating, 'comment': comment}, onConflict: 'product_id,user_id');
        } on PostgrestException catch (e) {
          if (e.code == '42501') throw const AppException('You can review a product after it has been delivered to you.');
          rethrow;
        }
      });

  @override
  Future<List<Question>> questions(String productId) => _guard(() async {
        final rows = await _db.from('questions').select().eq('product_id', productId).order('created_at', ascending: false).limit(50);
        return rows.map(Question.fromJson).toList();
      });

  @override
  Future<void> askQuestion(String productId, String text) => _guard(() => _db.from('questions').insert({'product_id': productId, 'user_id': _uid(), 'question': text.trim()}));

  @override
  Future<Seller> seller(String id) => _guard(() async => Seller.fromJson(await _db.from('sellers').select().eq('id', id).single()));

  @override
  Future<List<Seller>> sellers({String? city, int limit = 20}) => _guard(() async {
        var q = _db.from('sellers').select().eq('status', 'verified');
        if (city != null && city.isNotEmpty) q = q.ilike('city', city);
        final rows = await q.order('rating', ascending: false).limit(limit);
        return rows.map(Seller.fromJson).toList();
      });

  @override
  Future<List<GroupDeal>> groupDeals({String? productId}) => _guard(() async {
        var q = _db.from('group_deals').select('*, product:products($_productSelect)').inFilter('status', ['active', 'succeeded']).gt('ends_at', DateTime.now().toUtc().toIso8601String());
        if (productId != null) q = q.eq('product_id', productId);
        final rows = await q.order('ends_at');
        return rows.map(GroupDeal.fromJson).toList();
      });

  @override
  Future<Map<String, String>> myGroupDealMemberships() => _guard(() async {
        final id = _db.auth.currentUser?.id;
        if (id == null) return <String, String>{};
        final rows = await _db.from('group_deal_members').select('deal_id, status').eq('user_id', id);
        return {for (final r in rows) r['deal_id'] as String: (r['status'] as String?) ?? 'joined'};
      });

  @override
  Future<void> joinGroupDeal(String dealId) => _guard(() => _db.rpc('join_group_deal', params: {'p_deal_id': dealId}));

  @override
  Future<void> leaveGroupDeal(String dealId) => _guard(() => _db.rpc('leave_group_deal', params: {'p_deal_id': dealId}));

  @override
  Future<List<GroupDeal>> groupDealsByIds(Iterable<String> ids) => _guard(() async {
        if (ids.isEmpty) return <GroupDeal>[];
        final rows = await _db.from('group_deals').select('*, product:products($_productSelect)').inFilter('id', ids.toList()).order('ends_at', ascending: false);
        return rows.map(GroupDeal.fromJson).toList();
      });

  @override
  Future<List<GroupDealOffer>> myGroupDealOffers() => _guard(() async {
        final id = _db.auth.currentUser?.id;
        if (id == null) return <GroupDealOffer>[];
        final rows = await _db.from('group_deal_offers').select().eq('user_id', id);
        return rows.map(GroupDealOffer.fromJson).toList();
      });

  @override
  Future<void> respondGroupDealOffer(String dealId, {required bool accept}) =>
      _guard(() => _db.rpc('respond_group_deal_offer', params: {'p_deal': dealId, 'p_accept': accept}));

  @override
  Future<Map<String, dynamic>> closeExpiredGroupDeals() => _guard(() async {
        if (_db.auth.currentUser == null) return <String, dynamic>{};
        return asMap(await _db.rpc('close_expired_group_deals'));
      });

  @override
  Future<List<BasketCandidate>> basketCandidates(List<String> productIds) => _guard(() async {
        final rows = await _db.rpc('smart_basket_candidates', params: {'p_product_ids': productIds});
        return asMapList(rows).map(BasketCandidate.fromJson).toList();
      });

  @override
  Future<CouponCheck> validateCoupon(String code, int subtotal) =>
      _guard(() async => CouponCheck.fromJson(asMap(await _db.rpc('validate_coupon', params: {'p_code': code, 'p_subtotal': subtotal}))));

  @override
  Future<PlatformSettings> settings() => _guard(() async {
        final rows = await _db.from('platform_settings').select('key, value');
        return PlatformSettings({for (final r in rows) r['key'] as String: asMap(r['value'])});
      });

  @override
  Stream<PlatformSettings> watchSettings() => _db
      .from('platform_settings')
      .stream(primaryKey: ['key'])
      .map((rows) => PlatformSettings({for (final r in rows) r['key'] as String: asMap(r['value'])}));

  @override
  Future<Review?> myReview(String productId) => _guard(() async {
        final uid = _db.auth.currentUser?.id;
        if (uid == null) return null;
        final row = await _db.from('reviews').select().eq('product_id', productId).eq('user_id', uid).maybeSingle();
        return row == null ? null : Review.fromJson(row);
      });

  @override
  Future<List<BusinessReview>> businessReviews(String sellerId) => _guard(() async {
        final rows = await _db.from('business_reviews').select().eq('seller_id', sellerId).eq('is_hidden', false).order('created_at', ascending: false).limit(100);
        return rows.map(BusinessReview.fromJson).toList();
      });

  @override
  Future<void> addBusinessReview({required String orderId, required String sellerId, required int rating, required String comment}) => _guard(() async {
        try {
          await _db.from('business_reviews').insert({'order_id': orderId, 'seller_id': sellerId, 'user_id': _uid(), 'rating': rating, 'comment': comment});
        } on PostgrestException catch (e) {
          if (e.code == '23505') throw const AppException('You have already reviewed this store. Edit your review instead.');
          if (e.code == '42501') throw const AppException('You can review a store after your order is delivered.');
          rethrow;
        }
      });

  @override
  Future<BusinessReview?> myBusinessReview(String sellerId) => _guard(() async {
        if (_db.auth.currentUser == null) return null;
        final row = await _db.from('business_reviews').select().eq('user_id', _uid()).eq('seller_id', sellerId).maybeSingle();
        return row == null ? null : BusinessReview.fromJson(row);
      });

  @override
  Future<void> updateBusinessReview(String reviewId, {required int rating, required String comment}) =>
      _guard(() => _db.from('business_reviews').update({'rating': rating, 'comment': comment}).eq('id', reviewId).eq('user_id', _uid()));
}

class SupabaseCustomerRepository implements CustomerRepository {
  @override
  Future<Set<String>> wishlistIds() => _guard(() async {
        if (_db.auth.currentUser == null) return <String>{};
        final rows = await _db.from('wishlist_items').select('product_id').eq('user_id', _uid());
        return rows.map((r) => r['product_id'] as String).toSet();
      });

  @override
  Future<List<Product>> wishlist() => _guard(() async {
        final rows = await _db.from('wishlist_items').select('product:products($_productSelect)').eq('user_id', _uid()).order('created_at', ascending: false);
        return rows.where((r) => r['product'] != null).map((r) => Product.fromJson(asMap(r['product']))).toList();
      });

  @override
  Future<void> setWishlisted(String productId, bool value) => _guard(() async {
        if (value) {
          await _db.from('wishlist_items').upsert({'user_id': _uid(), 'product_id': productId});
        } else {
          await _db.from('wishlist_items').delete().eq('user_id', _uid()).eq('product_id', productId);
        }
      });

  @override
  Future<Set<String>> followedSellerIds() => _guard(() async {
        if (_db.auth.currentUser == null) return <String>{};
        final rows = await _db.from('follows').select('seller_id').eq('user_id', _uid());
        return rows.map((r) => r['seller_id'] as String).toSet();
      });

  @override
  Future<void> setFollowing(String sellerId, bool value) => _guard(() async {
        if (value) {
          await _db.from('follows').upsert({'user_id': _uid(), 'seller_id': sellerId});
        } else {
          await _db.from('follows').delete().eq('user_id', _uid()).eq('seller_id', sellerId);
        }
      });

  @override
  Future<List<PriceAlert>> priceAlerts() => _guard(() async {
        final rows = await _db.from('price_alerts').select('*, product:products($_productSelect)').eq('user_id', _uid()).order('created_at', ascending: false);
        return rows.map(PriceAlert.fromJson).toList();
      });

  @override
  Future<void> setPriceAlert(String productId, int targetPrice) =>
      _guard(() => _db.from('price_alerts').upsert({'user_id': _uid(), 'product_id': productId, 'target_price': targetPrice, 'notified_at': null}));

  @override
  Future<void> removePriceAlert(String productId) => _guard(() => _db.from('price_alerts').delete().eq('user_id', _uid()).eq('product_id', productId));

  @override
  Future<void> setStockAlert(String productId) => _guard(() => _db.from('stock_alerts').upsert({'user_id': _uid(), 'product_id': productId, 'notified_at': null}));

  @override
  Future<List<SavedSearch>> savedSearches() => _guard(() async {
        final rows = await _db.from('saved_searches').select().eq('user_id', _uid()).order('created_at', ascending: false);
        return rows.map(SavedSearch.fromJson).toList();
      });

  @override
  Future<void> saveSearch(String query) => _guard(() => _db.from('saved_searches').insert({'user_id': _uid(), 'query': query.trim()}));

  @override
  Future<void> deleteSavedSearch(String id) => _guard(() => _db.from('saved_searches').delete().eq('id', id));

  @override
  Future<List<GiftList>> giftLists() => _guard(() async {
        final rows = await _db.from('gift_lists').select('*, items:gift_list_items(product_id)').eq('user_id', _uid()).order('created_at');
        return rows.map(GiftList.fromJson).toList();
      });

  @override
  Future<void> createGiftList(String name, String? occasion) => _guard(() => _db.from('gift_lists').insert({'user_id': _uid(), 'name': name.trim(), 'occasion': occasion}));

  @override
  Future<void> deleteGiftList(String id) => _guard(() => _db.from('gift_lists').delete().eq('id', id));

  @override
  Future<void> addToGiftList(String listId, String productId) => _guard(() => _db.from('gift_list_items').upsert({'list_id': listId, 'product_id': productId}));

  @override
  Future<void> removeFromGiftList(String listId, String productId) => _guard(() => _db.from('gift_list_items').delete().eq('list_id', listId).eq('product_id', productId));

  @override
  Stream<List<AppNotification>> watchNotifications() {
    final uid = _db.auth.currentUser?.id;
    if (uid == null) return Stream.value(const <AppNotification>[]);
    return _db.from('notifications').stream(primaryKey: ['id']).eq('user_id', uid).order('created_at').limit(100).map((rows) => rows.map(AppNotification.fromJson).toList());
  }

  @override
  Future<void> markNotificationRead(String id) =>
      _guard(() => _db.from('notifications').update({'read_at': DateTime.now().toUtc().toIso8601String()}).eq('id', id).isFilter('read_at', null));

  @override
  Future<void> markNotificationsRead() =>
      _guard(() => _db.from('notifications').update({'read_at': DateTime.now().toUtc().toIso8601String()}).eq('user_id', _uid()).isFilter('read_at', null));

  @override
  Future<List<LoyaltyEntry>> loyalty() => _guard(() async {
        final rows = await _db.from('loyalty_ledger').select().eq('user_id', _uid()).order('created_at', ascending: false);
        return rows.map(LoyaltyEntry.fromJson).toList();
      });

  @override
  Future<int> referralCount() => _guard(() async => (await _db.from('referrals').select('id').eq('referrer_id', _uid())).length);

  @override
  Future<List<Address>> addresses() => _guard(() async {
        final rows = await _db.from('addresses').select().eq('user_id', _uid()).order('is_default', ascending: false).order('created_at');
        return rows.map(Address.fromJson).toList();
      });

  @override
  Future<Address> saveAddress(Address a) => _guard(() async {
        final uid = _uid();
        if (a.isDefault) await _db.from('addresses').update({'is_default': false}).eq('user_id', uid);
        final data = {...a.toJson(), 'user_id': uid};
        final row = a.id == null
            ? await _db.from('addresses').insert(data).select().single()
            : await _db.from('addresses').update(data).eq('id', a.id!).select().single();
        return Address.fromJson(row);
      });

  @override
  Future<void> deleteAddress(String id) => _guard(() => _db.from('addresses').delete().eq('id', id));

  @override
  Future<void> raiseDispute({String? orderId, String? sellerId, required String subject, required String details}) => _guard(() => _db.from('disputes').insert({
        'raised_by': _uid(),
        'order_id': orderId,
        'against_seller_id': sellerId,
        'subject': subject,
        'details': details,
      }));
}

class SupabaseOrderRepository implements OrderRepository {
  @override
  Future<bool> onlinePaymentsEnabled() => _guard(() async {
        final row = await _db.from('platform_settings').select('value').eq('key', 'online_payments').maybeSingle();
        return asMap(row?['value'])['enabled'] == true;
      });

  @override
  Future<CheckoutResult> placeOrder({
    required List<CartItem> items,
    required String addressId,
    required PaymentMethod method,
    String? couponCode,
    Map<String, PaymentMethod>? methodsBySeller,
    Map<String, String>? couriersBySeller,
    String? clientRef,
  }) =>
      _guard(() async {
        final res = asMap(await _db.rpc('place_order', params: {
          'p_items': items.map((i) => {'product_id': i.product.id, 'variant_id': i.variant?.id, 'quantity': i.quantity}).toList(),
          'p_address_id': addressId,
          'p_payment_method': method.db,
          'p_coupon': couponCode,
          'p_methods': methodsBySeller?.map((k, v) => MapEntry(k, v.db)),
          'p_couriers': couriersBySeller,
          'p_client_ref': clientRef,
        }));
        return CheckoutResult(
          checkoutId: res['checkout_id'] as String,
          total: asInt(res['total']),
          orderIds: asMapList(res['orders']).map((o) => o['order_id'] as String).toList(),
        );
      });

  @override
  Future<void> submitOrderPayment({required String orderId, required String transactionId, Uint8List? proof, String? fileName}) => _guard(() async {
        final path = proof == null ? null : await _uploadProof(proof, fileName ?? 'proof.jpg');
        await _db.rpc('submit_order_payment', params: {'p_order_id': orderId, 'p_transaction_id': transactionId.trim(), 'p_proof_path': path});
      });

  @override
  Future<List<PaymentSubmission>> paymentSubmissions(String orderId) => _guard(() async {
        final rows = await _db.from('payment_submissions').select().eq('order_id', orderId).order('created_at', ascending: false);
        return rows.map(PaymentSubmission.fromJson).toList();
      });

  @override
  Future<OrderRefund?> refundForOrder(String orderId) => _guard(() async {
        final row = await _db.from('order_refunds').select('*, order:orders(order_number, shipping_address)').eq('order_id', orderId).maybeSingle();
        return row == null ? null : OrderRefund.fromJson(row);
      });

  @override
  Future<PaymentAccount?> sellerPaymentAccount(String sellerId, PaymentMethod method) => _guard(() async {
        final row = await _db.from('seller_payment_accounts').select().eq('seller_id', sellerId).eq('method', method.db).maybeSingle();
        return row == null ? null : PaymentAccount.fromJson(row);
      });

  @override
  Future<List<Order>> myOrders() => _guard(() async {
        final rows = await _db.from('orders').select(_orderSelect).eq('customer_id', _uid()).order('created_at', ascending: false);
        return rows.map(Order.fromJson).toList();
      });

  @override
  Future<Order> order(String id) => _guard(() async => Order.fromJson(await _db.from('orders').select(_orderSelect).eq('id', id).single()));

  @override
  Future<List<Order>> ordersForCheckout(String checkoutId) => _guard(() async {
        final rows = await _db.from('orders').select(_orderSelect).eq('checkout_id', checkoutId);
        return rows.map(Order.fromJson).toList();
      });

  @override
  Future<void> cancelOrder(String id, String reason) => _guard(() => _db.rpc('update_order_status', params: {'p_order_id': id, 'p_status': 'cancelled', 'p_note': reason}));

  @override
  Future<void> requestReturn(String orderId, String reason, String? details) =>
      _guard(() => _db.rpc('request_return', params: {'p_order_id': orderId, 'p_reason': reason, 'p_details': details}));

  @override
  Future<List<ReturnRequest>> myReturns() => _guard(() async {
        final rows = await _db.from('return_requests').select('*, order:orders(order_number)').eq('customer_id', _uid()).order('created_at', ascending: false);
        return rows.map(ReturnRequest.fromJson).toList();
      });
}

class SupabaseRequestRepository implements RequestRepository {
  @override
  Future<List<ProductRequest>> myRequests() => _guard(() async {
        final rows = await _db.from('product_requests').select().eq('customer_id', _uid()).order('created_at', ascending: false);
        return rows.map(ProductRequest.fromJson).toList();
      });

  @override
  Future<ProductRequest> createRequest({required String title, required String description, String? categoryId, required int budgetMax, required int quantity, required String city}) =>
      _guard(() async => ProductRequest.fromJson(await _db.from('product_requests').insert({
            'customer_id': _uid(),
            'title': title.trim(),
            'description': description.trim(),
            'category_id': categoryId,
            'budget_max': budgetMax,
            'quantity': quantity,
            'city': city,
          }).select().single()));

  @override
  Future<List<Offer>> offersFor(String requestId) => _guard(() async {
        final rows = await _db.from('request_offers').select('*, seller:sellers(store_name, city, rating)').eq('request_id', requestId).order('price');
        return rows.map(Offer.fromJson).toList();
      });

  @override
  Future<String> acceptOffer(String offerId) => _guard(() async => (await _db.rpc('accept_offer', params: {'p_offer_id': offerId})) as String);

  @override
  Future<void> closeRequest(String id) => _guard(() => _db.from('product_requests').update({'status': 'closed'}).eq('id', id));

  @override
  Future<List<ProductRequest>> openRequests() => _guard(() async {
        final rows = await _db.from('product_requests').select().eq('status', 'open').gt('expires_at', DateTime.now().toUtc().toIso8601String()).order('created_at', ascending: false).limit(100);
        return rows.map(ProductRequest.fromJson).toList();
      });

  @override
  Future<void> makeOffer({required String requestId, required int price, required int deliveryDays, String? message, String? productId}) => _guard(() async {
        final sellerId = await _db.rpc('my_seller_id');
        await _db.from('request_offers').insert({
          'request_id': requestId,
          'seller_id': sellerId,
          'price': price,
          'delivery_days': deliveryDays,
          'message': message,
          'product_id': productId,
        });
      });

  @override
  Future<List<Offer>> myOffers() => _guard(() async {
        final sellerId = await _db.rpc('my_seller_id');
        if (sellerId == null) return <Offer>[];
        final rows = await _db.from('request_offers').select('*, seller:sellers(store_name, city, rating), request:product_requests(title)').eq('seller_id', sellerId as String).order('created_at', ascending: false);
        return rows.map(Offer.fromJson).toList();
      });

  @override
  Future<void> withdrawOffer(String offerId) => _guard(() => _db.from('request_offers').update({'status': 'withdrawn'}).eq('id', offerId));
}

class SupabaseMessagingRepository implements MessagingRepository {
  @override
  String? get myUserId => _db.auth.currentUser?.id;

  @override
  Future<ChatInfo?> conversationInfo(String conversationId) => _guard(() async {
        final j = await _db.rpc('conversation_info', params: {'p_conversation_id': conversationId});
        return j == null ? null : ChatInfo.fromJson(asMap(j));
      });

  @override
  Future<List<Conversation>> conversations({required bool asSeller}) => _guard(() async {
        if (_db.auth.currentUser == null) return <Conversation>[];
        final rows = await _db.rpc('my_conversations', params: {'p_as_seller': asSeller});
        return asMapList(rows).map(Conversation.fromJson).toList();
      });

  @override
  Stream<List<ChatMessage>> messages(String conversationId) => _db
      .from('messages')
      .stream(primaryKey: ['id'])
      .eq('conversation_id', conversationId)
      .order('created_at', ascending: true)
      .map((rows) => rows.map(ChatMessage.fromJson).toList());

  @override
  Future<void> send(String conversationId, String body, {Uint8List? image, String? fileName}) => _guard(() async {
        String? path;
        if (image != null) {
          final ext = (fileName ?? 'photo.jpg').split('.').last.toLowerCase();
          path = '$conversationId/${const Uuid().v4()}.$ext';
          await _db.storage.from('chat-images').uploadBinary(path, image, fileOptions: FileOptions(contentType: ext == 'png' ? 'image/png' : 'image/jpeg'));
        }
        await _db.from('messages').insert({'conversation_id': conversationId, 'sender_id': _uid(), 'body': body.trim(), 'image_path': path});
      });

  @override
  Future<void> markRead(String conversationId) => _guard(() => _db.rpc('mark_conversation_read', params: {'p_conversation_id': conversationId}));

  @override
  Stream<int> unreadCount({required bool asSeller}) {
    if (_db.auth.currentUser == null) return Stream.value(0);
    // Realtime on messages (RLS limits it to the user's chats); recount on every change.
    return _db
        .from('messages')
        .stream(primaryKey: ['id'])
        .order('created_at', ascending: false)
        .limit(200)
        .asyncMap((_) async => asInt(await _db.rpc('unread_message_count', params: {'p_as_seller': asSeller})));
  }

  @override
  Future<String> startConversation(String sellerId, {String? productId}) =>
      _guard(() async => (await _db.rpc('start_conversation', params: {'p_seller_id': sellerId, 'p_product_id': productId})) as String);
}

class SupabaseSellerRepository implements SellerRepository {
  Future<String> _sellerId() async {
    final id = await _db.rpc('my_seller_id');
    if (id == null) throw const AppException('Set up your store first.');
    return id as String;
  }

  @override
  Future<Seller?> mySeller() => _guard(() async {
        if (_db.auth.currentUser == null) return null;
        final row = await _db.from('sellers').select().eq('owner_id', _uid()).maybeSingle();
        return row == null ? null : Seller.fromJson(row);
      });

  @override
  Stream<Seller?> watchMySeller() {
    final uid = _db.auth.currentUser?.id;
    if (uid == null) return Stream.value(null);
    return _db.from('sellers').stream(primaryKey: ['id']).eq('owner_id', uid).map((rows) => rows.isEmpty ? null : Seller.fromJson(rows.first));
  }

  @override
  Future<List<PaymentAccount>> myPaymentAccounts() => _guard(() async {
        final rows = await _db.from('seller_payment_accounts').select().eq('seller_id', await _sellerId());
        return rows.map(PaymentAccount.fromJson).toList();
      });

  @override
  Future<void> savePaymentAccount(PaymentAccount a) => _guard(() async {
        await _db.from('seller_payment_accounts').upsert(a.toRow(await _sellerId()), onConflict: 'seller_id,method');
      });

  @override
  Future<void> deletePaymentAccount(PaymentMethod method) => _guard(() async {
        await _db.from('seller_payment_accounts').delete().eq('seller_id', await _sellerId()).eq('method', method.db);
      });

  @override
  Future<List<ModerationEvent>> productHistory(String productId) => _guard(() async {
        final rows = await _db.from('product_moderation_events').select().eq('product_id', productId).order('created_at', ascending: false);
        return rows.map(ModerationEvent.fromJson).toList();
      });

  @override
  Future<Seller> saveStore(Seller s) => _guard(() async {
        final existing = await _db.from('sellers').select('id').eq('owner_id', _uid()).maybeSingle();
        final row = existing == null
            ? await _db.from('sellers').insert({...s.toEditableJson(), 'owner_id': _uid()}).select().single()
            : await _db.from('sellers').update(s.toEditableJson()).eq('id', existing['id'] as String).select().single();
        return Seller.fromJson(row);
      });

  @override
  Future<void> submitForReview() => submitApplication();

  @override
  Future<void> submitApplication() => _guard(() => _db.rpc('submit_seller_application'));

  @override
  Future<List<SellerDocument>> documents() => _guard(() async {
        final rows = await _db.from('seller_documents').select().eq('seller_id', await _sellerId()).order('created_at');
        return rows.map(SellerDocument.fromJson).toList();
      });

  @override
  Future<void> uploadDocument(DocType type, Uint8List bytes, String fileName) => _guard(() async {
        final sellerId = await _sellerId();
        final ext = fileName.contains('.') ? fileName.split('.').last.toLowerCase() : 'jpg';
        final path = '$sellerId/${type.db}-${const Uuid().v4()}.$ext';
        await _db.storage.from('seller-documents').uploadBinary(path, bytes, fileOptions: FileOptions(contentType: _mime(ext)));
        await _db.from('seller_documents').insert({'seller_id': sellerId, 'type': type.db, 'file_path': path});
      });

  @override
  Future<String> uploadImage(Uint8List bytes, String fileName, {String bucket = 'product-images'}) => _guard(() async {
        final sellerId = await _sellerId();
        final ext = fileName.contains('.') ? fileName.split('.').last.toLowerCase() : 'jpg';
        final path = '$sellerId/${const Uuid().v4()}.$ext';
        await _db.storage.from(bucket).uploadBinary(path, bytes, fileOptions: FileOptions(contentType: _mime(ext), upsert: true));
        return _db.storage.from(bucket).getPublicUrl(path);
      });

  String _mime(String ext) => switch (ext) { 'png' => 'image/png', 'webp' => 'image/webp', 'pdf' => 'application/pdf', _ => 'image/jpeg' };

  @override
  Future<SellerStats> stats(int days) => _guard(() async => SellerStats.fromJson(asMap(await _db.rpc('seller_stats', params: {'p_days': days}))));

  @override
  Future<List<Product>> myProducts({ProductStatus? status}) => _guard(() async {
        var q = _db.from('products').select(_productSelect).eq('seller_id', await _sellerId());
        if (status != null) q = q.eq('status', status.db);
        final rows = await q.order('updated_at', ascending: false);
        return rows.map(Product.fromJson).toList();
      });

  @override
  Future<Product> saveProduct(Product p, {required List<ProductVariant> variants}) => _guard(() async {
        final sellerId = await _sellerId();
        final data = {...p.toWriteJson(), 'seller_id': sellerId};
        final row = p.id.isEmpty
            ? await _db.from('products').insert(data).select().single()
            : await _db.from('products').update(data).eq('id', p.id).select().single();
        final productId = row['id'] as String;
        final keepIds = variants.where((v) => v.id.isNotEmpty).map((v) => v.id).toList();
        var del = _db.from('product_variants').delete().eq('product_id', productId);
        if (keepIds.isNotEmpty) del = del.not('id', 'in', '(${keepIds.join(',')})');
        await del;
        for (final v in variants) {
          final vd = {'product_id': productId, 'name': v.name, 'price': v.price, 'stock': v.stock, 'sku': v.sku};
          if (v.id.isEmpty) {
            await _db.from('product_variants').insert(vd);
          } else {
            await _db.from('product_variants').update(vd).eq('id', v.id);
          }
        }
        return Product.fromJson(await _db.from('products').select(_productSelect).eq('id', productId).single());
      });

  @override
  Future<void> deleteProduct(String id) => _guard(() async {
        final rows = await _db.from('products').delete().eq('id', id).select('id');
        if (rows.isEmpty) {
          await _db.from('products').update({'status': 'archived'}).eq('id', id);
          throw const AppException('Products with orders cannot be deleted, so this one was archived instead.');
        }
      });

  @override
  Future<void> updateStock(String productId, int stock) => _guard(() => _db.from('products').update({'stock': stock}).eq('id', productId));

  @override
  Future<List<Order>> orders({List<OrderStatus>? statuses}) => _guard(() async {
        var q = _db.from('orders').select(_orderSelect).eq('seller_id', await _sellerId());
        if (statuses != null && statuses.isNotEmpty) q = q.inFilter('status', statuses.map((s) => s.db).toList());
        final rows = await q.order('created_at', ascending: false).limit(200);
        return rows.map(Order.fromJson).toList();
      });

  @override
  Future<Order> order(String id) => _guard(() async => Order.fromJson(await _db.from('orders').select(_orderSelect).eq('id', id).single()));

  @override
  Future<void> updateOrderStatus(String id, OrderStatus status, {String? note, String? courier, String? tracking}) => _guard(() => _db.rpc('update_order_status', params: {
        'p_order_id': id,
        'p_status': status.db,
        'p_note': note,
        'p_courier': courier,
        'p_tracking': tracking,
      }));

  @override
  Future<List<Review>> reviews() => _guard(() async {
        final rows = await _db.from('reviews').select('*, products!inner(title, seller_id)').eq('products.seller_id', await _sellerId()).order('created_at', ascending: false).limit(100);
        return rows.map(Review.fromJson).toList();
      });

  @override
  Future<void> replyReview(String reviewId, String reply) => _guard(() => _db.rpc('reply_review', params: {'p_review_id': reviewId, 'p_reply': reply}));

  @override
  Future<List<Question>> questions() => _guard(() async {
        final rows = await _db.from('questions').select('*, products!inner(title, seller_id)').eq('products.seller_id', await _sellerId()).order('created_at', ascending: false).limit(100);
        return rows.map(Question.fromJson).toList();
      });

  @override
  Future<void> answerQuestion(String questionId, String answer) => _guard(() => _db.rpc('answer_question', params: {'p_question_id': questionId, 'p_answer': answer}));

  @override
  Future<List<Coupon>> coupons() => _guard(() async {
        final rows = await _db.from('coupons').select().eq('seller_id', await _sellerId()).order('created_at', ascending: false);
        return rows.map(Coupon.fromJson).toList();
      });

  @override
  Future<void> saveCoupon(Coupon c) => _guard(() async {
        final data = {...c.toWriteJson(), 'seller_id': await _sellerId()};
        if (c.id.isEmpty) {
          await _db.from('coupons').insert(data);
        } else {
          await _db.from('coupons').update(data).eq('id', c.id);
        }
      });

  @override
  Future<void> deleteCoupon(String id) => _guard(() => _db.from('coupons').delete().eq('id', id));

  @override
  Future<List<GroupDeal>> groupDeals() => _guard(() async {
        final rows = await _db.from('group_deals').select('*, product:products($_productSelect)').eq('seller_id', await _sellerId()).order('created_at', ascending: false);
        return rows.map(GroupDeal.fromJson).toList();
      });

  @override
  Future<List<OrderRefund>> refunds() => _guard(() async {
        final rows = await _db.from('order_refunds').select('*, order:orders(order_number, shipping_address)').eq('seller_id', await _sellerId()).order('created_at', ascending: false);
        return rows.map(OrderRefund.fromJson).toList();
      });

  @override
  Future<void> completeRefund(String refundId, String reference) => _guard(() => _db.rpc('complete_refund', params: {'p_refund_id': refundId, 'p_reference': reference}));

  @override
  Future<void> closeRefundNotReceived(String refundId, String note) => _guard(() => _db.rpc('close_refund_not_received', params: {'p_refund_id': refundId, 'p_note': note}));

  @override
  Future<void> createGroupDeal({required String productId, required int dealPrice, required int targetCount, required DateTime endsAt, int? fallbackPrice}) => _guard(() async => _db.from('group_deals').insert({
        'fallback_price': ?fallbackPrice,
        'product_id': productId,
        'seller_id': await _sellerId(),
        'deal_price': dealPrice,
        'target_count': targetCount,
        'ends_at': endsAt.toUtc().toIso8601String(),
      }));

  @override
  Future<void> cancelGroupDeal(String id) => _guard(() => _db.from('group_deals').update({'status': 'cancelled'}).eq('id', id));

  @override
  Future<List<ReturnRequest>> returns() => _guard(() async {
        final rows = await _db.from('return_requests').select('*, order:orders(order_number)').eq('seller_id', await _sellerId()).order('created_at', ascending: false);
        return rows.map(ReturnRequest.fromJson).toList();
      });

  @override
  Future<void> updateReturn(String id, ReturnStatus status) => _guard(() => _db.rpc('update_return', params: {'p_return_id': id, 'p_status': status.db}));

  @override
  Future<List<Payout>> payouts() => _guard(() async {
        final rows = await _db.from('payouts').select().eq('seller_id', await _sellerId()).order('created_at', ascending: false);
        return rows.map(Payout.fromJson).toList();
      });

  @override
  Future<List<Follower>> followers() => _guard(() async => asMapList(await _db.rpc('my_followers')).map(Follower.fromJson).toList());

  @override
  Future<List<BusinessReview>> businessReviews() => _guard(() async {
        final rows = await _db.from('business_reviews').select().eq('seller_id', await _sellerId()).order('created_at', ascending: false).limit(200);
        return rows.map(BusinessReview.fromJson).toList();
      });

  @override
  Future<void> replyBusinessReview(String reviewId, String reply) => _guard(() => _db.rpc('reply_business_review', params: {'p_review_id': reviewId, 'p_reply': reply}));

  @override
  Future<CommissionSummary> commissionSummary() => _guard(() async => CommissionSummary.fromJson(asMap(await _db.rpc('seller_commission_summary'))));

  @override
  Future<List<CommissionEntry>> commissionLedger() => _guard(() async {
        final rows = await _db.from('commission_ledger').select().eq('seller_id', await _sellerId()).order('created_at', ascending: false).limit(300);
        return rows.map(CommissionEntry.fromJson).toList();
      });

  @override
  Future<List<SellerPayment>> commissionPayments() => _guard(() async {
        final rows = await _db.from('commission_payments').select().eq('seller_id', await _sellerId()).order('created_at', ascending: false);
        return rows.map(SellerPayment.fromJson).toList();
      });

  @override
  Future<void> submitCommissionPayment({required num amount, required PaymentMethod method, required String transactionId, Uint8List? proof, String? fileName}) => _guard(() async {
        final path = proof == null ? null : await _uploadProof(proof, fileName ?? 'proof.jpg');
        await _db.rpc('submit_commission_payment', params: {'p_amount': amount, 'p_method': method.db, 'p_transaction_id': transactionId.trim(), 'p_proof_path': path});
      });

  @override
  Future<List<SellerPayment>> subscriptionPayments() => _guard(() async {
        final rows = await _db.from('subscription_payments').select().eq('seller_id', await _sellerId()).order('created_at', ascending: false);
        return rows.map(SellerPayment.fromJson).toList();
      });

  @override
  Future<void> submitSubscriptionPayment({required String planId, required PaymentMethod method, required String transactionId, Uint8List? proof, String? fileName}) => _guard(() async {
        final path = proof == null ? null : await _uploadProof(proof, fileName ?? 'proof.jpg');
        await _db.rpc('submit_subscription_payment', params: {'p_plan': planId, 'p_method': method.db, 'p_transaction_id': transactionId.trim(), 'p_proof_path': path});
      });

  @override
  Future<List<PaymentSubmission>> orderPayments(String orderId) => _guard(() async {
        final rows = await _db.from('payment_submissions').select().eq('order_id', orderId).order('created_at', ascending: false);
        return rows.map(PaymentSubmission.fromJson).toList();
      });

  @override
  Future<List<PaymentSubmission>> paymentsToVerify() => _guard(() async {
        final rows = await _db.from('payment_submissions').select('*, order:orders(order_number)').eq('seller_id', await _sellerId()).eq('status', 'submitted').order('created_at');
        return rows.map(PaymentSubmission.fromJson).toList();
      });

  @override
  Future<void> reviewOrderPayment(String submissionId, {required bool approve, String? reason}) =>
      _guard(() => _db.rpc('review_order_payment', params: {'p_submission_id': submissionId, 'p_approve': approve, 'p_reason': reason}));
}

class SupabaseAdminRepository implements AdminRepository {
  @override
  Future<AdminStats> stats(int days) => _guard(() async => AdminStats.fromJson(asMap(await _db.rpc('admin_stats', params: {'p_days': days}))));

  @override
  Future<List<Profile>> users({String? search, bool staffOnly = false}) => _guard(() async {
        var q = _db.from('profiles').select();
        if (staffOnly) q = q.neq('role', 'customer');
        if (search != null && search.trim().isNotEmpty) {
          final s = search.trim().replaceAll(',', ' ');
          q = q.or('full_name.ilike.%$s%,email.ilike.%$s%,phone.ilike.%$s%');
        }
        final rows = await q.order('created_at', ascending: false).limit(200);
        return rows.map(Profile.fromJson).toList();
      });

  @override
  Future<void> setBlocked(String userId, bool blocked) => _guard(() => _db.rpc('set_user_blocked', params: {'p_user_id': userId, 'p_blocked': blocked}));

  @override
  Future<void> setRole(String userId, AppRole role) => _guard(() => _db.rpc('set_user_role', params: {'p_user_id': userId, 'p_role': role.db}));

  @override
  Future<List<Seller>> sellers({SellerStatus? status, String? search}) => _guard(() async {
        var q = _db.from('sellers').select();
        if (status != null) q = q.eq('status', status.db);
        if (search != null && search.trim().isNotEmpty) q = q.ilike('store_name', '%${search.trim()}%');
        final rows = await q.order('updated_at', ascending: false).limit(200);
        return rows.map(Seller.fromJson).toList();
      });

  @override
  Future<List<SellerDocument>> sellerDocuments(String sellerId) => _guard(() async {
        final rows = await _db.from('seller_documents').select().eq('seller_id', sellerId).order('created_at');
        return rows.map(SellerDocument.fromJson).toList();
      });

  @override
  Future<String> documentUrl(String path) => _guard(() => _db.storage.from('seller-documents').createSignedUrl(path, 600));

  @override
  Future<void> setSellerStatus(String sellerId, SellerStatus status, {String? reason, bool? cnicVerified, bool? businessVerified}) => _guard(() => _db.rpc('set_seller_status', params: {
        'p_seller_id': sellerId,
        'p_status': status.db,
        'p_reason': reason,
        'p_cnic': cnicVerified,
        'p_business': businessVerified,
      }));

  @override
  Future<List<Product>> products({ProductStatus? status, String? search}) => _guard(() async {
        var q = _db.from('products').select(_productSelect);
        if (status != null) q = q.eq('status', status.db);
        if (search != null && search.trim().isNotEmpty) q = q.ilike('title', '%${search.trim()}%');
        final rows = await q.order('updated_at', ascending: false).limit(200);
        return rows.map(Product.fromJson).toList();
      });

  @override
  Future<void> moderateProduct(String productId, ProductStatus status, {String? reason}) =>
      _guard(() => _db.rpc('moderate_product', params: {'p_product_id': productId, 'p_status': status.db, 'p_reason': reason}));

  @override
  Future<void> restoreProduct(String productId, {String? note}) => _guard(() => _db.rpc('restore_product', params: {'p_product_id': productId, 'p_note': note}));

  @override
  Future<List<ModerationEvent>> productHistory(String productId) => _guard(() async {
        final rows = await _db.from('product_moderation_events').select().eq('product_id', productId).order('created_at', ascending: false);
        return rows.map(ModerationEvent.fromJson).toList();
      });

  @override
  Future<void> saveCategory(Category c) => _guard(() async {
        final data = {'name': c.name, 'slug': c.slug, 'icon': c.icon, 'parent_id': c.parentId, 'sort_order': c.sortOrder, 'commission_percent': c.commissionPercent, 'is_active': c.isActive};
        try {
          if (c.id.isEmpty) {
            await _db.from('categories').insert(data);
          } else {
            await _db.from('categories').update(data).eq('id', c.id);
          }
        } on PostgrestException catch (e) {
          if (e.code == '23505') {
            throw AppException(e.message.contains('slug') ? 'This slug is already used by another category.' : 'A category with this name already exists at this level.');
          }
          rethrow;
        }
      });

  @override
  Future<Map<String, dynamic>> deleteCategory(String id, {String? moveTo}) =>
      _guard(() async => asMap(await _db.rpc('delete_category', params: {'p_id': id, 'p_move_to': moveTo})));

  @override
  Future<List<Order>> orders({OrderStatus? status, PaymentStatus? paymentStatus, String? search}) => _guard(() async {
        var q = _db.from('orders').select(_orderSelect);
        if (status != null) q = q.eq('status', status.db);
        if (paymentStatus != null) q = q.eq('payment_status', paymentStatus.db);
        if (search != null && search.trim().isNotEmpty) q = q.ilike('order_number', '%${search.trim()}%');
        final rows = await q.order('created_at', ascending: false).limit(200);
        return rows.map(Order.fromJson).toList();
      });

  @override
  Future<void> updateOrderStatus(String id, OrderStatus status, {String? note}) =>
      _guard(() => _db.rpc('update_order_status', params: {'p_order_id': id, 'p_status': status.db, 'p_note': note}));

  @override
  Future<List<ReturnRequest>> returns() => _guard(() async {
        final rows = await _db.from('return_requests').select('*, order:orders(order_number)').order('created_at', ascending: false).limit(200);
        return rows.map(ReturnRequest.fromJson).toList();
      });

  @override
  Future<void> updateReturn(String id, ReturnStatus status, {int? refund}) =>
      _guard(() => _db.rpc('update_return', params: {'p_return_id': id, 'p_status': status.db, 'p_refund': refund}));

  @override
  Future<Map<String, Map<String, dynamic>>> settings() => _guard(() async {
        final rows = await _db.from('platform_settings').select();
        return {for (final r in rows) r['key'] as String: asMap(r['value'])};
      });

  @override
  Future<void> saveSetting(String key, Map<String, dynamic> value) => _guard(() async {
        await _db.from('platform_settings').upsert({'key': key, 'value': value, 'updated_by': _uid(), 'updated_at': DateTime.now().toUtc().toIso8601String()});
        await _db.rpc('log_audit', params: {'p_action': 'settings.update', 'p_entity': 'platform_settings', 'p_entity_id': key, 'p_details': value});
      });

  @override
  Future<List<Payout>> payouts() => _guard(() async {
        final rows = await _db.from('payouts').select('*, seller:sellers(store_name)').order('created_at', ascending: false).limit(200);
        return rows.map(Payout.fromJson).toList();
      });

  @override
  Future<int> createPayouts(DateTime from, DateTime to) => _guard(() async => asInt(await _db.rpc('create_payouts', params: {
        'p_period_start': from.toIso8601String().substring(0, 10),
        'p_period_end': to.toIso8601String().substring(0, 10),
      })));

  @override
  Future<void> markPayout(String id, PayoutStatus status, {String? reference}) =>
      _guard(() => _db.rpc('mark_payout', params: {'p_payout_id': id, 'p_status': status.db, 'p_reference': reference}));

  @override
  Future<List<ProductRequest>> requests() => _guard(() async {
        final rows = await _db.from('product_requests').select().order('created_at', ascending: false).limit(200);
        return rows.map(ProductRequest.fromJson).toList();
      });

  @override
  Future<void> removeRequest(String id) => _guard(() async {
        await _db.from('product_requests').update({'status': 'removed'}).eq('id', id);
        await _db.rpc('log_audit', params: {'p_action': 'request.remove', 'p_entity': 'product_requests', 'p_entity_id': id});
      });

  @override
  Future<List<GroupDeal>> groupDeals() => _guard(() async {
        final rows = await _db.from('group_deals').select('*, product:products($_productSelect)').order('created_at', ascending: false).limit(200);
        return rows.map(GroupDeal.fromJson).toList();
      });

  @override
  Future<Map<String, dynamic>> closeExpiredGroupDeals() => _guard(() async => asMap(await _db.rpc('close_expired_group_deals')));

  @override
  Future<List<OrderRefund>> refunds({bool pendingOnly = false}) => _guard(() async {
        var q = _db.from('order_refunds').select('*, order:orders(order_number, shipping_address)');
        if (pendingOnly) q = q.eq('status', 'pending');
        final rows = await q.order('created_at', ascending: false).limit(200);
        return rows.map(OrderRefund.fromJson).toList();
      });

  @override
  Future<void> completeRefund(String refundId, String reference) => _guard(() => _db.rpc('complete_refund', params: {'p_refund_id': refundId, 'p_reference': reference}));

  @override
  Future<void> cancelGroupDeal(String id) => _guard(() async {
        await _db.from('group_deals').update({'status': 'cancelled'}).eq('id', id);
        await _db.rpc('log_audit', params: {'p_action': 'group_deal.cancel', 'p_entity': 'group_deals', 'p_entity_id': id});
      });

  @override
  Future<List<Coupon>> coupons() => _guard(() async {
        final rows = await _db.from('coupons').select().isFilter('seller_id', null).order('created_at', ascending: false);
        return rows.map(Coupon.fromJson).toList();
      });

  @override
  Future<void> saveCoupon(Coupon c) => _guard(() async {
        if (c.id.isEmpty) {
          await _db.from('coupons').insert(c.toWriteJson());
        } else {
          await _db.from('coupons').update(c.toWriteJson()).eq('id', c.id);
        }
        await _db.rpc('log_audit', params: {'p_action': 'coupon.save', 'p_entity': 'coupons', 'p_entity_id': c.code});
      });

  @override
  Future<void> setCouponActive(String id, bool active) => _guard(() => _db.from('coupons').update({'is_active': active}).eq('id', id));

  @override
  Future<List<Dispute>> disputes() => _guard(() async {
        final rows = await _db.from('disputes').select().order('created_at', ascending: false).limit(200);
        return rows.map(Dispute.fromJson).toList();
      });

  @override
  Future<void> updateDispute(String id, DisputeStatus status, {String? resolution}) => _guard(() async {
        await _db.from('disputes').update({'status': status.db, 'resolution': ?resolution}).eq('id', id);
        await _db.rpc('log_audit', params: {'p_action': 'dispute.${status.db}', 'p_entity': 'disputes', 'p_entity_id': id});
      });

  @override
  Future<String> exportOrdersCsv(DateTime from, DateTime to) => _guard(() async {
        final res = await _db.functions.invoke('export-report', body: {
          'from': from.toIso8601String().substring(0, 10),
          'to': to.toIso8601String().substring(0, 10),
        });
        return (asMap(res.data)['csv'] as String?) ?? '';
      });

  @override
  Future<int> broadcast(String title, String body, String audience) =>
      _guard(() async => asInt(await _db.rpc('broadcast_notification', params: {'p_title': title, 'p_body': body, 'p_audience': audience})));

  @override
  Future<List<AuditLog>> auditLogs() => _guard(() async {
        final rows = await _db.from('audit_logs').select().order('created_at', ascending: false).limit(200);
        return rows.map(AuditLog.fromJson).toList();
      });

  @override
  Future<List<SellerCommissionRow>> commissionOverview() => _guard(() async => asMapList(await _db.rpc('admin_commission_overview')).map(SellerCommissionRow.fromJson).toList());

  @override
  Future<CommissionSummary> sellerCommission(String sellerId) =>
      _guard(() async => CommissionSummary.fromJson(asMap(await _db.rpc('seller_commission_summary', params: {'p_seller': sellerId}))));

  @override
  Future<List<CommissionEntry>> commissionLedger({String? sellerId}) => _guard(() async {
        var q = _db.from('commission_ledger').select('*, seller:sellers(store_name)');
        if (sellerId != null) q = q.eq('seller_id', sellerId);
        final rows = await q.order('created_at', ascending: false).limit(500);
        return rows.map(CommissionEntry.fromJson).toList();
      });

  @override
  Future<void> addCommissionAdjustment(String sellerId, num amount, String note) =>
      _guard(() => _db.rpc('add_commission_adjustment', params: {'p_seller': sellerId, 'p_amount': amount, 'p_note': note}));

  @override
  Future<List<SellerPayment>> commissionPayments({ReviewStatus? status}) => _guard(() async {
        var q = _db.from('commission_payments').select('*, seller:sellers(store_name)');
        if (status != null) q = q.eq('status', status.db);
        final rows = await q.order('created_at', ascending: false).limit(300);
        return rows.map(SellerPayment.fromJson).toList();
      });

  @override
  Future<void> reviewCommissionPayment(String id, {required bool approve, String? reason}) =>
      _guard(() => _db.rpc('review_commission_payment', params: {'p_payment_id': id, 'p_approve': approve, 'p_reason': reason}));

  @override
  Future<List<SellerPayment>> subscriptionPayments({ReviewStatus? status}) => _guard(() async {
        var q = _db.from('subscription_payments').select('*, seller:sellers(store_name)');
        if (status != null) q = q.eq('status', status.db);
        final rows = await q.order('created_at', ascending: false).limit(300);
        return rows.map(SellerPayment.fromJson).toList();
      });

  @override
  Future<void> reviewSubscriptionPayment(String id, {required bool approve, String? reason}) =>
      _guard(() => _db.rpc('review_subscription_payment', params: {'p_payment_id': id, 'p_approve': approve, 'p_reason': reason}));

  @override
  Future<List<PaymentSubmission>> orderPaymentSubmissions({ReviewStatus? status}) => _guard(() async {
        var q = _db.from('payment_submissions').select('*, order:orders(order_number), seller:sellers(store_name)');
        if (status != null) q = q.eq('status', status.db);
        final rows = await q.order('created_at', ascending: false).limit(300);
        return rows.map(PaymentSubmission.fromJson).toList();
      });

  @override
  Future<void> reviewOrderPayment(String id, {required bool approve, String? reason}) =>
      _guard(() => _db.rpc('review_order_payment', params: {'p_submission_id': id, 'p_approve': approve, 'p_reason': reason}));

  @override
  Future<void> setRestriction(String sellerId, {required bool restricted, String? reason}) =>
      _guard(() => _db.rpc('set_seller_restriction', params: {'p_seller': sellerId, 'p_restricted': restricted, 'p_reason': reason}));

  @override
  Future<void> setWalletStatus(String sellerId, String method, String status, {String? reason}) =>
      _guard(() => _db.rpc('set_wallet_status', params: {'p_seller': sellerId, 'p_method': method, 'p_status': status, 'p_reason': reason}));

  @override
  Future<List<PaymentAccount>> sellerPaymentAccounts(String sellerId) => _guard(() async {
        final rows = await _db.from('seller_payment_accounts').select().eq('seller_id', sellerId);
        return rows.map(PaymentAccount.fromJson).toList();
      });

  @override
  Future<Map<String, dynamic>> enforcePolicy() => _guard(() async => asMap(await _db.rpc('enforce_commission_policy')));

  @override
  Future<List<Review>> productReviews() => _guard(() async {
        final rows = await _db.from('reviews').select('*, products(title)').order('created_at', ascending: false).limit(300);
        return rows.map(Review.fromJson).toList();
      });

  @override
  Future<List<BusinessReview>> allBusinessReviews() => _guard(() async {
        final rows = await _db.from('business_reviews').select('*, seller:sellers(store_name)').order('created_at', ascending: false).limit(300);
        return rows.map(BusinessReview.fromJson).toList();
      });

  @override
  Future<void> setReviewHidden(String kind, String id, bool hidden) => _guard(() => _db.rpc('set_review_hidden', params: {'p_kind': kind, 'p_id': id, 'p_hidden': hidden}));
}


/// Uploads a payment proof into the caller's own folder of the private payment-proofs bucket.
Future<String> _uploadProof(Uint8List bytes, String fileName) async {
  final ext = fileName.contains('.') ? fileName.split('.').last.toLowerCase() : 'jpg';
  final path = '${_uid()}/${const Uuid().v4()}.$ext';
  await _db.storage.from('payment-proofs').uploadBinary(path, bytes,
      fileOptions: FileOptions(contentType: switch (ext) { 'png' => 'image/png', 'pdf' => 'application/pdf', 'webp' => 'image/webp', _ => 'image/jpeg' }));
  return path;
}

class SupabaseFileRepository implements FileRepository {
  @override
  Future<String> signedUrl(String bucket, String path, {int seconds = 600}) => _guard(() => _db.storage.from(bucket).createSignedUrl(path, seconds));
}
