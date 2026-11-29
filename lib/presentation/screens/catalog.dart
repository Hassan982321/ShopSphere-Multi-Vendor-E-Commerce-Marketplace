import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:shopsphere_core/shopsphere_core.dart';

import 'package:shopsphere_customer/application/state.dart';
import 'package:shopsphere_customer/presentation/widgets/widgets.dart';

class CategoriesScreen extends ConsumerStatefulWidget {
  const CategoriesScreen({super.key});
  @override
  ConsumerState<CategoriesScreen> createState() => _CategoriesScreenState();
}

class _CategoriesScreenState extends ConsumerState<CategoriesScreen> {
  String? _selected;

  @override
  Widget build(BuildContext context) {
    final value = ref.watch(categoriesProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('Categories'), actions: [IconButton(tooltip: 'Search', onPressed: () => context.push('/search'), icon: const Icon(Icons.search_rounded))]),
      body: AsyncView(
        value: value,
        onRetry: () => ref.invalidate(categoriesProvider),
        data: (all) {
          final top = all.where((c) => c.parentId == null).toList();
          if (top.isEmpty) return const EmptyState(icon: Icons.category_outlined, title: 'No categories yet');
          final current = top.firstWhere((c) => c.id == _selected, orElse: () => top.first);
          final subs = all.where((c) => c.parentId == current.id).toList();
          return Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Container(
              width: 104,
              color: Colors.white,
              child: ListView.builder(
                itemCount: top.length,
                itemBuilder: (_, i) {
                  final c = top[i];
                  final sel = c.id == current.id;
                  return InkWell(
                    onTap: () => setState(() => _selected = c.id),
                    child: Container(
                      padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 6),
                      decoration: BoxDecoration(
                        color: sel ? AppColors.background : Colors.white,
                        border: Border(left: BorderSide(color: sel ? AppColors.primary : Colors.transparent, width: 3)),
                      ),
                      child: Column(children: [
                        Icon(iconFor(c.icon), color: sel ? AppColors.primary : AppColors.textSecondary),
                        const SizedBox(height: 4),
                        Text(c.name, textAlign: TextAlign.center, maxLines: 2, style: TextStyle(fontSize: 11, fontWeight: sel ? FontWeight.w600 : FontWeight.w500, color: sel ? AppColors.navy : AppColors.text)),
                      ]),
                    ),
                  );
                },
              ),
            ),
            Expanded(
              child: ListView(padding: const EdgeInsets.all(16), children: [
                AppCard(
                  tinted: true,
                  onTap: () => context.push('/products?category=${[current.id, ...subs.map((s) => s.id)].join(',')}&title=${Uri.encodeComponent(current.name)}'),
                  child: Row(children: [
                    IconBox(iconFor(current.icon), background: Colors.white),
                    const SizedBox(width: 12),
                    Expanded(child: Text('All in ${current.name}', style: Theme.of(context).textTheme.titleSmall)),
                    const Icon(Icons.chevron_right_rounded),
                  ]),
                ),
                const SizedBox(height: 16),
                if (subs.isEmpty)
                  Text('No subcategories', style: Theme.of(context).textTheme.bodySmall)
                else
                  GridView.count(
                    crossAxisCount: MediaQuery.sizeOf(context).width > 600 ? 4 : 2,
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    mainAxisSpacing: 12,
                    crossAxisSpacing: 12,
                    childAspectRatio: 0.95,
                    children: [
                      for (final s in subs)
                        AppCard(
                          onTap: () => context.push('/products?category=${s.id}&title=${Uri.encodeComponent(s.name)}'),
                          child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                            Container(width: 48, height: 48, decoration: const BoxDecoration(color: AppColors.lightBlue, shape: BoxShape.circle), child: Icon(iconFor(s.icon), color: AppColors.navy)),
                            const SizedBox(height: 8),
                            Text(s.name, textAlign: TextAlign.center, maxLines: 2, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w500)),
                          ]),
                        ),
                    ],
                  ),
                const SizedBox(height: 20),
                Text('Shop by type', style: Theme.of(context).textTheme.titleSmall),
                const SizedBox(height: 10),
                Wrap(spacing: 8, runSpacing: 8, children: [
                  ActionChip(label: const Text('Refurbished'), avatar: const Icon(Icons.autorenew_rounded, size: 16), onPressed: () => context.push('/products?title=Refurbished&condition=refurbished')),
                  ActionChip(label: const Text('Used'), avatar: const Icon(Icons.recycling_rounded, size: 16), onPressed: () => context.push('/products?title=Used&condition=used')),
                  ActionChip(label: const Text('Wholesale & bulk'), avatar: const Icon(Icons.inventory_2_outlined, size: 16), onPressed: () => context.push('/products?title=Wholesale&wholesale=1')),
                ]),
              ]),
            ),
          ]);
        },
      ),
    );
  }
}

class ProductListScreen extends ConsumerStatefulWidget {
  const ProductListScreen({super.key, required this.title, required this.initial});
  final String title;
  final ProductQuery initial;
  @override
  ConsumerState<ProductListScreen> createState() => _ProductListScreenState();
}

class _ProductListScreenState extends ConsumerState<ProductListScreen> {
  late ProductQuery _q = widget.initial;

  Future<void> _openFilters() async {
    final next = await showModalBottomSheet<ProductQuery>(context: context, isScrollControlled: true, builder: (_) => _FilterSheet(query: _q));
    if (next != null) setState(() => _q = next);
  }

  Future<void> _openSort() async {
    final s = await showModalBottomSheet<ProductSort>(
      context: context,
      builder: (ctx) => SafeArea(
        child: RadioGroup<ProductSort>(
          groupValue: _q.sort,
          onChanged: (v) => Navigator.pop(ctx, v),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            for (final s in ProductSort.values) RadioListTile<ProductSort>(value: s, title: Text(s.label)),
          ]),
        ),
      ),
    );
    if (s != null) setState(() => _q = _q.copyWith(sort: s));
  }

  @override
  Widget build(BuildContext context) {
    final value = ref.watch(productsProvider(_q));
    Widget chip(String label, bool on, VoidCallback onTap) => Padding(
          padding: const EdgeInsets.only(right: 8),
          child: FilterChip(label: Text(label), selected: on, onSelected: (_) => onTap(), showCheckmark: false),
        );
    final city = ref.watch(profileProvider).value?.city;
    return Scaffold(
      appBar: AppBar(title: Text(widget.title), actions: [
        IconButton(tooltip: 'Search', onPressed: () => context.push('/search'), icon: const Icon(Icons.search_rounded)),
        IconButton(tooltip: 'Cart', onPressed: () => context.go('/cart'), icon: const Icon(Icons.shopping_cart_outlined)),
      ]),
      body: RefreshIndicator(
        onRefresh: () => ref.refresh(productsProvider(_q).future),
        child: CustomScrollView(slivers: [
          SliverToBoxAdapter(
            child: SizedBox(
              height: 52,
              child: ListView(scrollDirection: Axis.horizontal, padding: const EdgeInsets.fromLTRB(16, 8, 8, 4), children: [
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ActionChip(avatar: const Icon(Icons.tune_rounded, size: 16), label: const Text('Filters'), onPressed: _openFilters),
                ),
                chip('Under Rs. 20k', _q.maxPrice == 20000, () => setState(() => _q = _q.maxPrice == 20000 ? _q.copyWith(clearPrice: true) : _q.copyWith(maxPrice: 20000))),
                chip('In stock', _q.inStockOnly, () => setState(() => _q = _q.copyWith(inStockOnly: !_q.inStockOnly))),
                if (city != null) chip('Near me · $city', _q.city == city, () => setState(() => _q = _q.city == city ? _q.copyWith(clearCity: true) : _q.copyWith(city: city))),
                chip('Refurbished', _q.condition == ProductCondition.refurbished,
                    () => setState(() => _q = _q.condition == ProductCondition.refurbished ? _q.copyWith(clearCondition: true) : _q.copyWith(condition: ProductCondition.refurbished))),
                chip('Wholesale', _q.wholesaleOnly, () => setState(() => _q = _q.copyWith(wholesaleOnly: !_q.wholesaleOnly))),
              ]),
            ),
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 8, 4),
              child: Row(children: [
                Expanded(child: Text(value.value == null ? ' ' : '${value.value!.length} products', style: Theme.of(context).textTheme.bodySmall)),
                if (_q.search != null && _q.search!.isNotEmpty)
                  TextButton.icon(
                    onPressed: () async {
                      if (!requireSignIn(context, ref, reason: 'save searches')) return;
                      final ok = await runAction(context, () => ref.read(backendProvider).customer.saveSearch(_q.search!), success: 'Search saved');
                      if (ok) ref.invalidate(savedSearchesProvider);
                    },
                    icon: const Icon(Icons.bookmark_add_outlined, size: 18),
                    label: const Text('Save'),
                  ),
                TextButton.icon(onPressed: _openSort, icon: const Icon(Icons.swap_vert_rounded, size: 18), label: Text(_q.sort.label)),
              ]),
            ),
          ),
          ProductGridSliver(value: value, onRetry: () => ref.invalidate(productsProvider(_q))),
        ]),
      ),
    );
  }
}

class _FilterSheet extends ConsumerStatefulWidget {
  const _FilterSheet({required this.query});
  final ProductQuery query;
  @override
  ConsumerState<_FilterSheet> createState() => _FilterSheetState();
}

class _FilterSheetState extends ConsumerState<_FilterSheet> {
  late final _min = TextEditingController(text: widget.query.minPrice?.toString() ?? '');
  late final _max = TextEditingController(text: widget.query.maxPrice?.toString() ?? '');
  late ProductCondition? _condition = widget.query.condition;
  late String? _city = widget.query.city;
  late bool _stock = widget.query.inStockOnly;
  late bool _wholesale = widget.query.wholesaleOnly;

  @override
  void dispose() {
    _min.dispose();
    _max.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Padding(
      padding: EdgeInsets.fromLTRB(20, 0, 20, 20 + MediaQuery.of(context).viewInsets.bottom),
      child: SingleChildScrollView(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
          Text('Filters', style: t.titleLarge),
          const SizedBox(height: 16),
          Text('Price (Rs.)', style: t.titleSmall),
          const SizedBox(height: 8),
          Row(children: [
            Expanded(child: TextField(controller: _min, keyboardType: TextInputType.number, decoration: const InputDecoration(hintText: 'Min'))),
            const Padding(padding: EdgeInsets.symmetric(horizontal: 8), child: Text('–')),
            Expanded(child: TextField(controller: _max, keyboardType: TextInputType.number, decoration: const InputDecoration(hintText: 'Max'))),
          ]),
          const SizedBox(height: 18),
          Text('Condition', style: t.titleSmall),
          const SizedBox(height: 8),
          Wrap(spacing: 8, children: [
            ChoiceChip(label: const Text('Any'), selected: _condition == null, onSelected: (_) => setState(() => _condition = null)),
            for (final c in ProductCondition.values) ChoiceChip(label: Text(c.label), selected: _condition == c, onSelected: (_) => setState(() => _condition = c)),
          ]),
          const SizedBox(height: 18),
          Text('Seller city', style: t.titleSmall),
          const SizedBox(height: 8),
          DropdownButtonFormField<String?>(
            initialValue: _city,
            items: [const DropdownMenuItem(value: null, child: Text('Anywhere in Pakistan')), for (final c in pakistanCities) DropdownMenuItem(value: c, child: Text(c))],
            onChanged: (v) => setState(() => _city = v),
          ),
          SwitchListTile(contentPadding: EdgeInsets.zero, value: _stock, onChanged: (v) => setState(() => _stock = v), title: const Text('In stock only')),
          SwitchListTile(contentPadding: EdgeInsets.zero, value: _wholesale, onChanged: (v) => setState(() => _wholesale = v), title: const Text('Wholesale / bulk pricing')),
          const SizedBox(height: 12),
          Row(children: [
            Expanded(
              child: AppButton(
                label: 'Reset',
                variant: AppButtonVariant.secondary,
                onPressed: () => Navigator.pop(context, widget.query.copyWith(clearPrice: true, clearCondition: true, clearCity: true, inStockOnly: false, wholesaleOnly: false)),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: AppButton(
                label: 'Apply',
                onPressed: () {
                  final min = int.tryParse(_min.text.replaceAll(',', ''));
                  final max = int.tryParse(_max.text.replaceAll(',', ''));
                  var q = widget.query.copyWith(clearPrice: true, clearCondition: true, clearCity: true, inStockOnly: _stock, wholesaleOnly: _wholesale);
                  q = q.copyWith(minPrice: min, maxPrice: max, condition: _condition, city: _city);
                  Navigator.pop(context, q);
                },
              ),
            ),
          ]),
        ]),
      ),
    );
  }
}

class SearchScreen extends ConsumerStatefulWidget {
  const SearchScreen({super.key, this.initialQuery});
  final String? initialQuery;
  @override
  ConsumerState<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends ConsumerState<SearchScreen> {
  late final _text = TextEditingController(text: widget.initialQuery ?? '');
  Timer? _debounce;
  String _live = '';

  @override
  void dispose() {
    _debounce?.cancel();
    _text.dispose();
    super.dispose();
  }

  void _submit(String q) {
    final query = q.trim();
    if (query.isEmpty) return;
    ref.read(recentSearchesProvider.notifier).push(query);
    context.pushReplacement('/products?q=${Uri.encodeComponent(query)}&title=${Uri.encodeComponent('"$query"')}');
  }

  @override
  Widget build(BuildContext context) {
    final recent = ref.watch(recentSearchesProvider);
    final saved = ref.watch(savedSearchesProvider).value ?? const <SavedSearch>[];
    final cats = ref.watch(categoriesProvider).value?.where((c) => c.parentId != null).take(8).toList() ?? const <Category>[];
    final suggestions = _live.length >= 2 ? ref.watch(productsProvider(ProductQuery(search: _live, limit: 6))) : null;
    return Scaffold(
      appBar: AppBar(
        titleSpacing: 0,
        title: Padding(
          padding: const EdgeInsets.only(right: 16),
          child: TextField(
            controller: _text,
            autofocus: true,
            textInputAction: TextInputAction.search,
            onSubmitted: _submit,
            onChanged: (v) {
              _debounce?.cancel();
              _debounce = Timer(const Duration(milliseconds: 350), () => setState(() => _live = v.trim()));
            },
            decoration: InputDecoration(
              hintText: 'Search products, brands...',
              prefixIcon: const Icon(Icons.search_rounded),
              isDense: true,
              suffixIcon: _text.text.isEmpty ? null : IconButton(onPressed: () => setState(() {
                _text.clear();
                _live = '';
              }), icon: const Icon(Icons.close_rounded)),
            ),
          ),
        ),
      ),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        if (suggestions != null)
          suggestions.when(
            loading: () => const LinearProgressIndicator(),
            error: (e, _) => Text(friendlyError(e), style: Theme.of(context).textTheme.bodySmall),
            data: (items) => Column(children: [
              for (final p in items)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: SizedBox(width: 44, height: 44, child: ProductImage(url: p.imageUrl, radius: 10, iconSize: 20)),
                  title: Text(p.title, maxLines: 1, overflow: TextOverflow.ellipsis),
                  subtitle: Text(formatPkr(p.price)),
                  onTap: () {
                    ref.read(recentSearchesProvider.notifier).push(_live);
                    context.push('/product/${p.id}');
                  },
                ),
              ListTile(contentPadding: EdgeInsets.zero, leading: const Icon(Icons.search_rounded), title: Text('See all results for "$_live"'), onTap: () => _submit(_live)),
              const Divider(height: 24),
            ]),
          ),
        if (recent.isNotEmpty) ...[
          Row(children: [
            Expanded(child: Text('Recent searches', style: Theme.of(context).textTheme.titleSmall)),
            TextButton(onPressed: () => ref.read(recentSearchesProvider.notifier).clear(), child: const Text('Clear')),
          ]),
          Wrap(spacing: 8, runSpacing: 8, children: [
            for (final r in recent) InputChip(label: Text(r), avatar: const Icon(Icons.history_rounded, size: 16), onPressed: () => _submit(r), onDeleted: () => ref.read(recentSearchesProvider.notifier).remove(r)),
          ]),
          const SizedBox(height: 20),
        ],
        if (saved.isNotEmpty) ...[
          Text('Saved searches', style: Theme.of(context).textTheme.titleSmall),
          const SizedBox(height: 8),
          Wrap(spacing: 8, runSpacing: 8, children: [for (final s in saved) ActionChip(avatar: const Icon(Icons.bookmark_rounded, size: 16), label: Text(s.query), onPressed: () => _submit(s.query))]),
          const SizedBox(height: 20),
        ],
        if (cats.isNotEmpty) ...[
          Text('Popular categories', style: Theme.of(context).textTheme.titleSmall),
          const SizedBox(height: 8),
          Wrap(spacing: 8, runSpacing: 8, children: [
            for (final c in cats) ActionChip(avatar: Icon(iconFor(c.icon), size: 16), label: Text(c.name), onPressed: () => context.pushReplacement('/products?category=${c.id}&title=${Uri.encodeComponent(c.name)}')),
          ]),
        ],
        const SizedBox(height: 20),
        FeatureTile(icon: Icons.auto_awesome_outlined, title: 'Not sure what to search?', subtitle: 'Describe your need and budget instead.', onTap: () => context.push('/need')),
      ]),
    );
  }
}
