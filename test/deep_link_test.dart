import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shopsphere_customer/application/state.dart';
import 'package:shopsphere_core/shopsphere_core.dart';
import 'package:shopsphere_customer/app/router.dart';

/// An auth-callback link must never leave the user on "Page not found", even if a stray
/// "/?code=..." route reaches the router (Flutter deep linking is also disabled in the manifest).
void main() {
  testWidgets('auth-callback route lands on a real screen', (tester) async {
    SharedPreferences.setMockInitialValues({'onboarded': true});
    final prefs = await SharedPreferences.getInstance();
    final backend = createPreviewBackend();
    await backend.auth.enterPreview();
    late GoRouter router;
    await tester.pumpWidget(ProviderScope(
      overrides: [backendProvider.overrideWithValue(backend), prefsProvider.overrideWithValue(prefs)],
      child: Consumer(builder: (context, ref, _) {
        router = ref.watch(routerProvider);
        return MaterialApp.router(routerConfig: router, scaffoldMessengerKey: shopSphereMessengerKey);
      }),
    ));
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 200));
    }
    router.go('/?code=test-code');
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 200));
    }
    expect(find.text('Page not found'), findsNothing);
    expect(router.state.uri.path, isNot('/'));
  });
}
