import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:shopsphere_core/shopsphere_core.dart';

import 'package:shopsphere_customer/application/state.dart';
import 'package:shopsphere_customer/presentation/widgets/widgets.dart';

class ProductDetailsScreen extends ConsumerStatefulWidget {
  const ProductDetailsScreen({super.key, required this.id});
  final String id;
  @override
  ConsumerState<ProductDetailsScreen> createState() => _ProductDetailsScreenState();
}

class _ProductDetailsScreenState extends ConsumerState<ProductDetailsScreen> {
  ProductVariant? _variant;
  int _qty = 1;
  int _image = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => ref.read(recentlyViewedProvider.notifier).push(widget.id));
  }

  @override
  Widget build(BuildContext context) {
    final value = ref.watch(productProvider(widget.id));
    return value.when(
      loading: () => Scaffold(appBar: AppBar(), body: const LoadingList(count: 4, itemHeight: 120)),
      error: (e, _) => Scaffold(appBar: AppBar(), body: ErrorState(error: e, onRetry: () => ref.invalidate(productProvider(widget.id)))),
      data: (p) {
        if (_variant == null && p.variants.isNotEmpty) _variant = p.variants.firstWhere((v) => v.stock > 0, orElse: () => p.variants.first);
        final price = _variant?.price ?? p.price;
        final stock = _variant?.stock ?? p.stock;
        return Scaffold(
          body: CustomScrollView(slivers: [
            SliverToBoxAdapter(child: _Gallery(product: p, index: _image, onChanged: (i) => setState(() => _image = i))),
            SliverToBoxAdapter(child: _details(context, p, price, stock)),
          ]),
          bottomNavigationBar: _BottomBar(
            enabled: stock > 0,
            onAdd: () => addToCart(context, ref, p, variant: _variant, quantity: _qty),
            onBuy: () {
              if (!requireSignIn(context, ref, reason: 'buy this item')) return;
              final err = buyNow(context, ref, p, variant: _variant, quantity: _qty);
              if (err != null) showAppSnack(context, err, error: true);
            },
            onNotify: () async {
              if (!requireSignIn(context, ref, reason: 'get stock alerts')) return;
              await runAction(context, () => ref.read(backendProvider).customer.setStockAlert(p.id), success: 'We will notify you when it is back');
            },
          ),
        );
      },
    );
  }

  Widget _details(BuildContext context, Product p, int price, int stock) {
    final t = Theme.of(context).textTheme;
    final seller = p.seller;
    final wholesale = p.isWholesale && p.wholesalePrice != null;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        if (seller != null)
          InkWell(
            onTap: () => context.push('/store/${seller.id}'),
            child: Row(children: [
              Flexible(child: Text('${seller.storeName} · ${seller.city}', maxLines: 1, overflow: TextOverflow.ellipsis, style: t.bodySmall)),
              if (seller.isVerified) const Padding(padding: EdgeInsets.only(left: 4), child: Icon(Icons.verified_rounded, size: 14, color: AppColors.primary)),
            ]),
          ),
        const SizedBox(height: 4),
        Text(p.title, style: t.headlineSmall!.copyWith(fontSize: 19)),
        const SizedBox(height: 6),
        Wrap(crossAxisAlignment: WrapCrossAlignment.center, spacing: 4, runSpacing: 4, children: [
          RatingRow(rating: p.rating, count: p.reviewCount, size: 12),
          Text('· ${formatCount(p.soldCount)} sold', style: t.bodySmall),
          if (p.condition != ProductCondition.brandNew) AppBadge(p.condition.label, tone: Tone.neutral),
        ]),
        const SizedBox(height: 10),
        PriceText(price: price, compareAt: p.compareAtPrice, size: 21, showBadge: true),
        const SizedBox(height: 4),
        Text(stock == 0 ? 'Out of stock' : stock <= 3 ? 'Only $stock left' : 'In stock', style: t.bodySmall!.copyWith(color: stock == 0 ? AppColors.error : stock <= 3 ? AppColors.warningInk : AppColors.success, fontWeight: FontWeight.w600)),
        if (wholesale) ...[
          const SizedBox(height: 10),
          AppCard(
            tinted: true,
            child: Row(children: [
              const Icon(Icons.inventory_2_outlined, color: AppColors.primary),
              const SizedBox(width: 10),
              Expanded(child: Text('Bulk price ${formatPkr(p.wholesalePrice!)} each for ${p.wholesaleMinQty ?? 2}+ units (applied at checkout)', style: t.bodySmall!.copyWith(color: AppColors.text))),
            ]),
          ),
        ],
        if (p.variants.isNotEmpty) ...[
          const SizedBox(height: 18),
          Text('Options', style: t.titleSmall),
          const SizedBox(height: 8),
          Wrap(spacing: 8, runSpacing: 8, children: [
            for (final v in p.variants)
              ChoiceChip(
                label: Text(v.stock == 0 ? '${v.name} (sold out)' : v.name),
                selected: _variant?.id == v.id,
                onSelected: v.stock == 0 ? null : (_) => setState(() {
                  _variant = v;
                  _qty = 1;
                }),
              ),
          ]),
        ],
        if (stock > 0) ...[
          const SizedBox(height: 16),
          Row(children: [
            Text('Quantity', style: t.titleSmall),
            const Spacer(),
            QuantityStepper(value: _qty.clamp(1, stock), max: stock, onChanged: (v) => setState(() => _qty = v)),
          ]),
        ],
        const SizedBox(height: 16),
        _PriceHistory(product: p, price: price),
        const SizedBox(height: 12),
        if (seller != null) TrustPassportCard(seller: seller, product: p, onTap: () => context.push('/store/${seller.id}')),
        const SizedBox(height: 12),
        _SellerAndOffers(product: p),
        _GroupDealForProduct(productId: p.id),
        const SizedBox(height: 16),
        Text('Description', style: t.titleSmall),
        const SizedBox(height: 6),
        Text(p.description.isEmpty ? 'No description provided.' : p.description, style: t.bodyMedium),
        if (p.attributes.isNotEmpty || p.brand != null || p.warrantyMonths > 0) ...[
          const SizedBox(height: 16),
          Text('Specifications', style: t.titleSmall),
          const SizedBox(height: 8),
          AppCard(
            flat: true,
            child: Column(children: [
              for (final e in {if (p.brand != null) 'Brand': p.brand!, 'Condition': p.condition.label, 'Warranty': p.warrantyMonths > 0 ? '${p.warrantyMonths} months' : 'None', ...p.attributes}.entries)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  child: Row(children: [
                    SizedBox(width: 120, child: Text(e.key, style: t.bodySmall)),
                    Expanded(child: Text(e.value, style: t.bodyMedium!.copyWith(fontWeight: FontWeight.w500))),
                  ]),
                ),
            ]),
          ),
        ],
        const SizedBox(height: 12),
        Row(children: [
          Expanded(child: AppButton(label: 'Compare', icon: Icons.compare_arrows_rounded, variant: AppButtonVariant.secondary, onPressed: () {
            ref.read(compareProvider.notifier).push(p.id);
            context.push('/compare');
          })),
          const SizedBox(width: 10),
          Expanded(child: AppButton(label: 'Gift list', icon: Icons.card_giftcard_rounded, variant: AppButtonVariant.secondary, onPressed: () => _addToGiftList(context, p))),
        ]),
        _ReviewsPreview(productId: p.id),
        _QuestionsPreview(productId: p.id),
        const SizedBox(height: 8),
        ProductStrip(title: 'Similar products', query: ProductQuery(categoryIds: p.categoryId == null ? null : [p.categoryId!], limit: 10), filter: (l) => l.where((x) => x.id != p.id).toList(), hideWhenEmpty: true),
      ]),
    );
  }

  Future<void> _addToGiftList(BuildContext context, Product p) async {
    if (!requireSignIn(context, ref, reason: 'use gift lists')) return;
    final lists = await ref.read(giftListsProvider.future);
    if (!context.mounted) return;
    if (lists.isEmpty) {
      context.push('/gift-lists');
      return showAppSnack(context, 'Create a gift list first');
    }
    final id = await showModalBottomSheet<String>(
      context: context,
      builder: (ctx) => SafeArea(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          for (final l in lists) ListTile(leading: const Icon(Icons.card_giftcard_rounded), title: Text(l.name), subtitle: Text('${l.productIds.length} items'), onTap: () => Navigator.pop(ctx, l.id)),
        ]),
      ),
    );
    if (id != null && context.mounted) {
      final ok = await runAction(context, () => ref.read(backendProvider).customer.addToGiftList(id, p.id), success: 'Added to gift list');
      if (ok) ref.invalidate(giftListsProvider);
    }
  }
}

class _Gallery extends ConsumerWidget {
  const _Gallery({required this.product, required this.index, required this.onChanged});
  final Product product;
  final int index;
  final ValueChanged<int> onChanged;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final images = product.images.isEmpty ? <String?>[null] : product.images;
    final wished = ref.watch(wishlistProvider).value?.contains(product.id) ?? false;
    Widget circle(IconData icon, VoidCallback onTap, {Color? color, String? tip}) => Material(
          color: Colors.white,
          shape: const CircleBorder(),
          elevation: 1,
          shadowColor: const Color(0x2214264B),
          child: IconButton(tooltip: tip, onPressed: onTap, icon: Icon(icon, size: 20, color: color ?? AppColors.text)),
        );
    return Column(children: [
      SizedBox(
        height: MediaQuery.sizeOf(context).width.clamp(280, 420).toDouble(),
        child: Stack(children: [
          PageView.builder(itemCount: images.length, onPageChanged: onChanged, itemBuilder: (_, i) => ProductImage(url: images[i], iconSize: 96)),
          Positioned(
            top: MediaQuery.paddingOf(context).top + 8,
            left: 12,
            right: 12,
            child: Row(children: [
              circle(Icons.arrow_back_rounded, () => context.canPop() ? context.pop() : context.go('/home'), tip: 'Back'),
              const Spacer(),
              circle(Icons.share_outlined, () => showAppSnack(context, 'Product code: ${product.id.substring(0, 8).toUpperCase()}'), tip: 'Share'),
              const SizedBox(width: 8),
              circle(wished ? Icons.favorite_rounded : Icons.favorite_border_rounded, () => toggleWishlist(context, ref, product.id), color: wished ? AppColors.error : null, tip: 'Wishlist'),
            ]),
          ),
          if (images.length > 1)
            Positioned(
              bottom: 12,
              left: 0,
              right: 0,
              child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                for (var i = 0; i < images.length; i++)
                  Container(margin: const EdgeInsets.symmetric(horizontal: 3), width: i == index ? 18 : 6, height: 6, decoration: BoxDecoration(color: i == index ? AppColors.primary : const Color(0xFFCBD3E3), borderRadius: BorderRadius.circular(9))),
              ]),
            ),
        ]),
      ),
    ]);
  }
}

class _BottomBar extends StatelessWidget {
  const _BottomBar({required this.enabled, required this.onAdd, required this.onBuy, required this.onNotify});
  final bool enabled;
  final VoidCallback onAdd;
  final VoidCallback onBuy;
  final VoidCallback onNotify;
  @override
  Widget build(BuildContext context) => Container(
        decoration: const BoxDecoration(color: Colors.white, border: Border(top: BorderSide(color: AppColors.divider))),
        padding: EdgeInsets.fromLTRB(16, 12, 16, 12 + MediaQuery.paddingOf(context).bottom),
        child: enabled
            ? Row(children: [
                Expanded(child: AppButton(label: 'Add to Cart', icon: Icons.shopping_cart_outlined, variant: AppButtonVariant.secondary, onPressed: onAdd)),
                const SizedBox(width: 12),
                Expanded(child: AppButton(label: 'Buy Now', onPressed: onBuy)),
              ])
            : AppButton(label: 'Notify me when back in stock', icon: Icons.notifications_active_outlined, expand: true, onPressed: onNotify),
      );
}

class _PriceHistory extends ConsumerWidget {
  const _PriceHistory({required this.product, required this.price});
  final Product product;
  final int price;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final pts = ref.watch(priceHistoryProvider(product.id)).value ?? const <PricePoint>[];
    return AppCard(
      child: Column(children: [
        PriceHistoryChart(points: pts, currentPrice: price),
        Align(
          alignment: Alignment.centerRight,
          child: TextButton.icon(
            icon: const Icon(Icons.notifications_active_outlined, size: 18),
            label: const Text('Set price alert'),
            onPressed: () async {
              if (!requireSignIn(context, ref, reason: 'set price alerts')) return;
              final target = await _askTarget(context, price);
              if (target != null && context.mounted) {
                final ok = await runAction(context, () => ref.read(backendProvider).customer.setPriceAlert(product.id, target), success: 'We will alert you when it drops to ${formatPkr(target)} or lower');
                if (ok) ref.invalidate(priceAlertsProvider);
              }
            },
          ),
        ),
      ]),
    );
  }

  Future<int?> _askTarget(BuildContext context, int current) async {
    final v = await showConfirmSheet(
      context,
      title: 'Price drop alert',
      message: 'Now ${formatPkr(current)}. We will notify you when it drops to your target or lower.',
      icon: Icons.notifications_active_outlined,
      confirmLabel: 'Save alert',
      fieldLabel: 'Target price (Rs.)',
      fieldRequired: true,
      keyboardType: TextInputType.number,
      initialValue: '${(current * 0.95).round()}',
    );
    if (v == null) return null;
    final error = priceAlertError(v, current);
    if (error != null) {
      if (context.mounted) showAppSnack(context, error, error: true);
      return null;
    }
    return int.parse(v.replaceAll(',', '').trim());
  }
}

class _SellerAndOffers extends ConsumerWidget {
  const _SellerAndOffers({required this.product});
  final Product product;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final seller = product.seller;
    final others = ref.watch(sameItemProvider(product)).value ?? const <Product>[];
    final t = Theme.of(context).textTheme;
    final fee = seller?.shippingFee ?? 0;
    final free = seller?.freeShippingThreshold;
    return AppCard(
      child: Column(children: [
        if (seller != null)
          Row(children: [
            SellerAvatar(seller: seller),
            const SizedBox(width: 10),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(seller.storeName, style: const TextStyle(fontWeight: FontWeight.w600)),
                RatingRow(rating: seller.rating, count: seller.ratingCount, extra: '${seller.positivePercent.toStringAsFixed(0)}% positive', size: 11),
              ]),
            ),
            AppButton(
              label: 'Chat',
              icon: Icons.chat_bubble_outline_rounded,
              compact: true,
              variant: AppButtonVariant.secondary,
              onPressed: () async {
                if (!requireSignIn(context, ref, reason: 'message sellers')) return;
                try {
                  final id = await ref.read(backendProvider).messaging.startConversation(seller.id, productId: product.id);
                  if (context.mounted) context.push('/chat/$id?title=${Uri.encodeComponent(seller.storeName)}');
                } catch (e) {
                  if (context.mounted) showAppSnack(context, friendlyError(e), error: true);
                }
              },
            ),
          ]),
        const Divider(height: 22),
        InfoRow(
          icon: Icons.local_shipping_outlined,
          title: fee == 0 ? 'Free delivery' : 'Delivery ${formatPkr(fee)}',
          subtitle: [if (free != null && fee > 0) 'Free above ${formatPkr(free)}', 'Ships within ${seller?.shipsWithinHours ?? 48}h', 'Cash on Delivery available'].join(' · '),
        ),
        if (others.isNotEmpty)
          InfoRow(
            icon: Icons.storefront_outlined,
            title: '${others.length} more ${others.length == 1 ? 'seller' : 'sellers'} from ${formatPkr(others.map((o) => o.price).reduce((a, b) => a < b ? a : b))}',
            subtitle: 'Compare price, delivery and trust',
            onTap: () => showModalBottomSheet<void>(
              context: context,
              builder: (ctx) => SafeArea(
                child: ListView(shrinkWrap: true, padding: const EdgeInsets.fromLTRB(16, 0, 16, 16), children: [
                  Text('Other sellers', style: t.titleLarge),
                  const SizedBox(height: 8),
                  for (final o in others)
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(o.seller?.storeName ?? 'Seller'),
                      subtitle: Text('${o.seller?.city ?? ''} · Trust ${o.seller?.trustScore ?? '-'} · delivery ${formatPkr(o.seller?.shippingFee ?? 0)}'),
                      trailing: Text(formatPkr(o.price), style: const TextStyle(fontWeight: FontWeight.w700, color: AppColors.navy)),
                      onTap: () {
                        Navigator.pop(ctx);
                        context.push('/product/${o.id}');
                      },
                    ),
                ]),
              ),
            ),
          ),
      ]),
    );
  }
}

class _GroupDealForProduct extends ConsumerWidget {
  const _GroupDealForProduct({required this.productId});
  final String productId;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final deals = ref.watch(groupDealsProvider(productId)).value ?? const <GroupDeal>[];
    if (deals.isEmpty) return const SizedBox.shrink();
    return Padding(padding: const EdgeInsets.only(top: 12), child: GroupDealCard(deal: deals.first));
  }
}

class _ReviewsPreview extends ConsumerWidget {
  const _ReviewsPreview({required this.productId});
  final String productId;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final reviews = ref.watch(reviewsProvider(productId)).value ?? const <Review>[];
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      SectionHeader('Reviews (${reviews.length})', padding: const EdgeInsets.only(top: 20, bottom: 8), onAction: () => context.push('/product/$productId/reviews')),
      if (reviews.isEmpty)
        Text('No reviews yet. Reviews come from customers who received this item.', style: Theme.of(context).textTheme.bodySmall)
      else
        ReviewTile(review: reviews.first),
    ]);
  }
}

class _QuestionsPreview extends ConsumerWidget {
  const _QuestionsPreview({required this.productId});
  final String productId;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final qs = ref.watch(questionsProvider(productId)).value ?? const <Question>[];
    return AppCard(
      flat: true,
      onTap: () => context.push('/product/$productId/questions'),
      child: Row(children: [
        const Icon(Icons.forum_outlined, color: AppColors.primary),
        const SizedBox(width: 10),
        Expanded(child: Text('Questions & answers (${qs.length})', style: const TextStyle(fontWeight: FontWeight.w600))),
        const Text('Ask', style: TextStyle(color: AppColors.primary, fontWeight: FontWeight.w600)),
      ]),
    );
  }
}

class ReviewTile extends StatelessWidget {
  const ReviewTile({super.key, required this.review});
  final Review review;
  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return AppCard(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          CircleAvatar(radius: 16, backgroundColor: AppColors.secondary, child: Text(review.userName[0].toUpperCase(), style: const TextStyle(color: Colors.white, fontSize: 12))),
          const SizedBox(width: 10),
          Expanded(child: Text(review.userName, style: const TextStyle(fontWeight: FontWeight.w600))),
          for (var i = 1; i <= 5; i++) Icon(i <= review.rating ? Icons.star_rounded : Icons.star_outline_rounded, size: 15, color: AppColors.warning),
        ]),
        if (review.comment != null && review.comment!.isNotEmpty) ...[const SizedBox(height: 8), Text(review.comment!, style: t.bodyMedium)],
        const SizedBox(height: 6),
        Text('${timeAgo(review.createdAt)} · verified purchase', style: t.bodySmall),
        if (review.sellerReply != null) ...[
          const SizedBox(height: 8),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(color: AppColors.background, borderRadius: BorderRadius.circular(10)),
            child: Text('Seller: ${review.sellerReply}', style: t.bodySmall!.copyWith(color: AppColors.text)),
          ),
        ],
      ]),
    );
  }
}

class ReviewsScreen extends ConsumerWidget {
  const ReviewsScreen({super.key, required this.productId});
  final String productId;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final value = ref.watch(reviewsProvider(productId));
    return Scaffold(
      appBar: AppBar(title: const Text('Reviews')),
      body: AsyncView(
        value: value,
        onRetry: () => ref.invalidate(reviewsProvider(productId)),
        data: (list) {
          if (list.isEmpty) return const EmptyState(icon: Icons.reviews_outlined, title: 'No reviews yet', message: 'You can review this item after it is delivered to you.');
          final avg = list.fold(0, (a, r) => a + r.rating) / list.length;
          return ListView(padding: const EdgeInsets.all(16), children: [
            AppCard(
              child: Row(children: [
                Text(avg.toStringAsFixed(1), style: Theme.of(context).textTheme.displaySmall),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(children: [
                    for (var s = 5; s >= 1; s--)
                      Row(children: [
                        SizedBox(width: 14, child: Text('$s', style: Theme.of(context).textTheme.bodySmall)),
                        const SizedBox(width: 6),
                        Expanded(child: ClipRRect(borderRadius: BorderRadius.circular(9), child: LinearProgressIndicator(value: list.where((r) => r.rating == s).length / list.length, minHeight: 6))),
                      ]),
                  ]),
                ),
              ]),
            ),
            const SizedBox(height: 12),
            for (final r in list) Padding(padding: const EdgeInsets.only(bottom: 10), child: ReviewTile(review: r)),
          ]);
        },
      ),
    );
  }
}

class QuestionsScreen extends ConsumerStatefulWidget {
  const QuestionsScreen({super.key, required this.productId});
  final String productId;
  @override
  ConsumerState<QuestionsScreen> createState() => _QuestionsScreenState();
}

class _QuestionsScreenState extends ConsumerState<QuestionsScreen> {
  final _text = TextEditingController();
  bool _busy = false;
  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  Future<void> _ask() async {
    if (_text.text.trim().length < 5) return showAppSnack(context, 'Write a little more so the seller can answer', error: true);
    if (!requireSignIn(context, ref, reason: 'ask questions')) return;
    setState(() => _busy = true);
    final ok = await runAction(context, () => ref.read(backendProvider).catalog.askQuestion(widget.productId, _text.text), success: 'Question sent to the seller');
    if (mounted) setState(() => _busy = false);
    if (ok) {
      _text.clear();
      ref.invalidate(questionsProvider(widget.productId));
    }
  }

  @override
  Widget build(BuildContext context) {
    final value = ref.watch(questionsProvider(widget.productId));
    final t = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(title: const Text('Questions & answers')),
      body: Column(children: [
        Expanded(
          child: AsyncView(
            value: value,
            onRetry: () => ref.invalidate(questionsProvider(widget.productId)),
            data: (list) => list.isEmpty
                ? const EmptyState(icon: Icons.forum_outlined, title: 'No questions yet', message: 'Ask the seller about size, warranty or delivery. Your question also goes to the seller in Messages.')
                : ListView.separated(
                    padding: const EdgeInsets.all(16),
                    itemCount: list.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 10),
                    itemBuilder: (_, i) {
                      final q = list[i];
                      return AppCard(
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text('Q: ${q.question}', style: const TextStyle(fontWeight: FontWeight.w600)),
                          const SizedBox(height: 6),
                          Text(q.answer == null ? 'Waiting for the seller to answer' : 'A: ${q.answer}', style: q.answer == null ? t.bodySmall : t.bodyMedium),
                          const SizedBox(height: 4),
                          Text(timeAgo(q.createdAt), style: t.labelSmall),
                        ]),
                      );
                    },
                  ),
          ),
        ),
        SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
            child: Row(children: [
              Expanded(child: TextField(controller: _text, decoration: const InputDecoration(hintText: 'Ask a question'))),
              const SizedBox(width: 8),
              AppButton(label: 'Ask', loading: _busy, onPressed: _ask),
            ]),
          ),
        ),
      ]),
    );
  }
}

class CompareScreen extends ConsumerWidget {
  const CompareScreen({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ids = ref.watch(compareProvider);
    final value = ids.isEmpty ? const AsyncData(<Product>[]) : ref.watch(productsProvider(ProductQuery(ids: ids, limit: 3)));
    return Scaffold(
      appBar: AppBar(title: const Text('Compare products'), actions: [if (ids.isNotEmpty) TextButton(onPressed: () => ref.read(compareProvider.notifier).clear(), child: const Text('Clear'))]),
      body: AsyncView<List<Product>>(
        value: value,
        data: (items) {
          if (items.isEmpty) return const EmptyState(icon: Icons.compare_arrows_rounded, title: 'Nothing to compare', message: 'Tap Compare on up to 3 products to see them side by side.');
          final rows = <(String, String Function(Product))>[
            ('Price', (p) => formatPkr(p.price)),
            ('Rating', (p) => p.rating == 0 ? 'New' : '${p.rating.toStringAsFixed(1)} (${p.reviewCount})'),
            ('Seller', (p) => p.seller?.storeName ?? '-'),
            ('City', (p) => p.seller?.city ?? '-'),
            ('Trust score', (p) => '${p.seller?.trustScore ?? '-'}'),
            ('Delivery', (p) => (p.seller?.shippingFee ?? 0) == 0 ? 'Free' : formatPkr(p.seller!.shippingFee)),
            ('Warranty', (p) => p.warrantyMonths > 0 ? '${p.warrantyMonths} months' : 'None'),
            ('Condition', (p) => p.condition.label),
            ('Stock', (p) => p.inStock ? 'In stock' : 'Out of stock'),
          ];
          final best = items.reduce((a, b) => a.price <= b.price ? a : b);
          return SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            scrollDirection: Axis.horizontal,
            child: SingleChildScrollView(
              child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                SizedBox(
                  width: 96,
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    const SizedBox(height: 196),
                    for (final r in rows) SizedBox(height: 44, child: Align(alignment: Alignment.centerLeft, child: Text(r.$1, style: Theme.of(context).textTheme.bodySmall))),
                  ]),
                ),
                for (final p in items)
                  Container(
                    width: 160,
                    margin: const EdgeInsets.only(left: 10),
                    child: AppCard(
                      padding: const EdgeInsets.all(10),
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        SizedBox(height: 110, width: double.infinity, child: ProductImage(url: p.imageUrl, radius: 12)),
                        const SizedBox(height: 6),
                        SizedBox(height: 34, child: Text(p.title, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w500))),
                        SizedBox(height: 26, child: p.id == best.id && items.length > 1 ? const AppBadge('Lowest price', tone: Tone.success) : TextButton(style: TextButton.styleFrom(padding: EdgeInsets.zero, minimumSize: const Size(0, 24)), onPressed: () => ref.read(compareProvider.notifier).remove(p.id), child: const Text('Remove', style: TextStyle(fontSize: 11)))),
                        for (final r in rows) SizedBox(height: 44, child: Align(alignment: Alignment.centerLeft, child: Text(r.$2(p), maxLines: 2, style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w500)))),
                        AppButton(label: 'View', compact: true, expand: true, onPressed: () => context.push('/product/${p.id}')),
                      ]),
                    ),
                  ),
              ]),
            ),
          );
        },
      ),
    );
  }
}

/// Why a price-alert target is not valid, or null. The target must be below the current price, otherwise the
/// alert could never fire (the database refuses it too).
String? priceAlertError(String input, int currentPrice) {
  final n = int.tryParse(input.replaceAll(',', '').trim());
  if (n == null || n <= 0) return 'Enter a price in rupees';
  if (n >= currentPrice) return 'Set a target below the current price (${formatPkr(currentPrice)})';
  return null;
}
