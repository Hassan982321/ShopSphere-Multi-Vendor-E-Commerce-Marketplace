import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../config/bootstrap.dart';
import '../design/tokens.dart';
import '../design/widgets/commerce.dart';
import '../design/widgets/common.dart';
import '../design/widgets/dialogs.dart';
import '../models/models.dart';
import '../utils/format.dart';
import 'notification_routes.dart';
import 'notifications.dart';

final conversationsProvider = FutureProvider.autoDispose.family<List<Conversation>, bool>((ref, asSeller) => ref.watch(backendProvider).messaging.conversations(asSeller: asSeller));
final messagesProvider = StreamProvider.autoDispose.family<List<ChatMessage>, String>((ref, id) => ref.watch(backendProvider).messaging.messages(id));

/// Live unread message count for the messages icon badge (customer: false, seller: true).
final unreadMessagesProvider = StreamProvider.autoDispose.family<int, bool>((ref, asSeller) {
  if (ref.watch(authStateProvider).value == null) return Stream.value(0);
  return ref.watch(backendProvider).messaging.unreadCount(asSeller: asSeller);
});


/// Signed URLs for private images (chat photos, payment proofs), cached per path.
final signedUrlProvider = FutureProvider.family<String, (String, String)>((ref, k) => ref.watch(backendProvider).files.signedUrl(k.$1, k.$2, seconds: 3600));

/// Icon with a red count badge, used for the messages icon in app bars and navigation.
class CountBadge extends StatelessWidget {
  const CountBadge({super.key, required this.count, required this.child});
  final int count;
  final Widget child;
  @override
  Widget build(BuildContext context) => Badge(
        isLabelVisible: count > 0,
        backgroundColor: AppColors.error,
        label: Text(count > 99 ? '99+' : '$count', style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w700)),
        child: child,
      );
}

class _Avatar extends StatelessWidget {
  const _Avatar({required this.title, this.url, this.size = 46});
  final String title;
  final String? url;
  final double size;
  @override
  Widget build(BuildContext context) => ClipOval(
        child: SizedBox(
          width: size,
          height: size,
          child: url != null && url!.isNotEmpty
              ? ProductImage(url: url, fit: BoxFit.cover, iconSize: size / 2)
              : Container(
                  color: AppColors.lightBlue,
                  alignment: Alignment.center,
                  child: Text(title.isEmpty ? '?' : title.trim()[0].toUpperCase(), style: TextStyle(color: AppColors.primary, fontWeight: FontWeight.w700, fontSize: size * 0.38)),
                ),
        ),
      );
}

class ConversationsScreen extends ConsumerWidget {
  const ConversationsScreen({super.key, required this.asSeller, required this.onOpen, this.showAppBar = true});
  final bool asSeller;
  final void Function(Conversation c) onOpen;
  final bool showAppBar;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final value = ref.watch(conversationsProvider(asSeller));
    // refresh the list whenever the unread count changes (new message arrived)
    ref.listen(unreadMessagesProvider(asSeller), (_, _) => ref.invalidate(conversationsProvider(asSeller)));
    final t = Theme.of(context).textTheme;
    final body = RefreshIndicator(
      onRefresh: () => ref.refresh(conversationsProvider(asSeller).future),
      child: AsyncView(
        value: value,
        onRetry: () => ref.invalidate(conversationsProvider(asSeller)),
        data: (list) => list.isEmpty
            ? ListView(children: [
                const SizedBox(height: 80),
                EmptyState(icon: Icons.forum_outlined, title: 'No messages yet', message: asSeller ? 'Customer questions and chats about your products appear here.' : 'Ask a seller about a product, or chat from any store page.'),
              ])
            : ListView.separated(
                padding: const EdgeInsets.symmetric(vertical: 8),
                itemCount: list.length,
                separatorBuilder: (_, _) => const Divider(indent: 76),
                itemBuilder: (_, i) {
                  final c = list[i];
                  final unread = c.unread > 0;
                  return InkWell(
                    onTap: () => onOpen(c),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                      child: Row(children: [
                        _Avatar(title: c.title, url: c.avatarUrl),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            Row(children: [
                              Expanded(child: Text(c.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontWeight: unread ? FontWeight.w700 : FontWeight.w600, fontSize: 15))),
                              if (c.lastMessageAt != null) Text(_shortTime(c.lastMessageAt!), style: t.labelSmall!.copyWith(color: unread ? AppColors.primary : AppColors.textSecondary)),
                            ]),
                            if (c.productTitle != null) Text(c.productTitle!, maxLines: 1, overflow: TextOverflow.ellipsis, style: t.bodySmall!.copyWith(color: AppColors.primary, fontSize: 11)),
                            const SizedBox(height: 2),
                            Row(children: [
                              Expanded(child: Text(c.lastMessage ?? 'Start the conversation', maxLines: 1, overflow: TextOverflow.ellipsis, style: t.bodySmall!.copyWith(color: unread ? AppColors.text : AppColors.textSecondary, fontWeight: unread ? FontWeight.w600 : FontWeight.w400))),
                              if (unread)
                                Container(
                                  margin: const EdgeInsets.only(left: 8),
                                  padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                                  decoration: BoxDecoration(color: AppColors.primary, borderRadius: BorderRadius.circular(999)),
                                  child: Text('${c.unread}', style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w700)),
                                ),
                            ]),
                          ]),
                        ),
                      ]),
                    ),
                  );
                },
              ),
      ),
    );
    return showAppBar ? Scaffold(appBar: AppBar(title: const Text('Messages')), body: body) : body;
  }
}

String _shortTime(DateTime d) {
  final now = DateTime.now();
  if (now.difference(d).inDays == 0 && now.day == d.day) return formatTime(d);
  if (now.difference(d).inDays < 7) return formatWeekday(d);
  return formatShortDate(d);
}

String _dayLabel(DateTime d) {
  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);
  final day = DateTime(d.year, d.month, d.day);
  if (day == today) return 'Today';
  if (day == today.subtract(const Duration(days: 1))) return 'Yesterday';
  return formatDate(d);
}

/// Store name/logo and customer name/photo for a chat header.
final chatInfoProvider = FutureProvider.autoDispose.family<ChatInfo?, String>((ref, id) => ref.watch(backendProvider).messaging.conversationInfo(id));

class ChatScreen extends ConsumerStatefulWidget {
  const ChatScreen({super.key, required this.conversationId, required this.title, this.subtitle, this.asSeller = false});
  final String conversationId;
  final String title;
  final String? subtitle;

  /// Seller app: the header shows the customer, with the store's logo; the seller's own messages carry the logo.
  final bool asSeller;
  @override
  ConsumerState<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends ConsumerState<ChatScreen> {
  final _text = TextEditingController();
  bool _sending = false;
  int _lastSeen = 0;

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  void _markRead(List<ChatMessage> msgs, String? me) {
    final unread = msgs.where((m) => m.senderId != me && m.readAt == null).length;
    if (unread > 0 && msgs.length != _lastSeen) {
      _lastSeen = msgs.length;
      ref.read(backendProvider).messaging.markRead(widget.conversationId).catchError((_) {});
    }
  }

  Future<void> _send({PickedImage? image}) async {
    final body = _text.text.trim();
    if (body.isEmpty && image == null) return;
    setState(() => _sending = true);
    final ok = await runAction(context, () => ref.read(backendProvider).messaging.send(widget.conversationId, image == null ? body : body, image: image?.bytes, fileName: image?.name));
    if (mounted) {
      setState(() => _sending = false);
      if (ok) _text.clear();
    }
  }

  Future<void> _attach() async {
    final img = await pickAndCropImage(context, shape: CropShape.free, title: 'Send a photo');
    if (img != null) await _send(image: img);
  }

  @override
  Widget build(BuildContext context) {
    final me = ref.watch(backendProvider).messaging.myUserId;
    final value = ref.watch(messagesProvider(widget.conversationId));
    final msgs = value.value;
    if (msgs != null) WidgetsBinding.instance.addPostFrameCallback((_) => _markRead(msgs, me));
    final info = ref.watch(chatInfoProvider(widget.conversationId)).value;
    final seller = widget.asSeller;
    final headerTitle = info == null ? widget.title : (seller ? info.customerName : info.storeName);
    final headerUrl = info == null ? null : (seller ? info.customerAvatarUrl : info.storeLogoUrl);
    final headerSub = seller
        ? (info == null ? (widget.subtitle ?? 'Customer chat') : 'Replying as ${info.storeName}${info.productTitle != null ? ' · ${info.productTitle}' : ''}')
        : (widget.subtitle ?? info?.productTitle ?? 'Messages are saved in your account');
    final storeAvatar = _Avatar(title: info?.storeName ?? (seller ? 'S' : widget.title), url: info?.storeLogoUrl, size: 28);
    final customerAvatar = _Avatar(title: info?.customerName ?? 'C', url: info?.customerAvatarUrl, size: 28);
    return Scaffold(
      backgroundColor: const Color(0xFFF1F3F8),
      appBar: AppBar(
        backgroundColor: Colors.white,
        centerTitle: false,
        titleSpacing: 0,
        title: Row(children: [
          SizedBox(
            width: 42,
            height: 40,
            child: Stack(clipBehavior: Clip.none, children: [
              _Avatar(title: headerTitle, url: headerUrl, size: 38),
              if (seller)
                Positioned(
                  right: -2,
                  bottom: -2,
                  child: Container(
                    padding: const EdgeInsets.all(1.5),
                    decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
                    child: _Avatar(title: info?.storeName ?? 'S', url: info?.storeLogoUrl, size: 18),
                  ),
                ),
            ]),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
              Text(headerTitle, maxLines: 1, overflow: TextOverflow.ellipsis, style: Theme.of(context).textTheme.titleMedium),
              Text(headerSub, maxLines: 1, overflow: TextOverflow.ellipsis, style: Theme.of(context).textTheme.bodySmall!.copyWith(fontSize: 11)),
            ]),
          ),
        ]),
      ),
      body: Column(children: [
        Expanded(
          child: AsyncView(
            value: value,
            loading: const Center(child: CircularProgressIndicator()),
            data: (list) {
              if (list.isEmpty) {
                return const EmptyState(icon: Icons.waving_hand_outlined, title: 'Say hello', message: 'Ask about stock, delivery or warranty. Keep payments inside ShopSphere.');
              }
              final items = <Object>[];
              for (var i = 0; i < list.length; i++) {
                if (i == 0 || _dayLabel(list[i].createdAt) != _dayLabel(list[i - 1].createdAt)) items.add(_dayLabel(list[i].createdAt));
                items.add(list[i]);
              }
              return ListView.builder(
                reverse: true,
                padding: const EdgeInsets.fromLTRB(12, 12, 12, 8),
                itemCount: items.length,
                itemBuilder: (_, i) {
                  final it = items[items.length - 1 - i];
                  if (it is String) {
                    return Center(
                      child: Container(
                        margin: const EdgeInsets.symmetric(vertical: 10),
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(999), boxShadow: AppShadows.soft),
                        child: Text(it, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: AppColors.textSecondary)),
                      ),
                    );
                  }
                  final m = it as ChatMessage;
                  final mine = m.senderId == me;
                  // the seller's side always carries the store logo
                  final fromStore = seller ? mine : !mine;
                  return _Bubble(message: m, mine: mine, avatar: fromStore ? storeAvatar : (seller ? customerAvatar : null));
                },
              );
            },
          ),
        ),
        SafeArea(
          top: false,
          child: Container(
            padding: const EdgeInsets.fromLTRB(8, 8, 8, 8),
            color: Colors.white,
            child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
              IconButton(tooltip: 'Send a photo', onPressed: _sending ? null : _attach, icon: const Icon(Icons.add_photo_alternate_outlined, color: AppColors.primary)),
              Expanded(
                child: TextField(
                  controller: _text,
                  minLines: 1,
                  maxLines: 5,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: InputDecoration(
                    hintText: 'Message',
                    filled: true,
                    fillColor: AppColors.background,
                    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(24), borderSide: BorderSide.none),
                    enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(24), borderSide: BorderSide.none),
                    focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(24), borderSide: const BorderSide(color: AppColors.primary)),
                  ),
                ),
              ),
              const SizedBox(width: 6),
              Material(
                color: AppColors.primary,
                shape: const CircleBorder(),
                child: InkWell(
                  customBorder: const CircleBorder(),
                  onTap: _sending ? null : () => _send(),
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: _sending ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white)) : const Icon(Icons.send_rounded, color: Colors.white, size: 20),
                  ),
                ),
              ),
            ]),
          ),
        ),
      ]),
    );
  }
}

class _Bubble extends ConsumerWidget {
  const _Bubble({required this.message, required this.mine, this.avatar});
  final ChatMessage message;
  final bool mine;
  final Widget? avatar;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final bubble = _bubble(context, ref);
    if (avatar == null) return Align(alignment: mine ? Alignment.centerRight : Alignment.centerLeft, child: bubble);
    return Row(
      mainAxisAlignment: mine ? MainAxisAlignment.end : MainAxisAlignment.start,
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        if (!mine) ...[Padding(padding: const EdgeInsets.only(bottom: 4), child: avatar), const SizedBox(width: 6)],
        Flexible(child: bubble),
        if (mine) ...[const SizedBox(width: 6), Padding(padding: const EdgeInsets.only(bottom: 4), child: avatar)],
      ],
    );
  }

  Widget _bubble(BuildContext context, WidgetRef ref) {
    final m = message;
    final fg = mine ? Colors.white : AppColors.text;
    return Align(
      alignment: mine ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: EdgeInsets.only(top: 3, bottom: 3, left: mine ? (avatar == null ? 48 : 14) : 0, right: mine ? 0 : (avatar == null ? 48 : 14)),
        padding: EdgeInsets.fromLTRB(m.imagePath != null ? 4 : 12, m.imagePath != null ? 4 : 8, m.imagePath != null ? 4 : 10, 6),
        decoration: BoxDecoration(
          color: mine ? AppColors.primary : Colors.white,
          boxShadow: mine ? null : AppShadows.soft,
          borderRadius: BorderRadius.only(
            topLeft: const Radius.circular(18),
            topRight: const Radius.circular(18),
            bottomLeft: Radius.circular(mine ? 18 : 4),
            bottomRight: Radius.circular(mine ? 4 : 18),
          ),
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.end, mainAxisSize: MainAxisSize.min, children: [
          if (m.imagePath != null)
            ClipRRect(
              borderRadius: BorderRadius.circular(14),
              child: SizedBox(
                width: 220,
                height: 220,
                child: ref.watch(signedUrlProvider(('chat-images', m.imagePath!))).when(
                      data: (url) => GestureDetector(
                        onTap: () => showDialog<void>(context: context, builder: (_) => Dialog(child: InteractiveViewer(child: ProductImage(url: url, fit: BoxFit.contain)))),
                        child: ProductImage(url: url, fit: BoxFit.cover),
                      ),
                      loading: () => const SkeletonBox(height: 220, radius: 0),
                      error: (_, _) => const Center(child: Icon(Icons.broken_image_outlined)),
                    ),
              ),
            ),
          if (m.body.isNotEmpty)
            Padding(
              padding: EdgeInsets.fromLTRB(m.imagePath != null ? 8 : 0, m.imagePath != null ? 6 : 0, 0, 2),
              child: Text(m.body, style: TextStyle(color: fg, height: 1.35, fontSize: 14.5)),
            ),
          Padding(
            padding: EdgeInsets.only(right: m.imagePath != null ? 6 : 0),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              Text(formatTime(m.createdAt), style: TextStyle(fontSize: 10, color: mine ? Colors.white70 : AppColors.textSecondary)),
              if (mine) ...[
                const SizedBox(width: 3),
                Icon(m.readAt != null ? Icons.done_all_rounded : Icons.done_rounded, size: 14, color: m.readAt != null ? const Color(0xFF9FE3FF) : Colors.white70),
              ],
            ]),
          ),
        ]),
      ),
    );
  }
}

IconData notificationIcon(String kind) => switch (kind) {
      'order' => Icons.local_shipping_outlined,
      'offer' => Icons.campaign_outlined,
      'price_drop' => Icons.trending_down_rounded,
      'back_in_stock' => Icons.inventory_2_outlined,
      'message' => Icons.chat_bubble_outline_rounded,
      'group' => Icons.groups_outlined,
      'loyalty' => Icons.stars_outlined,
      'question' => Icons.help_outline_rounded,
      'return' => Icons.assignment_return_outlined,
      'payout' || 'payment' => Icons.account_balance_wallet_outlined,
      'subscription' => Icons.workspace_premium_outlined,
      'seller' || 'product' => Icons.storefront_outlined,
      _ => Icons.notifications_none_rounded,
    };

class NotificationsScreen extends ConsumerWidget {
  const NotificationsScreen({super.key, required this.app, required this.onOpen, this.embedded = false});
  final NotificationApp app;

  /// Opens a route from [notificationRoute] (e.g. `context.push`).
  final void Function(String route) onOpen;

  /// True inside a shell that already has an app bar (admin).
  final bool embedded;

  Future<void> _tap(BuildContext context, WidgetRef ref, AppNotification n) async {
    if (!n.isRead) {
      try {
        await ref.read(backendProvider).customer.markNotificationRead(n.id);
      } catch (_) {
        // opening the screen matters more than the read mark; the stream corrects it later
      }
    }
    final route = notificationRoute(n, app);
    if (route != null) {
      onOpen(route);
    } else if (context.mounted) {
      showAppSnack(context, n.body);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final value = ref.watch(notificationsProvider);
    final unread = ref.watch(unreadNotificationsProvider);
    final markAll = TextButton(
      onPressed: unread == 0 ? null : () => runAction(context, () => ref.read(backendProvider).customer.markNotificationsRead()),
      child: const Text('Mark all read'),
    );
    final body = AsyncView(
      value: value,
      onRetry: () => ref.invalidate(notificationsProvider),
      data: (list) => list.isEmpty
          ? ListView(children: const [SizedBox(height: 80), EmptyState(icon: Icons.notifications_none_rounded, title: 'You are all caught up', message: 'Order updates, payments, offers and price drops appear here.')])
          : ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: list.length + (embedded ? 1 : 0),
              separatorBuilder: (_, _) => const SizedBox(height: 10),
              itemBuilder: (_, i) {
                if (embedded && i == 0) return Align(alignment: Alignment.centerRight, child: markAll);
                final n = list[embedded ? i - 1 : i];
                return AppCard(
                  onTap: () => _tap(context, ref, n),
                  child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    IconBox(notificationIcon(n.kind), size: 38),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Row(children: [
                          Expanded(child: Text(n.title, style: TextStyle(fontWeight: n.isRead ? FontWeight.w500 : FontWeight.w700))),
                          if (!n.isRead) Container(width: 8, height: 8, decoration: const BoxDecoration(color: AppColors.primary, shape: BoxShape.circle)),
                        ]),
                        const SizedBox(height: 2),
                        Text(n.body, style: Theme.of(context).textTheme.bodySmall),
                        const SizedBox(height: 4),
                        Text(timeAgo(n.createdAt), style: Theme.of(context).textTheme.labelSmall),
                      ]),
                    ),
                    if (notificationRoute(n, app) != null) const Padding(padding: EdgeInsets.only(left: 4, top: 8), child: Icon(Icons.chevron_right_rounded, size: 20)),
                  ]),
                );
              },
            ),
    );
    if (embedded) return body;
    return Scaffold(appBar: AppBar(title: const Text('Notifications'), actions: [markAll]), body: body);
  }
}

/// Opens a private image (payment proof, document) through a short-lived signed URL.
Future<void> showPrivateImage(BuildContext context, WidgetRef ref, {required String bucket, required String path, String title = 'Payment proof'}) async {
  try {
    final url = await ref.read(backendProvider).files.signedUrl(bucket, path);
    if (!context.mounted) return;
    await showDialog<void>(
      context: context,
      builder: (ctx) => Dialog(
        clipBehavior: Clip.antiAlias,
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          ListTile(title: Text(title, style: Theme.of(ctx).textTheme.titleMedium), trailing: IconButton(onPressed: () => Navigator.pop(ctx), icon: const Icon(Icons.close_rounded))),
          Flexible(
            child: path.toLowerCase().endsWith('.pdf')
                ? Padding(padding: const EdgeInsets.all(16), child: SelectableText('PDF file. Open this link in a browser (valid 10 minutes):\n$url'))
                : InteractiveViewer(child: ProductImage(url: url, fit: BoxFit.contain)),
          ),
        ]),
      ),
    );
  } catch (e) {
    if (context.mounted) showAppSnack(context, friendlyError(e), error: true);
  }
}
