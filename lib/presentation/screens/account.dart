import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:shopsphere_core/shopsphere_core.dart';

import 'package:shopsphere_customer/application/state.dart';
import 'package:shopsphere_customer/presentation/widgets/widgets.dart';

class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authStateProvider).value;
    final t = Theme.of(context).textTheme;
    if (user == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Profile')),
        body: ListView(padding: const EdgeInsets.all(16), children: [
          AppCard(
            child: Column(children: [
              const IconBox(Icons.person_outline_rounded, size: 64),
              const SizedBox(height: 12),
              Text('Sign in to ShopSphere', style: t.titleMedium),
              const SizedBox(height: 4),
              Text('Track orders, save items, post requests and earn loyalty points.', textAlign: TextAlign.center, style: t.bodySmall),
              const SizedBox(height: 16),
              AppButton(label: 'Sign in or create account', expand: true, onPressed: () => context.push('/welcome')),
            ]),
          ),
          const SizedBox(height: 16),
          RowGroup(children: [
            InfoRow(icon: Icons.help_outline_rounded, title: 'Help & support', onTap: () => context.push('/help')),
            InfoRow(icon: Icons.info_outline_rounded, title: 'About ShopSphere', onTap: () => context.push('/about')),
          ]),
        ]),
      );
    }
    final profile = ref.watch(profileProvider);
    final orders = ref.watch(myOrdersProvider).value ?? const <Order>[];
    final requests = ref.watch(myRequestsProvider).value ?? const <ProductRequest>[];
    final wish = ref.watch(wishlistProvider).value?.length ?? 0;
    final p = profile.value;
    return Scaffold(
      appBar: AppBar(title: const Text('Profile'), actions: [IconButton(tooltip: 'Account settings', onPressed: () => context.push('/security'), icon: const Icon(Icons.settings_outlined))]),
      body: RefreshIndicator(
        onRefresh: () async {
          ref.invalidate(profileProvider);
          ref.invalidate(myOrdersProvider);
          ref.invalidate(myRequestsProvider);
        },
        child: ResponsiveCenter(
          child: ListView(padding: const EdgeInsets.all(16), children: [
            AppCard(
              padding: const EdgeInsets.all(14),
              child: Row(children: [
                CircleAvatar(radius: 28, backgroundColor: AppColors.primary, child: Text(p?.initials ?? '…', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600, fontSize: 18))),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(p?.fullName.isNotEmpty == true ? p!.fullName : 'ShopSphere customer', style: t.titleMedium),
                    Text([user.email ?? user.phone ?? '', if (p?.city != null) p!.city!].join(' · '), style: t.bodySmall),
                  ]),
                ),
                IconButton.filledTonal(tooltip: 'Edit profile', onPressed: () => context.push('/edit-profile'), icon: const Icon(Icons.edit_outlined, size: 18)),
              ]),
            ),
            const SizedBox(height: 12),
            AppCard(
              color: AppColors.navy,
              onTap: () => context.push('/loyalty'),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      const Text('Loyalty points', style: TextStyle(color: Color(0xFFAFC0E6), fontSize: 12)),
                      Text('${p?.loyaltyPoints ?? 0}  ·  ${p?.loyaltyTier ?? 'Member'}', style: t.titleLarge!.copyWith(color: Colors.white)),
                    ]),
                  ),
                  const Icon(Icons.workspace_premium_outlined, color: Colors.white),
                ]),
                const SizedBox(height: 10),
                ClipRRect(
                  borderRadius: BorderRadius.circular(9),
                  child: LinearProgressIndicator(
                    value: p == null || p.pointsToNextTier == 0 ? 1 : p.loyaltyPoints / (p.loyaltyPoints + p.pointsToNextTier),
                    minHeight: 5,
                    color: Colors.white,
                    backgroundColor: Colors.white24,
                  ),
                ),
                const SizedBox(height: 6),
                Text(p == null || p.pointsToNextTier == 0 ? 'Top tier reached' : '${p.pointsToNextTier} points to the next tier', style: const TextStyle(color: Color(0xFFAFC0E6), fontSize: 12)),
              ]),
            ),
            const SizedBox(height: 12),
            Row(children: [
              for (final s in [
                (Icons.receipt_long_outlined, 'Orders', '${orders.length}', '/orders'),
                (Icons.favorite_border_rounded, 'Wishlist', '$wish', '/wishlist'),
                (Icons.campaign_outlined, 'Requests', '${requests.length}', '/requests'),
                (Icons.groups_outlined, 'Groups', '', '/group-deals'),
              ])
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    child: AppCard(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      onTap: () => s.$4 == '/wishlist' ? context.go(s.$4) : context.push(s.$4),
                      child: Column(children: [
                        Icon(s.$1, color: AppColors.primary),
                        const SizedBox(height: 4),
                        if (s.$3.isNotEmpty) Text(s.$3, style: const TextStyle(fontWeight: FontWeight.w700)),
                        Text(s.$2, style: t.bodySmall!.copyWith(fontSize: 11)),
                      ]),
                    ),
                  ),
                ),
            ]),
            const SizedBox(height: 12),
            RowGroup(children: [
              InfoRow(icon: Icons.campaign_outlined, title: 'My requests', subtitle: 'Reverse Shopping: sellers send you offers', onTap: () => context.push('/requests')),
              InfoRow(icon: Icons.trending_down_rounded, title: 'Price alerts', onTap: () => context.push('/price-alerts')),
              InfoRow(icon: Icons.bookmark_border_rounded, title: 'Saved searches', onTap: () => context.push('/saved-searches')),
              InfoRow(icon: Icons.card_giftcard_rounded, title: 'Gift lists', onTap: () => context.push('/gift-lists')),
              InfoRow(icon: Icons.compare_arrows_rounded, title: 'Compare products', onTap: () => context.push('/compare')),
              InfoRow(icon: Icons.chat_bubble_outline_rounded, title: 'Messages', trailing: CountBadge(count: ref.watch(unreadMessagesProvider(false)).value ?? 0, child: const SizedBox(width: 8, height: 8)), onTap: () => context.push('/messages')),
            ]),
            const SizedBox(height: 12),
            RowGroup(children: [
              InfoRow(icon: Icons.people_outline_rounded, title: 'Refer a friend', subtitle: 'Earn 200 points per friend', onTap: () => context.push('/referral')),
              InfoRow(icon: Icons.location_on_outlined, title: 'Addresses', onTap: () => context.push('/addresses')),
              InfoRow(icon: Icons.assignment_return_outlined, title: 'Returns & refunds', onTap: () => context.push('/returns')),
              InfoRow(icon: Icons.notifications_none_rounded, title: 'Notifications', onTap: () => context.push('/notifications')),
              InfoRow(icon: Icons.manage_accounts_outlined, title: 'Account settings', onTap: () => context.push('/security')),
            ]),
            const SizedBox(height: 12),
            RowGroup(children: [
              InfoRow(icon: Icons.storefront_outlined, title: 'Sell on ShopSphere', subtitle: 'Use the ShopSphere Seller app with this account'),
              InfoRow(icon: Icons.support_agent_rounded, title: 'Help & support', subtitle: 'Email, call or WhatsApp', onTap: () => context.push('/support')),
              InfoRow(icon: Icons.info_outline_rounded, title: 'About ShopSphere', onTap: () => context.push('/about')),
              InfoRow(
                icon: Icons.logout_rounded,
                title: 'Log out',
                tone: Tone.error,
                showChevron: false,
                onTap: () async {
                  final ok = await showAppDialog(context, title: 'Log out of ShopSphere?', message: 'Your cart stays on this phone.', icon: Icons.logout_rounded, confirmLabel: 'Log out', cancelLabel: 'Cancel', destructive: true);
                  if (ok) await ref.read(backendProvider).auth.signOut();
                },
              ),
            ]),
          ]),
        ),
      ),
    );
  }
}

class EditProfileScreen extends ConsumerStatefulWidget {
  const EditProfileScreen({super.key});
  @override
  ConsumerState<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends ConsumerState<EditProfileScreen> {
  final _form = GlobalKey<FormState>();
  late final Profile? _p = ref.read(profileProvider).value;
  late final _name = TextEditingController(text: _p?.fullName ?? '');
  late final _phone = TextEditingController(text: _p?.phone ?? '');
  PkCityRef? _city;
  bool _cityResolved = false;
  bool _saving = false;

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_p == null || !_form.currentState!.validate()) return;
    setState(() => _saving = true);
    final ok = await runAction(
      context,
      () => ref.read(backendProvider).auth.updateProfile(_p.copyWith(fullName: _name.text.trim(), phone: _phone.text.isEmpty ? null : Validators.normalisePkPhone(_phone.text), city: _city?.city, district: _city?.district, province: _city?.province)),
      success: 'Profile updated',
    );
    if (mounted) setState(() => _saving = false);
    if (ok && mounted) {
      ref.invalidate(profileProvider);
      context.pop();
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Edit profile')),
        body: ResponsiveCenter(
          child: Form(
            key: _form,
            child: ListView(padding: const EdgeInsets.all(16), children: [
              TextFormField(controller: _name, validator: (v) => Validators.required(v, 'Name'), decoration: const InputDecoration(labelText: 'Full name')),
              const SizedBox(height: 12),
              TextFormField(controller: _phone, keyboardType: TextInputType.phone, validator: (v) => Validators.pkPhone(v, optional: true), decoration: const InputDecoration(labelText: 'Mobile number', hintText: '0300 1234567')),
              const SizedBox(height: 12),
              Builder(builder: (context) {
                final locs = ref.watch(pkLocationsProvider).value;
                if (!_cityResolved && locs != null) {
                  _cityResolved = true;
                  _city = locs.findCity(_p?.city, district: _p?.district);
                }
                return CityPickerField(value: _city, required: false, onChanged: (c) => setState(() => _city = c));
              }),
              const SizedBox(height: 20),
              AppButton(label: 'Save changes', expand: true, loading: _saving, onPressed: _save),
            ]),
          ),
        ),
      );
}

class WishlistScreen extends ConsumerWidget {
  const WishlistScreen({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final signedIn = ref.watch(authStateProvider).value != null;
    final ids = ref.watch(wishlistProvider).value ?? const <String>{};
    return Scaffold(
      appBar: AppBar(title: const Text('Wishlist')),
      body: !signedIn
          ? EmptyState(icon: Icons.favorite_border_rounded, title: 'Save items you love', message: 'Sign in to keep a wishlist across devices.', actionLabel: 'Sign in', onAction: () => context.push('/welcome'))
          : ids.isEmpty
              ? EmptyState(icon: Icons.favorite_border_rounded, title: 'Your wishlist is empty', message: 'Tap the heart on any product to save it here.', actionLabel: 'Explore products', onAction: () => context.go('/home'))
              : RefreshIndicator(
                  onRefresh: () => ref.refresh(wishlistProvider.future),
                  child: CustomScrollView(slivers: [
                    ProductGridSliver(value: ref.watch(productsProvider(ProductQuery(ids: ids.toList(), limit: 200, statuses: const [ProductStatus.active])))),
                  ]),
                ),
    );
  }
}

class LoyaltyScreen extends ConsumerWidget {
  const LoyaltyScreen({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = ref.watch(profileProvider).value;
    final value = ref.watch(loyaltyProvider);
    final t = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(title: const Text('Loyalty & rewards')),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        AppCard(
          color: AppColors.navy,
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('${p?.loyaltyPoints ?? 0} points', style: t.headlineSmall!.copyWith(color: Colors.white)),
            Text('${p?.loyaltyTier ?? 'Member'} tier', style: const TextStyle(color: Color(0xFFAFC0E6))),
          ]),
        ),
        const SizedBox(height: 12),
        AppCard(
          flat: true,
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('How it works', style: t.titleSmall),
            const SizedBox(height: 6),
            Text('• 1 point for every Rs. 100 on delivered orders (removed if the order is returned)\n• 200 points when a friend you refer receives their first order\n• Tiers: Silver 500 · Gold 2,000 · Platinum 5,000', style: t.bodySmall!.copyWith(height: 1.7)),
          ]),
        ),
        SectionHeader('History', padding: const EdgeInsets.only(top: 18, bottom: 8)),
        value.when(
          loading: () => const LoadingList(count: 3),
          error: (e, _) => ErrorState(error: e, onRetry: () => ref.invalidate(loyaltyProvider)),
          data: (list) => list.isEmpty
              ? Text('No points yet. Points are added when an order is delivered.', style: t.bodySmall)
              : RowGroup(children: [
                  for (final e in list)
                    InfoRow(
                      icon: e.points < 0 ? Icons.remove_circle_outline_rounded : Icons.add_circle_outline_rounded,
                      tone: e.points < 0 ? Tone.error : Tone.success,
                      title: e.reason,
                      subtitle: formatDate(e.createdAt),
                      trailing: Text(e.points < 0 ? '${e.points}' : '+${e.points}', style: TextStyle(fontWeight: FontWeight.w700, color: e.points < 0 ? AppColors.error : AppColors.success)),
                    ),
                ]),
        ),
      ]),
    );
  }
}

class ReferralScreen extends ConsumerWidget {
  const ReferralScreen({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = ref.watch(profileProvider).value;
    final count = ref.watch(referralCountProvider).value ?? 0;
    final code = p?.referralCode ?? '…';
    final t = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(title: const Text('Refer a friend')),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        const Center(child: IconBox(Icons.people_outline_rounded, size: 80)),
        const SizedBox(height: 16),
        Text('Share ShopSphere, earn 200 points', textAlign: TextAlign.center, style: t.titleLarge),
        const SizedBox(height: 6),
        Text('Your friend enters your code when they sign up. You get 200 points when their first order is delivered.', textAlign: TextAlign.center, style: t.bodySmall),
        const SizedBox(height: 20),
        AppCard(
          tinted: true,
          child: Row(children: [
            Expanded(child: Text(code, style: t.headlineSmall!.copyWith(letterSpacing: 3))),
            AppButton(
              label: 'Copy',
              icon: Icons.copy_rounded,
              compact: true,
              onPressed: () async {
                await Clipboard.setData(ClipboardData(text: code));
                if (context.mounted) showAppSnack(context, 'Referral code copied');
              },
            ),
          ]),
        ),
        const SizedBox(height: 12),
        AppCard(child: InfoRow(icon: Icons.how_to_reg_outlined, title: '$count ${count == 1 ? 'friend' : 'friends'} joined with your code')),
      ]),
    );
  }
}

class PriceAlertsScreen extends ConsumerWidget {
  const PriceAlertsScreen({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final value = ref.watch(priceAlertsProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('Price alerts')),
      body: AsyncView(
        value: value,
        onRetry: () => ref.invalidate(priceAlertsProvider),
        data: (list) => list.isEmpty
            ? const EmptyState(icon: Icons.trending_down_rounded, title: 'No price alerts', message: 'Open a product and tap "Set price alert" under its price history.')
            : ListView.separated(
                padding: const EdgeInsets.all(16),
                itemCount: list.length,
                separatorBuilder: (_, _) => const SizedBox(height: 10),
                itemBuilder: (_, i) {
                  final a = list[i];
                  final p = a.product;
                  return AppCard(
                    onTap: p == null ? null : () => context.push('/product/${p.id}'),
                    child: Row(children: [
                      SizedBox(width: 56, height: 56, child: ProductImage(url: p?.imageUrl, radius: 10, iconSize: 22)),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text(p?.title ?? 'Product', maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w500)),
                          Text('Now ${formatPkr(p?.price ?? 0)} · alert below ${formatPkr(a.targetPrice)}', style: Theme.of(context).textTheme.bodySmall),
                          if (a.notifiedAt != null) const Padding(padding: EdgeInsets.only(top: 4), child: AppBadge('Price reached', tone: Tone.success)),
                        ]),
                      ),
                      IconButton(
                        tooltip: 'Remove alert',
                        onPressed: () async {
                          final ok = await runAction(context, () => ref.read(backendProvider).customer.removePriceAlert(a.productId), success: 'Alert removed');
                          if (ok) ref.invalidate(priceAlertsProvider);
                        },
                        icon: const Icon(Icons.delete_outline_rounded),
                      ),
                    ]),
                  );
                },
              ),
      ),
    );
  }
}

class SavedSearchesScreen extends ConsumerWidget {
  const SavedSearchesScreen({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final value = ref.watch(savedSearchesProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('Saved searches')),
      body: AsyncView(
        value: value,
        onRetry: () => ref.invalidate(savedSearchesProvider),
        data: (list) => list.isEmpty
            ? const EmptyState(icon: Icons.bookmark_border_rounded, title: 'No saved searches', message: 'Search for something, then tap Save on the results.')
            : ListView(padding: const EdgeInsets.all(16), children: [
                RowGroup(children: [
                  for (final s in list)
                    InfoRow(
                      icon: Icons.search_rounded,
                      title: s.query,
                      subtitle: 'Saved ${formatDate(s.createdAt)}',
                      onTap: () => context.push('/products?q=${Uri.encodeComponent(s.query)}&title=${Uri.encodeComponent('"${s.query}"')}'),
                      trailing: IconButton(
                        tooltip: 'Delete',
                        icon: const Icon(Icons.delete_outline_rounded),
                        onPressed: () async {
                          final ok = await runAction(context, () => ref.read(backendProvider).customer.deleteSavedSearch(s.id));
                          if (ok) ref.invalidate(savedSearchesProvider);
                        },
                      ),
                    ),
                ]),
              ]),
      ),
    );
  }
}

class GiftListsScreen extends ConsumerWidget {
  const GiftListsScreen({super.key});

  Future<void> _create(BuildContext context, WidgetRef ref) async {
    final name = await showConfirmSheet(context, title: 'New gift list', message: 'For example: Eid gifts, Wedding, Birthday.', confirmLabel: 'Create list', fieldLabel: 'List name', fieldRequired: true);
    if (name != null && context.mounted) {
      final ok = await runAction(context, () => ref.read(backendProvider).customer.createGiftList(name, null), success: 'Gift list created');
      if (ok) ref.invalidate(giftListsProvider);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final value = ref.watch(giftListsProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('Gift lists')),
      floatingActionButton: FloatingActionButton.extended(onPressed: () => _create(context, ref), icon: const Icon(Icons.add_rounded), label: const Text('New list')),
      body: AsyncView(
        value: value,
        onRetry: () => ref.invalidate(giftListsProvider),
        data: (lists) => lists.isEmpty
            ? EmptyState(icon: Icons.card_giftcard_rounded, title: 'No gift lists yet', message: 'Plan gifts for Eid, weddings and birthdays.', actionLabel: 'Create a list', onAction: () => _create(context, ref))
            : ListView(padding: const EdgeInsets.fromLTRB(16, 16, 16, 96), children: [
                for (final l in lists) ...[
                  AppCard(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Row(children: [
                        const IconBox(Icons.card_giftcard_rounded),
                        const SizedBox(width: 12),
                        Expanded(child: Text('${l.name} (${l.productIds.length})', style: Theme.of(context).textTheme.titleSmall)),
                        IconButton(
                          tooltip: 'Delete list',
                          icon: const Icon(Icons.delete_outline_rounded),
                          onPressed: () async {
                            final ok = await showConfirmSheet(context, title: 'Delete "${l.name}"?', confirmLabel: 'Delete', destructive: true);
                            if (ok != null && context.mounted) {
                              final done = await runAction(context, () => ref.read(backendProvider).customer.deleteGiftList(l.id));
                              if (done) ref.invalidate(giftListsProvider);
                            }
                          },
                        ),
                      ]),
                      if (l.productIds.isEmpty)
                        Padding(padding: const EdgeInsets.only(top: 6), child: Text('Add products with the "Gift list" button on a product page.', style: Theme.of(context).textTheme.bodySmall))
                      else
                        _GiftItems(list: l),
                    ]),
                  ),
                  const SizedBox(height: 12),
                ],
              ]),
      ),
    );
  }
}

class _GiftItems extends ConsumerWidget {
  const _GiftItems({required this.list});
  final GiftList list;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final items = ref.watch(productsProvider(ProductQuery(ids: list.productIds, limit: 100))).value ?? const <Product>[];
    return Column(children: [
      for (final p in items)
        ListTile(
          contentPadding: EdgeInsets.zero,
          leading: SizedBox(width: 44, height: 44, child: ProductImage(url: p.imageUrl, radius: 8, iconSize: 18)),
          title: Text(p.title, maxLines: 1, overflow: TextOverflow.ellipsis),
          subtitle: Text(formatPkr(p.price)),
          onTap: () => context.push('/product/${p.id}'),
          trailing: IconButton(
            tooltip: 'Remove',
            icon: const Icon(Icons.close_rounded),
            onPressed: () async {
              final ok = await runAction(context, () => ref.read(backendProvider).customer.removeFromGiftList(list.id, p.id));
              if (ok) ref.invalidate(giftListsProvider);
            },
          ),
        ),
    ]);
  }
}

class HelpScreen extends StatelessWidget {
  const HelpScreen({super.key});
  @override
  Widget build(BuildContext context) {
    const faqs = [
      ('How does Cash on Delivery work?', 'Pay the courier in cash when your order arrives. The seller ships after confirming your order.'),
      ('When can I return an item?', 'Within 7 days of delivery. Open the order and tap "Return or refund".'),
      ('What is the Trust Passport?', 'A summary of each seller\'s checks: identity, business registration, warranty, authenticity guarantee and ratings.'),
      ('How does Smart Basket save money?', 'It checks whether the same items are cheaper from other verified sellers, counting each seller\'s delivery fee, and suggests the cheapest total.'),
      ('What is Reverse Shopping?', 'Post what you want with your budget. Verified sellers send offers; you pick the best one.'),
      ('How do group deals work?', 'Join a deal. When enough people join before the timer ends, everyone gets the group price at checkout.'),
    ];
    return Scaffold(
      appBar: AppBar(title: const Text('Help & support')),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        for (final f in faqs)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: AppCard(
              padding: EdgeInsets.zero,
              child: ExpansionTile(
                shape: const Border(),
                title: Text(f.$1, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
                childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
                children: [Text(f.$2, style: Theme.of(context).textTheme.bodySmall)],
              ),
            ),
          ),
        const SizedBox(height: 6),
        Text('For an order problem, open the order and tap "Report a problem" so our team has all the details.', style: Theme.of(context).textTheme.bodySmall),
        if (AppConfig.supportEmail.isNotEmpty) ...[
          const SizedBox(height: 10),
          SelectableText('Support email: ${AppConfig.supportEmail}', style: Theme.of(context).textTheme.bodyMedium),
        ],
      ]),
    );
  }
}
