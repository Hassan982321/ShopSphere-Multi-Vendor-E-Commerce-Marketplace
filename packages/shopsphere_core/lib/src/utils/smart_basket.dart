import '../models/models.dart';

/// One line in a Smart Basket plan: which listing to buy for a cart item.
class BasketChoice {
  const BasketChoice({required this.cartItem, required this.candidate});
  final CartItem cartItem;
  final BasketCandidate candidate;
  int get lineTotal => candidate.price * cartItem.quantity;
  bool get isSwitch => candidate.productId != cartItem.product.id;
}

class BasketPlan {
  const BasketPlan({required this.choices, required this.itemsTotal, required this.deliveryTotal});
  final List<BasketChoice> choices;
  final int itemsTotal;
  final int deliveryTotal;
  int get total => itemsTotal + deliveryTotal;
  int get sellerCount => choices.map((c) => c.candidate.sellerId).toSet().length;
}

class SmartBasketResult {
  const SmartBasketResult({required this.current, required this.best});
  final BasketPlan current;
  final BasketPlan best;
  int get savings => current.total - best.total;
  bool get hasSavings => savings > 0;
}

/// Delivery for one seller: their fee, or free above their free-delivery threshold.
int deliveryFor(int subtotal, int fee, int? freeThreshold) => (freeThreshold != null && subtotal >= freeThreshold) ? 0 : fee;

BasketPlan _plan(List<BasketChoice> choices) {
  final bySeller = <String, List<BasketChoice>>{};
  for (final c in choices) {
    bySeller.putIfAbsent(c.candidate.sellerId, () => []).add(c);
  }
  var items = 0;
  var delivery = 0;
  for (final group in bySeller.values) {
    final sub = group.fold(0, (a, c) => a + c.lineTotal);
    items += sub;
    delivery += deliveryFor(sub, group.first.candidate.shippingFee, group.first.candidate.freeShippingThreshold);
  }
  return BasketPlan(choices: choices, itemsTotal: items, deliveryTotal: delivery);
}

/// Finds the cheapest way to buy every cart item across sellers, counting each seller's delivery fee once.
/// Items with variants keep their chosen listing (a variant belongs to one seller).
/// Exhaustive search for small carts; for very large search spaces it falls back to a greedy pass.
SmartBasketResult computeSmartBasket(List<CartItem> cart, List<BasketCandidate> candidates) {
  BasketCandidate self(CartItem i) => BasketCandidate(
        sourceProductId: i.product.id,
        productId: i.product.id,
        sellerId: i.product.sellerId,
        sellerName: i.product.seller?.storeName ?? '',
        sellerCity: i.product.seller?.city ?? '',
        price: i.unitPrice,
        stock: i.maxQuantity,
        shippingFee: i.product.seller?.shippingFee ?? 0,
        freeShippingThreshold: i.product.seller?.freeShippingThreshold,
      );

  final options = <List<BasketCandidate>>[];
  for (final item in cart) {
    final own = candidates.where((c) => c.productId == item.product.id).firstOrNull;
    final base = own == null ? self(item) : BasketCandidate(sourceProductId: own.sourceProductId, productId: own.productId, sellerId: own.sellerId, sellerName: own.sellerName, sellerCity: own.sellerCity, price: item.unitPrice, stock: own.stock, shippingFee: own.shippingFee, freeShippingThreshold: own.freeShippingThreshold);
    if (item.variant != null) {
      options.add([base]);
      continue;
    }
    final alts = candidates.where((c) => c.sourceProductId == item.product.id && c.productId != item.product.id && c.stock >= item.quantity).toList()
      ..sort((a, b) => a.price.compareTo(b.price));
    options.add([base, ...alts.take(5)]);
  }

  final current = _plan([for (var i = 0; i < cart.length; i++) BasketChoice(cartItem: cart[i], candidate: options[i].first)]);
  final space = options.fold<int>(1, (a, o) => a * o.length);

  BasketPlan best = current;
  if (space <= 20000) {
    final idx = List<int>.filled(cart.length, 0);
    while (true) {
      final plan = _plan([for (var i = 0; i < cart.length; i++) BasketChoice(cartItem: cart[i], candidate: options[i][idx[i]])]);
      if (plan.total < best.total || (plan.total == best.total && plan.sellerCount < best.sellerCount)) best = plan;
      var k = cart.length - 1;
      while (k >= 0 && idx[k] == options[k].length - 1) {
        idx[k] = 0;
        k--;
      }
      if (k < 0) break;
      idx[k]++;
    }
  } else {
    final choices = [for (var i = 0; i < cart.length; i++) BasketChoice(cartItem: cart[i], candidate: options[i].first)];
    for (var i = 0; i < cart.length; i++) {
      for (final opt in options[i]) {
        final trial = [...choices]..[i] = BasketChoice(cartItem: cart[i], candidate: opt);
        if (_plan(trial).total < _plan(choices).total) choices[i] = trial[i];
      }
    }
    best = _plan(choices);
  }
  return SmartBasketResult(current: current, best: best);
}
