import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../config/bootstrap.dart';
import '../design/tokens.dart';
import '../models/models.dart';
import 'notification_routes.dart';

/// The signed-in user's notifications, newest first, updated live through Supabase Realtime.
final notificationsProvider = StreamProvider.autoDispose<List<AppNotification>>((ref) {
  if (ref.watch(authStateProvider).value == null) return Stream.value(const []);
  return ref.watch(backendProvider).customer.watchNotifications().map((list) => [...list]..sort((a, b) => b.createdAt.compareTo(a.createdAt)));
});

/// Unread notification count for the bell badge.
final unreadNotificationsProvider = Provider.autoDispose<int>((ref) => ref.watch(notificationsProvider).value?.where((n) => !n.isRead).length ?? 0);

/// Bell icon with the live unread count.
class NotificationBell extends ConsumerWidget {
  const NotificationBell({super.key, required this.onPressed, this.color});
  final VoidCallback onPressed;
  final Color? color;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final count = ref.watch(unreadNotificationsProvider);
    return IconButton(
      tooltip: count > 0 ? 'Notifications ($count unread)' : 'Notifications',
      onPressed: onPressed,
      icon: Badge(
        isLabelVisible: count > 0,
        backgroundColor: AppColors.error,
        label: Text(count > 99 ? '99+' : '$count', style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w700)),
        child: Icon(Icons.notifications_none_rounded, color: color),
      ),
    );
  }
}

/// Shows new notifications as Android system notifications while the app is running in the background,
/// and opens the right screen when one is tapped. Remote push while the app is closed needs Firebase Cloud
/// Messaging (see README); every notification is still stored in Supabase and shown in the app.
class SystemNotifications {
  SystemNotifications._();
  static final _plugin = FlutterLocalNotificationsPlugin();
  static bool _ready = false;
  static void Function(String route)? _open;
  static String? _pendingLaunchRoute;

  static Future<void> init({required void Function(String route) onOpen}) async {
    _open = onOpen;
    if (_ready || kIsWeb || defaultTargetPlatform != TargetPlatform.android) return;
    try {
      await _plugin.initialize(
        const InitializationSettings(android: AndroidInitializationSettings('@mipmap/ic_launcher')),
        onDidReceiveNotificationResponse: (r) {
          final route = r.payload;
          if (route != null && route.isNotEmpty) _open?.call(route);
        },
      );
      _ready = true;
      final launch = await _plugin.getNotificationAppLaunchDetails();
      if (launch?.didNotificationLaunchApp == true) _pendingLaunchRoute = launch?.notificationResponse?.payload;
      await _plugin.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>()?.requestNotificationsPermission();
    } catch (e) {
      debugPrint('System notifications unavailable: $e');
    }
  }

  /// Route of the notification that launched the app, once.
  static String? takeLaunchRoute() {
    final r = _pendingLaunchRoute;
    _pendingLaunchRoute = null;
    return r;
  }

  static Future<void> show(AppNotification n, String? route) async {
    if (!_ready) return;
    try {
      await _plugin.show(
        n.id.hashCode & 0x7fffffff,
        n.title,
        n.body,
        const NotificationDetails(
          android: AndroidNotificationDetails('shopsphere_updates', 'ShopSphere updates',
              channelDescription: 'Orders, payments, offers, price drops and account updates', importance: Importance.high, priority: Priority.high),
        ),
        payload: route,
      );
    } catch (e) {
      debugPrint('Could not show notification: $e');
    }
  }
}

/// Wraps an app: starts system notifications, raises one for each new unread notification while the app is
/// in the background, and routes taps through [notificationRoute].
class NotificationListenerScope extends ConsumerStatefulWidget {
  const NotificationListenerScope({super.key, required this.app, required this.open, required this.child});
  final NotificationApp app;
  final void Function(String route) open;
  final Widget child;
  @override
  ConsumerState<NotificationListenerScope> createState() => _NotificationListenerScopeState();
}

class _NotificationListenerScopeState extends ConsumerState<NotificationListenerScope> with WidgetsBindingObserver {
  final _seen = <String>{};
  bool _primed = false;
  AppLifecycleState _state = AppLifecycleState.resumed;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    unawaited(SystemNotifications.init(onOpen: _openRoute).then((_) {
      final r = SystemNotifications.takeLaunchRoute();
      if (r != null) _openRoute(r);
    }));
  }

  void _openRoute(String route) {
    if (!mounted) return;
    WidgetsBinding.instance.addPostFrameCallback((_) => widget.open(route));
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) => _state = state;

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(authStateProvider, (prev, next) {
      if (prev?.value?.id != next.value?.id) {
        _seen.clear();
        _primed = false;
      }
    });
    ref.listen(notificationsProvider, (_, next) {
      final list = next.value;
      if (list == null) return;
      if (!_primed) {
        // what was already there when the app opened is not announced again
        _seen.addAll(list.map((n) => n.id));
        _primed = true;
        return;
      }
      for (final n in list.where((n) => !_seen.contains(n.id))) {
        _seen.add(n.id);
        if (!n.isRead && _state != AppLifecycleState.resumed) {
          unawaited(SystemNotifications.show(n, notificationRoute(n, widget.app)));
        }
      }
    });
    return widget.child;
  }
}
