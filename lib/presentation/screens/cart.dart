import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:shopsphere_core/shopsphere_core.dart';

import 'package:shopsphere_customer/application/state.dart';

/// Smart Basket result for the current cart (recomputed when the cart changes).
final smartBasketProvider = FutureProvider.autoDispose<SmartBasketResult?>((ref) async {
  final cart = ref.watch(cartProvider);
  if (cart.isEmpty) return null;
  final candidates = await ref.watch(backendProvider).catalog.basketCandidates(cart.map((i) => i.product.id).toSet().toList());
  return computeSmartBasket(cart, candidates);
});

class CartScreen extends ConsumerWidget {
  const CartScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cart = ref.watch(cartProvider);
    final t = Theme.of(context).textTheme;
    if (cart.isEmpty) {
      return Scaffold(
        appBar: AppBar(title: const Text('My Cart')),
        body: EmptyState(icon: Icons.shopping_cart_outlined, title: 'Your cart is empty', message: 'Browse products and add what you like.', actionLabel: 'Start shopping', onAction: () => context.go('/home')),
      );
    }
    final bySeller = <String, List<CartItem>>{};
    for (final i in cart) {
      bySeller.putIfAbsent(i.product.sellerId, () => []).add(i);
    }
    var subtotal = 0;
    var delivery = 0;
    for (final items in bySeller.values) {
      final s = items.fold(0, (a, i) => a + i.lineTotal);
      subtotal += s;
      final seller = items.first.product.seller;
      delivery += deliveryFor(s, seller?.shippingFee ?? 0, seller?.freeShippingThreshold);
    }
    final count = cart.fold(0, (a, i) => a + i.quantity);
    return Scaffold(
      appBar: AppBar(title: Text('My Cart ($count)'), actions: [
        IconButton(
          tooltip: 'Clear cart',
          icon: const Icon(Icons.delete_sweep_outlined),
          onPressed: () async {
            final ok = await showConfirmSheet(context, title: 'Remove all items?', confirmLabel: 'Clear cart', destructive: true);
            if (ok != null) ref.read(cartProvider.notifier).clear();
          },
        ),
      ]),
      body: ResponsiveCenter(
        child: ListView(padding: const EdgeInsets.all(16), children: [
          const _SmartBasketCard(),
          for (final entry in bySeller.entries) ...[
            const SizedBox(height: 12),
            _SellerGroup(items: entry.value),
          ],
          const SizedBox(height: 12),
          AppCard(
            child: Column(children: [
              _line(t, 'Subtotal ($count items)', formatPkr(subtotal)),
              const SizedBox(height: 8),
              _line(t, 'Delivery (${bySeller.length} ${bySeller.length == 1 ? 'seller' : 'sellers'})', delivery == 0 ? 'Free' : formatPkr(delivery)),
              const Divider(height: 22),
              _line(t, 'Estimated total', formatPkr(subtotal + delivery), bold: true),
              const SizedBox(height: 6),
              Text('Coupons are applied at checkout. Final prices are confirmed by the seller\'s current stock.', style: t.bodySmall),
            ]),
          ),
        ]),
      ),
      bottomNavigationBar: Container(
        decoration: const BoxDecoration(color: Colors.white, border: Border(top: BorderSide(color: AppColors.divider))),
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
        child: Row(children: [
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
              Text('Total', style: t.bodySmall),
              Text(formatPkr(subtotal + delivery), style: t.titleLarge!.copyWith(fontFamily: null)),
            ]),
          ),
          AppButton(
            label: 'Checkout',
            icon: Icons.arrow_forward_rounded,
            onPressed: () {
              if (!requireSignIn(context, ref, reason: 'check out')) return;
              context.push('/checkout');
            },
          ),
        ]),
      ),
    );
  }

  Widget _line(TextTheme t, String a, String b, {bool bold = false}) => Row(children: [
        Expanded(child: Text(a, style: bold ? t.titleSmall : t.bodyMedium!.copyWith(color: AppColors.textSecondary))),
        Text(b, style: bold ? t.titleMedium : t.bodyMedium),
      ]);
}

class _SellerGroup extends ConsumerWidget {
  const _SellerGroup({required this.items});
  final List<CartItem> items;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final seller = items.first.product.seller;
    final sub = items.fold(0, (a, i) => a + i.lineTotal);
    final fee = deliveryFor(sub, seller?.shippingFee ?? 0, seller?.freeShippingThreshold);
    return AppCard(
      child: Column(children: [
        Row(children: [
          const Icon(Icons.storefront_outlined, size: 18, color: AppColors.textSecondary),
          const SizedBox(width: 6),
          Expanded(child: Text('${seller?.storeName ?? 'Seller'} · ${seller?.city ?? ''}', maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13))),
          Text(fee == 0 ? 'Free delivery' : '+ ${formatPkr(fee)}', style: Theme.of(context).textTheme.bodySmall),
        ]),
        const Divider(height: 20),
        for (final i in items)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              InkWell(onTap: () => context.push('/product/${i.product.id}'), child: SizedBox(width: 72, height: 72, child: ProductImage(url: i.product.imageUrl, radius: 12, iconSize: 28))),
              const SizedBox(width: 12),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Expanded(child: Text(i.product.title, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13))),
                    InkWell(onTap: () => ref.read(cartProvider.notifier).remove(i.key), child: const Padding(padding: EdgeInsets.all(2), child: Icon(Icons.close_rounded, size: 18, color: AppColors.textSecondary))),
                  ]),
                  if (i.variant != null) Text(i.variant!.name, style: Theme.of(context).textTheme.bodySmall),
                  const SizedBox(height: 6),
                  Row(children: [
                    Expanded(child: Text(formatPkr(i.unitPrice), style: const TextStyle(fontWeight: FontWeight.w700, color: AppColors.navy))),
                    QuantityStepper(value: i.quantity, max: i.maxQuantity < 1 ? 1 : i.maxQuantity, onChanged: (q) => ref.read(cartProvider.notifier).setQuantity(i.key, q)),
                  ]),
                ]),
              ),
            ]),
          ),
      ]),
    );
  }
}

class _SmartBasketCard extends ConsumerStatefulWidget {
  const _SmartBasketCard();
  @override
  ConsumerState<_SmartBasketCard> createState() => _SmartBasketCardState();
}

class _SmartBasketCardState extends ConsumerState<_SmartBasketCard> {
  bool _applying = false;

  Future<void> _apply(SmartBasketResult r) async {
    setState(() => _applying = true);
    try {
      final ids = r.best.choices.where((c) => c.isSwitch).map((c) => c.candidate.productId).toList();
      final products = await ref.read(backendProvider).catalog.products(ProductQuery(ids: ids, limit: ids.length));
      ref.read(cartProvider.notifier).applyPlan(r.best, {for (final p in products) p.id: p});
      if (mounted) showAppSnack(context, 'Smart Basket applied. You save ${formatPkr(r.savings)}.');
    } catch (e) {
      if (mounted) showAppSnack(context, friendlyError(e), error: true);
    }
    if (mounted) setState(() => _applying = false);
  }

  @override
  Widget build(BuildContext context) {
    final value = ref.watch(smartBasketProvider);
    final t = Theme.of(context).textTheme;
    final r = value.value;
    final header = Row(children: [
      const IconBox(Icons.shopping_basket_outlined, background: Colors.white),
      const SizedBox(width: 12),
      Expanded(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('Smart Basket', style: t.titleSmall),
          Text(
            value.isLoading
                ? 'Checking every seller for a cheaper total…'
                : r == null || !r.hasSavings
                    ? 'Your cart already has the best total, delivery included.'
                    : 'Same items from ${r.best.sellerCount} ${r.best.sellerCount == 1 ? 'seller' : 'sellers'}, delivery included',
            style: t.bodySmall,
          ),
        ]),
      ),
      if (value.isLoading) const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2)),
    ]);
    if (r == null || !r.hasSavings) return AppCard(tinted: true, child: header);
    return AppCard(
      tinted: true,
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        header,
        const Divider(height: 22, color: Color(0xFFD6E1F7)),
        for (final c in r.best.choices.where((c) => c.isSwitch))
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 3),
            child: Row(children: [
              Expanded(child: Text('${c.cartItem.product.title} from ${c.candidate.sellerName}', maxLines: 1, overflow: TextOverflow.ellipsis, style: t.bodySmall!.copyWith(color: AppColors.text))),
              Text(formatPkr(c.lineTotal), style: t.bodySmall!.copyWith(fontWeight: FontWeight.w600, color: AppColors.text)),
            ]),
          ),
        const SizedBox(height: 6),
        Text('Now ${formatPkr(r.current.total)} → ${formatPkr(r.best.total)}', style: t.bodySmall),
        const SizedBox(height: 10),
        Row(children: [
          Expanded(child: Text.rich(TextSpan(style: t.bodyMedium, children: [const TextSpan(text: 'You save '), TextSpan(text: formatPkr(r.savings), style: const TextStyle(color: AppColors.success, fontWeight: FontWeight.w700))]))),
          AppButton(label: 'Apply', compact: true, loading: _applying, onPressed: () => _apply(r)),
        ]),
      ]),
    );
  }
}
