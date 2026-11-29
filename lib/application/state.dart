import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shopsphere_core/shopsphere_core.dart';

/// Loaded once in main() so the first frame knows where to start.
final prefsProvider = Provider<SharedPreferences>((ref) => throw UnimplementedError());

Backend _b(Ref ref) => ref.watch(backendProvider);
bool _signedIn(Ref ref) => ref.watch(authStateProvider).value != null;

// ---------- Catalogue ----------
/// Live: categories an admin adds, edits or deletes update here straight away.
final categoriesProvider = activeCategoriesProvider;
final productsProvider = FutureProvider.autoDispose.family<List<Product>, ProductQuery>((ref, q) => _b(ref).catalog.products(q));
final productProvider = FutureProvider.autoDispose.family<Product, String>((ref, id) => _b(ref).catalog.product(id));
final priceHistoryProvider = FutureProvider.autoDispose.family<List<PricePoint>, String>((ref, id) => _b(ref).catalog.priceHistory(id));
final reviewsProvider = FutureProvider.autoDispose.family<List<Review>, String>((ref, id) => _b(ref).catalog.reviews(id));
final questionsProvider = FutureProvider.autoDispose.family<List<Question>, String>((ref, id) => _b(ref).catalog.questions(id));
final sameItemProvider = FutureProvider.autoDispose.family<List<Product>, Product>((ref, p) => _b(ref).catalog.sameItemOffers(p));
final sellerProvider = FutureProvider.autoDispose.family<Seller, String>((ref, id) => _b(ref).catalog.seller(id));
final sellersProvider = FutureProvider.autoDispose.family<List<Seller>, String?>((ref, city) => _b(ref).catalog.sellers(city: city));
final groupDealsProvider = FutureProvider.autoDispose.family<List<GroupDeal>, String?>((ref, productId) async {
  // settle anything that has expired first, so counts and statuses are current (idempotent, best effort)
  if (_signedIn(ref)) {
    try {
      await _b(ref).catalog.closeExpiredGroupDeals();
    } catch (_) {}
  }
  return _b(ref).catalog.groupDeals(productId: productId);
});

/// Deals the customer joined, in any status (shows the result of closed deals).
final myJoinedDealsProvider = FutureProvider.autoDispose<List<GroupDeal>>((ref) async {
  final mine = await ref.watch(myDealsProvider.future);
  return _b(ref).catalog.groupDealsByIds(mine.keys);
});

/// Alternative-price offers after unsuccessful deals (customer must accept).
final myDealOffersProvider = FutureProvider.autoDispose<List<GroupDealOffer>>((ref) => _signedIn(ref) ? _b(ref).catalog.myGroupDealOffers() : Future.value(<GroupDealOffer>[]));

final orderRefundProvider = FutureProvider.autoDispose.family<OrderRefund?, String>((ref, orderId) => _b(ref).orders.refundForOrder(orderId));
/// dealId → 'joined' | 'ordered' | 'confirmed'
final myDealsProvider = FutureProvider.autoDispose<Map<String, String>>((ref) => _signedIn(ref) ? _b(ref).catalog.myGroupDealMemberships() : Future.value(<String, String>{}));

/// The customer's own review of a product (to show View / Edit instead of Write).
final myReviewProvider = FutureProvider.autoDispose.family<Review?, String>((ref, productId) => _signedIn(ref) ? _b(ref).catalog.myReview(productId) : Future.value(null));

// ---------- Account ----------
final addressesProvider = FutureProvider.autoDispose<List<Address>>((ref) => _signedIn(ref) ? _b(ref).customer.addresses() : Future.value(const <Address>[]));
final myOrdersProvider = FutureProvider.autoDispose<List<Order>>((ref) => _signedIn(ref) ? _b(ref).orders.myOrders() : Future.value(const <Order>[]));
final orderProvider = FutureProvider.autoDispose.family<Order, String>((ref, id) => _b(ref).orders.order(id));
final checkoutOrdersProvider = FutureProvider.autoDispose.family<List<Order>, String>((ref, id) => _b(ref).orders.ordersForCheckout(id));
final myReturnsProvider = FutureProvider.autoDispose<List<ReturnRequest>>((ref) => _b(ref).orders.myReturns());
final myRequestsProvider = FutureProvider.autoDispose<List<ProductRequest>>((ref) => _b(ref).requests.myRequests());
final offersProvider = FutureProvider.autoDispose.family<List<Offer>, String>((ref, id) => _b(ref).requests.offersFor(id));
final savedSearchesProvider = FutureProvider.autoDispose<List<SavedSearch>>((ref) => _signedIn(ref) ? _b(ref).customer.savedSearches() : Future.value(const <SavedSearch>[]));
final giftListsProvider = FutureProvider.autoDispose<List<GiftList>>((ref) => _b(ref).customer.giftLists());
final priceAlertsProvider = FutureProvider.autoDispose<List<PriceAlert>>((ref) => _b(ref).customer.priceAlerts());
final loyaltyProvider = FutureProvider.autoDispose<List<LoyaltyEntry>>((ref) => _b(ref).customer.loyalty());
final referralCountProvider = FutureProvider.autoDispose<int>((ref) => _b(ref).customer.referralCount());
final followedProvider = FutureProvider.autoDispose<Set<String>>((ref) => _signedIn(ref) ? _b(ref).customer.followedSellerIds() : Future.value(<String>{}));
final onlinePaymentsProvider = FutureProvider.autoDispose<bool>((ref) => _b(ref).orders.onlinePaymentsEnabled());
final unreadCountProvider = unreadNotificationsProvider;

// ---------- Wishlist ----------
class WishlistNotifier extends AsyncNotifier<Set<String>> {
  @override
  Future<Set<String>> build() async {
    if (ref.watch(authStateProvider).value == null) return <String>{};
    return ref.watch(backendProvider).customer.wishlistIds();
  }

  Future<void> toggle(String productId) async {
    final current = {...(state.value ?? <String>{})};
    final add = !current.contains(productId);
    add ? current.add(productId) : current.remove(productId);
    state = AsyncData(current);
    try {
      await ref.read(backendProvider).customer.setWishlisted(productId, add);
    } catch (e) {
      add ? current.remove(productId) : current.add(productId);
      state = AsyncData({...current});
      rethrow;
    }
  }
}

final wishlistProvider = AsyncNotifierProvider<WishlistNotifier, Set<String>>(WishlistNotifier.new);

// ---------- Cart (kept on the device; prices are re-checked by the server at checkout) ----------
class CartNotifier extends Notifier<List<CartItem>> {
  static const _key = 'cart_v1';
  @override
  List<CartItem> build() {
    final raw = ref.read(prefsProvider).getString(_key);
    if (raw == null) return const [];
    try {
      return (jsonDecode(raw) as List).map((e) => CartItem.fromJson(Map<String, dynamic>.from(e as Map))).toList();
    } catch (_) {
      return const [];
    }
  }

  void _set(List<CartItem> items) {
    state = items;
    ref.read(prefsProvider).setString(_key, jsonEncode(items.map((i) => i.toJson()).toList()));
  }

  /// Returns a message if the item could not be added.
  String? add(Product p, {ProductVariant? variant, int quantity = 1}) {
    final max = variant?.stock ?? p.stock;
    if (max <= 0) return 'This item is out of stock';
    final items = [...state];
    final key = '${p.id}:${variant?.id ?? ''}';
    final i = items.indexWhere((e) => e.key == key);
    if (i >= 0) {
      final next = (items[i].quantity + quantity).clamp(1, max);
      items[i] = items[i].copyWith(quantity: next);
    } else {
      items.add(CartItem(product: p, variant: variant, quantity: quantity.clamp(1, max)));
    }
    _set(items);
    return null;
  }

  void setQuantity(String key, int q) => _set([for (final i in state) if (i.key == key) i.copyWith(quantity: q.clamp(1, i.maxQuantity < 1 ? 1 : i.maxQuantity)) else i]);
  void remove(String key) => _set(state.where((i) => i.key != key).toList());
  void clear() => _set(const []);

  /// Applies a Smart Basket plan: swaps items to the chosen listings.
  void applyPlan(BasketPlan plan, Map<String, Product> products) {
    _set([
      for (final c in plan.choices)
        if (c.isSwitch && products[c.candidate.productId] != null)
          CartItem(product: products[c.candidate.productId]!, quantity: c.cartItem.quantity)
        else
          c.cartItem,
    ]);
  }
}

final cartProvider = NotifierProvider<CartNotifier, List<CartItem>>(CartNotifier.new);
final cartCountProvider = Provider<int>((ref) => ref.watch(cartProvider).fold(0, (a, i) => a + i.quantity));

// ---------- Small persisted lists ----------
class StringListNotifier extends Notifier<List<String>> {
  StringListNotifier(this.key, this.max);
  final String key;
  final int max;
  @override
  List<String> build() => ref.read(prefsProvider).getStringList(key) ?? const [];
  void push(String v) {
    final next = [v, ...state.where((e) => e != v)].take(max).toList();
    state = next;
    ref.read(prefsProvider).setStringList(key, next);
  }

  void remove(String v) {
    state = state.where((e) => e != v).toList();
    ref.read(prefsProvider).setStringList(key, state);
  }

  void clear() {
    state = const [];
    ref.read(prefsProvider).remove(key);
  }
}

final recentSearchesProvider = NotifierProvider<StringListNotifier, List<String>>(() => StringListNotifier('recent_searches', 8));
final recentlyViewedProvider = NotifierProvider<StringListNotifier, List<String>>(() => StringListNotifier('recently_viewed', 12));
final compareProvider = NotifierProvider<StringListNotifier, List<String>>(() => StringListNotifier('compare_ids', 3));

// ---------- Helpers ----------
/// Sends guests to the welcome screen. Returns true when the user is signed in.
bool requireSignIn(BuildContext context, WidgetRef ref, {String reason = 'continue'}) {
  if (ref.read(authStateProvider).value != null) return true;
  showAppSnack(context, 'Sign in to $reason');
  context.push('/welcome');
  return false;
}

Future<void> toggleWishlist(BuildContext context, WidgetRef ref, String productId) async {
  if (!requireSignIn(context, ref, reason: 'save items to your wishlist')) return;
  await runAction(context, () => ref.read(wishlistProvider.notifier).toggle(productId));
}

/// Items bought with "Buy now" (a product page or a group deal). They are checked out on their own and the
/// cart is left as it is.
class BuyNowNotifier extends Notifier<List<CartItem>> {
  @override
  List<CartItem> build() => const [];
  void set(List<CartItem> items) => state = items;
  void setQuantity(String key, int q) => state = [for (final i in state) if (i.key == key) i.copyWith(quantity: q.clamp(1, i.maxQuantity < 1 ? 1 : i.maxQuantity)) else i];
  void clear() => state = const [];
}

final buyNowProvider = NotifierProvider<BuyNowNotifier, List<CartItem>>(BuyNowNotifier.new);

/// Validates stock and opens checkout for one item only. Returns an error message when it cannot.
String? buyNow(BuildContext context, WidgetRef ref, Product p, {ProductVariant? variant, int quantity = 1, String? groupDealId, int? groupPrice}) {
  final err = prepareBuyNow(ref, p, variant: variant, quantity: quantity, groupDealId: groupDealId, groupPrice: groupPrice);
  if (err == null) context.push('/checkout?buy=1');
  return err;
}

/// Puts one item in the "Buy now" checkout without opening it. Returns an error message when it cannot.
String? prepareBuyNow(WidgetRef ref, Product p, {ProductVariant? variant, int quantity = 1, String? groupDealId, int? groupPrice}) {
  if (p.variants.isNotEmpty && variant == null) return 'Choose an option first';
  final max = variant?.stock ?? p.stock;
  if (max <= 0) return 'This item is out of stock';
  ref.read(buyNowProvider.notifier).set([CartItem(product: p, variant: variant, quantity: quantity.clamp(1, max), groupDealId: groupDealId, groupPrice: groupPrice)]);
  return null;
}

void addToCart(BuildContext context, WidgetRef ref, Product p, {ProductVariant? variant, int quantity = 1}) {
  final error = ref.read(cartProvider.notifier).add(p, variant: variant, quantity: quantity);
  if (error != null) {
    showAppSnack(context, error, error: true);
  } else {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(
        content: const Text('Added to cart'),
        action: SnackBarAction(label: 'View cart', textColor: Colors.white, onPressed: () => context.go('/cart')),
      ));
  }
}
