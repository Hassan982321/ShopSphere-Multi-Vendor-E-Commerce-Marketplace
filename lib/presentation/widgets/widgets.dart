import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:shopsphere_core/shopsphere_core.dart';

import 'package:shopsphere_customer/application/state.dart';

class SearchBarButton extends StatelessWidget {
  const SearchBarButton({super.key, required this.onTap, this.hint = 'Search products...'});
  final VoidCallback onTap;
  final String hint;
  @override
  Widget build(BuildContext context) => Material(
        color: Colors.white,
        borderRadius: AppRadius.field,
        child: InkWell(
          onTap: onTap,
          borderRadius: AppRadius.field,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
            decoration: BoxDecoration(borderRadius: AppRadius.field, border: Border.all(color: AppColors.divider)),
            child: Row(children: [
              const Icon(Icons.search_rounded, color: AppColors.textSecondary, size: 21),
              const SizedBox(width: 10),
              Expanded(child: Text(hint, style: const TextStyle(color: AppColors.textSecondary, fontSize: 14))),
              const Icon(Icons.tune_rounded, color: AppColors.primary, size: 20),
            ]),
          ),
        ),
      );
}

class FeatureTile extends StatelessWidget {
  const FeatureTile({super.key, required this.icon, required this.title, required this.subtitle, required this.onTap});
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => AppCard(
        tinted: true,
        onTap: onTap,
        child: Row(children: [
          IconBox(icon, background: Colors.white),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(title, style: Theme.of(context).textTheme.titleSmall),
              Text(subtitle, style: Theme.of(context).textTheme.bodySmall),
            ]),
          ),
          const Icon(Icons.chevron_right_rounded, color: AppColors.textSecondary),
        ]),
      );
}

/// Product card wired to wishlist and navigation.
class ShopProductCard extends ConsumerWidget {
  const ShopProductCard({super.key, required this.product, this.width});
  final Product product;
  final double? width;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final wished = ref.watch(wishlistProvider).value?.contains(product.id) ?? false;
    return ProductCard(
      product: product,
      width: width,
      wishlisted: wished,
      onWishlist: () => toggleWishlist(context, ref, product.id),
      onTap: () => context.push('/product/${product.id}'),
    );
  }
}

/// Horizontal list of products with a section header.
class ProductStrip extends ConsumerWidget {
  const ProductStrip({super.key, required this.title, required this.query, this.onSeeAll, this.filter, this.hideWhenEmpty = false, this.actionLabel = 'See All'});
  final String title;
  final ProductQuery query;
  final VoidCallback? onSeeAll;
  final List<Product> Function(List<Product>)? filter;
  final bool hideWhenEmpty;
  final String actionLabel;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final value = ref.watch(productsProvider(query));
    final items = value.value == null ? null : (filter?.call(value.value!) ?? value.value!);
    if (hideWhenEmpty && (items == null || items.isEmpty)) return const SizedBox.shrink();
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      SectionHeader(title, onAction: onSeeAll, actionLabel: actionLabel),
      SizedBox(
        height: 298,
        child: value.hasError && items == null
            ? Center(child: TextButton.icon(onPressed: () => ref.invalidate(productsProvider(query)), icon: const Icon(Icons.refresh_rounded), label: Text(friendlyError(value.error!))))
            : items == null
                ? ListView.separated(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    itemCount: 3,
                    separatorBuilder: (_, _) => const SizedBox(width: 12),
                    itemBuilder: (_, _) => const SkeletonBox(width: 150, height: 250, radius: 16),
                  )
                : items.isEmpty
                    ? Center(child: Text('Nothing here yet', style: Theme.of(context).textTheme.bodySmall))
                    : ListView.separated(
                        scrollDirection: Axis.horizontal,
                        padding: const EdgeInsets.fromLTRB(16, 2, 16, 10),
                        itemCount: items.length,
                        separatorBuilder: (_, _) => const SizedBox(width: 12),
                        itemBuilder: (_, i) => ShopProductCard(product: items[i], width: 150),
                      ),
      ),
    ]);
  }
}

/// Sliver grid of products with loading/empty/error handling.
class ProductGridSliver extends ConsumerWidget {
  const ProductGridSliver({super.key, required this.value, this.onRetry, this.empty});
  final AsyncValue<List<Product>> value;
  final VoidCallback? onRetry;
  final Widget? empty;
  @override
  Widget build(BuildContext context, WidgetRef ref) => value.when(
        skipLoadingOnRefresh: true,
        loading: () => const SliverToBoxAdapter(child: ProductGridSkeleton(count: 6)),
        error: (e, _) => SliverFillRemaining(hasScrollBody: false, child: ErrorState(error: e, onRetry: onRetry)),
        data: (items) => items.isEmpty
            ? SliverFillRemaining(hasScrollBody: false, child: empty ?? const EmptyState(icon: Icons.search_off_rounded, title: 'No products found', message: 'Try different filters or another search.'))
            : SliverPadding(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                sliver: SliverGrid(
                  gridDelegate: productGridDelegate(context),
                  delegate: SliverChildBuilderDelegate((_, i) => ShopProductCard(product: items[i]), childCount: items.length),
                ),
              ),
      );
}

class SellerTile extends StatelessWidget {
  const SellerTile({super.key, required this.seller});
  final Seller seller;
  @override
  Widget build(BuildContext context) => AppCard(
        onTap: () => context.push('/store/${seller.id}'),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            SellerAvatar(seller: seller, size: 36),
            const SizedBox(width: 10),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [
                  Flexible(child: Text(seller.storeName, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13))),
                  if (seller.isVerified) const Padding(padding: EdgeInsets.only(left: 3), child: Icon(Icons.verified_rounded, size: 14, color: AppColors.primary)),
                ]),
                Text(seller.city, style: Theme.of(context).textTheme.bodySmall),
              ]),
            ),
          ]),
          const Spacer(),
          Row(children: [
            RatingRow(rating: seller.rating, count: seller.ratingCount, size: 11),
            const Spacer(),
            AppBadge('Trust ${seller.trustScore}', tone: seller.trustScore >= 80 ? Tone.success : Tone.info),
          ]),
        ]),
      );
}

class SellerAvatar extends StatelessWidget {
  const SellerAvatar({super.key, required this.seller, this.size = 40});
  final Seller seller;
  final double size;
  @override
  Widget build(BuildContext context) => ClipRRect(
        borderRadius: BorderRadius.circular(size / 2),
        child: SizedBox(
          width: size,
          height: size,
          child: seller.logoUrl != null
              ? ProductImage(url: seller.logoUrl, fit: BoxFit.cover, iconSize: size / 2)
              : Container(color: AppColors.navy, alignment: Alignment.center, child: Text(seller.initials, style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: size * 0.34))),
        ),
      );
}

class GroupDealCard extends ConsumerWidget {
  const GroupDealCard({super.key, required this.deal, this.compact = false});
  final GroupDeal deal;
  final bool compact;

  Future<void> _join(BuildContext context, WidgetRef ref) async {
    if (!requireSignIn(context, ref, reason: 'join group deals')) return;
    final ok = await runAction(context, () => ref.read(backendProvider).catalog.joinGroupDeal(deal.id), success: 'You are in. Buy at ${formatPkr(deal.dealPrice)} to count towards the group');
    if (ok) {
      ref.invalidate(myDealsProvider);
      ref.invalidate(groupDealsProvider);
    }
  }

  /// Buy at the group price: choose the option and quantity, then go straight to checkout.
  void _buy(BuildContext context, WidgetRef ref, {int? price}) {
    if (!requireSignIn(context, ref, reason: 'buy group deals')) return;
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => GroupDealBuySheet(deal: deal, price: price ?? deal.dealPrice),
    );
  }

  Future<void> _respond(BuildContext context, WidgetRef ref, GroupDealOffer offer, bool accept) async {
    if (accept) {
      final yes = await showAppDialog(
        context,
        title: 'Buy for ${formatPkr(offer.price)}?',
        message: 'You accept the alternative price for ${deal.product?.title ?? 'this product'}. Nothing is charged now: add it to your cart and check out as usual before ${formatShortDate(offer.expiresAt)}.',
        confirmLabel: 'Accept offer',
        cancelLabel: 'Not now',
        icon: Icons.local_offer_outlined,
      );
      if (!yes || !context.mounted) return;
    }
    final ok = await runAction(context, () => ref.read(backendProvider).catalog.respondGroupDealOffer(deal.id, accept: accept), success: accept ? 'Offer accepted. It applies at checkout.' : 'Offer declined');
    if (ok) {
      ref.invalidate(myDealOffersProvider);
      if (accept && context.mounted) _buy(context, ref, price: offer.price);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final status = ref.watch(myDealsProvider).value?[deal.id];
    final offer = ref.watch(myDealOffersProvider).value?.where((o) => o.dealId == deal.id).firstOrNull;
    final p = deal.product;
    final t = Theme.of(context).textTheme;
    final open = deal.isOpen && !deal.isClosing && deal.closedAt == null;
    final Widget action = !open
        ? AppBadge(deal.statusLabel, tone: deal.isClosing ? Tone.warning : deal.status.tone)
        : switch (status) {
            'confirmed' => const AppBadge('Counted', tone: Tone.success, icon: Icons.check_rounded),
            'ordered' => const AppBadge('Order placed', tone: Tone.info),
            'joined' => AppButton(label: 'Buy now', compact: true, onPressed: () => _buy(context, ref)),
            _ => AppButton(label: 'Join', compact: true, onPressed: () => _join(context, ref)),
          };
    final String timeText = deal.closedAt != null || deal.status == DealStatus.failed || deal.status == DealStatus.cancelled
        ? 'Ended ${formatShortDate(deal.closedAt ?? deal.endsAt)}'
        : deal.isClosing
            ? 'Time is up · settling'
            : '${timeLeft(deal.endsAt)} left';
    return AppCard(
      onTap: p == null ? null : () => context.push('/product/${p.id}'),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          SizedBox(width: compact ? 72 : 84, height: compact ? 72 : 84, child: ProductImage(url: p?.imageUrl, radius: 12, iconSize: 28)),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
              Text(p?.title ?? 'Group deal', maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
              const SizedBox(height: 2),
              Wrap(spacing: 6, crossAxisAlignment: WrapCrossAlignment.center, children: [
                Text(formatPkr(deal.dealPrice), style: const TextStyle(fontWeight: FontWeight.w700, color: AppColors.navy)),
                if (p != null) Text(formatPkr(p.price), style: t.bodySmall!.copyWith(decoration: TextDecoration.lineThrough)),
              ]),
              const SizedBox(height: 6),
              ClipRRect(borderRadius: BorderRadius.circular(9), child: LinearProgressIndicator(value: deal.progress, minHeight: 5, color: deal.status == DealStatus.failed ? AppColors.error : null)),
              const SizedBox(height: 4),
              Row(children: [
                Expanded(
                  child: Text(
                    '${deal.joinedCount} of ${deal.targetCount} confirmed · $timeText',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: t.bodySmall!.copyWith(fontSize: 11),
                  ),
                ),
                if (!compact) action,
              ]),
            ]),
          ),
        ]),
        if (!compact && open && status != null)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text(
              switch (status) {
                'joined' => 'Group price at checkout. You count once the seller confirms your order (or verifies your payment). If the group misses its target, your order is cancelled and anything you paid is refunded.',
                'ordered' => 'You count once the seller confirms the order (or verifies your payment). It ships after the group reaches its target.',
                _ => 'Your confirmed order counts towards this group.',
              },
              style: t.bodySmall!.copyWith(fontSize: 11, color: AppColors.textSecondary),
            ),
          ),
        if (!compact && !open && deal.resultNote != null)
          Padding(padding: const EdgeInsets.only(top: 8), child: Text(deal.resultNote!, style: t.bodySmall!.copyWith(fontSize: 11))),
        if (!compact && offer != null && offer.isOpen)
          Container(
            margin: const EdgeInsets.only(top: 10),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(color: AppColors.lightBlue, borderRadius: BorderRadius.circular(14)),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('Still want it? ${formatPkr(offer.price)}', style: t.titleSmall),
              Text('The group missed its target. The seller offers this price until ${formatShortDate(offer.expiresAt)}. Nothing is charged unless you accept and check out.', style: t.bodySmall),
              const SizedBox(height: 8),
              Row(children: [
                Expanded(child: AppButton(label: 'Decline', compact: true, variant: AppButtonVariant.secondary, onPressed: () => _respond(context, ref, offer, false))),
                const SizedBox(width: 8),
                Expanded(child: AppButton(label: 'Accept', compact: true, onPressed: () => _respond(context, ref, offer, true))),
              ]),
            ]),
          ),
        if (!compact && offer != null && offer.status == 'accepted')
          Padding(padding: const EdgeInsets.only(top: 8), child: Text('Offer accepted: ${formatPkr(offer.price)} applies at checkout until ${formatShortDate(offer.expiresAt)}.', style: t.bodySmall!.copyWith(color: AppColors.success))),
      ]),
    );
  }
}

/// Small helper for list screens that need a white rounded group of rows.
class RowGroup extends StatelessWidget {
  const RowGroup({super.key, required this.children});
  final List<Widget> children;
  @override
  Widget build(BuildContext context) => AppCard(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
        child: Column(children: [
          for (var i = 0; i < children.length; i++) ...[if (i > 0) const Divider(), children[i]],
        ]),
      );
}


/// Bottom sheet for buying a group deal: loads the product with its options, lets the buyer pick an option and
/// quantity, and opens checkout for that item only at the group price.
class GroupDealBuySheet extends ConsumerStatefulWidget {
  const GroupDealBuySheet({super.key, required this.deal, required this.price});
  final GroupDeal deal;
  final int price;
  @override
  ConsumerState<GroupDealBuySheet> createState() => _GroupDealBuySheetState();
}

class _GroupDealBuySheetState extends ConsumerState<GroupDealBuySheet> {
  ProductVariant? _variant;
  int _qty = 1;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final value = ref.watch(productProvider(widget.deal.productId));
    return Padding(
      padding: EdgeInsets.fromLTRB(20, 16, 20, 20 + MediaQuery.viewInsetsOf(context).bottom),
      child: value.when(
        loading: () => const SizedBox(height: 180, child: Center(child: CircularProgressIndicator())),
        error: (e, _) => ErrorState(error: e, onRetry: () => ref.invalidate(productProvider(widget.deal.productId))),
        data: (p) {
          if (_variant == null && p.variants.isNotEmpty) _variant = p.variants.firstWhere((v) => v.stock > 0, orElse: () => p.variants.first);
          final regular = _variant?.price ?? p.price;
          final unit = widget.price < regular ? widget.price : regular;
          final stock = _variant?.stock ?? p.stock;
          return Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              ClipRRect(borderRadius: BorderRadius.circular(12), child: SizedBox(width: 64, height: 64, child: ProductImage(url: p.images.firstOrNull))),
              const SizedBox(width: 12),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(p.title, maxLines: 2, overflow: TextOverflow.ellipsis, style: t.titleSmall),
                  const SizedBox(height: 4),
                  Wrap(spacing: 8, crossAxisAlignment: WrapCrossAlignment.center, children: [
                    Text(formatPkr(unit), style: t.titleMedium?.copyWith(color: AppColors.primary, fontWeight: FontWeight.w800)),
                    if (unit < regular) Text(formatPkr(regular), style: t.bodySmall?.copyWith(decoration: TextDecoration.lineThrough)),
                  ]),
                  const Text('Group price', style: TextStyle(fontSize: 12, color: AppColors.success, fontWeight: FontWeight.w600)),
                ]),
              ),
            ]),
            if (p.variants.isNotEmpty) ...[
              const SizedBox(height: 16),
              Text('Option', style: t.labelLarge),
              const SizedBox(height: 8),
              Wrap(spacing: 8, runSpacing: 8, children: [
                for (final v in p.variants)
                  ChoiceChip(
                    label: Text(v.stock > 0 ? v.name : '${v.name} (sold out)'),
                    selected: _variant?.id == v.id,
                    onSelected: v.stock > 0 ? (_) => setState(() { _variant = v; _qty = 1; }) : null,
                  ),
              ]),
            ],
            const SizedBox(height: 16),
            Row(children: [
              Text('Quantity', style: t.labelLarge),
              const Spacer(),
              QuantityStepper(value: _qty, max: stock < 1 ? 1 : stock, onChanged: (q) => setState(() => _qty = q)),
            ]),
            const SizedBox(height: 6),
            Text(stock > 0 ? '$stock available · pay on delivery or by wallet at checkout' : 'Out of stock', style: t.bodySmall),
            const SizedBox(height: 16),
            AppButton(
              label: stock > 0 ? 'Checkout · ${formatPkr(unit * _qty)}' : 'Out of stock',
              icon: Icons.lock_outline_rounded,
              expand: true,
              onPressed: stock <= 0
                  ? null
                  : () {
                      final err = prepareBuyNow(ref, p, variant: _variant, quantity: _qty, groupDealId: widget.deal.id, groupPrice: widget.price);
                      if (err != null) return showAppSnack(context, err, error: true);
                      final router = GoRouter.of(context);
                      if (Navigator.of(context).canPop()) Navigator.of(context).pop();
                      router.push('/checkout?buy=1');
                    },
            ),
          ]);
        },
      ),
    );
  }
}
