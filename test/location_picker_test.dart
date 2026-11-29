import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shopsphere_core/shopsphere_core.dart';

/// Province → District → City → Tehsil: dependent, searchable, resets when a parent changes.
void main() {
  testWidgets('address location pickers are dependent and searchable', (tester) async {
    tester.view.physicalSize = const Size(1080, 2340);
    tester.view.devicePixelRatio = 2.75;
    addTearDown(tester.view.reset);
    final locs = await tester.runAsync(() => PkLocations.load());
    expect(locs, isNotNull);
    var value = const PkLocation();
    await tester.pumpWidget(ProviderScope(
      child: MaterialApp(
        home: Scaffold(
          body: StatefulBuilder(
            builder: (context, setState) => ListView(padding: const EdgeInsets.all(16), children: [
              LocationPickerFields(value: value, onChanged: (v) => setState(() => value = v)),
            ]),
          ),
        ),
      ),
    ));
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
    await tester.pumpAndSettle();
    expect(find.text('Province / territory'), findsOneWidget);

    Future<void> pick(String field, String search, String item) async {
      await tester.tap(find.text(field));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField).last, search);
      await tester.pumpAndSettle();
      await tester.tap(find.descendant(of: find.byType(ListTile), matching: find.text(item)).first);
      await tester.pumpAndSettle();
    }

    await pick('Province / territory', 'Pun', 'Punjab');
    expect(value.province, 'Punjab');
    expect(value.district, isNull);
    await pick('District', 'rawal', 'Rawalpindi');
    expect(value.district, 'Rawalpindi');
    await pick('City', 'gujar', 'Gujar Khan');
    expect(value.city, 'Gujar Khan');
    expect(value.tehsil, 'Gujar Khan', reason: 'tehsil is pre-filled when the city is a tehsil town');
    expect(value.isComplete, isTrue);

    // changing the province clears everything below it
    await pick('Province / territory', 'Sindh', 'Sindh');
    expect([value.province, value.district, value.city, value.tehsil], ['Sindh', null, null, null]);
    await pick('District', 'south', 'Karachi South');
    expect(value.city, 'Karachi', reason: 'a district with one city fills it in');
    await pick('Tehsil', 'saddar', 'Saddar');
    expect(value.isComplete, isTrue);
    expect(tester.takeException(), isNull);
  });
}
