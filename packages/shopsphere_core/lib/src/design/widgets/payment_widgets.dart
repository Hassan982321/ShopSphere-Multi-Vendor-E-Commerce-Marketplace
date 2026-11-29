import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../models/enums.dart';
import '../../models/models.dart' show OrderRefund;
import '../../models/pk_payments.dart';
import '../../utils/format.dart';
import '../tokens.dart';
import 'common.dart';
import 'dialogs.dart';

/// Official logo files bundled under `assets/payment_logos/<code>.png` (see the README there). Loaded
/// once from the asset manifest, so a missing file never causes an error: the branded badge is shown.
abstract final class PaymentLogos {
  static Future<Set<String>>? _available;
  static String assetFor(String code) => 'packages/shopsphere_core/assets/payment_logos/${code.toLowerCase()}.png';
  static Future<Set<String>> available() => _available ??= () async {
        try {
          final manifest = await AssetManifest.loadFromAssetBundle(rootBundle);
          return manifest.listAssets().where((a) => a.contains('/payment_logos/') && a.endsWith('.png')).toSet();
        } catch (_) {
          return <String>{};
        }
      }();
}

/// Wallet or bank mark: the official logo on a white tile when bundled, otherwise a branded badge
/// (brand colour, short name, wallet or bank glyph). Same size and corner radius either way.
class ProviderBadge extends StatelessWidget {
  const ProviderBadge({super.key, required this.provider, this.size = 44});
  final PkProvider provider;
  final double size;
  @override
  Widget build(BuildContext context) => FutureBuilder<Set<String>>(
        future: PaymentLogos.available(),
        builder: (context, snap) {
          final asset = PaymentLogos.assetFor(provider.code);
          final hasLogo = snap.data?.contains(asset) ?? false;
          return hasLogo ? _logo(asset) : _badge();
        },
      );

  Widget _logo(String asset) => Container(
        width: size,
        height: size,
        padding: EdgeInsets.all(size * 0.1),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(size * 0.28),
          border: Border.all(color: AppColors.divider),
        ),
        child: Image.asset(asset, fit: BoxFit.contain, filterQuality: FilterQuality.medium, errorBuilder: (_, _, _) => _badge()),
      );

  Widget _badge() {
    final c = provider.color;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        gradient: LinearGradient(colors: [c, Color.lerp(c, Colors.black, 0.25)!], begin: Alignment.topLeft, end: Alignment.bottomRight),
        borderRadius: BorderRadius.circular(size * 0.28),
        boxShadow: [BoxShadow(color: c.withValues(alpha: 0.25), blurRadius: 8, offset: const Offset(0, 3))],
      ),
      child: Stack(children: [
        Positioned(
          right: size * 0.08,
          top: size * 0.08,
          child: Icon(provider.isWallet ? Icons.phone_iphone_rounded : Icons.account_balance_rounded, size: size * 0.22, color: Colors.white.withValues(alpha: 0.55)),
        ),
        Center(
          child: Padding(
            padding: EdgeInsets.fromLTRB(size * 0.12, size * 0.18, size * 0.12, size * 0.1),
            child: FittedBox(
              child: Text(provider.short, style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: size * 0.32, letterSpacing: 0.2)),
            ),
          ),
        ),
      ]),
    );
  }
}

/// Icon for a payment method when no specific provider is known (checkout chips).
PkProvider providerForMethod(PaymentMethod m) => switch (m) {
      PaymentMethod.jazzcash => PkProviders.jazzcash,
      PaymentMethod.easypaisa => PkProviders.easypaisa,
      PaymentMethod.bankTransfer => const PkProvider('BANK', 'Bank transfer', 'BANK', Color(0xFF14264B)),
      PaymentMethod.cod => const PkProvider('COD', 'Cash on Delivery', 'COD', Color(0xFF2E7D32)),
      PaymentMethod.card => const PkProvider('CARD', 'Card', 'CARD', Color(0xFF455A64)),
    };

/// The details someone needs to send money: provider, account holder, number / IBAN with copy buttons.
class PaymentAccountCard extends StatelessWidget {
  const PaymentAccountCard({super.key, required this.account, this.amount, this.footer});
  final PaymentAccount account;
  final int? amount;
  final Widget? footer;

  @override
  Widget build(BuildContext context) {
    final p = account.provider;
    final t = Theme.of(context).textTheme;
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: p.color.withValues(alpha: 0.35)),
        boxShadow: AppShadows.soft,
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Container(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
          decoration: BoxDecoration(gradient: LinearGradient(colors: [p.color.withValues(alpha: 0.12), p.color.withValues(alpha: 0.04)])),
          child: Row(children: [
            ProviderBadge(provider: p, size: 44),
            const SizedBox(width: 12),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(account.isWallet ? p.name : account.providerName, style: t.titleMedium, maxLines: 2, overflow: TextOverflow.ellipsis),
                Text(account.isWallet ? 'Mobile wallet' : 'Bank account', style: t.bodySmall),
              ]),
            ),
          ]),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 10, 8, 6),
          child: Column(children: [
            _CopyRow(label: 'Account holder', value: account.accountTitle),
            _CopyRow(label: account.isWallet ? 'Mobile account number' : 'Account number', value: account.displayNumber, copyValue: account.accountNumber, large: account.isWallet),
            if (account.iban != null) _CopyRow(label: 'IBAN', value: formatIban(account.iban!), copyValue: account.iban!, large: !account.isWallet),
            if (account.branch != null) _CopyRow(label: 'Branch', value: account.branch!, copy: false),
          ]),
        ),
        if (amount != null)
          Container(
            margin: const EdgeInsets.fromLTRB(12, 0, 12, 12),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(color: AppColors.navy, borderRadius: BorderRadius.circular(14)),
            child: Row(children: [
              const Expanded(child: Text('Amount to send', maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(color: Colors.white70, fontSize: 13))),
              const SizedBox(width: 8),
              Flexible(
                flex: 2,
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerRight,
                  child: Text(formatPkr(amount!), style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.w800)),
                ),
              ),
              IconButton(
                tooltip: 'Copy amount',
                visualDensity: VisualDensity.compact,
                onPressed: () => _copy(context, '$amount', 'Amount copied'),
                icon: const Icon(Icons.copy_rounded, color: Colors.white70, size: 18),
              ),
            ]),
          ),
        ?footer,
      ]),
    );
  }
}

void _copy(BuildContext context, String value, String message) {
  Clipboard.setData(ClipboardData(text: value));
  showAppSnack(context, message);
}

class _CopyRow extends StatelessWidget {
  const _CopyRow({required this.label, required this.value, this.copyValue, this.copy = true, this.large = false});
  final String label;
  final String value;
  final String? copyValue;
  final bool copy;
  final bool large;
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(children: [
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(label, style: const TextStyle(fontSize: 11.5, color: AppColors.textSecondary)),
              const SizedBox(height: 1),
              SelectableText(value, style: TextStyle(fontSize: large ? 18 : 15, fontWeight: large ? FontWeight.w700 : FontWeight.w600, color: AppColors.text, letterSpacing: large ? 0.6 : 0)),
            ]),
          ),
          if (copy)
            IconButton(
              tooltip: 'Copy $label',
              onPressed: () => _copy(context, copyValue ?? value, '$label copied'),
              icon: const Icon(Icons.copy_rounded, size: 18, color: AppColors.primary),
            ),
        ]),
      );
}

/// Bottom sheet listing JazzCash, Easypaisa and Pakistani banks with search.
Future<PkProvider?> showProviderPicker(BuildContext context, {bool wallets = true, bool banks = true, String title = 'Choose a payment method'}) {
  return showAppSheet<PkProvider>(
    context,
    builder: (ctx) => _ProviderPicker(wallets: wallets, banks: banks, title: title),
  );
}

class _ProviderPicker extends StatefulWidget {
  const _ProviderPicker({required this.wallets, required this.banks, required this.title});
  final bool wallets;
  final bool banks;
  final String title;
  @override
  State<_ProviderPicker> createState() => _ProviderPickerState();
}

class _ProviderPickerState extends State<_ProviderPicker> {
  String _q = '';
  @override
  Widget build(BuildContext context) {
    final banks = PkProviders.banks.where((b) => _q.isEmpty || b.name.toLowerCase().contains(_q) || b.short.toLowerCase().contains(_q)).toList();
    return ConstrainedBox(
      constraints: BoxConstraints(maxHeight: MediaQuery.of(context).size.height * 0.8),
      child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        SheetHeader(title: widget.title, icon: Icons.account_balance_rounded),
        const SizedBox(height: 12),
        if (widget.wallets) ...[
          const Text('Mobile wallets', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13, color: AppColors.textSecondary)),
          const SizedBox(height: 8),
          Row(children: [
            for (final w in PkProviders.wallets) ...[
              Expanded(
                child: InkWell(
                  borderRadius: BorderRadius.circular(16),
                  onTap: () => Navigator.pop(context, w),
                  child: Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(borderRadius: BorderRadius.circular(16), border: Border.all(color: w.color.withValues(alpha: 0.4)), color: w.color.withValues(alpha: 0.05)),
                    child: Row(children: [ProviderBadge(provider: w, size: 36), const SizedBox(width: 10), Expanded(child: Text(w.name, style: const TextStyle(fontWeight: FontWeight.w700)))]),
                  ),
                ),
              ),
              if (w != PkProviders.wallets.last) const SizedBox(width: 10),
            ],
          ]),
          const SizedBox(height: 16),
        ],
        if (widget.banks) ...[
          const Text('Banks', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13, color: AppColors.textSecondary)),
          const SizedBox(height: 8),
          TextField(
            onChanged: (v) => setState(() => _q = v.trim().toLowerCase()),
            decoration: const InputDecoration(hintText: 'Search banks', prefixIcon: Icon(Icons.search_rounded), isDense: true),
          ),
          const SizedBox(height: 6),
          Flexible(
            child: ListView.builder(
              shrinkWrap: true,
              itemCount: banks.length,
              itemBuilder: (_, i) => ListTile(
                contentPadding: const EdgeInsets.symmetric(horizontal: 4),
                leading: ProviderBadge(provider: banks[i], size: 36),
                title: Text(banks[i].name, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: () => Navigator.pop(context, banks[i]),
              ),
            ),
          ),
        ],
      ]),
    );
  }
}

/// Add or edit a payment account. Wallets ask for holder name + mobile number; banks for holder name,
/// bank, account number, IBAN and optional branch. Returns the validated account (not saved yet).
Future<PaymentAccount?> showPaymentAccountEditor(BuildContext context, {PaymentAccount? initial, PkProvider? provider, String? title, bool allowWallets = true, bool allowBanks = true}) async {
  var p = provider ?? initial?.provider;
  p ??= await showProviderPicker(context, wallets: allowWallets, banks: allowBanks);
  if (p == null || !context.mounted) return null;
  return showAppSheet<PaymentAccount>(context, builder: (ctx) => _AccountEditor(provider: p!, initial: initial, title: title, allowBanks: allowBanks));
}

class _AccountEditor extends StatefulWidget {
  const _AccountEditor({required this.provider, this.initial, this.title, required this.allowBanks});
  final PkProvider provider;
  final PaymentAccount? initial;
  final String? title;
  final bool allowBanks;
  @override
  State<_AccountEditor> createState() => _AccountEditorState();
}

class _AccountEditorState extends State<_AccountEditor> {
  final _form = GlobalKey<FormState>();
  late PkProvider _p = widget.provider;
  late final _title = TextEditingController(text: widget.initial?.accountTitle ?? '');
  late final _number = TextEditingController(text: widget.initial?.accountNumber ?? '');
  late final _iban = TextEditingController(text: widget.initial?.iban == null ? '' : formatIban(widget.initial!.iban!));
  late final _branch = TextEditingController(text: widget.initial?.branch ?? '');

  @override
  void dispose() {
    for (final c in [_title, _number, _iban, _branch]) {
      c.dispose();
    }
    super.dispose();
  }

  void _save() {
    if (!_form.currentState!.validate()) return;
    final wallet = _p.isWallet;
    Navigator.pop(
      context,
      PaymentAccount(
        method: _p.method,
        providerCode: _p.code,
        providerName: _p.name,
        accountTitle: _title.text.trim(),
        accountNumber: wallet ? PkAccountValidators.normaliseWallet(_number.text) : PkAccountValidators.normaliseAccount(_number.text),
        iban: wallet ? null : PkAccountValidators.normaliseIban(_iban.text),
        branch: wallet || _branch.text.trim().isEmpty ? null : _branch.text.trim(),
        isActive: true,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final wallet = _p.isWallet;
    return Form(
      key: _form,
      child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(children: [
          ProviderBadge(provider: _p, size: 48),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(widget.title ?? (wallet ? '${_p.name} account' : 'Bank account'), style: Theme.of(context).textTheme.titleMedium),
              Text(wallet ? 'Customers send money to this mobile account.' : _p.name, style: Theme.of(context).textTheme.bodySmall),
            ]),
          ),
          if (!wallet && widget.allowBanks)
            TextButton(
              onPressed: () async {
                final b = await showProviderPicker(context, wallets: false, title: 'Choose your bank');
                if (b != null) setState(() => _p = b);
              },
              child: const Text('Change'),
            ),
        ]),
        const SizedBox(height: 18),
        TextFormField(
          controller: _title,
          textCapitalization: TextCapitalization.words,
          validator: PkAccountValidators.title,
          decoration: const InputDecoration(labelText: 'Account holder name', helperText: 'Exactly as registered with the bank or wallet', prefixIcon: Icon(Icons.person_outline_rounded)),
        ),
        const SizedBox(height: 12),
        if (wallet)
          TextFormField(
            controller: _number,
            keyboardType: TextInputType.phone,
            inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9+ ]')), LengthLimitingTextInputFormatter(14)],
            validator: PkAccountValidators.wallet,
            decoration: InputDecoration(labelText: 'Registered mobile account number', hintText: '0300 1234567', prefixIcon: const Icon(Icons.phone_iphone_rounded), helperText: 'The number registered with ${_p.name}'),
          )
        else ...[
          TextFormField(
            controller: _number,
            keyboardType: TextInputType.number,
            inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9 -]')), LengthLimitingTextInputFormatter(30)],
            validator: PkAccountValidators.accountNumber,
            decoration: const InputDecoration(labelText: 'Account number', prefixIcon: Icon(Icons.numbers_rounded)),
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: _iban,
            textCapitalization: TextCapitalization.characters,
            inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9A-Za-z ]')), LengthLimitingTextInputFormatter(30)],
            validator: PkAccountValidators.iban,
            decoration: const InputDecoration(labelText: 'IBAN', hintText: 'PK36 SCBL 0000 0011 2345 6702', prefixIcon: Icon(Icons.account_balance_outlined)),
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: _branch,
            textCapitalization: TextCapitalization.words,
            decoration: const InputDecoration(labelText: 'Branch (optional)', hintText: 'e.g. Hall Road, Lahore (0123)', prefixIcon: Icon(Icons.store_mall_directory_outlined)),
          ),
        ],
        const SizedBox(height: 10),
        Row(children: [
          const Icon(Icons.lock_outline_rounded, size: 15, color: AppColors.textSecondary),
          const SizedBox(width: 6),
          Expanded(child: Text('Only shown to customers who choose this method for an order, and to ShopSphere staff.', style: Theme.of(context).textTheme.bodySmall)),
        ]),
        const SizedBox(height: 16),
        AppButton(label: 'Save', expand: true, icon: Icons.check_rounded, onPressed: _save),
      ]),
    );
  }
}


/// A refund owed to a customer, with actions to record it (seller and finance).
class RefundTile extends StatelessWidget {
  const RefundTile({super.key, required this.refund, this.onComplete, this.onNotReceived});
  final OrderRefund refund;
  final VoidCallback? onComplete;
  final VoidCallback? onNotReceived;
  @override
  Widget build(BuildContext context) {
    final r = refund;
    final t = Theme.of(context).textTheme;
    final tone = switch (r.status) { 'completed' => Tone.success, 'not_required' => Tone.neutral, _ => Tone.warning };
    return AppCard(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          ProviderBadge(provider: providerForMethod(r.method), size: 36),
          const SizedBox(width: 10),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('Order #${r.orderNumber ?? ''}${r.customerName != null ? ' · ${r.customerName}' : ''}', style: t.titleSmall, maxLines: 1, overflow: TextOverflow.ellipsis),
              Text('${r.method.label} · ${formatShortDate(r.createdAt)}', style: t.bodySmall),
            ]),
          ),
          Text(formatPkr(r.amount), style: t.titleMedium),
        ]),
        const SizedBox(height: 8),
        Wrap(spacing: 6, runSpacing: 4, children: [AppBadge(r.statusLabel, tone: tone)]),
        const SizedBox(height: 6),
        Text(r.reason, style: t.bodySmall),
        if (r.requiresVerification && r.isPending)
          Padding(padding: const EdgeInsets.only(top: 4), child: Text('The customer submitted a payment that was never verified. Check your account: refund it if it arrived.', style: t.bodySmall!.copyWith(color: AppColors.warningInk))),
        if (r.reference != null) Padding(padding: const EdgeInsets.only(top: 4), child: Text('Refund ref ${r.reference}${r.completedAt != null ? ' · ${formatShortDate(r.completedAt!)}' : ''}', style: t.bodySmall)),
        if (r.note != null && r.status == 'not_required') Padding(padding: const EdgeInsets.only(top: 4), child: Text('Note: ${r.note}', style: t.bodySmall)),
        if (r.isPending && (onComplete != null || onNotReceived != null)) ...[
          const SizedBox(height: 10),
          Row(mainAxisAlignment: MainAxisAlignment.end, children: [
            if (r.requiresVerification && onNotReceived != null) TextButton(onPressed: onNotReceived, child: const Text('Payment never arrived')),
            if (onComplete != null) AppButton(label: 'Record refund', icon: Icons.reply_rounded, compact: true, onPressed: onComplete),
          ]),
        ],
      ]),
    );
  }
}
