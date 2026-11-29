import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../utils/pk_locations.dart';
import '../tokens.dart';

/// Bottom sheet with a search box and a list; returns the chosen item.
Future<T?> showSearchPicker<T>(
  BuildContext context, {
  required String title,
  required List<T> items,
  required String Function(T) label,
  String Function(T)? subtitle,
  String hint = 'Search',
  T? selected,
}) {
  return showModalBottomSheet<T>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.white,
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
    builder: (ctx) => _SearchPicker<T>(title: title, items: items, label: label, subtitle: subtitle, hint: hint, selected: selected),
  );
}

class _SearchPicker<T> extends StatefulWidget {
  const _SearchPicker({required this.title, required this.items, required this.label, this.subtitle, required this.hint, this.selected});
  final String title;
  final List<T> items;
  final String Function(T) label;
  final String Function(T)? subtitle;
  final String hint;
  final T? selected;
  @override
  State<_SearchPicker<T>> createState() => _SearchPickerState<T>();
}

class _SearchPickerState<T> extends State<_SearchPicker<T>> {
  String _q = '';
  @override
  Widget build(BuildContext context) {
    final q = _q.toLowerCase();
    final list = q.isEmpty
        ? widget.items
        : widget.items.where((e) => widget.label(e).toLowerCase().contains(q) || (widget.subtitle?.call(e).toLowerCase().contains(q) ?? false)).toList()
      ..sort((a, b) {
        if (q.isEmpty) return 0;
        final sa = widget.label(a).toLowerCase().startsWith(q) ? 0 : 1;
        final sb = widget.label(b).toLowerCase().startsWith(q) ? 0 : 1;
        return sa - sb;
      });
    return SizedBox(
      height: MediaQuery.of(context).size.height * 0.82,
      child: Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          const SizedBox(height: 10),
          Center(child: Container(width: 40, height: 4, decoration: BoxDecoration(color: AppColors.divider, borderRadius: BorderRadius.circular(4)))),
          Padding(padding: const EdgeInsets.fromLTRB(20, 14, 20, 10), child: Text(widget.title, style: Theme.of(context).textTheme.titleLarge)),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: TextField(
              autofocus: widget.items.length > 12,
              onChanged: (v) => setState(() => _q = v.trim()),
              decoration: InputDecoration(hintText: widget.hint, prefixIcon: const Icon(Icons.search_rounded), isDense: true),
            ),
          ),
          const SizedBox(height: 6),
          Expanded(
            child: list.isEmpty
                ? Center(child: Text('No matches for "$_q"', style: Theme.of(context).textTheme.bodySmall))
                : ListView.builder(
                    itemCount: list.length,
                    itemBuilder: (_, i) {
                      final e = list[i];
                      final sel = e == widget.selected;
                      return ListTile(
                        dense: true,
                        title: Text(widget.label(e), style: TextStyle(fontWeight: sel ? FontWeight.w700 : FontWeight.w500, color: sel ? AppColors.primary : AppColors.text)),
                        subtitle: widget.subtitle == null ? null : Text(widget.subtitle!(e)),
                        trailing: sel ? const Icon(Icons.check_rounded, color: AppColors.primary) : null,
                        onTap: () => Navigator.pop(context, e),
                      );
                    },
                  ),
          ),
        ]),
      ),
    );
  }
}

/// Looks like a dropdown; opens a searchable list.
class _PickerBox extends StatelessWidget {
  const _PickerBox({required this.label, this.value, this.icon, this.enabled = true, this.errorText, required this.onTap, this.hint});
  final String label;
  final String? value;
  final IconData? icon;
  final bool enabled;
  final String? errorText;
  final VoidCallback onTap;
  final String? hint;
  @override
  Widget build(BuildContext context) => InkWell(
        onTap: enabled ? onTap : null,
        borderRadius: BorderRadius.circular(14),
        child: InputDecorator(
          isEmpty: value == null,
          decoration: InputDecoration(
            labelText: label,
            hintText: hint,
            enabled: enabled,
            errorText: errorText,
            prefixIcon: icon == null ? null : Icon(icon),
            suffixIcon: const Icon(Icons.arrow_drop_down_rounded),
          ),
          child: value == null ? null : Text(value!, maxLines: 1, overflow: TextOverflow.ellipsis),
        ),
      );
}

/// Searchable Pakistan-wide city field. Reports the city with its district and province.
class CityPickerField extends ConsumerWidget {
  const CityPickerField({super.key, required this.value, required this.onChanged, this.label = 'City', this.required = true});
  final PkCityRef? value;
  final ValueChanged<PkCityRef> onChanged;
  final String label;
  final bool required;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final locs = ref.watch(pkLocationsProvider).value;
    return FormField<PkCityRef>(
      initialValue: value,
      validator: (_) => required && value == null ? 'Choose your city' : null,
      builder: (state) => _PickerBox(
        label: label,
        icon: Icons.location_on_outlined,
        value: value?.label,
        hint: 'Search any city in Pakistan',
        errorText: state.errorText,
        enabled: locs != null,
        onTap: () async {
          final picked = await showSearchPicker<PkCityRef>(
            context,
            title: 'Choose your city',
            items: locs!.allCities,
            label: (c) => c.city,
            subtitle: (c) => '${c.district} district, ${c.province}',
            hint: 'Search city, district or province',
            selected: value,
          );
          if (picked != null) {
            onChanged(picked);
            state.didChange(picked);
          }
        },
      ),
    );
  }
}

/// Dependent Province → District → City → Tehsil fields for delivery addresses.
class LocationPickerFields extends ConsumerWidget {
  const LocationPickerFields({super.key, required this.value, required this.onChanged, this.spacing = 12});
  final PkLocation value;
  final ValueChanged<PkLocation> onChanged;
  final double spacing;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final locs = ref.watch(pkLocationsProvider).value;
    if (locs == null) return const Padding(padding: EdgeInsets.symmetric(vertical: 12), child: LinearProgressIndicator());
    final district = locs.district(value.province, value.district);

    Widget field({required String label, required IconData icon, required String? current, required List<String> options, required String title, required String need, required void Function(String) onPick, String Function(String)? subtitleOf}) =>
        FormField<String>(
          key: ValueKey('$label-${value.province}-${value.district}'),
          validator: (_) => current == null ? need : null,
          builder: (state) => _PickerBox(
            label: label,
            icon: icon,
            value: current,
            errorText: state.errorText,
            enabled: options.isNotEmpty,
            hint: options.isEmpty ? 'Choose the one above first' : null,
            onTap: () async {
              final picked = await showSearchPicker<String>(context, title: title, items: options, label: (s) => s, subtitle: subtitleOf, selected: current, hint: 'Search');
              if (picked != null) {
                onPick(picked);
                state.didChange(picked);
              }
            },
          ),
        );

    return Column(children: [
      field(
        label: 'Province / territory',
        icon: Icons.map_outlined,
        current: value.province,
        options: locs.provinceNames,
        title: 'Choose province or territory',
        need: 'Choose the province',
        onPick: (p) => onChanged(p == value.province ? value : PkLocation(province: p)),
      ),
      SizedBox(height: spacing),
      field(
        label: 'District',
        icon: Icons.account_tree_outlined,
        current: value.district,
        options: [for (final d in locs.districtsOf(value.province)) d.name],
        title: 'Choose district',
        need: 'Choose the district',
        onPick: (d) {
          if (d == value.district) return;
          final dd = locs.district(value.province, d)!;
          // a district with a single city/tehsil fills them in
          onChanged(PkLocation(province: value.province, district: d, city: dd.cities.length == 1 ? dd.cities.first : null, tehsil: dd.tehsils.length == 1 ? dd.tehsils.first : null));
        },
      ),
      SizedBox(height: spacing),
      field(
        label: 'City',
        icon: Icons.location_city_outlined,
        current: value.city,
        options: district?.cities ?? const [],
        title: 'Choose city',
        need: 'Choose the city',
        onPick: (c) => onChanged(PkLocation(province: value.province, district: value.district, city: c, tehsil: value.tehsil ?? (district!.tehsils.contains(c) ? c : null))),
      ),
      SizedBox(height: spacing),
      field(
        label: 'Tehsil',
        icon: Icons.place_outlined,
        current: value.tehsil,
        options: district?.tehsils ?? const [],
        title: 'Choose tehsil',
        need: 'Choose the tehsil',
        onPick: (t) => onChanged(value.copyWith(tehsil: t)),
      ),
    ]);
  }
}
