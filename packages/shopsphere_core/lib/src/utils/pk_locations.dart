import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Pakistan administrative locations (province → district → city / tehsil), bundled offline in
/// `assets/pk_locations.json` (built from `tools/pk_locations_source.txt`).
class PkDistrict {
  const PkDistrict({required this.name, required this.province, required this.cities, required this.tehsils});
  final String name;
  final String province;
  final List<String> cities;
  final List<String> tehsils;
}

/// A city with the district and province it belongs to (used by sign-up and store forms).
class PkCityRef {
  const PkCityRef({required this.city, required this.district, required this.province});
  final String city;
  final String district;
  final String province;
  String get label => city == district ? '$city, $province' : '$city · $district, $province';
  @override
  bool operator ==(Object other) => other is PkCityRef && other.city == city && other.district == district;
  @override
  int get hashCode => Object.hash(city, district);
}

/// A full delivery location.
class PkLocation {
  const PkLocation({this.province, this.district, this.city, this.tehsil});
  final String? province;
  final String? district;
  final String? city;
  final String? tehsil;
  bool get isComplete => province != null && district != null && city != null && tehsil != null;
  PkLocation copyWith({String? province, String? district, String? city, String? tehsil}) =>
      PkLocation(province: province ?? this.province, district: district ?? this.district, city: city ?? this.city, tehsil: tehsil ?? this.tehsil);
}

class PkLocations {
  PkLocations(this.provinces);
  /// Province → districts, in the dataset's order.
  final Map<String, List<PkDistrict>> provinces;

  static const assetKey = 'packages/shopsphere_core/assets/pk_locations.json';
  static Future<PkLocations>? _cache;
  static Future<PkLocations> load([AssetBundle? bundle]) => _cache ??= () async {
        final text = await (bundle ?? rootBundle).loadString(assetKey);
        return PkLocations.fromJson(jsonDecode(text) as Map<String, dynamic>);
      }();

  factory PkLocations.fromJson(Map<String, dynamic> j) {
    final out = <String, List<PkDistrict>>{};
    for (final p in (j['provinces'] as List).cast<Map<String, dynamic>>()) {
      final name = p['name'] as String;
      out[name] = [
        for (final d in (p['districts'] as List).cast<Map<String, dynamic>>())
          PkDistrict(
            name: d['name'] as String,
            province: name,
            cities: (d['cities'] as List).cast<String>(),
            tehsils: (d['tehsils'] as List).cast<String>(),
          ),
      ];
    }
    return PkLocations(out);
  }

  List<String> get provinceNames => provinces.keys.toList();
  List<PkDistrict> districtsOf(String? province) => province == null ? const [] : (provinces[province] ?? const []);
  PkDistrict? district(String? province, String? name) => districtsOf(province).where((d) => d.name == name).firstOrNull;

  late final List<PkCityRef> allCities = () {
    final list = <PkCityRef>[
      for (final p in provinces.entries)
        for (final d in p.value)
          for (final c in d.cities) PkCityRef(city: c, district: d.name, province: p.key),
    ];
    list.sort((a, b) => a.city.toLowerCase().compareTo(b.city.toLowerCase()));
    return list;
  }();

  /// Best match for a stored city name (and district, if known).
  PkCityRef? findCity(String? city, {String? district}) {
    if (city == null || city.isEmpty) return null;
    final c = city.toLowerCase();
    return allCities.where((r) => r.city.toLowerCase() == c && (district == null || r.district == district)).firstOrNull ??
        allCities.where((r) => r.city.toLowerCase() == c).firstOrNull;
  }

  /// Finds the province and district of a stored address so it can be edited with the dropdowns.
  PkLocation resolve({String? province, String? district, String? city, String? tehsil}) {
    if (district != null && this.district(province, district) != null) {
      return PkLocation(province: province, district: district, city: city, tehsil: tehsil);
    }
    final ref = findCity(city);
    if (ref == null) return PkLocation(province: provinces.containsKey(province) ? province : null);
    final d = this.district(ref.province, ref.district)!;
    return PkLocation(province: ref.province, district: ref.district, city: ref.city, tehsil: d.tehsils.contains(tehsil) ? tehsil : (d.tehsils.contains(ref.city) ? ref.city : null));
  }
}

final pkLocationsProvider = FutureProvider<PkLocations>((ref) => PkLocations.load());
