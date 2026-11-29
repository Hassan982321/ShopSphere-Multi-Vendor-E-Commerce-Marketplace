import 'package:flutter/material.dart';

/// The single catalogue of category icons used by every ShopSphere app.
///
/// The database stores the icon **id** (e.g. `fitness_center`). Ids are matched case-insensitively and
/// hyphens are treated like underscores, so `fitness-center` and `Fitness_Center` work too. Unknown or empty
/// ids fall back to [fallback]. Add new icons here only, never on individual screens.
class CategoryIcon {
  const CategoryIcon(this.id, this.label, this.icon, this.group);
  final String id;
  final String label;
  final IconData icon;
  final String group;
}

abstract final class CategoryIcons {
  static const fallback = Icons.category_outlined;

  static const all = <CategoryIcon>[
    // Electronics
    CategoryIcon('devices', 'Electronics', Icons.devices_other_rounded, 'Electronics'),
    CategoryIcon('smartphone', 'Phone', Icons.smartphone_rounded, 'Electronics'),
    CategoryIcon('tablet', 'Tablet', Icons.tablet_android_rounded, 'Electronics'),
    CategoryIcon('laptop', 'Laptop', Icons.laptop_mac_rounded, 'Electronics'),
    CategoryIcon('desktop', 'Computer', Icons.desktop_windows_outlined, 'Electronics'),
    CategoryIcon('headphones', 'Headphones', Icons.headphones_rounded, 'Electronics'),
    CategoryIcon('earbuds', 'Earbuds', Icons.earbuds_rounded, 'Electronics'),
    CategoryIcon('speaker', 'Speaker', Icons.speaker_outlined, 'Electronics'),
    CategoryIcon('watch', 'Smart watch', Icons.watch_outlined, 'Electronics'),
    CategoryIcon('camera_alt', 'Camera', Icons.camera_alt_outlined, 'Electronics'),
    CategoryIcon('cable', 'Cables', Icons.cable_rounded, 'Electronics'),
    CategoryIcon('battery', 'Charger', Icons.battery_charging_full_rounded, 'Electronics'),
    CategoryIcon('sports_esports', 'Gaming', Icons.sports_esports_outlined, 'Electronics'),
    CategoryIcon('videogame', 'Video games', Icons.videogame_asset_outlined, 'Electronics'),
    CategoryIcon('tv', 'TV', Icons.tv_rounded, 'Electronics'),
    CategoryIcon('router', 'Networking', Icons.router_outlined, 'Electronics'),
    CategoryIcon('memory', 'Components', Icons.memory_rounded, 'Electronics'),
    CategoryIcon('print', 'Printer', Icons.print_outlined, 'Electronics'),
    // Fashion
    CategoryIcon('checkroom', 'Clothing', Icons.checkroom_rounded, 'Fashion'),
    CategoryIcon('man', 'Men', Icons.man_rounded, 'Fashion'),
    CategoryIcon('woman', 'Women', Icons.woman_rounded, 'Fashion'),
    CategoryIcon('child_care', 'Kids', Icons.child_care_rounded, 'Fashion'),
    CategoryIcon('steps', 'Shoes', Icons.roller_skating_outlined, 'Fashion'),
    CategoryIcon('sneaker', 'Footwear', Icons.directions_walk_rounded, 'Fashion'),
    CategoryIcon('watch_later', 'Watches', Icons.watch_later_outlined, 'Fashion'),
    CategoryIcon('diamond', 'Jewellery & accessories', Icons.diamond_outlined, 'Fashion'),
    CategoryIcon('shopping_bag', 'Bags', Icons.shopping_bag_outlined, 'Fashion'),
    CategoryIcon('wallet', 'Wallets', Icons.account_balance_wallet_outlined, 'Fashion'),
    CategoryIcon('backpack', 'Backpack', Icons.backpack_outlined, 'Fashion'),
    CategoryIcon('dry_cleaning', 'Formal wear', Icons.dry_cleaning_outlined, 'Fashion'),
    CategoryIcon('styler', 'Unstitched fabric', Icons.texture_rounded, 'Fashion'),
    // Home
    CategoryIcon('home', 'Home', Icons.home_outlined, 'Home'),
    CategoryIcon('chair', 'Furniture', Icons.chair_outlined, 'Home'),
    CategoryIcon('bed', 'Bedding', Icons.bed_outlined, 'Home'),
    CategoryIcon('blender', 'Kitchen appliances', Icons.blender_outlined, 'Home'),
    CategoryIcon('kitchen', 'Kitchen', Icons.kitchen_outlined, 'Home'),
    CategoryIcon('coffee', 'Coffee & tea', Icons.coffee_maker_outlined, 'Home'),
    CategoryIcon('dinner', 'Dining', Icons.dinner_dining_outlined, 'Home'),
    CategoryIcon('palette', 'Decor', Icons.palette_outlined, 'Home'),
    CategoryIcon('lightbulb', 'Lighting', Icons.lightbulb_outline_rounded, 'Home'),
    CategoryIcon('inventory_2', 'Storage', Icons.inventory_2_outlined, 'Home'),
    CategoryIcon('cleaning', 'Cleaning', Icons.cleaning_services_outlined, 'Home'),
    CategoryIcon('yard', 'Garden', Icons.yard_outlined, 'Home'),
    CategoryIcon('handyman', 'Tools', Icons.handyman_outlined, 'Home'),
    CategoryIcon('ac_unit', 'Cooling', Icons.ac_unit_rounded, 'Home'),
    // Beauty
    CategoryIcon('spa', 'Beauty', Icons.spa_outlined, 'Beauty'),
    CategoryIcon('face_retouching_natural', 'Skincare', Icons.face_retouching_natural_rounded, 'Beauty'),
    CategoryIcon('brush', 'Makeup', Icons.brush_outlined, 'Beauty'),
    CategoryIcon('content_cut', 'Hair care', Icons.content_cut_rounded, 'Beauty'),
    CategoryIcon('air_freshener', 'Fragrance', Icons.air_rounded, 'Beauty'),
    CategoryIcon('self_care', 'Personal care', Icons.self_improvement_rounded, 'Beauty'),
    CategoryIcon('soap', 'Bath', Icons.soap_outlined, 'Beauty'),
    CategoryIcon('medical', 'Health', Icons.medical_services_outlined, 'Beauty'),
    // Sports
    CategoryIcon('fitness_center', 'Fitness', Icons.fitness_center_rounded, 'Sports'),
    CategoryIcon('exercise', 'Gym equipment', Icons.sports_gymnastics_rounded, 'Sports'),
    CategoryIcon('monitor_heart', 'Fitness trackers', Icons.monitor_heart_outlined, 'Sports'),
    CategoryIcon('directions_run', 'Running', Icons.directions_run_rounded, 'Sports'),
    CategoryIcon('hiking', 'Outdoor', Icons.hiking_rounded, 'Sports'),
    CategoryIcon('sports', 'Sportswear', Icons.sports_rounded, 'Sports'),
    CategoryIcon('sports_cricket', 'Cricket', Icons.sports_cricket_outlined, 'Sports'),
    CategoryIcon('sports_soccer', 'Football', Icons.sports_soccer_outlined, 'Sports'),
    CategoryIcon('pedal_bike', 'Cycling', Icons.pedal_bike_rounded, 'Sports'),
    CategoryIcon('pool', 'Swimming', Icons.pool_rounded, 'Sports'),
    // Kids & school
    CategoryIcon('toys', 'Toys', Icons.toys_outlined, 'Kids'),
    CategoryIcon('extension', 'Games & puzzles', Icons.extension_outlined, 'Kids'),
    CategoryIcon('baby_changing_station', 'Baby clothing', Icons.baby_changing_station_outlined, 'Kids'),
    CategoryIcon('child_friendly', 'Baby care', Icons.child_friendly_outlined, 'Kids'),
    CategoryIcon('school', 'School supplies', Icons.school_outlined, 'Kids'),
    // Books & office
    CategoryIcon('menu_book', 'Books & stationery', Icons.menu_book_outlined, 'Books & office'),
    CategoryIcon('auto_stories', 'Books', Icons.auto_stories_outlined, 'Books & office'),
    CategoryIcon('book', 'Notebooks', Icons.book_outlined, 'Books & office'),
    CategoryIcon('draw', 'Art supplies', Icons.draw_outlined, 'Books & office'),
    CategoryIcon('work', 'Office supplies', Icons.work_outline_rounded, 'Books & office'),
    CategoryIcon('edit_note', 'Stationery', Icons.edit_note_rounded, 'Books & office'),
    // Automotive
    CategoryIcon('directions_car', 'Automotive', Icons.directions_car_outlined, 'Automotive'),
    CategoryIcon('car_repair', 'Car accessories', Icons.car_repair_outlined, 'Automotive'),
    CategoryIcon('two_wheeler', 'Bikes', Icons.two_wheeler_rounded, 'Automotive'),
    CategoryIcon('local_car_wash', 'Car care', Icons.local_car_wash_outlined, 'Automotive'),
    CategoryIcon('minor_crash', 'Vehicle electronics', Icons.car_crash_outlined, 'Automotive'),
    CategoryIcon('tire_repair', 'Tyres', Icons.tire_repair_rounded, 'Automotive'),
    // Grocery & other
    CategoryIcon('local_grocery_store', 'Grocery', Icons.local_grocery_store_outlined, 'Grocery & more'),
    CategoryIcon('restaurant', 'Food', Icons.restaurant_outlined, 'Grocery & more'),
    CategoryIcon('local_drink', 'Drinks', Icons.local_drink_outlined, 'Grocery & more'),
    CategoryIcon('pets', 'Pets', Icons.pets_rounded, 'Grocery & more'),
    CategoryIcon('local_florist', 'Flowers & gifts', Icons.local_florist_outlined, 'Grocery & more'),
    CategoryIcon('card_giftcard', 'Gifts', Icons.card_giftcard_rounded, 'Grocery & more'),
    CategoryIcon('music_note', 'Music', Icons.music_note_rounded, 'Grocery & more'),
    CategoryIcon('celebration', 'Party', Icons.celebration_outlined, 'Grocery & more'),
    CategoryIcon('mosque', 'Islamic', Icons.mosque_outlined, 'Grocery & more'),
    CategoryIcon('build', 'Hardware', Icons.build_outlined, 'Grocery & more'),
    CategoryIcon('label', 'Other', Icons.label_outline_rounded, 'Grocery & more'),
  ];

  static final Map<String, CategoryIcon> _byId = {for (final c in all) c.id: c};

  /// 'Fitness-Center ' -> 'fitness_center'
  static String normalize(String? id) => (id ?? '').trim().toLowerCase().replaceAll('-', '_').replaceAll(' ', '_');

  static CategoryIcon? find(String? id) => _byId[normalize(id)];

  static IconData iconFor(String? id) => find(id)?.icon ?? fallback;

  static List<String> get groups => all.map((c) => c.group).toSet().toList();
}

/// Icon for a category id or a product placeholder id. Every screen uses this.
IconData iconFor(String? name) => CategoryIcons.iconFor(name);
