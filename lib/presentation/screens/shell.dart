import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:shopsphere_core/shopsphere_core.dart';

import 'package:shopsphere_customer/application/state.dart';

/// Bottom navigation used on every main customer screen (navigation rail on tablets).
class HomeShell extends ConsumerWidget {
  const HomeShell({super.key, required this.shell});
  final StatefulNavigationShell shell;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cartCount = ref.watch(cartCountProvider);
    void go(int i) => shell.goBranch(i, initialLocation: i == shell.currentIndex);
    Widget cartIcon(bool selected) => Badge(
          isLabelVisible: cartCount > 0,
          label: Text('$cartCount'),
          backgroundColor: AppColors.error,
          child: Icon(selected ? Icons.shopping_cart_rounded : Icons.shopping_cart_outlined),
        );
    final destinations = [
      (Icons.home_outlined, Icons.home_rounded, 'Home'),
      (Icons.grid_view_outlined, Icons.grid_view_rounded, 'Categories'),
      (Icons.shopping_cart_outlined, Icons.shopping_cart_rounded, 'Cart'),
      (Icons.favorite_border_rounded, Icons.favorite_rounded, 'Wishlist'),
      (Icons.person_outline_rounded, Icons.person_rounded, 'Profile'),
    ];
    final wide = MediaQuery.sizeOf(context).width >= 840;
    if (wide) {
      return Scaffold(
        body: Row(children: [
          NavigationRail(
            selectedIndex: shell.currentIndex,
            onDestinationSelected: go,
            labelType: NavigationRailLabelType.all,
            leading: const Padding(padding: EdgeInsets.symmetric(vertical: 16), child: BrandMark(size: 36, showName: false)),
            destinations: [
              for (var i = 0; i < destinations.length; i++)
                NavigationRailDestination(
                  icon: i == 2 ? cartIcon(false) : Icon(destinations[i].$1),
                  selectedIcon: i == 2 ? cartIcon(true) : Icon(destinations[i].$2),
                  label: Text(destinations[i].$3),
                ),
            ],
          ),
          const VerticalDivider(width: 1),
          Expanded(child: shell),
        ]),
      );
    }
    return Scaffold(
      body: shell,
      bottomNavigationBar: DecoratedBox(
        decoration: const BoxDecoration(border: Border(top: BorderSide(color: AppColors.divider))),
        child: NavigationBar(
          selectedIndex: shell.currentIndex,
          onDestinationSelected: go,
          destinations: [
            for (var i = 0; i < destinations.length; i++)
              NavigationDestination(
                icon: i == 2 ? cartIcon(false) : Icon(destinations[i].$1),
                selectedIcon: i == 2 ? cartIcon(true) : Icon(destinations[i].$2),
                label: destinations[i].$3,
              ),
          ],
        ),
      ),
    );
  }
}
