import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:shopsphere_core/shopsphere_core.dart';

import 'package:shopsphere_customer/application/state.dart';
import 'package:shopsphere_customer/presentation/widgets/widgets.dart';

const _dealsQuery = ProductQuery(sort: ProductSort.popular, inStockOnly: true, limit: 30);
const _recommendedQuery = ProductQuery(sort: ProductSort.rating, limit: 8);

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profile = ref.watch(profileProvider).value;
    final city = profile?.city;
    Future<void> refresh() async {
      ref.invalidate(productsProvider);
      ref.invalidate(categoriesProvider);
      ref.invalidate(groupDealsProvider);
      ref.invalidate(sellersProvider);
      await ref.read(productsProvider(_recommendedQuery).future);
    }

    return Scaffold(
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: refresh,
          child: CustomScrollView(slivers: [
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 10, 8, 0),
                child: Row(children: [
                  const BrandMark(size: 34),
                  const Spacer(),
                  IconButton(
                    tooltip: 'Messages',
                    onPressed: () => context.push('/messages'),
                    icon: CountBadge(count: ref.watch(unreadMessagesProvider(false)).value ?? 0, child: const Icon(Icons.chat_bubble_outline_rounded)),
                  ),
                  NotificationBell(onPressed: () => context.push('/notifications')),
                ]),
              ),
            ),
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                child: SearchBarButton(onTap: () => context.push('/search')),
              ),
            ),
            const SliverToBoxAdapter(child: _Banners()),
            const SliverToBoxAdapter(child: _CategoryShortcuts()),
            SliverToBoxAdapter(
              child: ProductStrip(
                title: 'Top Deals',
                query: _dealsQuery,
                filter: (list) => (list.where((p) => p.discountPercent > 0).toList()..sort((a, b) => b.discountPercent.compareTo(a.discountPercent))).take(10).toList(),
                onSeeAll: () => context.push('/products?title=Top%20Deals&sort=popular'),
              ),
            ),
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                child: Column(children: [
                  FeatureTile(icon: Icons.auto_awesome_outlined, title: 'Tell us what you need', subtitle: 'Describe it with your budget. We shortlist the best options.', onTap: () => context.push('/need')),
                  const SizedBox(height: 10),
                  Row(children: [
                    Expanded(child: _MiniFeature(icon: Icons.campaign_outlined, title: 'Request a product', subtitle: 'Sellers send offers', onTap: () => context.push('/requests'))),
                    const SizedBox(width: 10),
                    Expanded(child: _MiniFeature(icon: Icons.groups_outlined, title: 'Group deals', subtitle: 'Buy together, pay less', onTap: () => context.push('/group-deals'))),
                  ]),
                ]),
              ),
            ),
            const SliverToBoxAdapter(child: _GroupDealsStrip()),
            SliverToBoxAdapter(
              child: ProductStrip(title: 'Recommended for you', query: _recommendedQuery, onSeeAll: () => context.push('/products?title=Recommended&sort=rating')),
            ),
            const SliverToBoxAdapter(child: _RecentlyViewed()),
            SliverToBoxAdapter(child: _ShopsSection(city: city)),
            SliverToBoxAdapter(
              child: ProductStrip(title: 'Refurbished & used', query: const ProductQuery(condition: ProductCondition.refurbished, limit: 10), hideWhenEmpty: true, onSeeAll: () => context.push('/products?title=Refurbished&condition=refurbished')),
            ),
            const SliverToBoxAdapter(child: SizedBox(height: 24)),
          ]),
        ),
      ),
    );
  }
}

class _Banners extends StatefulWidget {
  const _Banners();
  @override
  State<_Banners> createState() => _BannersState();
}

class _BannersState extends State<_Banners> {
  int _index = 0;
  static const _items = [
    ('Smart Shopping\nBetter Living', 'Compare sellers and save', Icons.headphones_rounded, '/products?title=Top%20Deals&sort=popular'),
    ('Buy together,\npay less', 'Join a group deal near you', Icons.groups_rounded, '/group-deals'),
    ('Can\'t find it?\nAsk sellers', 'Post a request, get offers', Icons.campaign_rounded, '/requests'),
  ];

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Column(children: [
      SizedBox(
        height: 172,
        child: PageView.builder(
          controller: PageController(viewportFraction: MediaQuery.sizeOf(context).width > 700 ? 0.6 : 1),
          itemCount: _items.length,
          onPageChanged: (i) => setState(() => _index = i),
          itemBuilder: (context, i) {
            final b = _items[i];
            return Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
              child: InkWell(
                onTap: () => context.push(b.$4),
                borderRadius: BorderRadius.circular(20),
                child: Ink(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(20),
                    gradient: const LinearGradient(colors: [AppColors.primary, Color(0xFF1E3F96), AppColors.navy], begin: Alignment.topLeft, end: Alignment.bottomRight),
                  ),
                  child: Stack(children: [
                    Positioned(right: -8, bottom: -12, child: Icon(b.$3, size: 140, color: Colors.white.withValues(alpha: 0.16))),
                    Padding(
                      padding: const EdgeInsets.all(18),
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text(b.$1, style: t.titleLarge!.copyWith(color: Colors.white, fontSize: 19, height: 1.25)),
                        const SizedBox(height: 4),
                        Text(b.$2, style: t.bodySmall!.copyWith(color: Colors.white.withValues(alpha: 0.85))),
                        const Spacer(),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(999)),
                          child: const Row(mainAxisSize: MainAxisSize.min, children: [
                            Text('Shop Now', style: TextStyle(color: AppColors.navy, fontWeight: FontWeight.w600, fontSize: 12)),
                            SizedBox(width: 4),
                            Icon(Icons.arrow_forward_rounded, size: 14, color: AppColors.navy),
                          ]),
                        ),
                      ]),
                    ),
                  ]),
                ),
              ),
            );
          },
        ),
      ),
      const SizedBox(height: 10),
      Row(mainAxisAlignment: MainAxisAlignment.center, children: [
        for (var i = 0; i < _items.length; i++)
          AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            margin: const EdgeInsets.symmetric(horizontal: 3),
            width: i == _index ? 18 : 6,
            height: 6,
            decoration: BoxDecoration(color: i == _index ? AppColors.primary : const Color(0xFFCBD3E3), borderRadius: BorderRadius.circular(9)),
          ),
      ]),
    ]);
  }
}

class _CategoryShortcuts extends ConsumerWidget {
  const _CategoryShortcuts();
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cats = ref.watch(categoriesProvider).value?.where((c) => c.parentId == null).take(4).toList() ?? const <Category>[];
    Widget item(IconData icon, String label, VoidCallback onTap) => Expanded(
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(12),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Column(children: [
                Container(width: 54, height: 54, decoration: const BoxDecoration(color: AppColors.lightBlue, shape: BoxShape.circle), child: Icon(icon, color: AppColors.navy, size: 24)),
                const SizedBox(height: 6),
                Text(label, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w500)),
              ]),
            ),
          ),
        );
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 18, 12, 0),
      child: Row(children: [
        if (cats.isEmpty)
          for (var i = 0; i < 5; i++) const Expanded(child: Padding(padding: EdgeInsets.all(6), child: SkeletonBox(height: 70, radius: 35)))
        else ...[
          for (final c in cats) item(iconFor(c.icon), c.name.split(' ').first, () => context.push('/products?category=${c.id}&title=${Uri.encodeComponent(c.name)}')),
          item(Icons.more_horiz_rounded, 'More', () => context.go('/categories')),
        ],
      ]),
    );
  }
}

class _MiniFeature extends StatelessWidget {
  const _MiniFeature({required this.icon, required this.title, required this.subtitle, required this.onTap});
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => AppCard(
        onTap: onTap,
        child: Row(children: [
          IconBox(icon, size: 34),
          const SizedBox(width: 10),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(title, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 12.5)),
              Text(subtitle, maxLines: 1, overflow: TextOverflow.ellipsis, style: Theme.of(context).textTheme.bodySmall!.copyWith(fontSize: 11)),
            ]),
          ),
        ]),
      );
}

class _GroupDealsStrip extends ConsumerWidget {
  const _GroupDealsStrip();
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final deals = ref.watch(groupDealsProvider(null)).value ?? const <GroupDeal>[];
    if (deals.isEmpty) return const SizedBox.shrink();
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      SectionHeader('Group deals', onAction: () => context.push('/group-deals')),
      SizedBox(
        height: 120,
        child: ListView.separated(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 16),
          itemCount: deals.length,
          separatorBuilder: (_, _) => const SizedBox(width: 12),
          itemBuilder: (_, i) => SizedBox(width: 290, child: GroupDealCard(deal: deals[i], compact: true)),
        ),
      ),
    ]);
  }
}

class _RecentlyViewed extends ConsumerWidget {
  const _RecentlyViewed();
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ids = ref.watch(recentlyViewedProvider);
    if (ids.isEmpty) return const SizedBox.shrink();
    return ProductStrip(title: 'Recently viewed', query: ProductQuery(ids: ids, limit: ids.length), hideWhenEmpty: true, onSeeAll: () => ref.read(recentlyViewedProvider.notifier).clear(), actionLabel: 'Clear');
  }
}

class _ShopsSection extends ConsumerWidget {
  const _ShopsSection({this.city});
  final String? city;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sellers = ref.watch(sellersProvider(null)).value ?? const <Seller>[];
    if (sellers.isEmpty) return const SizedBox.shrink();
    final nearby = city == null ? <Seller>[] : sellers.where((s) => s.city.toLowerCase() == city!.toLowerCase()).toList();
    final list = nearby.isNotEmpty ? nearby : sellers;
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      SectionHeader(nearby.isNotEmpty ? 'Shops in $city' : 'Featured sellers', onAction: () => context.push('/nearby')),
      SizedBox(
        height: 104,
        child: ListView.separated(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 16),
          itemCount: list.length,
          separatorBuilder: (_, _) => const SizedBox(width: 10),
          itemBuilder: (_, i) => SizedBox(width: 200, child: SellerTile(seller: list[i])),
        ),
      ),
    ]);
  }
}
