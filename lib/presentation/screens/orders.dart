import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:shopsphere_core/shopsphere_core.dart';

import 'package:shopsphere_customer/application/state.dart';
import 'package:shopsphere_customer/presentation/screens/payment.dart';

class OrdersScreen extends ConsumerWidget {
  const OrdersScreen({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final value = ref.watch(myOrdersProvider);
    Widget list(bool Function(Order) test, String emptyTitle) => AsyncView(
          value: value,
          onRetry: () => ref.invalidate(myOrdersProvider),
          data: (all) {
            final items = all.where(test).toList();
            return RefreshIndicator(
              onRefresh: () => ref.refresh(myOrdersProvider.future),
              child: items.isEmpty
                  ? ListView(children: [const SizedBox(height: 60), EmptyState(icon: Icons.receipt_long_outlined, title: emptyTitle, actionLabel: 'Start shopping', onAction: () => context.go('/home'))])
                  : ListView.separated(
                      padding: const EdgeInsets.all(16),
                      itemCount: items.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 10),
                      itemBuilder: (_, i) => OrderTile(order: items[i], onTap: () => context.push('/orders/${items[i].id}')),
                    ),
            );
          },
        );
    return DefaultTabController(
      length: 3,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('My orders'),
          actions: [TextButton(onPressed: () => context.push('/returns'), child: const Text('Returns'))],
          bottom: const TabBar(tabs: [Tab(text: 'Active'), Tab(text: 'Delivered'), Tab(text: 'Cancelled')]),
        ),
        body: TabBarView(children: [
          list((o) => o.status.isOpen || o.status == OrderStatus.returnRequested, 'No active orders'),
          list((o) => o.status == OrderStatus.delivered || o.status == OrderStatus.returned || o.status == OrderStatus.refunded, 'No delivered orders yet'),
          list((o) => o.status == OrderStatus.cancelled || o.status == OrderStatus.rejected, 'No cancelled orders'),
        ]),
      ),
    );
  }
}

class OrderTile extends StatelessWidget {
  const OrderTile({super.key, required this.order, required this.onTap});
  final Order order;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final first = order.items.isEmpty ? null : order.items.first;
    return AppCard(
      onTap: onTap,
      child: Column(children: [
        Row(children: [
          Expanded(child: Text('#${order.number}', style: const TextStyle(fontWeight: FontWeight.w600))),
          StatusChip(order.status),
        ]),
        const Divider(height: 20),
        Row(children: [
          SizedBox(width: 56, height: 56, child: ProductImage(url: first?.imageUrl, radius: 10, iconSize: 22)),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(first?.title ?? 'Order', maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w500)),
              Text('${order.itemCount} ${order.itemCount == 1 ? 'item' : 'items'} · ${order.sellerName ?? ''}', style: t.bodySmall),
              Text(formatDate(order.createdAt), style: t.bodySmall),
            ]),
          ),
          Text(formatPkr(order.total), style: const TextStyle(fontWeight: FontWeight.w700, color: AppColors.navy)),
        ]),
      ]),
    );
  }
}

class OrderDetailsScreen extends ConsumerWidget {
  const OrderDetailsScreen({super.key, required this.orderId});
  final String orderId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final value = ref.watch(orderProvider(orderId));
    return Scaffold(
      appBar: AppBar(title: const Text('Order details')),
      body: AsyncView(
        value: value,
        onRetry: () => ref.invalidate(orderProvider(orderId)),
        data: (o) => RefreshIndicator(
          onRefresh: () => ref.refresh(orderProvider(orderId).future),
          child: ResponsiveCenter(child: _body(context, ref, o)),
        ),
      ),
    );
  }

  Widget _body(BuildContext context, WidgetRef ref, Order o) {
    final t = Theme.of(context).textTheme;
    final b = ref.read(backendProvider);
    void refresh() {
      ref.invalidate(orderProvider(orderId));
      ref.invalidate(myOrdersProvider);
    }

    return ListView(padding: const EdgeInsets.all(16), children: [
      AppCard(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Expanded(child: Text('#${o.number}', style: t.titleMedium)),
            StatusChip(o.status),
          ]),
          const SizedBox(height: 4),
          Text('Placed ${formatDateTime(o.createdAt)} · ${o.sellerName ?? ''}', style: t.bodySmall),
          if (o.courier != null) ...[
            const Divider(height: 22),
            InfoRow(icon: Icons.local_shipping_outlined, title: o.courier!, subtitle: o.trackingNumber == null ? null : 'Tracking: ${o.trackingNumber}'),
          ],
        ]),
      ),
      const SizedBox(height: 12),
      AppCard(child: OrderTimeline(order: o)),
      const SizedBox(height: 12),
      AppCard(
        child: Column(children: [
          for (final i in o.items)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Row(children: [
                InkWell(onTap: i.productId == null ? null : () => context.push('/product/${i.productId}'), child: SizedBox(width: 56, height: 56, child: ProductImage(url: i.imageUrl, radius: 10, iconSize: 22))),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(i.title, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w500)),
                    Text('${i.variantName != null ? '${i.variantName} · ' : ''}${i.quantity} × ${formatPkr(i.unitPrice)}', style: t.bodySmall),
                    if (o.status == OrderStatus.delivered && i.productId != null) _ItemReviewActions(item: i, onWrite: (existing) => _review(context, ref, i, existing: existing)),
                  ]),
                ),
                Text(formatPkr(i.lineTotal), style: const TextStyle(fontWeight: FontWeight.w600)),
              ]),
            ),
          const Divider(height: 20),
          _row(t, 'Subtotal', formatPkr(o.subtotal)),
          _row(t, 'Shipping', o.shippingFee == 0 ? 'Free' : formatPkr(o.shippingFee)),
          if (o.discount > 0) _row(t, 'Discount${o.couponCode != null ? ' (${o.couponCode})' : ''}', '−${formatPkr(o.discount)}'),
          _row(t, 'Total', formatPkr(o.total), bold: true),
        ]),
      ),
      const SizedBox(height: 12),
      AppCard(
        child: Column(children: [
          InfoRow(icon: Icons.payments_outlined, title: o.paymentMethod.label, subtitle: 'Payment ${o.paymentStatus.label.toLowerCase()}', trailing: AppBadge(o.paymentStatus.label, tone: o.paymentStatus.tone)),
          const Divider(),
          InfoRow(
            icon: Icons.location_on_outlined,
            title: '${o.address['full_name'] ?? ''}',
            subtitle: [o.address['line1'], o.address['line2'], o.address['city'], o.address['province'], o.address['phone']].whereType<String>().where((s) => s.isNotEmpty).join(', '),
          ),
        ]),
      ),
      if (o.groupDealId != null) ...[const SizedBox(height: 12), _GroupDealOrderCard(order: o)],
      if (o.status == OrderStatus.cancelled) _RefundCard(orderId: o.id),
      if (o.isPrepaid) ...[const SizedBox(height: 12), _PaymentStatusCard(order: o)],
      if (o.status == OrderStatus.delivered) ...[const SizedBox(height: 12), StoreReviewCard(order: o)],
      if (o.cancelReason != null) Padding(padding: const EdgeInsets.only(top: 10), child: Text('Reason: ${o.cancelReason}', style: t.bodySmall)),
      const SizedBox(height: 16),
      if (o.canCancel)
        AppButton(
          label: 'Cancel order',
          variant: AppButtonVariant.secondary,
          expand: true,
          onPressed: () async {
            final reason = await showConfirmSheet(context, title: 'Cancel this order?', message: 'Stock goes back to the seller. You will not be charged.', confirmLabel: 'Cancel order', fieldLabel: 'Reason', fieldRequired: true, destructive: true);
            if (reason != null && context.mounted) {
              final ok = await runAction(context, () => b.orders.cancelOrder(o.id, reason), success: 'Order cancelled');
              if (ok) refresh();
            }
          },
        ),
      if (o.canReturn) ...[
        AppButton(
          label: 'Return or refund',
          icon: Icons.assignment_return_outlined,
          variant: AppButtonVariant.secondary,
          expand: true,
          onPressed: () async {
            final reason = await showConfirmSheet(context, title: 'Request a return', message: 'Returns are accepted within 7 days of delivery.', confirmLabel: 'Submit request', fieldLabel: 'What is wrong with the item?', fieldRequired: true);
            if (reason != null && context.mounted) {
              final ok = await runAction(context, () => b.orders.requestReturn(o.id, reason, null), success: 'Return requested');
              if (ok) refresh();
            }
          },
        ),
        const SizedBox(height: 10),
      ],
      const SizedBox(height: 10),
      Row(children: [
        Expanded(
          child: AppButton(
            label: 'Chat with seller',
            icon: Icons.chat_bubble_outline_rounded,
            variant: AppButtonVariant.text,
            onPressed: () async {
              try {
                final id = await b.messaging.startConversation(o.sellerId);
                if (context.mounted) context.push('/chat/$id?title=${Uri.encodeComponent(o.sellerName ?? 'Seller')}');
              } catch (e) {
                if (context.mounted) showAppSnack(context, friendlyError(e), error: true);
              }
            },
          ),
        ),
        Expanded(
          child: AppButton(
            label: 'Report a problem',
            icon: Icons.flag_outlined,
            variant: AppButtonVariant.text,
            onPressed: () async {
              final details = await showConfirmSheet(context, title: 'Report a problem', message: 'Our support team reviews every report and replies within 2 working days.', confirmLabel: 'Send to support', fieldLabel: 'Describe the problem', fieldRequired: true);
              if (details != null && context.mounted) {
                await runAction(context, () => b.customer.raiseDispute(orderId: o.id, sellerId: o.sellerId, subject: 'Problem with order ${o.number}', details: details), success: 'Report sent to support');
              }
            },
          ),
        ),
      ]),
    ]);
  }

  Future<void> _review(BuildContext context, WidgetRef ref, OrderItem item, {Review? existing}) async {
    var rating = existing?.rating ?? 5;
    final text = TextEditingController(text: existing?.comment ?? '');
    final submit = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) => Padding(
          padding: EdgeInsets.fromLTRB(20, 0, 20, 20 + MediaQuery.of(ctx).viewInsets.bottom),
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Text('${existing == null ? 'Review' : 'Edit your review of'} ${item.title}', maxLines: 2, style: Theme.of(ctx).textTheme.titleMedium),
            const SizedBox(height: 12),
            Row(mainAxisAlignment: MainAxisAlignment.center, children: [
              for (var i = 1; i <= 5; i++)
                IconButton(onPressed: () => setS(() => rating = i), icon: Icon(i <= rating ? Icons.star_rounded : Icons.star_outline_rounded, color: AppColors.warning, size: 34)),
            ]),
            TextField(controller: text, maxLines: 4, decoration: const InputDecoration(hintText: 'What did you like or dislike?')),
            const SizedBox(height: 16),
            FilledButton(onPressed: () => Navigator.pop(ctx, true), child: Text(existing == null ? 'Post review' : 'Update review')),
          ]),
        ),
      ),
    );
    if (submit == true && context.mounted) {
      final ok = await runAction(context, () => ref.read(backendProvider).catalog.addReview(item.productId!, rating, text.text.trim()), success: existing == null ? 'Thanks for your review' : 'Review updated');
      if (ok) {
        ref.invalidate(reviewsProvider(item.productId!));
        ref.invalidate(myReviewProvider(item.productId!));
        ref.invalidate(productProvider(item.productId!));
      }
    }
  }

  Widget _row(TextTheme t, String a, String b, {bool bold = false}) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 3),
        child: Row(children: [
          Expanded(child: Text(a, style: bold ? t.titleSmall : t.bodyMedium!.copyWith(color: AppColors.textSecondary))),
          Text(b, style: bold ? t.titleMedium : t.bodyMedium),
        ]),
      );
}

/// Shipment progress: placed → accepted → packed → shipped → delivered, with timestamps from order events.
class OrderTimeline extends StatelessWidget {
  const OrderTimeline({super.key, required this.order});
  final Order order;
  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final terminal = !OrderStatus.trackingPath.contains(order.status);
    final reached = terminal ? -1 : OrderStatus.trackingPath.indexOf(order.status);
    DateTime? at(OrderStatus s) => order.events.where((e) => e.status == s).firstOrNull?.at;
    const labels = {OrderStatus.pending: 'Order placed', OrderStatus.accepted: 'Confirmed by seller', OrderStatus.packed: 'Packed', OrderStatus.shipped: 'Handed to courier', OrderStatus.delivered: 'Delivered'};
    if (terminal) {
      return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('Status history', style: t.titleSmall),
        const SizedBox(height: 10),
        for (final e in order.events)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Row(children: [
              Icon(Icons.circle, size: 9, color: e.status.tone.foreground),
              const SizedBox(width: 10),
              Expanded(child: Text('${e.status.label}${e.note != null ? ' · ${e.note}' : ''}', style: t.bodyMedium)),
              Text(formatDateTime(e.at), style: t.bodySmall),
            ]),
          ),
      ]);
    }
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text('Tracking', style: t.titleSmall),
      const SizedBox(height: 12),
      for (var i = 0; i < OrderStatus.trackingPath.length; i++)
        IntrinsicHeight(
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Column(children: [
              Container(
                width: 22,
                height: 22,
                decoration: BoxDecoration(color: i <= reached ? AppColors.primary : Colors.white, shape: BoxShape.circle, border: Border.all(color: i <= reached ? AppColors.primary : AppColors.divider, width: 2)),
                child: i <= reached ? const Icon(Icons.check_rounded, size: 13, color: Colors.white) : null,
              ),
              if (i < OrderStatus.trackingPath.length - 1) Expanded(child: Container(width: 2, color: i < reached ? AppColors.primary : AppColors.divider)),
            ]),
            const SizedBox(width: 12),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.only(bottom: 18),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(labels[OrderStatus.trackingPath[i]]!, style: TextStyle(fontWeight: FontWeight.w600, color: i <= reached ? AppColors.navy : AppColors.textSecondary)),
                  if (at(OrderStatus.trackingPath[i]) != null) Text(formatDateTime(at(OrderStatus.trackingPath[i])!), style: t.bodySmall),
                ]),
              ),
            ),
          ]),
        ),
    ]);
  }
}

class ReturnsScreen extends ConsumerWidget {
  const ReturnsScreen({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final value = ref.watch(myReturnsProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('Returns & refunds')),
      body: AsyncView(
        value: value,
        onRetry: () => ref.invalidate(myReturnsProvider),
        data: (list) => list.isEmpty
            ? const EmptyState(icon: Icons.assignment_return_outlined, title: 'No returns', message: 'Request a return from a delivered order within 7 days.')
            : ListView.separated(
                padding: const EdgeInsets.all(16),
                itemCount: list.length,
                separatorBuilder: (_, _) => const SizedBox(height: 10),
                itemBuilder: (_, i) {
                  final r = list[i];
                  return AppCard(
                    onTap: () => context.push('/orders/${r.orderId}'),
                    child: Row(children: [
                      const IconBox(Icons.assignment_return_outlined),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text('Order #${r.orderNumber ?? ''}', style: const TextStyle(fontWeight: FontWeight.w600)),
                          Text(r.reason, maxLines: 1, overflow: TextOverflow.ellipsis, style: Theme.of(context).textTheme.bodySmall),
                          if (r.refundAmount != null) Text('Refund ${formatPkr(r.refundAmount!)}', style: Theme.of(context).textTheme.bodySmall),
                        ]),
                      ),
                      AppBadge(r.status.label, tone: r.status.tone),
                    ]),
                  );
                },
              ),
      ),
    );
  }
}


class _PaymentStatusCard extends ConsumerWidget {
  const _PaymentStatusCard({required this.order});
  final Order order;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final subs = ref.watch(paymentSubmissionsProvider(order.id)).value ?? const <PaymentSubmission>[];
    final latest = subs.firstOrNull;
    final o = order;
    final (IconData icon, Tone tone, String title, String sub) = switch (o.paymentStatus) {
      PaymentStatus.paid => (Icons.verified_rounded, Tone.success, 'Payment verified', 'The seller confirmed your ${o.paymentMethod.label} payment.'),
      PaymentStatus.failed => (Icons.error_outline_rounded, Tone.error, 'Payment not verified', latest?.rejectionReason ?? 'Submit the payment again with the correct transaction ID.'),
      _ when latest?.status == ReviewStatus.submitted => (Icons.hourglass_top_rounded, Tone.info, 'Waiting for the seller to verify', 'Txn ${latest!.transactionId} · submitted ${timeAgo(latest.createdAt)}'),
      _ => (Icons.account_balance_wallet_outlined, Tone.warning, 'Payment needed', 'Send ${formatPkr(o.total)} by ${o.paymentMethod.label} and submit the transaction ID.'),
    };
    return AppCard(
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        InfoRow(icon: icon, tone: tone, title: title, subtitle: sub),
        if (o.awaitingPayment && latest?.status != ReviewStatus.submitted)
          AppButton(label: o.paymentStatus == PaymentStatus.failed ? 'Submit payment again' : 'Pay now', icon: Icons.account_balance_wallet_outlined, onPressed: () => context.push('/pay/${o.id}')),
      ]),
    );
  }
}

/// The customer's single review of a store (one per store, edited instead of written twice).
final myStoreReviewProvider = FutureProvider.autoDispose.family<BusinessReview?, String>((ref, sellerId) => ref.watch(backendProvider).catalog.myBusinessReview(sellerId));

class StoreReviewCard extends ConsumerWidget {
  const StoreReviewCard({super.key, required this.order});
  final Order order;

  Future<void> _open(BuildContext context, WidgetRef ref, BusinessReview? existing) async {
    var rating = existing?.rating ?? 5;
    final text = TextEditingController(text: existing?.comment ?? '');
    final store = order.sellerName ?? 'the store';
    final submit = await showAppSheet<bool>(
      context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) => Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          SheetHeader(
            title: existing == null ? 'Review $store' : 'Edit your review of $store',
            message: existing == null ? null : 'You can review a store once. Your changes replace your earlier review.',
            icon: Icons.storefront_outlined,
          ),
          const SizedBox(height: 12),
          Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            for (var i = 1; i <= 5; i++)
              IconButton(tooltip: '$i star${i == 1 ? '' : 's'}', onPressed: () => setS(() => rating = i), icon: Icon(i <= rating ? Icons.star_rounded : Icons.star_outline_rounded, color: AppColors.warning, size: 36)),
          ]),
          TextField(controller: text, maxLines: 4, decoration: const InputDecoration(hintText: 'Tell other shoppers about your experience')),
          const SizedBox(height: 16),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: Text(existing == null ? 'Post review' : 'Save changes')),
        ]),
      ),
    );
    if (submit != true || !context.mounted) return;
    final b = ref.read(backendProvider).catalog;
    await runAction(
      context,
      () => existing == null
          ? b.addBusinessReview(orderId: order.id, sellerId: order.sellerId, rating: rating, comment: text.text.trim())
          : b.updateBusinessReview(existing.id, rating: rating, comment: text.text.trim()),
      success: existing == null ? 'Thanks for your review' : 'Review updated',
    );
    ref.invalidate(myStoreReviewProvider(order.sellerId));
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final mine = ref.watch(myStoreReviewProvider(order.sellerId));
    final t = Theme.of(context).textTheme;
    return mine.when(
      loading: () => const AppCard(child: SizedBox(height: 40, child: Center(child: CircularProgressIndicator(strokeWidth: 2)))),
      error: (e, _) => AppCard(child: InfoRow(icon: Icons.error_outline_rounded, title: 'Could not load your store review', subtitle: friendlyError(e), onTap: () => ref.invalidate(myStoreReviewProvider(order.sellerId)))),
      data: (r) => r == null
          ? AppCard(
              tinted: true,
              child: InfoRow(
                icon: Icons.storefront_outlined,
                title: 'How was ${order.sellerName ?? 'this store'}?',
                subtitle: "Rate the seller's service, packing and delivery",
                onTap: () => _open(context, ref, null),
              ),
            )
          : AppCard(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [
                  const Icon(Icons.storefront_outlined, size: 18, color: AppColors.success),
                  const SizedBox(width: 6),
                  Expanded(child: Text('Your review of ${order.sellerName ?? 'this store'}', style: t.titleSmall)),
                  for (var s = 1; s <= 5; s++) Icon(s <= r.rating ? Icons.star_rounded : Icons.star_outline_rounded, size: 16, color: AppColors.warning),
                ]),
                if ((r.comment ?? '').isNotEmpty) Padding(padding: const EdgeInsets.only(top: 6), child: Text(r.comment!, style: t.bodySmall, maxLines: 3, overflow: TextOverflow.ellipsis)),
                if (r.sellerReply != null) Padding(padding: const EdgeInsets.only(top: 6), child: Text('Seller: ${r.sellerReply}', style: t.bodySmall?.copyWith(fontStyle: FontStyle.italic))),
                Align(
                  alignment: Alignment.centerLeft,
                  child: TextButton.icon(onPressed: () => _open(context, ref, r), icon: const Icon(Icons.edit_outlined, size: 16), label: const Text('Edit review')),
                ),
              ]),
            ),
    );
  }
}


/// Under a delivered item: "Write a review", or the posted review with View and Edit.
class _ItemReviewActions extends ConsumerWidget {
  const _ItemReviewActions({required this.item, required this.onWrite});
  final OrderItem item;
  final void Function(Review? existing) onWrite;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final mine = ref.watch(myReviewProvider(item.productId!));
    final style = TextButton.styleFrom(padding: EdgeInsets.zero, minimumSize: const Size(0, 30), tapTargetSize: MaterialTapTargetSize.shrinkWrap);
    return mine.when(
      loading: () => const Padding(padding: EdgeInsets.symmetric(vertical: 6), child: SizedBox(width: 14, height: 14, child: CircularProgressIndicator(strokeWidth: 2))),
      error: (_, _) => TextButton(style: style, onPressed: () => onWrite(null), child: const Text('Write a review')),
      data: (r) {
        if (r == null) return TextButton(style: style, onPressed: () => onWrite(null), child: const Text('Write a review'));
        return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const SizedBox(height: 4),
          Row(children: [
            for (var s = 1; s <= 5; s++) Icon(s <= r.rating ? Icons.star_rounded : Icons.star_outline_rounded, size: 15, color: AppColors.warning),
            const SizedBox(width: 6),
            Text(r.isEdited ? 'Your review · edited' : 'Your review', style: Theme.of(context).textTheme.bodySmall),
          ]),
          Wrap(spacing: 12, children: [
            TextButton(style: style, onPressed: () => _view(context, r), child: const Text('View review')),
            TextButton(style: style, onPressed: () => onWrite(r), child: const Text('Edit review')),
          ]),
        ]);
      },
    );
  }

  void _view(BuildContext context, Review r) => showAppSheet<void>(
        context,
        builder: (ctx) => Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          SheetHeader(title: 'Your review', message: item.title, icon: Icons.rate_review_outlined),
          const SizedBox(height: 12),
          Row(children: [for (var s = 1; s <= 5; s++) Icon(s <= r.rating ? Icons.star_rounded : Icons.star_outline_rounded, color: AppColors.warning, size: 26)]),
          const SizedBox(height: 8),
          Text((r.comment ?? '').isEmpty ? 'No written comment.' : r.comment!, style: Theme.of(ctx).textTheme.bodyMedium),
          const SizedBox(height: 8),
          Text('Posted ${formatDate(r.createdAt)}${r.isEdited ? ' · edited ${formatDate(r.updatedAt!)}' : ''}', style: Theme.of(ctx).textTheme.bodySmall),
          if (r.sellerReply != null) ...[
            const Divider(height: 24),
            Text('Seller reply', style: Theme.of(ctx).textTheme.titleSmall),
            Text(r.sellerReply!, style: Theme.of(ctx).textTheme.bodyMedium),
          ],
          const SizedBox(height: 16),
          AppButton(label: 'Edit review', icon: Icons.edit_outlined, expand: true, onPressed: () {
            Navigator.pop(ctx);
            onWrite(r);
          }),
        ]),
      );
}


/// Group-deal order: why it has not shipped yet, or what happened when the deal ended.
class _GroupDealOrderCard extends ConsumerWidget {
  const _GroupDealOrderCard({required this.order});
  final Order order;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final deals = ref.watch(myJoinedDealsProvider).value ?? const <GroupDeal>[];
    final d = deals.where((x) => x.id == order.groupDealId).firstOrNull;
    final t = Theme.of(context).textTheme;
    final (icon, tone, title, body) = switch (d?.status) {
      DealStatus.succeeded => (Icons.celebration_outlined, Tone.success, 'Group deal successful', 'The group reached its target. Your order ships at the group price.'),
      DealStatus.failed => (Icons.cancel_outlined, Tone.error, 'Group deal unsuccessful', order.paymentStatus == PaymentStatus.paid || order.paymentStatus == PaymentStatus.refunded ? 'The order was cancelled and your payment is refunded.' : 'The order was cancelled. Nothing was charged.'),
      _ => (Icons.groups_outlined, Tone.info, 'Group-deal order', d == null ? 'Ships after the group reaches its target.' : '${d.joinedCount} of ${d.targetCount} confirmed · ${d.isClosing ? 'time is up, settling' : '${timeLeft(d.endsAt)} left'}. Ships after the group reaches its target.'),
    };
    return AppCard(
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        IconBox(icon, tone: tone),
        const SizedBox(width: 12),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(title, style: t.titleSmall), const SizedBox(height: 2), Text(body, style: t.bodySmall)])),
      ]),
    );
  }
}

/// Refund status for a cancelled order (pending, sent with reference, or not needed).
class _RefundCard extends ConsumerWidget {
  const _RefundCard({required this.orderId});
  final String orderId;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final r = ref.watch(orderRefundProvider(orderId)).value;
    if (r == null) return const SizedBox.shrink();
    final t = Theme.of(context).textTheme;
    final done = r.status == 'completed';
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: AppCard(
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          IconBox(done ? Icons.check_circle_outline_rounded : Icons.hourglass_top_rounded, tone: done ? Tone.success : Tone.warning),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(done ? 'Refunded ${formatPkr(r.amount)}' : (r.status == 'not_required' ? 'No refund issued' : 'Refund of ${formatPkr(r.amount)} in progress'), style: t.titleSmall),
              const SizedBox(height: 2),
              Text(
                done
                    ? 'Sent to your ${r.method.label} account${r.reference != null ? ' · Ref ${r.reference}' : ''}${r.completedAt != null ? ' · ${formatShortDate(r.completedAt!)}' : ''}'
                    : r.status == 'not_required'
                        ? (r.note ?? 'The seller reports the payment did not arrive. Contact support if you were charged.')
                        : '${r.reason}. The seller sends it back to your ${r.method.label} account and you get a notification with the reference.',
                style: t.bodySmall,
              ),
            ]),
          ),
        ]),
      ),
    );
  }
}
