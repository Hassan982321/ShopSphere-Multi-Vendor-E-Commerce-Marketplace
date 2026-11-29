import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:shopsphere_core/shopsphere_core.dart';

import 'package:shopsphere_customer/application/state.dart';
import 'package:shopsphere_customer/presentation/widgets/widgets.dart';

// ---------------- Need-Based Shopping ----------------
enum NeedPriority { lowestPrice, topRated, warranty, fastDelivery, nearby }

extension on NeedPriority {
  String get label => switch (this) {
        NeedPriority.lowestPrice => 'Lowest price',
        NeedPriority.topRated => 'Top rated',
        NeedPriority.warranty => 'Has warranty',
        NeedPriority.fastDelivery => 'Fast delivery',
        NeedPriority.nearby => 'Seller near me',
      };
}

/// Scores a product against the shopper's stated priorities (0–100) and explains why.
(int, List<String>) scoreForNeed(Product p, int budget, Set<NeedPriority> pr, String? city) {
  var score = 50.0;
  final why = <String>[];
  if (p.price <= budget) {
    score += 10 + 15 * (1 - p.price / budget);
    why.add('${formatPkr(budget - p.price)} under budget');
  }
  if (pr.contains(NeedPriority.lowestPrice)) score += 10 * (1 - (p.price / budget).clamp(0, 1));
  if (pr.contains(NeedPriority.topRated) && p.rating >= 4.3) {
    score += 10;
    why.add('Rated ${p.rating.toStringAsFixed(1)}');
  }
  if (pr.contains(NeedPriority.warranty) && p.warrantyMonths > 0) {
    score += 10;
    why.add('${p.warrantyMonths}-month warranty');
  }
  if (pr.contains(NeedPriority.fastDelivery) && (p.seller?.shipsWithinHours ?? 99) <= 24) {
    score += 8;
    why.add('Ships within 24h');
  }
  if (pr.contains(NeedPriority.nearby) && city != null && p.seller?.city.toLowerCase() == city.toLowerCase()) {
    score += 8;
    why.add('Seller in $city');
  }
  if (p.seller?.isVerified == true) score += 4;
  return (score.clamp(0, 100).round(), why);
}

class NeedBasedScreen extends ConsumerStatefulWidget {
  const NeedBasedScreen({super.key});
  @override
  ConsumerState<NeedBasedScreen> createState() => _NeedBasedScreenState();
}

class _NeedBasedScreenState extends ConsumerState<NeedBasedScreen> {
  final _form = GlobalKey<FormState>();
  final _need = TextEditingController();
  final _budget = TextEditingController();
  String? _category;
  final _priorities = <NeedPriority>{NeedPriority.topRated};
  List<(Product, int, List<String>)>? _results;
  bool _loading = false;

  @override
  void dispose() {
    _need.dispose();
    _budget.dispose();
    super.dispose();
  }

  Future<void> _find() async {
    if (!_form.currentState!.validate()) return;
    setState(() => _loading = true);
    final budget = Validators.parseInt(_budget.text);
    final city = ref.read(profileProvider).value?.city;
    try {
      final b = ref.read(backendProvider).catalog;
      final words = _need.text.trim();
      var items = await b.products(ProductQuery(search: words, categoryIds: _category == null ? null : [_category!], maxPrice: (budget * 1.15).round(), inStockOnly: true, limit: 60));
      if (items.isEmpty && _category != null) items = await b.products(ProductQuery(categoryIds: [_category!], maxPrice: budget, inStockOnly: true, limit: 60));
      final scored = items.map((p) {
        final s = scoreForNeed(p, budget, _priorities, city);
        return (p, s.$1, s.$2);
      }).toList()
        ..sort((a, b) => b.$2.compareTo(a.$2));
      setState(() => _results = scored.take(12).toList());
    } catch (e) {
      if (mounted) showAppSnack(context, friendlyError(e), error: true);
    }
    if (mounted) setState(() => _loading = false);
  }

  @override
  Widget build(BuildContext context) {
    final cats = ref.watch(categoriesProvider).value?.where((c) => c.parentId == null).toList() ?? const <Category>[];
    final t = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(title: const Text('Shop by need')),
      body: ResponsiveCenter(
        child: ListView(padding: const EdgeInsets.all(16), children: [
          AppCard(
            child: Form(
              key: _form,
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('Describe what you need', style: t.titleSmall),
                const SizedBox(height: 4),
                Text('For example: "wireless headphones for travel" or "kettle for hostel".', style: t.bodySmall),
                const SizedBox(height: 12),
                TextFormField(controller: _need, validator: (v) => Validators.required(v, 'Your need'), decoration: const InputDecoration(labelText: 'I need…', prefixIcon: Icon(Icons.auto_awesome_outlined))),
                const SizedBox(height: 12),
                TextFormField(controller: _budget, keyboardType: TextInputType.number, validator: (v) => Validators.positiveInt(v, 'Budget'), decoration: const InputDecoration(labelText: 'Maximum budget (Rs.)', prefixIcon: Icon(Icons.payments_outlined))),
                const SizedBox(height: 12),
                DropdownButtonFormField<String?>(
                  initialValue: _category,
                  decoration: const InputDecoration(labelText: 'Category (optional)'),
                  items: [const DropdownMenuItem(value: null, child: Text('Any category')), for (final c in cats) DropdownMenuItem(value: c.id, child: Text(c.name))],
                  onChanged: (v) => setState(() => _category = v),
                ),
                const SizedBox(height: 14),
                Text('What matters most?', style: t.titleSmall),
                const SizedBox(height: 8),
                Wrap(spacing: 8, runSpacing: 8, children: [
                  for (final p in NeedPriority.values)
                    FilterChip(
                      label: Text(p.label),
                      selected: _priorities.contains(p),
                      onSelected: (v) => setState(() => v ? _priorities.add(p) : _priorities.remove(p)),
                    ),
                ]),
                const SizedBox(height: 16),
                AppButton(label: 'Find the best options', icon: Icons.search_rounded, expand: true, loading: _loading, onPressed: _find),
              ]),
            ),
          ),
          if (_results != null) ...[
            SectionHeader(_results!.isEmpty ? 'No matches yet' : 'Best matches for you', padding: const EdgeInsets.only(top: 20, bottom: 10)),
            if (_results!.isEmpty)
              FeatureTile(icon: Icons.campaign_outlined, title: 'Let sellers come to you', subtitle: 'Post this as a request and verified sellers will send offers.', onTap: () => context.push('/requests/new'))
            else
              for (final r in _results!)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: AppCard(
                    onTap: () => context.push('/product/${r.$1.id}'),
                    child: Row(children: [
                      SizedBox(width: 76, height: 76, child: ProductImage(url: r.$1.imageUrl, radius: 12, iconSize: 28)),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text(r.$1.title, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
                          const SizedBox(height: 2),
                          Text(formatPkr(r.$1.price), style: const TextStyle(fontWeight: FontWeight.w700, color: AppColors.navy)),
                          if (r.$3.isNotEmpty) Text(r.$3.join(' · '), maxLines: 2, style: t.bodySmall!.copyWith(fontSize: 11)),
                        ]),
                      ),
                      const SizedBox(width: 8),
                      Column(children: [
                        Text('${r.$2}', style: t.titleMedium!.copyWith(color: AppColors.primary)),
                        Text('match', style: t.bodySmall!.copyWith(fontSize: 10)),
                      ]),
                    ]),
                  ),
                ),
          ],
        ]),
      ),
    );
  }
}

// ---------------- Reverse Shopping ----------------
class RequestsScreen extends ConsumerWidget {
  const RequestsScreen({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final value = ref.watch(myRequestsProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('My requests')),
      floatingActionButton: FloatingActionButton.extended(onPressed: () => context.push('/requests/new'), icon: const Icon(Icons.add_rounded), label: const Text('New request')),
      body: RefreshIndicator(
        onRefresh: () => ref.refresh(myRequestsProvider.future),
        child: AsyncView(
          value: value,
          onRetry: () => ref.invalidate(myRequestsProvider),
          data: (list) => ListView(padding: const EdgeInsets.fromLTRB(16, 16, 16, 96), children: [
            const AppCard(
              tinted: true,
              child: InfoRow(icon: Icons.campaign_outlined, title: 'Reverse Shopping', subtitle: 'Tell sellers what you want and your budget. Verified sellers send offers and you choose the best one.'),
            ),
            const SizedBox(height: 12),
            if (list.isEmpty)
              EmptyState(icon: Icons.campaign_outlined, title: 'No requests yet', message: 'Post your first request and get offers from sellers.', actionLabel: 'Post a request', onAction: () => context.push('/requests/new'))
            else
              for (final r in list)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: AppCard(
                    onTap: () => context.push('/requests/${r.id}', extra: r),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Row(children: [
                        Expanded(child: Text(r.title, style: const TextStyle(fontWeight: FontWeight.w600))),
                        AppBadge(r.status.label, tone: r.status.tone),
                      ]),
                      const SizedBox(height: 4),
                      Text('Budget ${formatPkr(r.budgetMax)} · ${r.city} · ${timeAgo(r.createdAt)}', style: Theme.of(context).textTheme.bodySmall),
                      const SizedBox(height: 8),
                      Text('${r.offerCount} ${r.offerCount == 1 ? 'offer' : 'offers'}', style: const TextStyle(color: AppColors.primary, fontWeight: FontWeight.w600)),
                    ]),
                  ),
                ),
          ]),
        ),
      ),
    );
  }
}

class CreateRequestScreen extends ConsumerStatefulWidget {
  const CreateRequestScreen({super.key});
  @override
  ConsumerState<CreateRequestScreen> createState() => _CreateRequestScreenState();
}

class _CreateRequestScreenState extends ConsumerState<CreateRequestScreen> {
  final _form = GlobalKey<FormState>();
  final _title = TextEditingController();
  final _details = TextEditingController();
  final _budget = TextEditingController();
  int _qty = 1;
  String? _category;
  late String? _city = ref.read(profileProvider).value?.city;
  bool _busy = false;

  @override
  void dispose() {
    _title.dispose();
    _details.dispose();
    _budget.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_form.currentState!.validate()) return;
    setState(() => _busy = true);
    try {
      final r = await ref.read(backendProvider).requests.createRequest(title: _title.text, description: _details.text, categoryId: _category, budgetMax: Validators.parseInt(_budget.text), quantity: _qty, city: _city!);
      ref.invalidate(myRequestsProvider);
      if (mounted) {
        showAppSnack(context, 'Request posted. Sellers can now send offers.');
        context.pushReplacement('/requests/${r.id}', extra: r);
      }
    } catch (e) {
      if (mounted) showAppSnack(context, friendlyError(e), error: true);
    }
    if (mounted) setState(() => _busy = false);
  }

  @override
  Widget build(BuildContext context) {
    final cats = ref.watch(categoriesProvider).value?.where((c) => c.parentId == null).toList() ?? const <Category>[];
    return Scaffold(
      appBar: AppBar(title: const Text('Post a request')),
      body: ResponsiveCenter(
        child: Form(
          key: _form,
          child: ListView(padding: const EdgeInsets.all(16), children: [
            TextFormField(controller: _title, validator: (v) => (v == null || v.trim().length < 5) ? 'Describe the item in a few words' : null, decoration: const InputDecoration(labelText: 'What are you looking for?', hintText: 'Study laptop, 16GB RAM')),
            const SizedBox(height: 12),
            TextFormField(controller: _details, maxLines: 4, decoration: const InputDecoration(labelText: 'Details (optional)', hintText: 'Brand, colour, size, condition, delivery time…')),
            const SizedBox(height: 12),
            TextFormField(controller: _budget, keyboardType: TextInputType.number, validator: (v) => Validators.positiveInt(v, 'Budget'), decoration: const InputDecoration(labelText: 'Maximum budget (Rs.)')),
            const SizedBox(height: 12),
            DropdownButtonFormField<String?>(
              initialValue: _category,
              decoration: const InputDecoration(labelText: 'Category'),
              items: [const DropdownMenuItem(value: null, child: Text('Not sure')), for (final c in cats) DropdownMenuItem(value: c.id, child: Text(c.name))],
              onChanged: (v) => setState(() => _category = v),
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              initialValue: pakistanCities.contains(_city) ? _city : null,
              decoration: const InputDecoration(labelText: 'Deliver to city'),
              items: [for (final c in pakistanCities) DropdownMenuItem(value: c, child: Text(c))],
              onChanged: (v) => setState(() => _city = v),
              validator: (v) => v == null ? 'Choose a city' : null,
            ),
            const SizedBox(height: 12),
            Row(children: [
              const Expanded(child: Text('Quantity', style: TextStyle(fontWeight: FontWeight.w600))),
              QuantityStepper(value: _qty, max: 999, onChanged: (v) => setState(() => _qty = v)),
            ]),
            const SizedBox(height: 8),
            Text('Your request stays open for 14 days. Only verified sellers can send offers, and you are never obliged to accept one.', style: Theme.of(context).textTheme.bodySmall),
            const SizedBox(height: 20),
            AppButton(label: 'Post request', expand: true, loading: _busy, onPressed: _submit),
          ]),
        ),
      ),
    );
  }
}

class RequestDetailScreen extends ConsumerWidget {
  const RequestDetailScreen({super.key, required this.requestId, this.request});
  final String requestId;
  final ProductRequest? request;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final r = request ?? ref.watch(myRequestsProvider).value?.where((x) => x.id == requestId).firstOrNull;
    final offers = ref.watch(offersProvider(requestId));
    final t = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(title: const Text('Request')),
      body: RefreshIndicator(
        onRefresh: () => ref.refresh(offersProvider(requestId).future),
        child: ResponsiveCenter(
          child: ListView(padding: const EdgeInsets.all(16), children: [
            if (r != null)
              AppCard(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Row(children: [Expanded(child: Text(r.title, style: t.titleMedium)), AppBadge(r.status.label, tone: r.status.tone)]),
                  if (r.description.isNotEmpty) ...[const SizedBox(height: 6), Text(r.description, style: t.bodyMedium)],
                  const SizedBox(height: 8),
                  Text('Budget ${formatPkr(r.budgetMax)} · Qty ${r.quantity} · ${r.city}', style: t.bodySmall),
                  if (r.expiresAt != null && r.status == RequestStatus.open) Text('Open until ${formatDate(r.expiresAt!)}', style: t.bodySmall),
                  if (r.status == RequestStatus.open)
                    Align(
                      alignment: Alignment.centerRight,
                      child: TextButton(
                        onPressed: () async {
                          final ok = await showConfirmSheet(context, title: 'Close this request?', message: 'Sellers will no longer be able to send offers.', confirmLabel: 'Close request');
                          if (ok != null && context.mounted) {
                            final done = await runAction(context, () => ref.read(backendProvider).requests.closeRequest(requestId), success: 'Request closed');
                            if (done) ref.invalidate(myRequestsProvider);
                          }
                        },
                        child: const Text('Close request'),
                      ),
                    ),
                ]),
              ),
            SectionHeader('Offers', padding: const EdgeInsets.only(top: 18, bottom: 10)),
            offers.when(
              loading: () => const LoadingList(count: 2),
              error: (e, _) => ErrorState(error: e, onRetry: () => ref.invalidate(offersProvider(requestId))),
              data: (list) => list.isEmpty
                  ? const EmptyState(icon: Icons.hourglass_empty_rounded, title: 'Waiting for offers', message: 'We notify you as soon as a seller responds.')
                  : Column(children: [
                      for (final o in list)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: AppCard(
                            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                              Row(children: [
                                Expanded(
                                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                                    Text(o.sellerName ?? 'Seller', style: const TextStyle(fontWeight: FontWeight.w600)),
                                    RatingRow(rating: o.sellerRating, extra: o.sellerCity, size: 11),
                                  ]),
                                ),
                                Text(formatPkr(o.price), style: t.titleMedium),
                              ]),
                              if (o.message != null && o.message!.isNotEmpty) ...[const SizedBox(height: 8), Text(o.message!, style: t.bodyMedium)],
                              const SizedBox(height: 6),
                              Text('Delivery in ${o.deliveryDays} days · ${timeAgo(o.createdAt)}', style: t.bodySmall),
                              const SizedBox(height: 10),
                              Row(children: [
                                AppBadge(o.status.label, tone: o.status.tone),
                                const Spacer(),
                                if (o.productId != null) TextButton(onPressed: () => context.push('/product/${o.productId}'), child: const Text('View item')),
                                if (o.status == OfferStatus.pending && r?.status == RequestStatus.open)
                                  AppButton(
                                    label: 'Accept',
                                    compact: true,
                                    onPressed: () async {
                                      final ok = await showConfirmSheet(context, title: 'Accept this offer?', message: 'The seller is notified and a chat opens so you can arrange the order. Other offers are declined.', confirmLabel: 'Accept offer');
                                      if (ok == null || !context.mounted) return;
                                      try {
                                        final chat = await ref.read(backendProvider).requests.acceptOffer(o.id);
                                        ref.invalidate(offersProvider(requestId));
                                        ref.invalidate(myRequestsProvider);
                                        if (context.mounted) context.push('/chat/$chat?title=${Uri.encodeComponent(o.sellerName ?? 'Seller')}');
                                      } catch (e) {
                                        if (context.mounted) showAppSnack(context, friendlyError(e), error: true);
                                      }
                                    },
                                  ),
                              ]),
                            ]),
                          ),
                        ),
                    ]),
            ),
          ]),
        ),
      ),
    );
  }
}

// ---------------- Group buying ----------------
class GroupDealsScreen extends ConsumerWidget {
  const GroupDealsScreen({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final value = ref.watch(groupDealsProvider(null));
    return Scaffold(
      appBar: AppBar(title: const Text('Group deals')),
      body: RefreshIndicator(
        onRefresh: () => ref.refresh(groupDealsProvider(null).future),
        child: AsyncView(
          value: value,
          onRetry: () => ref.invalidate(groupDealsProvider(null)),
          data: (deals) {
            final mine = (ref.watch(myJoinedDealsProvider).value ?? const <GroupDeal>[]).where((d) => !deals.any((x) => x.id == d.id)).toList();
            return ListView(padding: const EdgeInsets.all(16), children: [
              const AppCard(
                tinted: true,
                child: InfoRow(
                  icon: Icons.groups_outlined,
                  title: 'Buy together, pay less',
                  subtitle: 'Join, then order at the group price. Only confirmed orders count. If the group reaches its target before the timer ends, orders ship. If not, they are cancelled: COD orders cost nothing and paid orders are refunded.',
                ),
              ),
              const SizedBox(height: 12),
              if (deals.isEmpty) const EmptyState(icon: Icons.groups_outlined, title: 'No group deals right now', message: 'Check back soon. Sellers start new deals every week.'),
              for (final d in deals) Padding(padding: const EdgeInsets.only(bottom: 10), child: GroupDealCard(deal: d)),
              if (mine.isNotEmpty) ...[
                const SectionHeader('Your past group deals', padding: EdgeInsets.fromLTRB(0, 12, 0, 10)),
                for (final d in mine) Padding(padding: const EdgeInsets.only(bottom: 10), child: GroupDealCard(deal: d)),
              ],
            ]);
          },
        ),
      ),
    );
  }
}

// ---------------- Nearby shops & stores ----------------
class NearbyShopsScreen extends ConsumerStatefulWidget {
  const NearbyShopsScreen({super.key});
  @override
  ConsumerState<NearbyShopsScreen> createState() => _NearbyShopsScreenState();
}

class _NearbyShopsScreenState extends ConsumerState<NearbyShopsScreen> {
  late String? _city = ref.read(profileProvider).value?.city;
  @override
  Widget build(BuildContext context) {
    final value = ref.watch(sellersProvider(_city));
    return Scaffold(
      appBar: AppBar(title: const Text('Shops near you')),
      body: Column(children: [
        SizedBox(
          height: 52,
          child: ListView(scrollDirection: Axis.horizontal, padding: const EdgeInsets.fromLTRB(16, 8, 8, 4), children: [
            Padding(padding: const EdgeInsets.only(right: 8), child: ChoiceChip(label: const Text('All cities'), selected: _city == null, onSelected: (_) => setState(() => _city = null))),
            for (final c in pakistanCities) Padding(padding: const EdgeInsets.only(right: 8), child: ChoiceChip(label: Text(c), selected: _city == c, onSelected: (_) => setState(() => _city = c))),
          ]),
        ),
        Expanded(
          child: AsyncView(
            value: value,
            onRetry: () => ref.invalidate(sellersProvider(_city)),
            data: (list) => list.isEmpty
                ? EmptyState(icon: Icons.storefront_outlined, title: 'No verified shops in ${_city ?? 'this area'} yet', message: 'Try another city. Most sellers deliver nationwide.')
                : GridView.builder(
                    padding: const EdgeInsets.all(16),
                    gridDelegate: SliverGridDelegateWithMaxCrossAxisExtent(maxCrossAxisExtent: 360, mainAxisExtent: 104, mainAxisSpacing: 10, crossAxisSpacing: 10),
                    itemCount: list.length,
                    itemBuilder: (_, i) => SellerTile(seller: list[i]),
                  ),
          ),
        ),
      ]),
    );
  }
}

final storeReviewsProvider = FutureProvider.autoDispose.family<List<BusinessReview>, String>((ref, id) => ref.watch(backendProvider).catalog.businessReviews(id));

/// Coloured banner used when a store has not uploaded a banner image.
class StoreBanner extends StatelessWidget {
  const StoreBanner({super.key, required this.seller, this.height = 170});
  final Seller seller;
  final double height;
  static const _palettes = [
    [Color(0xFF2457D6), Color(0xFF14264B)],
    [Color(0xFF426DB8), Color(0xFF1E3F96)],
    [Color(0xFF1E3F96), Color(0xFF172033)],
    [Color(0xFF2B6CB0), Color(0xFF14264B)],
  ];
  @override
  Widget build(BuildContext context) {
    if (seller.bannerUrl != null && seller.bannerUrl!.isNotEmpty) {
      return SizedBox(height: height, width: double.infinity, child: ProductImage(url: seller.bannerUrl, fit: BoxFit.cover));
    }
    final p = _palettes[seller.storeName.hashCode.abs() % _palettes.length];
    return Container(
      height: height,
      width: double.infinity,
      decoration: BoxDecoration(gradient: LinearGradient(colors: p, begin: Alignment.topLeft, end: Alignment.bottomRight)),
      child: Stack(children: [
        Positioned(right: -30, top: -30, child: Container(width: 160, height: 160, decoration: BoxDecoration(shape: BoxShape.circle, color: Colors.white.withValues(alpha: 0.07)))),
        Positioned(left: -20, bottom: -40, child: Container(width: 120, height: 120, decoration: BoxDecoration(shape: BoxShape.circle, color: Colors.white.withValues(alpha: 0.06)))),
        Positioned(right: 24, bottom: 18, child: Icon(Icons.storefront_rounded, size: 64, color: Colors.white.withValues(alpha: 0.18))),
      ]),
    );
  }
}

class StoreScreen extends ConsumerWidget {
  const StoreScreen({super.key, required this.sellerId});
  final String sellerId;

  Future<void> _chat(BuildContext context, WidgetRef ref, Seller s) async {
    if (!requireSignIn(context, ref, reason: 'message sellers')) return;
    try {
      final id = await ref.read(backendProvider).messaging.startConversation(sellerId);
      if (context.mounted) context.push('/chat/$id?title=${Uri.encodeComponent(s.storeName)}');
    } catch (e) {
      if (context.mounted) showAppSnack(context, friendlyError(e), error: true);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final value = ref.watch(sellerProvider(sellerId));
    final followed = ref.watch(followedProvider).value?.contains(sellerId) ?? false;
    final query = ProductQuery(sellerId: sellerId, limit: 60);
    final products = ref.watch(productsProvider(query));
    final reviews = ref.watch(storeReviewsProvider(sellerId));
    final t = Theme.of(context).textTheme;
    return Scaffold(
      body: AsyncView(
        value: value,
        onRetry: () => ref.invalidate(sellerProvider(sellerId)),
        loading: const LoadingList(count: 4, itemHeight: 120),
        data: (s) => DefaultTabController(
          length: 3,
          child: NestedScrollView(
            headerSliverBuilder: (context, _) => [
              SliverAppBar(
                pinned: true,
                expandedHeight: 170,
                backgroundColor: AppColors.navy,
                foregroundColor: Colors.white,
                systemOverlayStyle: SystemUiOverlayStyle.light.copyWith(statusBarColor: Colors.transparent),
                title: Text(s.storeName, style: const TextStyle(color: Colors.white)),
                actions: [IconButton(tooltip: 'Contact store', onPressed: () => showBusinessSupport(context, s), icon: const Icon(Icons.support_agent_rounded))],
                flexibleSpace: FlexibleSpaceBar(background: StoreBanner(seller: s, height: 170 + MediaQuery.paddingOf(context).top)),
              ),
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Row(children: [
                      Container(
                        decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: Colors.white, width: 3), boxShadow: AppShadows.soft),
                        child: SellerAvatar(seller: s, size: 64),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Row(children: [
                            Flexible(child: Text(s.storeName, style: t.titleLarge)),
                            if (s.isVerified) const Padding(padding: EdgeInsets.only(left: 4), child: Icon(Icons.verified_rounded, color: AppColors.primary, size: 18)),
                          ]),
                          Row(children: [
                            Icon(s.isOnline ? Icons.language_rounded : Icons.location_on_outlined, size: 14, color: AppColors.textSecondary),
                            const SizedBox(width: 4),
                            Expanded(child: Text(s.locationLabel, maxLines: 1, overflow: TextOverflow.ellipsis, style: t.bodySmall)),
                          ]),
                        ]),
                      ),
                    ]),
                    const SizedBox(height: 14),
                    Row(children: [
                      for (final m in [
                        ('${s.rating == 0 ? 'New' : s.rating.toStringAsFixed(1)} / 5', '${s.ratingCount} ratings'),
                        (formatCount(s.followersCount), 'followers'),
                        ('${s.positivePercent.toStringAsFixed(0)}%', 'positive'),
                      ])
                        Expanded(child: Column(children: [Text(m.$1, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15)), Text(m.$2, style: t.bodySmall)])),
                    ]),
                    const SizedBox(height: 14),
                    Row(children: [
                      Expanded(
                        child: AppButton(
                          label: followed ? 'Following' : 'Follow',
                          icon: followed ? Icons.check_rounded : Icons.add_rounded,
                          variant: followed ? AppButtonVariant.secondary : AppButtonVariant.primary,
                          onPressed: () async {
                            if (!requireSignIn(context, ref, reason: 'follow stores')) return;
                            final ok = await runAction(context, () => ref.read(backendProvider).customer.setFollowing(sellerId, !followed), success: followed ? 'Unfollowed' : 'You follow ${s.storeName}');
                            if (ok) {
                              ref.invalidate(followedProvider);
                              ref.invalidate(sellerProvider(sellerId));
                            }
                          },
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(child: AppButton(label: 'Chat', icon: Icons.chat_bubble_outline_rounded, variant: AppButtonVariant.secondary, onPressed: () => _chat(context, ref, s))),
                    ]),
                  ]),
                ),
              ),
              const SliverPersistentHeader(pinned: true, delegate: _TabsHeader()),
            ],
            body: TabBarView(children: [
              CustomScrollView(slivers: [
                ProductGridSliver(value: products, onRetry: () => ref.invalidate(productsProvider(query)), empty: const EmptyState(icon: Icons.inventory_2_outlined, title: 'No products listed yet')),
              ]),
              reviews.when(
                loading: () => const LoadingList(count: 3),
                error: (e, _) => ErrorState(error: e, onRetry: () => ref.invalidate(storeReviewsProvider(sellerId))),
                data: (list) => list.isEmpty
                    ? const EmptyState(icon: Icons.reviews_outlined, title: 'No store reviews yet', message: 'Customers can review a store after their order is delivered.')
                    : ListView(padding: const EdgeInsets.all(16), children: [
                        _RatingSummary(reviews: list),
                        const SizedBox(height: 12),
                        for (final r in list) Padding(padding: const EdgeInsets.only(bottom: 10), child: _BusinessReviewTile(review: r)),
                      ]),
              ),
              ListView(padding: const EdgeInsets.all(16), children: [
                if (s.description != null && s.description!.isNotEmpty) ...[
                  AppCard(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text('About the store', style: t.titleSmall), const SizedBox(height: 6), Text(s.description!, style: t.bodyMedium)])),
                  const SizedBox(height: 12),
                ],
                TrustPassportCard(seller: s),
                const SizedBox(height: 12),
                AppCard(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
                  child: Column(children: [
                    InfoRow(icon: s.isOnline ? Icons.language_rounded : Icons.location_on_outlined, title: s.isOnline ? 'Online-only store' : 'Shop location', subtitle: s.locationLabel),
                    const Divider(),
                    InfoRow(icon: Icons.local_shipping_outlined, title: s.couriers.isEmpty ? 'Ships by courier' : 'Ships with ${s.couriers.join(', ')}', subtitle: '${s.shippingFee == 0 ? 'Free delivery' : 'Delivery ${formatPkr(s.shippingFee)}'}${s.freeShippingThreshold != null ? ' · free above ${formatPkr(s.freeShippingThreshold!)}' : ''}'),
                    const Divider(),
                    InfoRow(icon: Icons.payments_outlined, title: 'Payment options', subtitle: s.checkoutMethods.map((m) => m.label).join(' · ')),
                    const Divider(),
                    InfoRow(icon: Icons.support_agent_rounded, title: 'Contact the store', subtitle: 'WhatsApp, phone or email', onTap: () => showBusinessSupport(context, s)),
                  ]),
                ),
                if (s.createdAt != null) Padding(padding: const EdgeInsets.only(top: 12), child: Text('Selling on ShopSphere since ${formatDate(s.createdAt!)}', textAlign: TextAlign.center, style: t.bodySmall)),
              ]),
            ]),
          ),
        ),
      ),
    );
  }
}

class _TabsHeader extends SliverPersistentHeaderDelegate {
  const _TabsHeader();
  @override
  double get minExtent => 48;
  @override
  double get maxExtent => 48;
  @override
  Widget build(BuildContext context, double shrinkOffset, bool overlapsContent) =>
      const ColoredBox(color: AppColors.background, child: TabBar(tabs: [Tab(text: 'Products'), Tab(text: 'Reviews'), Tab(text: 'About')]));
  @override
  bool shouldRebuild(covariant SliverPersistentHeaderDelegate oldDelegate) => false;
}

class _RatingSummary extends StatelessWidget {
  const _RatingSummary({required this.reviews});
  final List<BusinessReview> reviews;
  @override
  Widget build(BuildContext context) {
    final avg = reviews.fold(0, (a, r) => a + r.rating) / reviews.length;
    return AppCard(
      child: Row(children: [
        Column(children: [
          Text(avg.toStringAsFixed(1), style: Theme.of(context).textTheme.displaySmall),
          Text('${reviews.length} reviews', style: Theme.of(context).textTheme.bodySmall),
        ]),
        const SizedBox(width: 16),
        Expanded(
          child: Column(children: [
            for (var st = 5; st >= 1; st--)
              Row(children: [
                SizedBox(width: 14, child: Text('$st', style: Theme.of(context).textTheme.bodySmall)),
                const SizedBox(width: 6),
                Expanded(child: ClipRRect(borderRadius: BorderRadius.circular(9), child: LinearProgressIndicator(value: reviews.where((r) => r.rating == st).length / reviews.length, minHeight: 6))),
              ]),
          ]),
        ),
      ]),
    );
  }
}

class _BusinessReviewTile extends StatelessWidget {
  const _BusinessReviewTile({required this.review});
  final BusinessReview review;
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
        Text('${timeAgo(review.createdAt)} · verified order', style: t.bodySmall),
        if (review.sellerReply != null) ...[
          const SizedBox(height: 8),
          Container(width: double.infinity, padding: const EdgeInsets.all(10), decoration: BoxDecoration(color: AppColors.background, borderRadius: BorderRadius.circular(10)), child: Text('Store reply: ${review.sellerReply}', style: t.bodySmall!.copyWith(color: AppColors.text))),
        ],
      ]),
    );
  }
}
