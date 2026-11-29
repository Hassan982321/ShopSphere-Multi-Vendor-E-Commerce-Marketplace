import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shopsphere_core/shopsphere_core.dart';

import 'package:shopsphere_customer/app/router.dart';
import 'package:shopsphere_customer/application/state.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Draw behind a transparent status bar; dark icons on light screens (app bars switch automatically).
  SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    statusBarIconBrightness: Brightness.dark,
    systemNavigationBarColor: Colors.transparent,
    systemNavigationBarIconBrightness: Brightness.dark,
  ));
  final prefs = await SharedPreferences.getInstance();
  final backend = await initBackend(authCallback: 'pk.shopsphere.customer://auth-callback', appName: 'ShopSphere');
  runApp(ProviderScope(
    overrides: [
      backendProvider.overrideWithValue(backend),
      prefsProvider.overrideWithValue(prefs),
    ],
    child: const ShopSphereCustomerApp(),
  ));
}

class ShopSphereCustomerApp extends ConsumerWidget {
  const ShopSphereCustomerApp({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) => MaterialApp.router(
        title: 'ShopSphere',
        debugShowCheckedModeBanner: false,
        theme: buildShopSphereTheme(),
        scaffoldMessengerKey: shopSphereMessengerKey,
        routerConfig: ref.watch(routerProvider),
        builder: (context, child) => NotificationListenerScope(
          app: NotificationApp.customer,
          open: (route) => ref.read(routerProvider).push(route),
          child: AuthLinkListener(child: PreviewFrame(child: child ?? const SizedBox.shrink())),
        ),
      );
}
