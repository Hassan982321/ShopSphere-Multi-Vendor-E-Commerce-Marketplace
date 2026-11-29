import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:shopsphere_core/shopsphere_core.dart';

import 'package:shopsphere_customer/application/state.dart';

final paymentSubmissionsProvider = FutureProvider.autoDispose.family<List<PaymentSubmission>, String>((ref, orderId) => ref.watch(backendProvider).orders.paymentSubmissions(orderId));
final sellerAccountProvider = FutureProvider.autoDispose.family<PaymentAccount?, (String, PaymentMethod)>((ref, k) => ref.watch(backendProvider).orders.sellerPaymentAccount(k.$1, k.$2));

/// Manual JazzCash / Easypaisa payment for one order: shows the seller's account, the amount, and collects
/// the transaction ID and a screenshot. The order is marked paid only after the seller verifies it.
class PayOrderScreen extends ConsumerStatefulWidget {
  const PayOrderScreen({super.key, required this.orderId});
  final String orderId;
  @override
  ConsumerState<PayOrderScreen> createState() => _PayOrderScreenState();
}

class _PayOrderScreenState extends ConsumerState<PayOrderScreen> {
  final _form = GlobalKey<FormState>();
  final _txn = TextEditingController();
  PickedImage? _proof;
  bool _busy = false;

  @override
  void dispose() {
    _txn.dispose();
    super.dispose();
  }

  Future<void> _submit(Order o) async {
    if (_busy || !_form.currentState!.validate()) return;
    if (_proof == null) {
      final go = await showAppDialog(context, title: 'Submit without a screenshot?', message: 'A screenshot helps the seller verify your payment faster.', icon: Icons.image_outlined, confirmLabel: 'Submit anyway', cancelLabel: 'Add screenshot');
      if (!go) return;
    }
    if (!mounted) return;
    setState(() => _busy = true);
    final ok = await runAction(
      context,
      () => ref.read(backendProvider).orders.submitOrderPayment(orderId: o.id, transactionId: _txn.text, proof: _proof?.bytes, fileName: _proof?.name),
    );
    if (!mounted) return;
    setState(() => _busy = false);
    if (ok) {
      ref.invalidate(paymentSubmissionsProvider(o.id));
      ref.invalidate(orderProvider(o.id));
      ref.invalidate(myOrdersProvider);
      await showAppDialog(context, title: 'Payment submitted', message: 'The seller will check your transfer and confirm. You will get a notification.', icon: Icons.check_rounded, tone: Tone.success);
      if (mounted) context.pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final order = ref.watch(orderProvider(widget.orderId));
    return Scaffold(
      appBar: AppBar(title: const Text('Pay for your order')),
      body: AsyncView(
        value: order,
        onRetry: () => ref.invalidate(orderProvider(widget.orderId)),
        data: (o) {
          final account = ref.watch(sellerAccountProvider((o.sellerId, o.paymentMethod)));
          final subs = ref.watch(paymentSubmissionsProvider(o.id)).value ?? const <PaymentSubmission>[];
          final waiting = subs.where((s) => s.status == ReviewStatus.submitted).firstOrNull;
          final t = Theme.of(context).textTheme;
          if (o.paymentStatus == PaymentStatus.paid) {
            return const EmptyState(icon: Icons.verified_rounded, title: 'This order is paid', message: 'The seller verified your payment.');
          }
          return ResponsiveCenter(
            child: ListView(padding: const EdgeInsets.all(16), children: [
              AppCard(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('Order #${o.number}', style: t.titleMedium),
                  Text('${o.sellerName ?? 'Seller'} · ${o.paymentMethod.label}', style: t.bodySmall),
                  const Divider(height: 22),
                  Row(children: [
                    Expanded(child: Text('Amount to send', style: t.bodyMedium!.copyWith(color: AppColors.textSecondary))),
                    Text(formatPkr(o.total), style: t.headlineSmall!.copyWith(color: AppColors.primary)),
                  ]),
                ]),
              ),
              const SizedBox(height: 12),
              account.when(
                loading: () => const SkeletonBox(height: 160, radius: 20),
                error: (e, _) => ErrorState(error: e, onRetry: () => ref.invalidate(sellerAccountProvider((o.sellerId, o.paymentMethod)))),
                data: (acc) {
                  if (acc == null || !acc.isAvailable) {
                    return const AppCard(child: InfoRow(icon: Icons.error_outline_rounded, tone: Tone.error, title: 'This seller no longer accepts this method', subtitle: 'Chat with the seller or cancel the order.'));
                  }
                  return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                    Text('Send the money to', style: t.titleSmall),
                    const SizedBox(height: 10),
                    PaymentAccountCard(account: acc, amount: o.total),
                    const SizedBox(height: 8),
                    Text(
                      acc.isWallet
                          ? 'Open your ${acc.providerName} app › Send money › enter the number above and exactly ${formatPkr(o.total)}. Then enter the transaction ID below.'
                          : 'Transfer exactly ${formatPkr(o.total)} by IBFT / Raast to the IBAN above, using order #${o.number} as the reference. Then enter the transaction ID below.',
                      style: t.bodySmall,
                    ),
                  ]);
                },
              ),
              const SizedBox(height: 12),
              if (waiting != null)
                AppCard(
                  child: InfoRow(icon: Icons.hourglass_top_rounded, tone: Tone.info, title: 'Waiting for the seller to verify', subtitle: 'Txn ${waiting.transactionId} · submitted ${timeAgo(waiting.createdAt)}'),
                )
              else
                AppCard(
                  child: Form(
                    key: _form,
                    child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                      Text('Confirm your payment', style: t.titleSmall),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: _txn,
                        textCapitalization: TextCapitalization.characters,
                        validator: (v) => (v == null || v.trim().length < 4) ? 'Enter the transaction ID from your ${o.paymentMethod.label} receipt' : null,
                        decoration: const InputDecoration(labelText: 'Transaction ID / reference', prefixIcon: Icon(Icons.tag_rounded)),
                      ),
                      const SizedBox(height: 12),
                      InkWell(
                        borderRadius: BorderRadius.circular(14),
                        onTap: () async {
                          final img = await pickAndCropImage(context, shape: CropShape.free, title: 'Payment screenshot');
                          if (img != null) setState(() => _proof = img);
                        },
                        child: Container(
                          height: 140,
                          decoration: BoxDecoration(color: AppColors.background, borderRadius: BorderRadius.circular(14), border: Border.all(color: AppColors.divider)),
                          child: _proof == null
                              ? const Center(child: Column(mainAxisSize: MainAxisSize.min, children: [Icon(Icons.add_photo_alternate_outlined, color: AppColors.primary, size: 32), SizedBox(height: 6), Text('Add payment screenshot', style: TextStyle(color: AppColors.primary, fontWeight: FontWeight.w600))]))
                              : ClipRRect(borderRadius: BorderRadius.circular(14), child: Image.memory(_proof!.bytes, fit: BoxFit.cover, width: double.infinity)),
                        ),
                      ),
                      const SizedBox(height: 16),
                      AppButton(label: 'Submit payment', icon: Icons.send_rounded, expand: true, loading: _busy, onPressed: () => _submit(o)),
                      const SizedBox(height: 8),
                      Text('Your order is marked paid only after the seller confirms the money arrived.', style: t.bodySmall),
                    ]),
                  ),
                ),
              if (subs.isNotEmpty) ...[
                SectionHeader('Payment history', padding: const EdgeInsets.only(top: 18, bottom: 8)),
                for (final s in subs)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: AppCard(
                      child: InfoRow(
                        icon: s.status == ReviewStatus.approved ? Icons.verified_rounded : s.status == ReviewStatus.rejected ? Icons.cancel_outlined : Icons.schedule_rounded,
                        tone: s.status == ReviewStatus.approved ? Tone.success : s.status == ReviewStatus.rejected ? Tone.error : Tone.info,
                        title: '${s.method.label} · ${formatPkr(s.amount)}',
                        subtitle: 'Txn ${s.transactionId} · ${s.status.label}${s.rejectionReason != null ? ' · ${s.rejectionReason}' : ''}',
                      ),
                    ),
                  ),
              ],
            ]),
          );
        },
      ),
    );
  }
}

