import 'package:intl/intl.dart';

final _pkr = NumberFormat.decimalPattern('en_US');

/// Formats whole rupees the way Pakistani shoppers expect: "Rs. 12,999".
String formatPkr(num amount) => 'Rs. ${_pkr.format(amount.round())}';

final _pkr2 = NumberFormat('#,##0.00', 'en_US');

/// Exact money with paisa, used for sales and commission: "Rs. 13,090.25".
String formatPkr2(num amount) => '${amount < 0 ? '-' : ''}Rs. ${_pkr2.format(amount.abs())}';

/// Compact form for chart axes only: Rs. 18.4M, Rs. 482K.
String formatPkrCompact(num amount) {
  final a = amount.abs();
  final sign = amount < 0 ? '-' : '';
  if (a >= 10000000) return '${sign}Rs. ${(a / 10000000).toStringAsFixed(a >= 100000000 ? 0 : 1)} Cr';
  if (a >= 100000) return '${sign}Rs. ${(a / 100000).toStringAsFixed(a >= 1000000 ? 0 : 1)} Lac';
  if (a >= 1000) return '${sign}Rs. ${(a / 1000).toStringAsFixed(a >= 10000 ? 0 : 1)}K';
  return formatPkr(amount);
}

String formatCount(num n) => n >= 1000 ? '${(n / 1000).toStringAsFixed(n >= 10000 ? 0 : 1)}k' : '$n';

String formatDate(DateTime d) => DateFormat('d MMM yyyy').format(d);
String formatDateTime(DateTime d) => DateFormat('d MMM, h:mm a').format(d);
String formatShortDate(DateTime d) => DateFormat('d MMM').format(d);
String formatWeekday(DateTime d) => DateFormat('E').format(d);
String formatTime(DateTime d) => DateFormat('h:mm a').format(d);

String timeAgo(DateTime d) {
  final diff = DateTime.now().difference(d);
  if (diff.inMinutes < 1) return 'just now';
  if (diff.inMinutes < 60) return '${diff.inMinutes} min ago';
  if (diff.inHours < 24) return '${diff.inHours} h ago';
  if (diff.inDays < 7) return '${diff.inDays} d ago';
  return formatDate(d);
}

String timeLeft(DateTime end) {
  final d = end.difference(DateTime.now());
  if (d.isNegative) return 'Ended';
  if (d.inDays >= 1) return '${d.inDays}d ${d.inHours % 24}h left';
  if (d.inHours >= 1) return '${d.inHours}h ${d.inMinutes % 60}m left';
  return '${d.inMinutes}m left';
}

/// Pakistani provinces and territories used in address forms.
const pakistanProvinces = ['Punjab', 'Sindh', 'Khyber Pakhtunkhwa', 'Balochistan', 'Islamabad Capital Territory', 'Gilgit-Baltistan', 'Azad Kashmir'];

/// Major cities offered as quick picks (customers can type any city).
const pakistanCities = ['Karachi', 'Lahore', 'Islamabad', 'Rawalpindi', 'Faisalabad', 'Multan', 'Peshawar', 'Quetta', 'Sialkot', 'Gujranwala', 'Hyderabad', 'Bahawalpur', 'Sargodha', 'Abbottabad'];

/// Couriers commonly used by Pakistani sellers.
const pakistanCouriers = ['TCS', 'Leopards', 'M&P', 'PostEx', 'Trax', 'Call Courier', 'BlueEx', 'Pakistan Post', 'Own delivery'];
