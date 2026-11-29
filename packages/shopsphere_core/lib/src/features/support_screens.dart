import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:url_launcher/url_launcher.dart';

import '../config/bootstrap.dart';
import '../design/tokens.dart';
import '../design/widgets/common.dart';
import '../design/widgets/dialogs.dart';
import '../models/models.dart';

/// ShopSphere logo: the app's own launcher artwork (assets/logo.png), with an icon fallback.
class BrandLogo extends StatelessWidget {
  const BrandLogo({super.key, this.size = 40});
  final double size;
  @override
  Widget build(BuildContext context) => ClipRRect(
        borderRadius: BorderRadius.circular(size * 0.23),
        child: Image.asset(
          'assets/logo.png',
          width: size,
          height: size,
          fit: BoxFit.cover,
          errorBuilder: (_, _, _) => Container(
            width: size,
            height: size,
            color: AppColors.primary,
            child: Icon(Icons.shopping_bag_outlined, color: Colors.white, size: size * 0.56),
          ),
        ),
      );
}

String _digits(String v) => v.replaceAll(RegExp(r'[^\d+]'), '');

/// WhatsApp needs the number in international format without "+": 03001234567 -> 923001234567.
String whatsappNumber(String v) {
  var d = v.replaceAll(RegExp(r'\D'), '');
  if (d.startsWith('0')) d = '92${d.substring(1)}';
  return d;
}

Future<void> openExternal(BuildContext context, Uri uri, {String? failMessage}) async {
  try {
    final ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!ok && context.mounted) showAppSnack(context, failMessage ?? 'No app on this phone can open that.', error: true);
  } catch (_) {
    if (context.mounted) showAppSnack(context, failMessage ?? 'No app on this phone can open that.', error: true);
  }
}

Future<void> openEmail(BuildContext context, String email, {String subject = 'ShopSphere support'}) =>
    openExternal(context, Uri(scheme: 'mailto', path: email, queryParameters: {'subject': subject}), failMessage: 'No email app found. Write to $email');
Future<void> openPhone(BuildContext context, String phone) => openExternal(context, Uri(scheme: 'tel', path: _digits(phone)), failMessage: 'Could not open the dialer. Call $phone');
Future<void> openWhatsapp(BuildContext context, String number, {String text = ''}) =>
    openExternal(context, Uri.parse('https://wa.me/${whatsappNumber(number)}${text.isEmpty ? '' : '?text=${Uri.encodeComponent(text)}'}'), failMessage: 'WhatsApp is not installed.');

class _ContactTile extends StatelessWidget {
  const _ContactTile({required this.icon, required this.title, required this.value, required this.onTap, this.tone});
  final IconData icon;
  final String title;
  final String value;
  final VoidCallback onTap;
  final Tone? tone;
  @override
  Widget build(BuildContext context) => InfoRow(icon: icon, title: title, subtitle: value, tone: tone, onTap: onTap);
}

/// Global help & support, using the contact details the admin configured.
class SupportScreen extends ConsumerWidget {
  const SupportScreen({super.key, this.faqs = const []});
  final List<(String, String)> faqs;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final value = ref.watch(platformSettingsProvider);
    final t = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(title: const Text('Help & support')),
      body: AsyncView(
        value: value,
        onRetry: () => ref.invalidate(platformSettingsProvider),
        data: (s) => ResponsiveCenter(
          child: ListView(padding: const EdgeInsets.all(16), children: [
            AppCard(
              tinted: true,
              child: Row(children: [
                const IconBox(Icons.support_agent_rounded, background: Colors.white, size: 48),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text('We are here to help', style: t.titleMedium),
                    if (s.supportDescription.isNotEmpty) Text(s.supportDescription, style: t.bodySmall),
                    if (s.supportAvailability.isNotEmpty) Text(s.supportAvailability, style: t.bodySmall!.copyWith(color: AppColors.primary, fontWeight: FontWeight.w600)),
                  ]),
                ),
              ]),
            ),
            const SizedBox(height: 12),
            if (!s.hasSupportContact)
              const AppCard(child: InfoRow(icon: Icons.info_outline_rounded, title: 'Support contacts are being set up', subtitle: 'Please try again later, or report order problems from the order page.'))
            else
              AppCard(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
                child: Column(children: [
                  if (s.supportWhatsapp.isNotEmpty) _ContactTile(icon: Icons.chat_rounded, title: 'WhatsApp', value: s.supportWhatsapp, tone: Tone.success, onTap: () => openWhatsapp(context, s.supportWhatsapp, text: 'Hello ShopSphere support')),
                  if (s.supportWhatsapp.isNotEmpty && (s.supportPhone.isNotEmpty || s.supportEmail.isNotEmpty)) const Divider(),
                  if (s.supportPhone.isNotEmpty) _ContactTile(icon: Icons.call_outlined, title: 'Call us', value: s.supportPhone, onTap: () => openPhone(context, s.supportPhone)),
                  if (s.supportPhone.isNotEmpty && s.supportEmail.isNotEmpty) const Divider(),
                  if (s.supportEmail.isNotEmpty) _ContactTile(icon: Icons.mail_outline_rounded, title: 'Email', value: s.supportEmail, onTap: () => openEmail(context, s.supportEmail)),
                ]),
              ),
            if (faqs.isNotEmpty) ...[
              SectionHeader('Common questions', padding: const EdgeInsets.only(top: 20, bottom: 10)),
              for (final f in faqs)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: AppCard(
                    padding: EdgeInsets.zero,
                    child: ExpansionTile(
                      shape: const Border(),
                      title: Text(f.$1, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
                      childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
                      children: [Align(alignment: Alignment.centerLeft, child: Text(f.$2, style: t.bodySmall))],
                    ),
                  ),
                ),
            ],
          ]),
        ),
      ),
    );
  }
}

/// Contact options for one business (uses that seller's own details, not the global support contact).
Future<void> showBusinessSupport(BuildContext context, Seller s) => showAppSheet<void>(
      context,
      builder: (ctx) {
        final phone = s.supportPhone?.isNotEmpty == true ? s.supportPhone! : (s.phone ?? '');
        final wa = s.whatsapp ?? '';
        final email = s.supportEmail ?? '';
        final none = phone.isEmpty && wa.isEmpty && email.isEmpty;
        return Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          SheetHeader(title: 'Contact ${s.storeName}', message: none ? 'This seller has not added contact details yet. Use chat instead.' : 'Reach the seller directly about stock, delivery or warranty.', icon: Icons.storefront_outlined),
          const SizedBox(height: 12),
          if (wa.isNotEmpty) _ContactTile(icon: Icons.chat_rounded, title: 'WhatsApp', value: wa, tone: Tone.success, onTap: () => openWhatsapp(ctx, wa, text: 'Hello ${s.storeName}, I found you on ShopSphere.')),
          if (phone.isNotEmpty) _ContactTile(icon: Icons.call_outlined, title: 'Call', value: phone, onTap: () => openPhone(ctx, phone)),
          if (email.isNotEmpty) _ContactTile(icon: Icons.mail_outline_rounded, title: 'Email', value: email, onTap: () => openEmail(ctx, email, subject: 'Question from ShopSphere')),
          const SizedBox(height: 8),
          Text('Keep payments inside ShopSphere so your order stays protected.', style: Theme.of(ctx).textTheme.bodySmall),
        ]);
      },
    );

final _packageInfoProvider = FutureProvider<PackageInfo>((ref) => PackageInfo.fromPlatform());

class AboutScreen extends ConsumerWidget {
  const AboutScreen({super.key, required this.description, required this.features, this.onSupport});
  final String description;
  final List<(IconData, String)> features;
  final VoidCallback? onSupport;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final info = ref.watch(_packageInfoProvider).value;
    final preview = ref.watch(isPreviewProvider);
    final t = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(title: const Text('About')),
      body: ResponsiveCenter(
        child: ListView(padding: const EdgeInsets.fromLTRB(20, 12, 20, 32), children: [
          const SizedBox(height: 12),
          const Center(child: BrandLogo(size: 96)),
          const SizedBox(height: 16),
          Text(AppConfig.appName, textAlign: TextAlign.center, style: t.headlineSmall),
          const SizedBox(height: 4),
          Text(description, textAlign: TextAlign.center, style: t.bodyMedium!.copyWith(color: AppColors.textSecondary)),
          const SizedBox(height: 6),
          Text(info == null ? '' : 'Version ${info.version} (${info.buildNumber})', textAlign: TextAlign.center, style: t.bodySmall),
          const SizedBox(height: 24),
          AppCard(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('What you can do', style: t.titleSmall),
              const SizedBox(height: 8),
              for (final f in features)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  child: Row(children: [IconBox(f.$1, size: 34), const SizedBox(width: 12), Expanded(child: Text(f.$2, style: t.bodyMedium))]),
                ),
            ]),
          ),
          const SizedBox(height: 12),
          if (onSupport != null) AppCard(child: InfoRow(icon: Icons.support_agent_rounded, title: 'Help & support', subtitle: 'Email, call or WhatsApp our team', onTap: onSupport)),
          const SizedBox(height: 12),
          AppCard(
            flat: true,
            child: InfoRow(
              icon: preview ? Icons.visibility_outlined : Icons.cloud_done_outlined,
              tone: preview ? Tone.warning : Tone.success,
              title: preview ? 'Preview mode' : 'Connected',
              subtitle: preview ? 'Built without Supabase keys. Sample data only; nothing is saved.' : 'Secure connection to the ShopSphere marketplace',
            ),
          ),
          const SizedBox(height: 18),
          Text('Shop Smarter. Compare Better. Buy with Confidence.', textAlign: TextAlign.center, style: t.bodySmall),
        ]),
      ),
    );
  }
}
