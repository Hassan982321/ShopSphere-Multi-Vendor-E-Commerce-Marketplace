import '../models/models.dart';

/// Which ShopSphere app is opening a notification.
enum NotificationApp { customer, seller, admin }

String? _s(Map<String, dynamic> d, String k) {
  final v = d[k];
  return v is String && v.isNotEmpty ? v : null;
}

/// The screen a notification opens in each app, from the `kind` and `data` the database sends
/// (order_id, conversation_id, request_id, deal_id, product_id, payout_id, seller_id, commission_payment_id,
/// subscription_payment_id, route). Returns null when there is nothing more specific to open.
String? notificationRoute(AppNotification n, NotificationApp app) {
  final d = n.data;
  final order = _s(d, 'order_id');
  final chat = _s(d, 'conversation_id');
  final request = _s(d, 'request_id');
  final product = _s(d, 'product_id');
  final route = _s(d, 'route');
  switch (app) {
    case NotificationApp.customer:
      if (n.kind == 'offer' && request != null) return '/requests/$request';
      if (order != null) return '/orders/$order';
      if (chat != null) return '/chat/$chat?title=Chat';
      if (request != null) return '/requests/$request';
      if (product != null) return '/product/$product';
      if (_s(d, 'deal_id') != null || n.kind == 'group') return '/group-deals';
      return switch (n.kind) {
        'loyalty' => '/loyalty',
        'return' => '/returns',
        'price_drop' => '/price-alerts',
        'message' => '/messages',
        _ => null,
      };
    case NotificationApp.seller:
      if (order != null) return '/orders/$order';
      if (chat != null) return '/chat/$chat?title=Chat';
      if (route == 'commission' || _s(d, 'commission_payment_id') != null) return '/commission';
      if (route == 'payments') return '/payments';
      if (_s(d, 'subscription_payment_id') != null || n.kind == 'subscription') return '/subscription';
      if (_s(d, 'payout_id') != null || n.kind == 'payout') return '/earnings';
      if (_s(d, 'deal_id') != null || n.kind == 'group') return '/group-deals';
      if (request != null || n.kind == 'offer') return '/requests';
      return switch (n.kind) {
        'product' || 'question' => '/products',
        'return' => '/returns',
        'message' => '/messages',
        'payment' => '/commission',
        'seller' => '/dashboard',
        _ => null,
      };
    case NotificationApp.admin:
      if (_s(d, 'commission_payment_id') != null || _s(d, 'subscription_payment_id') != null || route == 'payments') return '/payments';
      if (route == 'commission') return '/commissions';
      if (_s(d, 'payout_id') != null || n.kind == 'payout') return '/payouts';
      if (_s(d, 'seller_id') != null || n.kind == 'seller' || n.kind == 'subscription') return '/sellers';
      if (n.kind == 'return') return '/refunds';
      if (order != null || n.kind == 'order') return '/orders';
      if (n.kind == 'payment') return '/payments';
      if (product != null || n.kind == 'product') return '/products';
      if (request != null || n.kind == 'offer') return '/requests';
      if (_s(d, 'deal_id') != null || n.kind == 'group') return '/group-deals';
      return null;
  }
}
