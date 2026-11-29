import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../config/bootstrap.dart';
import '../design/category_icons.dart';
import '../design/tokens.dart';
import '../models/models.dart';

int _byOrder(Category a, Category b) {
  final c = a.sortOrder.compareTo(b.sortOrder);
  return c != 0 ? c : a.name.toLowerCase().compareTo(b.name.toLowerCase());
}

/// Every category the user can see, kept in sync live (an admin's add, edit or delete shows up in all apps).
final allCategoriesProvider = StreamProvider<List<Category>>((ref) => ref.watch(backendProvider).catalog.watchCategories().map((l) => [...l]..sort(_byOrder)));

/// Active categories only, for shopping and product forms.
final activeCategoriesProvider = StreamProvider<List<Category>>(
    (ref) => ref.watch(backendProvider).catalog.watchCategories().map((l) => l.where((c) => c.isActive).toList()..sort(_byOrder)));

/// Round icon tile for a category, from the shared catalogue.
class CategoryIconBadge extends StatelessWidget {
  const CategoryIconBadge(this.iconId, {super.key, this.size = 44, this.selected = false});
  final String? iconId;
  final double size;
  final bool selected;
  @override
  Widget build(BuildContext context) => Container(
        width: size,
        height: size,
        decoration: BoxDecoration(color: selected ? AppColors.primary : AppColors.lightBlue, borderRadius: BorderRadius.circular(size * .3)),
        child: Icon(CategoryIcons.iconFor(iconId), size: size * .52, color: selected ? Colors.white : AppColors.primary),
      );
}

/// Opens the shared icon picker and returns the chosen icon id, or null when cancelled.
/// [usedBy] maps icon ids already used by other categories to their names, so admins can keep icons distinct.
Future<String?> showCategoryIconPicker(BuildContext context, {String? selected, Map<String, String> usedBy = const {}}) =>
    showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => _IconPickerSheet(selected: CategoryIcons.normalize(selected), usedBy: usedBy),
    );

class _IconPickerSheet extends StatefulWidget {
  const _IconPickerSheet({required this.selected, required this.usedBy});
  final String selected;
  final Map<String, String> usedBy;
  @override
  State<_IconPickerSheet> createState() => _IconPickerSheetState();
}

class _IconPickerSheetState extends State<_IconPickerSheet> {
  late String _sel = widget.selected;
  String _q = '';

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final q = _q.trim().toLowerCase();
    final icons = CategoryIcons.all.where((c) => q.isEmpty || c.label.toLowerCase().contains(q) || c.id.contains(q) || c.group.toLowerCase().contains(q)).toList();
    final current = CategoryIcons.find(_sel);
    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: .85,
      minChildSize: .5,
      builder: (context, scroll) => Column(children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
          child: Row(children: [
            CategoryIconBadge(_sel, size: 52, selected: true),
            const SizedBox(width: 12),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('Choose an icon', style: t.titleMedium),
                Text(current == null ? 'No icon selected' : '${current.label}${widget.usedBy[current.id] != null ? ' · also used by ${widget.usedBy[current.id]}' : ''}', style: t.bodySmall, maxLines: 2),
              ]),
            ),
            FilledButton(onPressed: current == null ? null : () => Navigator.pop(context, _sel), child: const Text('Use icon')),
          ]),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: TextField(
            decoration: const InputDecoration(prefixIcon: Icon(Icons.search_rounded), hintText: 'Search icons (e.g. phone, shoes, kitchen)'),
            onChanged: (v) => setState(() => _q = v),
          ),
        ),
        const SizedBox(height: 8),
        Expanded(
          child: icons.isEmpty
              ? Center(child: Text('No icons match "$_q"', style: t.bodySmall))
              : GridView.builder(
                  controller: scroll,
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                  gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(maxCrossAxisExtent: 92, mainAxisExtent: 92, crossAxisSpacing: 8, mainAxisSpacing: 8),
                  itemCount: icons.length,
                  itemBuilder: (_, i) {
                    final c = icons[i];
                    final used = widget.usedBy[c.id];
                    final sel = c.id == _sel;
                    return Tooltip(
                      message: used == null ? c.label : '${c.label} (used by $used)',
                      child: InkWell(
                        key: ValueKey('icon-${c.id}'),
                        borderRadius: BorderRadius.circular(12),
                        onTap: () => setState(() => _sel = c.id),
                        child: Container(
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: sel ? AppColors.primary : AppColors.divider, width: sel ? 2 : 1),
                          ),
                          padding: const EdgeInsets.all(6),
                          child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                            Stack(clipBehavior: Clip.none, children: [
                              Icon(c.icon, size: 28, color: used != null && !sel ? AppColors.textSecondary : AppColors.primary),
                              if (used != null) const Positioned(right: -8, top: -6, child: Icon(Icons.link_rounded, size: 13, color: AppColors.warningInk)),
                            ]),
                            const SizedBox(height: 6),
                            Text(c.label, maxLines: 2, textAlign: TextAlign.center, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 10.5)),
                          ]),
                        ),
                      ),
                    );
                  },
                ),
        ),
      ]),
    );
  }
}

/// Form row with a live preview of the chosen icon and a button that opens the picker.
class CategoryIconField extends StatelessWidget {
  const CategoryIconField({super.key, required this.value, required this.onChanged, this.usedBy = const {}});
  final String? value;
  final ValueChanged<String> onChanged;
  final Map<String, String> usedBy;
  @override
  Widget build(BuildContext context) {
    final c = CategoryIcons.find(value);
    final used = c == null ? null : usedBy[c.id];
    return InkWell(
      key: const ValueKey('category-icon-field'),
      borderRadius: BorderRadius.circular(14),
      onTap: () async {
        final id = await showCategoryIconPicker(context, selected: value, usedBy: usedBy);
        if (id != null) onChanged(id);
      },
      child: InputDecorator(
        decoration: InputDecoration(labelText: 'Icon', helperText: used != null ? 'Also used by $used. Pick another so each category stands out.' : null, helperMaxLines: 2),
        child: Row(children: [
          CategoryIconBadge(value, size: 36),
          const SizedBox(width: 10),
          Expanded(child: Text(c?.label ?? 'Choose an icon')),
          const Icon(Icons.expand_more_rounded),
        ]),
      ),
    );
  }
}
