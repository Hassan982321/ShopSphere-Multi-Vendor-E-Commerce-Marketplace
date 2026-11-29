import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../data/preview_backend.dart';
import '../data/repositories.dart';
import '../data/supabase_backend.dart';
import '../models/enums.dart';
import '../models/models.dart';
import '../models/payments.dart';

/// Build-time configuration, passed with `--dart-define-from-file=env/app.env`
/// (see `env/app.env.example`). Nothing secret lives here: the publishable key is designed to ship in apps,
/// and Row Level Security protects the data.
abstract final class AppConfig {
  static const supabaseUrl = String.fromEnvironment('SUPABASE_URL');
  static const supabasePublishableKey = String.fromEnvironment('SUPABASE_PUBLISHABLE_KEY');
  static const supportEmail = String.fromEnvironment('SUPPORT_EMAIL');
  static bool get isConfigured => supabaseUrl.startsWith('https://') && supabasePublishableKey.isNotEmpty;

  /// Deep link that email verification and password-reset links return to, e.g.
  /// `pk.shopsphere.customer://auth-callback`. Must be listed in Supabase › Authentication › URL Configuration.
  static String authCallback = '';

  /// Name shown in About screens ("ShopSphere", "ShopSphere Seller", "ShopSphere Admin").
  static String appName = 'ShopSphere';
}

/// Creates the backend for the app: Supabase when configured, otherwise the labelled preview data.
Future<Backend> initBackend({AppRole previewRole = AppRole.customer, required String authCallback, String appName = 'ShopSphere'}) async {
  AppConfig.authCallback = authCallback;
  AppConfig.appName = appName;
  if (!AppConfig.isConfigured) {
    debugPrint('ShopSphere: SUPABASE_URL / SUPABASE_PUBLISHABLE_KEY not set. Running in preview mode.');
    return createPreviewBackend(previewRole: previewRole);
  }
  await Supabase.initialize(
    url: AppConfig.supabaseUrl,
    publishableKey: AppConfig.supabasePublishableKey,
    authOptions: const FlutterAuthClientOptions(authFlowType: AuthFlowType.pkce, detectSessionInUri: true),
  );
  return createSupabaseBackend();
}

/// Overridden in each app's `main()` with the result of [initBackend].
final backendProvider = Provider<Backend>((ref) => throw UnimplementedError('backendProvider must be overridden'));

final isPreviewProvider = Provider<bool>((ref) => ref.watch(backendProvider).isPreview);

final authStateProvider = StreamProvider<AppUser?>((ref) => ref.watch(backendProvider).auth.authChanges());

final profileProvider = FutureProvider<Profile?>((ref) async {
  final user = ref.watch(authStateProvider).value;
  if (user == null) return null;
  return ref.watch(backendProvider).auth.profile();
});

/// Admin-managed settings (support contacts, commission, subscriptions, couriers…), shared by all apps.
final platformSettingsProvider = StreamProvider<PlatformSettings>((ref) => ref.watch(backendProvider).catalog.watchSettings());
