import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:shopsphere_core/shopsphere_core.dart';
import 'package:uuid/uuid.dart';

import 'package:shopsphere_customer/application/state.dart';

/// Fresh seller records for the sellers in the cart (wallet approvals and couriers can change after an item was added).
final checkoutSellersProvider = FutureProvider.autoDispose.family<Map<String, Seller>, String>((ref, idsKey) async {
  final b = ref.watch(backendProvider).catalog;
  final ids = idsKey.split(',').where((e) => e.isNotEmpty).toList();
  final list = await Future.wait(ids.map(b.seller));
  return {for (final s in list) s.id: s};
});

class CheckoutScreen extends ConsumerStatefulWidget {
  const CheckoutScreen({super.key, this.buyNow = false});

  /// True when checking out a single "Buy now" item instead of the cart.
  final bool buyNow;
  @override
  ConsumerState<CheckoutScreen> createState() => _CheckoutScreenState();
}

class _CheckoutScreenState extends ConsumerState<CheckoutScreen> {
  String? _addressId;
  final Map<String, PaymentMethod> _methods = {};
  final Map<String, String> _couriers = {};
  final _coupon = TextEditingController();
  CouponCheck? _couponCheck;
  bool _checkingCoupon = false;
  bool _placing = false;
  // Same key for every retry of this checkout, so a double tap or a network retry cannot create two orders.
  final String _clientRef = const Uuid().v4();

  @override
  void dispose() {
    _coupon.dispose();
    super.dispose();
  }

  Future<void> _applyCoupon(int subtotal) async {
    if (_coupon.text.trim().isEmpty) return;
    setState(() => _checkingCoupon = true);
    try {
      final r = await ref.read(backendProvider).catalog.validateCoupon(_coupon.text, subtotal);
      setState(() => _couponCheck = r);
      if (mounted && !r.valid) showAppSnack(context, r.message, error: true);
    } catch (e) {
      if (mounted) showAppSnack(context, friendlyError(e), error: true);
    }
    if (mounted) setState(() => _checkingCoupon = false);
  }

  Future<void> _place(List<CartItem> cart) async {
    if (_placing) return;
    if (_addressId == null) return showAppSnack(context, 'Add a delivery address first', error: true);
    setState(() => _placing = true);
    try {
      final result = await ref.read(backendProvider).orders.placeOrder(
            items: cart,
            addressId: _addressId!,
            method: PaymentMethod.cod,
            methodsBySeller: _methods,
            couriersBySeller: _couriers,
            couponCode: _couponCheck?.valid == true ? _couponCheck!.code : null,
            clientRef: _clientRef,
          );
      if (widget.buyNow) {
        ref.read(buyNowProvider.notifier).clear();
        ref.invalidate(myDealsProvider);
      } else {
        ref.read(cartProvider.notifier).clear();
      }
      ref.invalidate(myOrdersProvider);
      if (mounted) context.go('/order-confirmation/${result.checkoutId}');
    } catch (e) {
      if (mounted) showAppSnack(context, friendlyError(e), error: true);
    }
    if (mounted) setState(() => _placing = false);
  }

  @override
  Widget build(BuildContext context) {
    final cart = widget.buyNow ? ref.watch(buyNowProvider) : ref.watch(cartProvider);
    final addresses = ref.watch(addressesProvider);
    final t = Theme.of(context).textTheme;
    if (cart.isEmpty) {
      return Scaffold(appBar: AppBar(title: const Text('Checkout')), body: EmptyState(icon: Icons.shopping_cart_outlined, title: 'Your cart is empty', actionLabel: 'Go shopping', onAction: () => context.go('/home')));
    }
    final bySeller = <String, List<CartItem>>{};
    for (final i in cart) {
      bySeller.putIfAbsent(i.product.sellerId, () => []).add(i);
    }
    final sellersValue = ref.watch(checkoutSellersProvider((bySeller.keys.toList()..sort()).join(',')));
    final sellers = sellersValue.value ?? const <String, Seller>{};
    var subtotal = 0, delivery = 0;
    for (final e in bySeller.entries) {
      final sub = e.value.fold(0, (a, i) => a + i.lineTotal);
      subtotal += sub;
      final s = sellers[e.key] ?? e.value.first.product.seller;
      delivery += deliveryFor(sub, s?.shippingFee ?? 0, s?.freeShippingThreshold);
    }
    final discount = _couponCheck?.valid == true ? _couponCheck!.discount : 0;
    final total = subtotal + delivery - discount;
    final list = addresses.value ?? const <Address>[];
    if (_addressId == null && list.isNotEmpty) _addressId = (list.where((a) => a.isDefault).firstOrNull ?? list.first).id;
    final selected = list.where((a) => a.id == _addressId).firstOrNull;
    final anyPrepaid = _methods.values.any((m) => m != PaymentMethod.cod);

    return Scaffold(
      appBar: AppBar(title: const Text('Checkout')),
      body: ResponsiveCenter(
        child: ListView(padding: const EdgeInsets.all(16), children: [
          _Steps(step: selected == null ? 0 : 2),
          const SizedBox(height: 16),
          Text('Delivery address', style: t.titleSmall),
          const SizedBox(height: 8),
          addresses.isLoading
              ? const SkeletonBox(height: 80, radius: 16)
              : selected == null
                  ? AppCard(onTap: () => context.push('/address-form'), child: const InfoRow(icon: Icons.add_location_alt_outlined, title: 'Add a delivery address', subtitle: 'Required to place your order', showChevron: true))
                  : AppCard(
                      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        const Icon(Icons.location_on_outlined, color: AppColors.primary),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            Text('${selected.label} · ${selected.fullName}', style: const TextStyle(fontWeight: FontWeight.w600)),
                            const SizedBox(height: 2),
                            Text('${selected.singleLine}, ${selected.province}', style: t.bodySmall),
                            Text(selected.phone, style: t.bodySmall),
                          ]),
                        ),
                        TextButton(
                          onPressed: () async {
                            final id = await context.push<String>('/addresses');
                            if (id != null) setState(() => _addressId = id);
                          },
                          child: const Text('Change'),
                        ),
                      ]),
                    ),
          const SizedBox(height: 18),
          Text('Shipping & payment by seller', style: t.titleSmall),
          const SizedBox(height: 4),
          Text('Each seller ships and gets paid separately. Choose how to pay each one.', style: t.bodySmall),
          const SizedBox(height: 8),
          if (sellersValue.isLoading && sellers.isEmpty) const SkeletonBox(height: 160, radius: 16),
          if (sellersValue.hasError) ErrorState(error: sellersValue.error!, onRetry: () => ref.invalidate(checkoutSellersProvider)),
          for (final e in bySeller.entries)
            if (sellers[e.key] != null)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: _SellerCheckoutCard(
                  seller: sellers[e.key]!,
                  items: e.value,
                  method: _methods[e.key] ?? PaymentMethod.cod,
                  courier: _couriers[e.key],
                  onMethod: (m) => setState(() => _methods[e.key] = m),
                  onCourier: (c) => setState(() => c == null ? _couriers.remove(e.key) : _couriers[e.key] = c),
                ),
              ),
          const SizedBox(height: 6),
          Text('Coupon', style: t.titleSmall),
          const SizedBox(height: 8),
          Row(children: [
            Expanded(
              child: TextField(
                controller: _coupon,
                textCapitalization: TextCapitalization.characters,
                onChanged: (_) => setState(() => _couponCheck = null),
                decoration: InputDecoration(
                  hintText: 'Enter coupon code',
                  prefixIcon: const Icon(Icons.local_offer_outlined),
                  suffixIcon: _couponCheck?.valid == true ? const Icon(Icons.check_circle_rounded, color: AppColors.success) : null,
                ),
              ),
            ),
            const SizedBox(width: 10),
            AppButton(label: 'Apply', variant: AppButtonVariant.secondary, loading: _checkingCoupon, onPressed: () => _applyCoupon(subtotal)),
          ]),
          if (_couponCheck?.valid == true) Padding(padding: const EdgeInsets.only(top: 6), child: Text('${_couponCheck!.message}: −${formatPkr(discount)}', style: t.bodySmall!.copyWith(color: AppColors.success))),
          const SizedBox(height: 18),
          Text('Order summary', style: t.titleSmall),
          const SizedBox(height: 8),
          AppCard(
            child: Column(children: [
              _row(t, 'Items (${cart.fold(0, (a, i) => a + i.quantity)})', formatPkr(subtotal)),
              _row(t, 'Shipping', delivery == 0 ? 'Free' : formatPkr(delivery)),
              if (discount > 0) _row(t, 'Coupon', '−${formatPkr(discount)}'),
              const Divider(height: 20),
              _row(t, 'Total', formatPkr(total), bold: true),
            ]),
          ),
          const SizedBox(height: 8),
          if (anyPrepaid)
            Text('After placing the order you will see the seller\'s JazzCash/Easypaisa account. Send the amount and submit the transaction ID; the seller verifies it before shipping.', style: t.bodySmall),
          const SizedBox(height: 4),
          Text('By placing this order you agree to the seller\'s return policy.', style: t.bodySmall),
        ]),
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
          child: AppButton(label: 'Place Order · ${formatPkr(total)}', icon: Icons.lock_outline_rounded, expand: true, loading: _placing, onPressed: selected == null || sellers.length != bySeller.length ? null : () => _place(cart)),
        ),
      ),
    );
  }

  Widget _row(TextTheme t, String a, String b, {bool bold = false}) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(children: [
          Expanded(child: Text(a, style: bold ? t.titleSmall : t.bodyMedium!.copyWith(color: AppColors.textSecondary))),
          Text(b, style: bold ? t.titleMedium : t.bodyMedium),
        ]),
      );
}

class _SellerCheckoutCard extends StatelessWidget {
  const _SellerCheckoutCard({required this.seller, required this.items, required this.method, required this.courier, required this.onMethod, required this.onCourier});
  final Seller seller;
  final List<CartItem> items;
  final PaymentMethod method;
  final String? courier;
  final ValueChanged<PaymentMethod> onMethod;
  final ValueChanged<String?> onCourier;
  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final sub = items.fold(0, (a, i) => a + i.lineTotal);
    final fee = deliveryFor(sub, seller.shippingFee, seller.freeShippingThreshold);
    return AppCard(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          const Icon(Icons.storefront_outlined, size: 18, color: AppColors.textSecondary),
          const SizedBox(width: 6),
          Expanded(child: Text(seller.storeName, style: const TextStyle(fontWeight: FontWeight.w600))),
          Text(formatPkr(sub + fee), style: const TextStyle(fontWeight: FontWeight.w700)),
        ]),
        Text('${items.length} ${items.length == 1 ? 'item' : 'items'} · ${fee == 0 ? 'free delivery' : 'delivery ${formatPkr(fee)}'} · ships within ${seller.shipsWithinHours}h', style: t.bodySmall),
        const SizedBox(height: 8),
        for (final i in items)
          Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Expanded(
                  child: Text('${i.product.title}${i.variant != null ? ' (${i.variant!.name})' : ''} × ${i.quantity}', maxLines: 2, overflow: TextOverflow.ellipsis, style: t.bodySmall?.copyWith(color: AppColors.text)),
                ),
                const SizedBox(width: 6),
                Text(formatPkr(i.lineTotal), style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
              ]),
              if (i.isGroupDeal)
                Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Wrap(spacing: 6, crossAxisAlignment: WrapCrossAlignment.center, children: [
                    const AppBadge('Group price', tone: Tone.success),
                    Text(formatPkr(i.regularPrice * i.quantity), style: t.bodySmall?.copyWith(decoration: TextDecoration.lineThrough)),
                  ]),
                ),
            ]),
          ),
        const Divider(height: 20),
        RadioGroup<PaymentMethod>(
          groupValue: method,
          onChanged: (v) => onMethod(v ?? PaymentMethod.cod),
          child: Column(children: [
            for (final m in seller.checkoutMethods)
              RadioListTile<PaymentMethod>(
                value: m,
                dense: true,
                contentPadding: EdgeInsets.zero,
                secondary: _PayLogo(m),
                title: Text(m.label, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
                subtitle: Text(
                    switch (m) {
                      PaymentMethod.cod => m.hint,
                      PaymentMethod.bankTransfer => 'Transfer to the seller\'s bank account (IBFT / Raast), then submit the reference',
                      _ => 'Send to the seller\'s ${m.label}, then submit the transaction ID',
                    },
                    style: t.bodySmall),
              ),
          ]),
        ),
        if (seller.couriers.isNotEmpty) ...[
          const SizedBox(height: 4),
          DropdownButtonFormField<String?>(
            initialValue: courier,
            isDense: true,
            isExpanded: true,
            decoration: const InputDecoration(labelText: 'Preferred courier', prefixIcon: Icon(Icons.local_shipping_outlined)),
            items: [const DropdownMenuItem<String?>(value: null, child: Text('Seller\'s choice')), for (final c in seller.couriers) DropdownMenuItem<String?>(value: c, child: Text(c))],
            onChanged: onCourier,
          ),
        ],
      ]),
    );
  }
}

class _PayLogo extends StatelessWidget {
  const _PayLogo(this.m);
  final PaymentMethod m;
  @override
  Widget build(BuildContext context) => m == PaymentMethod.cod
      ? Container(
          width: 34,
          height: 34,
          alignment: Alignment.center,
          decoration: BoxDecoration(color: AppColors.successTint, borderRadius: BorderRadius.circular(10)),
          child: const Icon(Icons.payments_outlined, size: 18, color: AppColors.success),
        )
      : m == PaymentMethod.bankTransfer
          ? Container(
              width: 34,
              height: 34,
              alignment: Alignment.center,
              decoration: BoxDecoration(color: AppColors.lightBlue, borderRadius: BorderRadius.circular(10)),
              child: const Icon(Icons.account_balance_rounded, size: 18, color: AppColors.navy),
            )
          : ProviderBadge(provider: providerForMethod(m), size: 34);
}

class _Steps extends StatelessWidget {
  const _Steps({required this.step});
  final int step;
  @override
  Widget build(BuildContext context) {
    const labels = ['Address', 'Shipping', 'Payment'];
    return Row(children: [
      for (var i = 0; i < labels.length; i++) ...[
        if (i > 0) Expanded(child: Container(height: 2, color: i <= step ? AppColors.primary : AppColors.divider)),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 3),
          child: Row(children: [
            CircleAvatar(
              radius: 11,
              backgroundColor: i <= step ? AppColors.primary : Colors.white,
              child: i < step ? const Icon(Icons.check_rounded, size: 13, color: Colors.white) : Text('${i + 1}', style: TextStyle(fontSize: 11, color: i <= step ? Colors.white : AppColors.textSecondary)),
            ),
            const SizedBox(width: 4),
            Text(labels[i], style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600, color: i == step ? AppColors.navy : AppColors.textSecondary)),
          ]),
        ),
      ],
    ]);
  }
}

class AddressesScreen extends ConsumerWidget {
  const AddressesScreen({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final value = ref.watch(addressesProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('Addresses')),
      floatingActionButton: FloatingActionButton.extended(onPressed: () => context.push('/address-form'), icon: const Icon(Icons.add_rounded), label: const Text('Add address')),
      body: AsyncView(
        value: value,
        onRetry: () => ref.invalidate(addressesProvider),
        data: (list) => list.isEmpty
            ? EmptyState(icon: Icons.location_on_outlined, title: 'No saved addresses', message: 'Add where you want your orders delivered.', actionLabel: 'Add address', onAction: () => context.push('/address-form'))
            : ListView.separated(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
                itemCount: list.length,
                separatorBuilder: (_, _) => const SizedBox(height: 10),
                itemBuilder: (_, i) {
                  final a = list[i];
                  return AppCard(
                    onTap: () => context.canPop() ? context.pop(a.id) : null,
                    child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      IconBox(a.label.toLowerCase() == 'office' ? Icons.business_outlined : Icons.home_outlined),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Row(children: [
                            Text(a.label, style: const TextStyle(fontWeight: FontWeight.w600)),
                            if (a.isDefault) const Padding(padding: EdgeInsets.only(left: 6), child: AppBadge('Default')),
                          ]),
                          Text(a.fullName, style: Theme.of(context).textTheme.bodySmall),
                          Text('${a.singleLine}, ${a.province}', style: Theme.of(context).textTheme.bodySmall),
                          Text(a.phone, style: Theme.of(context).textTheme.bodySmall),
                        ]),
                      ),
                      PopupMenuButton<String>(
                        onSelected: (v) async {
                          if (v == 'edit') {
                            context.push('/address-form', extra: a);
                          } else {
                            final ok = await runAction(context, () => ref.read(backendProvider).customer.deleteAddress(a.id!), success: 'Address removed');
                            if (ok) ref.invalidate(addressesProvider);
                          }
                        },
                        itemBuilder: (_) => const [PopupMenuItem(value: 'edit', child: Text('Edit')), PopupMenuItem(value: 'delete', child: Text('Delete'))],
                      ),
                    ]),
                  );
                },
              ),
      ),
    );
  }
}

class AddressFormScreen extends ConsumerStatefulWidget {
  const AddressFormScreen({super.key, this.address});
  final Address? address;
  @override
  ConsumerState<AddressFormScreen> createState() => _AddressFormScreenState();
}

class _AddressFormScreenState extends ConsumerState<AddressFormScreen> {
  final _form = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.address?.fullName ?? ref.read(profileProvider).value?.fullName ?? '');
  late final _phone = TextEditingController(text: widget.address?.phone ?? '');
  late final _line1 = TextEditingController(text: widget.address?.line1 ?? '');
  late final _line2 = TextEditingController(text: widget.address?.line2 ?? '');
  late final _postal = TextEditingController(text: widget.address?.postalCode ?? '');
  late String _label = widget.address?.label ?? 'Home';
  PkLocation? _loc;
  late bool _default = widget.address?.isDefault ?? true;
  bool _saving = false;

  @override
  void dispose() {
    for (final c in [_name, _phone, _line1, _line2, _postal]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate() || !(_loc?.isComplete ?? false)) return;
    setState(() => _saving = true);
    final loc = _loc!;
    final ok = await runAction(
      context,
      () => ref.read(backendProvider).customer.saveAddress(Address(
            id: widget.address?.id,
            label: _label,
            fullName: _name.text.trim(),
            phone: Validators.normalisePkPhone(_phone.text) ?? _phone.text.trim(),
            line1: _line1.text.trim(),
            line2: _line2.text.trim().isEmpty ? null : _line2.text.trim(),
            city: loc.city!,
            province: loc.province!,
            district: loc.district,
            tehsil: loc.tehsil,
            postalCode: _postal.text.trim().isEmpty ? null : _postal.text.trim(),
            isDefault: _default,
          )),
      success: 'Address saved',
    );
    if (mounted) setState(() => _saving = false);
    if (ok && mounted) {
      ref.invalidate(addressesProvider);
      context.pop();
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: Text(widget.address == null ? 'Add address' : 'Edit address')),
        body: ResponsiveCenter(
          child: Form(
            key: _form,
            child: ListView(padding: const EdgeInsets.all(16), children: [
              Wrap(spacing: 8, children: [for (final l in ['Home', 'Office', 'Other']) ChoiceChip(label: Text(l), selected: _label == l, onSelected: (_) => setState(() => _label = l))]),
              const SizedBox(height: 16),
              TextFormField(controller: _name, textCapitalization: TextCapitalization.words, validator: (v) => Validators.required(v, 'Full name'), decoration: const InputDecoration(labelText: 'Full name')),
              const SizedBox(height: 12),
              TextFormField(controller: _phone, keyboardType: TextInputType.phone, validator: Validators.pkPhone, decoration: const InputDecoration(labelText: 'Mobile number', hintText: '0300 1234567')),
              const SizedBox(height: 12),
              TextFormField(controller: _line1, validator: (v) => Validators.required(v, 'Address'), decoration: const InputDecoration(labelText: 'House / street / area', hintText: 'House 12, Street 4, DHA Phase 5')),
              const SizedBox(height: 12),
              TextFormField(controller: _line2, decoration: const InputDecoration(labelText: 'Landmark (optional)')),
              const SizedBox(height: 12),
              Builder(builder: (context) {
                final locs = ref.watch(pkLocationsProvider).value;
                if (_loc == null && locs != null) {
                  final a = widget.address;
                  final p = ref.read(profileProvider).value;
                  _loc = a != null
                      ? locs.resolve(province: a.province, district: a.district, city: a.city, tehsil: a.tehsil)
                      : locs.resolve(province: p?.province, district: p?.district, city: p?.city);
                }
                return LocationPickerFields(value: _loc ?? const PkLocation(), onChanged: (l) => setState(() => _loc = l));
              }),
              const SizedBox(height: 12),
              TextFormField(controller: _postal, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Postal code (optional)')),
              SwitchListTile(contentPadding: EdgeInsets.zero, value: _default, onChanged: (v) => setState(() => _default = v), title: const Text('Use as default address')),
              const SizedBox(height: 12),
              AppButton(label: 'Save address', expand: true, loading: _saving, onPressed: _save),
            ]),
          ),
        ),
      );
}

class OrderConfirmationScreen extends ConsumerWidget {
  const OrderConfirmationScreen({super.key, required this.checkoutId});
  final String checkoutId;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final value = ref.watch(checkoutOrdersProvider(checkoutId));
    final t = Theme.of(context).textTheme;
    return Scaffold(
      body: SafeArea(
        child: ResponsiveCenter(
          child: AsyncView(
            value: value,
            onRetry: () => ref.invalidate(checkoutOrdersProvider(checkoutId)),
            data: (orders) {
              final total = orders.fold(0, (a, o) => a + o.total);
              return ListView(padding: const EdgeInsets.all(24), children: [
                const SizedBox(height: 24),
                const Center(child: IconBox(Icons.check_rounded, tone: Tone.success, size: 84)),
                const SizedBox(height: 20),
                Text('Order placed', textAlign: TextAlign.center, style: t.headlineSmall),
                const SizedBox(height: 6),
                Text(
                  (orders.length > 1 ? 'Your cart was split into ${orders.length} orders, one per seller. Each seller will confirm and ship separately.' : 'The seller will confirm your order shortly.') + (orders.any((o) => o.awaitingPayment) ? ' Complete your JazzCash/Easypaisa payment below.' : ''),
                  textAlign: TextAlign.center,
                  style: t.bodyMedium!.copyWith(color: AppColors.textSecondary),
                ),
                const SizedBox(height: 24),
                for (final o in orders)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: AppCard(
                      onTap: () => context.go('/orders/${o.id}'),
                      child: Column(children: [
                        Row(children: [
                          Expanded(
                            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                              Text('#${o.number}', style: const TextStyle(fontWeight: FontWeight.w600)),
                              Text('${o.sellerName ?? 'Seller'} · ${o.paymentMethod.label}', style: t.bodySmall),
                            ]),
                          ),
                          Text(formatPkr(o.total), style: const TextStyle(fontWeight: FontWeight.w700)),
                        ]),
                        if (o.awaitingPayment) ...[
                          const SizedBox(height: 10),
                          AppButton(label: 'Pay ${formatPkr(o.total)} with ${o.paymentMethod.label}', icon: Icons.account_balance_wallet_outlined, expand: true, onPressed: () => context.push('/pay/${o.id}')),
                        ],
                      ]),
                    ),
                  ),
                const SizedBox(height: 6),
                Text('Total ${formatPkr(total)}${orders.isNotEmpty && orders.first.paymentMethod == PaymentMethod.cod ? ' · pay in cash when it arrives' : ''}', textAlign: TextAlign.center, style: t.titleSmall),
                const SizedBox(height: 28),
                AppButton(label: 'Track my orders', expand: true, onPressed: () => context.go('/orders')),
                const SizedBox(height: 10),
                AppButton(label: 'Continue shopping', variant: AppButtonVariant.secondary, expand: true, onPressed: () => context.go('/home')),
              ]);
            },
          ),
        ),
      ),
    );
  }
}
