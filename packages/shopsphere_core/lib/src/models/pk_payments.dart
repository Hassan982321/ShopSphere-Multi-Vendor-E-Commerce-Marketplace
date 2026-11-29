import 'package:flutter/painting.dart';

import 'enums.dart';
import 'models.dart' show asMap;

/// A Pakistani payment provider: a mobile wallet or a bank.
///
/// Badges are drawn from the provider's short name and colour; official logos are trademarks and are
/// not bundled.
class PkProvider {
  const PkProvider(this.code, this.name, this.short, this.color, {this.isWallet = false});
  final String code;
  final String name;
  final String short;
  final Color color;
  final bool isWallet;

  PaymentMethod get method => isWallet ? (code == 'JAZZCASH' ? PaymentMethod.jazzcash : PaymentMethod.easypaisa) : PaymentMethod.bankTransfer;
}

abstract final class PkProviders {
  static const jazzcash = PkProvider('JAZZCASH', 'JazzCash', 'JC', Color(0xFFD7262E), isWallet: true);
  static const easypaisa = PkProvider('EASYPAISA', 'Easypaisa', 'EP', Color(0xFF1BA548), isWallet: true);

  static const wallets = [jazzcash, easypaisa];

  /// Scheduled banks and major microfinance / digital banks operating in Pakistan.
  static const banks = [
    PkProvider('HBL', 'Habib Bank Limited (HBL)', 'HBL', Color(0xFF00836C)),
    PkProvider('UBL', 'United Bank Limited (UBL)', 'UBL', Color(0xFF0B4EA2)),
    PkProvider('MCB', 'MCB Bank', 'MCB', Color(0xFF0D7A4F)),
    PkProvider('MEEZAN', 'Meezan Bank', 'MZN', Color(0xFF7A1F5C)),
    PkProvider('ALFALAH', 'Bank Alfalah', 'BAF', Color(0xFFC8102E)),
    PkProvider('ABL', 'Allied Bank (ABL)', 'ABL', Color(0xFF1D3F8F)),
    PkProvider('BOP', 'The Bank of Punjab', 'BOP', Color(0xFF0D5E3A)),
    PkProvider('FAYSAL', 'Faysal Bank', 'FBL', Color(0xFF0F6E3F)),
    PkProvider('ASKARI', 'Askari Bank', 'AKB', Color(0xFF00529B)),
    PkProvider('SCB', 'Standard Chartered Pakistan', 'SC', Color(0xFF0473EA)),
    PkProvider('NBP', 'National Bank of Pakistan', 'NBP', Color(0xFF006B3F)),
    PkProvider('BAHL', 'Bank Al Habib', 'BAH', Color(0xFFB8860B)),
    PkProvider('HABIBMETRO', 'HabibMetro Bank', 'HMB', Color(0xFF00684A)),
    PkProvider('JS', 'JS Bank', 'JS', Color(0xFF0C2D6B)),
    PkProvider('SONERI', 'Soneri Bank', 'SNR', Color(0xFFE2001A)),
    PkProvider('BANKISLAMI', 'BankIslami Pakistan', 'BIP', Color(0xFF00843D)),
    PkProvider('DUBAIISLAMIC', 'Dubai Islamic Bank Pakistan', 'DIB', Color(0xFF00785F)),
    PkProvider('ALBARAKA', 'Al Baraka Bank Pakistan', 'ABK', Color(0xFFB0874B)),
    PkProvider('SILK', 'Silkbank', 'SLK', Color(0xFF6A1B9A)),
    PkProvider('SUMMIT', 'Summit Bank', 'SMT', Color(0xFF003C71)),
    PkProvider('SAMBA', 'Samba Bank', 'SMB', Color(0xFF00467F)),
    PkProvider('FIRSTWOMEN', 'First Women Bank', 'FWB', Color(0xFFAD1457)),
    PkProvider('SINDH', 'Sindh Bank', 'SDB', Color(0xFF00897B)),
    PkProvider('BOK', 'The Bank of Khyber', 'BOK', Color(0xFF2E7D32)),
    PkProvider('ZTBL', 'Zarai Taraqiati Bank (ZTBL)', 'ZTB', Color(0xFF558B2F)),
    PkProvider('MOBILINK', 'Mobilink Microfinance Bank', 'MMB', Color(0xFFE53935)),
    PkProvider('TELENOR', 'Telenor Microfinance Bank', 'TMB', Color(0xFF0091EA)),
    PkProvider('UBANK', 'U Microfinance Bank (UPaisa)', 'UMB', Color(0xFF7B1FA2)),
    PkProvider('NAYAPAY', 'NayaPay', 'NP', Color(0xFFFF6F00)),
    PkProvider('SADAPAY', 'SadaPay', 'SP', Color(0xFF00BFA5)),
    PkProvider('OTHER', 'Other bank', 'BNK', Color(0xFF546E7A)),
  ];

  static const all = [...wallets, ...banks];

  static PkProvider byCode(String? code) =>
      all.firstWhere((p) => p.code == (code ?? '').toUpperCase(), orElse: () => const PkProvider('OTHER', 'Bank', 'BNK', Color(0xFF546E7A)));

  static PkProvider forMethod(PaymentMethod m, {String? bankCode}) => switch (m) {
        PaymentMethod.jazzcash => jazzcash,
        PaymentMethod.easypaisa => easypaisa,
        _ => byCode(bankCode),
      };
}

/// A payment account: a seller's account customers pay into, or ShopSphere's account sellers pay into.
class PaymentAccount {
  const PaymentAccount({
    required this.method,
    required this.providerCode,
    required this.providerName,
    required this.accountTitle,
    required this.accountNumber,
    this.iban,
    this.branch,
    this.isActive = true,
    this.blockedByAdmin = false,
    this.blockedReason,
    this.sellerId,
  });

  final PaymentMethod method;
  final String providerCode;
  final String providerName;
  final String accountTitle;
  final String accountNumber;
  final String? iban;
  final String? branch;
  final bool isActive;
  final bool blockedByAdmin;
  final String? blockedReason;
  final String? sellerId;

  PkProvider get provider => PkProviders.forMethod(method, bankCode: providerCode);
  bool get isWallet => method == PaymentMethod.jazzcash || method == PaymentMethod.easypaisa;
  bool get isAvailable => isActive && !blockedByAdmin;

  /// "0300 1234567" for wallets, "PK36 HABB …" for IBANs.
  String get displayNumber => isWallet ? formatWalletNumber(accountNumber) : accountNumber;

  factory PaymentAccount.fromJson(Map<String, dynamic> j) => PaymentAccount(
        method: PaymentMethod.from(j['method']),
        providerCode: (j['provider_code'] as String?) ?? '',
        providerName: (j['provider_name'] as String?) ?? '',
        accountTitle: (j['account_title'] as String?) ?? '',
        accountNumber: (j['account_number'] as String?) ?? '',
        iban: j['iban'] as String?,
        branch: j['branch'] as String?,
        isActive: j['is_active'] != false,
        blockedByAdmin: j['blocked_by_admin'] == true,
        blockedReason: j['blocked_reason'] as String?,
        sellerId: j['seller_id'] as String?,
      );

  /// Columns a seller may write.
  Map<String, dynamic> toRow(String sellerId) => {
        'seller_id': sellerId,
        'method': method.db,
        'provider_code': providerCode,
        'provider_name': providerName,
        'account_title': accountTitle.trim(),
        'account_number': accountNumber,
        'iban': iban,
        'branch': branch,
        'is_active': isActive,
      };

  /// Shape stored in the admin `admin_payment_accounts` setting.
  Map<String, dynamic> toSetting() => {
        'provider_code': providerCode,
        'provider_name': providerName,
        'title': accountTitle.trim(),
        'number': accountNumber,
        if (iban != null) 'iban': iban,
        if (branch != null) 'branch': branch,
      };

  /// Reads ShopSphere's own accounts from the setting (also understands the 0005 shape).
  static PaymentAccount? fromSetting(PaymentMethod m, Object? raw) {
    final j = asMap(raw);
    if (m == PaymentMethod.bankTransfer) {
      final iban = '${j['iban'] ?? ''}'.trim();
      final number = '${j['number'] ?? j['account_number'] ?? ''}'.trim();
      if (iban.isEmpty && number.isEmpty) return null;
      final code = '${j['provider_code'] ?? ''}';
      final provider = PkProviders.byCode(code);
      return PaymentAccount(
        method: m,
        providerCode: provider.code,
        providerName: '${j['provider_name'] ?? j['bank'] ?? provider.name}',
        accountTitle: '${j['title'] ?? j['name'] ?? ''}',
        accountNumber: number,
        iban: iban.isEmpty ? null : iban,
        branch: (j['branch'] as String?)?.trim().isEmpty ?? true ? null : j['branch'] as String,
      );
    }
    final number = '${j['number'] ?? ''}'.trim();
    if (number.isEmpty) return null;
    final p = PkProviders.forMethod(m);
    return PaymentAccount(method: m, providerCode: p.code, providerName: p.name, accountTitle: '${j['title'] ?? j['name'] ?? ''}', accountNumber: number);
  }
}

String formatWalletNumber(String n) {
  final d = n.replaceAll(RegExp(r'\D'), '');
  return d.length == 11 ? '${d.substring(0, 4)} ${d.substring(4)}' : n;
}

/// Groups an IBAN in blocks of four for reading: PK36 HABB 0000 …
String formatIban(String iban) {
  final v = iban.replaceAll(RegExp(r'\s'), '').toUpperCase();
  final b = StringBuffer();
  for (var i = 0; i < v.length; i += 4) {
    if (i > 0) b.write(' ');
    b.write(v.substring(i, i + 4 > v.length ? v.length : i + 4));
  }
  return b.toString();
}

abstract final class PkAccountValidators {
  static String normaliseWallet(String v) {
    var d = v.replaceAll(RegExp(r'\D'), '');
    if (d.startsWith('92') && d.length == 12) d = '0${d.substring(2)}';
    return d;
  }

  static String? wallet(String? v) {
    final d = normaliseWallet(v ?? '');
    if (d.isEmpty) return 'Enter the mobile account number';
    if (!RegExp(r'^03\d{9}$').hasMatch(d)) return 'Use the 11-digit number, e.g. 0300 1234567';
    return null;
  }

  static String? title(String? v) => (v == null || v.trim().length < 3) ? 'Enter the account holder name' : null;

  static String normaliseAccount(String v) => v.replaceAll(RegExp(r'[\s-]'), '');

  static String? accountNumber(String? v) {
    final d = normaliseAccount(v ?? '');
    if (d.isEmpty) return 'Enter the account number';
    if (!RegExp(r'^\d{6,24}$').hasMatch(d)) return 'Use digits only (6–24)';
    return null;
  }

  static String normaliseIban(String v) => v.replaceAll(RegExp(r'\s'), '').toUpperCase();

  static String? iban(String? v) {
    final s = normaliseIban(v ?? '');
    if (s.isEmpty) return 'Enter the IBAN';
    if (!RegExp(r'^PK\d{2}[A-Z]{4}[0-9A-Z]{16}$').hasMatch(s)) return 'Pakistani IBANs have 24 characters: PK + 2 digits + 4 letters + 16';
    if (!ibanChecksumOk(s)) return 'This IBAN is not valid. Check it on your bank app or cheque book';
    return null;
  }

  /// ISO 13616 mod-97 check.
  static bool ibanChecksumOk(String iban) {
    final s = normaliseIban(iban);
    if (s.length < 5) return false;
    final r = s.substring(4) + s.substring(0, 4);
    var m = 0;
    for (final ch in r.split('')) {
      final code = ch.codeUnitAt(0);
      final part = (code >= 65 && code <= 90) ? '${code - 55}' : ch;
      for (final digit in part.split('')) {
        m = (m * 10 + int.parse(digit)) % 97;
      }
    }
    return m == 1;
  }
}
