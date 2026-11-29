import 'dart:math' as math;

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

import '../../models/enums.dart';
import '../../models/models.dart';
import '../../utils/format.dart';
import '../category_icons.dart';
import '../tokens.dart';
import 'common.dart';

/// Material icon for a category/preview icon name stored in the database.

/// Product photo with a soft tile background, caching, and graceful placeholder.
class ProductImage extends StatelessWidget {
  const ProductImage({super.key, required this.url, this.radius = 0, this.iconSize = 42, this.fit = BoxFit.cover});
  final String? url;
  final double radius;
  final double iconSize;
  final BoxFit fit;
  @override
  Widget build(BuildContext context) {
    Widget placeholder(IconData icon) => Container(
          color: AppColors.imageTile,
          alignment: Alignment.center,
          child: Icon(icon, size: iconSize, color: AppColors.secondary.withValues(alpha: 0.75)),
        );
    final u = url;
    Widget child;
    if (u == null || u.isEmpty) {
      child = placeholder(Icons.image_outlined);
    } else if (u.startsWith('preview:')) {
      child = placeholder(iconFor(u.substring(8)));
    } else {
      child = Container(
        color: AppColors.imageTile,
        child: CachedNetworkImage(
          imageUrl: u,
          fit: fit,
          fadeInDuration: const Duration(milliseconds: 180),
          placeholder: (_, _) => const SkeletonBox(height: double.infinity, radius: 0),
          errorWidget: (_, _, _) => placeholder(Icons.broken_image_outlined),
        ),
      );
    }
    return ClipRRect(borderRadius: BorderRadius.circular(radius), child: child);
  }
}

class PriceText extends StatelessWidget {
  const PriceText({super.key, required this.price, this.compareAt, this.size = 14, this.showBadge = false});
  final int price;
  final int? compareAt;
  final double size;
  final bool showBadge;
  @override
  Widget build(BuildContext context) {
    final discount = compareAt != null && compareAt! > price ? ((1 - price / compareAt!) * 100).round() : 0;
    return Wrap(crossAxisAlignment: WrapCrossAlignment.center, spacing: 6, runSpacing: 2, children: [
      Text(formatPkr(price), style: TextStyle(fontSize: size, fontWeight: FontWeight.w700, color: AppColors.navy, fontFeatures: const [FontFeature.tabularFigures()])),
      if (discount > 0) Text(formatPkr(compareAt!), style: TextStyle(fontSize: size * 0.72, color: AppColors.textSecondary, decoration: TextDecoration.lineThrough)),
      if (showBadge && discount > 0) AppBadge('-$discount%', tone: Tone.warning),
    ]);
  }
}

class RatingRow extends StatelessWidget {
  const RatingRow({super.key, required this.rating, this.count, this.extra, this.size = 12});
  final double rating;
  final int? count;
  final String? extra;
  final double size;
  @override
  Widget build(BuildContext context) => Row(mainAxisSize: MainAxisSize.min, children: [
        Icon(Icons.star_rounded, size: size + 3, color: AppColors.warning),
        const SizedBox(width: 2),
        Text(rating == 0 ? 'New' : rating.toStringAsFixed(1), style: TextStyle(fontSize: size, fontWeight: FontWeight.w600, color: AppColors.text)),
        if (count != null && count! > 0) Text(' (${formatCount(count!)})', style: TextStyle(fontSize: size, color: AppColors.textSecondary)),
        if (extra != null) Flexible(child: Text(' · $extra', maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: size, color: AppColors.textSecondary))),
      ]);
}

/// The ShopSphere product card: soft elevated tile, image on light background, price in Inter bold.
class ProductCard extends StatelessWidget {
  const ProductCard({super.key, required this.product, required this.onTap, this.wishlisted = false, this.onWishlist, this.showSeller = true, this.width, this.badge});
  final Product product;
  final VoidCallback onTap;
  final bool wishlisted;
  final VoidCallback? onWishlist;
  final bool showSeller;
  final double? width;
  final Widget? badge;

  @override
  Widget build(BuildContext context) {
    final p = product;
    return SizedBox(
      width: width,
      child: Container(
        decoration: BoxDecoration(color: Colors.white, borderRadius: AppRadius.card, boxShadow: AppShadows.soft),
        clipBehavior: Clip.antiAlias,
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            onTap: onTap,
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
              AspectRatio(
                aspectRatio: 1,
                child: Stack(children: [
                  Positioned.fill(child: ProductImage(url: p.imageUrl)),
                  if (badge != null || p.discountPercent > 0 || p.condition != ProductCondition.brandNew || !p.inStock)
                    Positioned(
                      left: 8,
                      top: 8,
                      child: badge ??
                          (!p.inStock
                              ? const AppBadge('Out of stock', tone: Tone.neutral)
                              : p.condition != ProductCondition.brandNew
                                  ? AppBadge(p.condition.label, tone: Tone.neutral)
                                  : AppBadge('-${p.discountPercent}%', tone: Tone.warning)),
                    ),
                  if (onWishlist != null)
                    Positioned(
                      right: 8,
                      top: 8,
                      child: Material(
                        color: Colors.white,
                        shape: const CircleBorder(),
                        elevation: 1,
                        shadowColor: const Color(0x2214264B),
                        child: InkWell(
                          customBorder: const CircleBorder(),
                          onTap: onWishlist,
                          child: Padding(
                            padding: const EdgeInsets.all(6),
                            child: Icon(wishlisted ? Icons.favorite_rounded : Icons.favorite_border_rounded, size: 17, color: wishlisted ? AppColors.error : AppColors.textSecondary),
                          ),
                        ),
                      ),
                    ),
                ]),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(10, 9, 10, 11),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  SizedBox(
                    height: 34,
                    child: Text(p.title, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w500, height: 1.3, color: AppColors.text)),
                  ),
                  const SizedBox(height: 4),
                  RatingRow(rating: p.rating, count: p.reviewCount, extra: showSeller ? p.seller?.city : null, size: 11),
                  const SizedBox(height: 4),
                  Text(formatPkr(p.price), style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: AppColors.navy)),
                  if (p.compareAtPrice != null && p.compareAtPrice! > p.price)
                    Text(formatPkr(p.compareAtPrice!), style: const TextStyle(fontSize: 11, color: AppColors.textSecondary, decoration: TextDecoration.lineThrough)),
                ]),
              ),
            ]),
          ),
        ),
      ),
    );
  }
}

class ProductGridSkeleton extends StatelessWidget {
  const ProductGridSkeleton({super.key, this.count = 4});
  final int count;
  @override
  Widget build(BuildContext context) => GridView.builder(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        padding: const EdgeInsets.all(16),
        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: gridColumns(context), mainAxisSpacing: 12, crossAxisSpacing: 12, childAspectRatio: 0.62),
        itemCount: count,
        itemBuilder: (_, _) => const SkeletonBox(height: double.infinity, radius: 16),
      );
}

/// Grid delegate used by product grids everywhere.
SliverGridDelegate productGridDelegate(BuildContext context) =>
    SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: gridColumns(context), mainAxisSpacing: 12, crossAxisSpacing: 12, mainAxisExtent: _cardHeight(context));

double _cardHeight(BuildContext context) {
  final cols = gridColumns(context);
  final w = (MediaQuery.sizeOf(context).width - 32 - (cols - 1) * 12) / cols;
  return w + 134;
}

class StatusChip extends StatelessWidget {
  const StatusChip(this.status, {super.key});
  final OrderStatus status;
  @override
  Widget build(BuildContext context) => AppBadge(status.label, tone: status.tone);
}

class QuantityStepper extends StatelessWidget {
  const QuantityStepper({super.key, required this.value, required this.onChanged, this.min = 1, this.max = 99});
  final int value;
  final ValueChanged<int> onChanged;
  final int min;
  final int max;
  @override
  Widget build(BuildContext context) {
    Widget btn(IconData i, bool enabled, int next) => InkWell(
          onTap: enabled ? () => onChanged(next) : null,
          borderRadius: BorderRadius.circular(8),
          child: Padding(padding: const EdgeInsets.all(5), child: Icon(i, size: 16, color: enabled ? AppColors.text : AppColors.disabledText)),
        );
    return Container(
      decoration: BoxDecoration(color: Colors.white, border: Border.all(color: AppColors.divider), borderRadius: BorderRadius.circular(10)),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        btn(Icons.remove_rounded, value > min, value - 1),
        SizedBox(width: 26, child: Text('$value', textAlign: TextAlign.center, style: const TextStyle(fontWeight: FontWeight.w600))),
        btn(Icons.add_rounded, value < max, value + 1),
      ]),
    );
  }
}

/// Trust Passport: seller verification, warranty and authenticity evidence.
class TrustPassportCard extends StatelessWidget {
  const TrustPassportCard({super.key, required this.seller, this.product, this.onTap});
  final Seller seller;
  final Product? product;
  final VoidCallback? onTap;
  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final rows = <(bool, String, String)>[
      (seller.isVerified, 'Verified seller', seller.isVerified ? 'Store reviewed by ShopSphere' : 'Verification pending'),
      (seller.cnicVerified, 'Identity checked', seller.cnicVerified ? 'Owner CNIC verified' : 'CNIC not yet verified'),
      (seller.businessVerified, 'Registered business', seller.businessVerified ? 'NTN / registration verified' : 'Not provided'),
      if (product != null)
        (product!.warrantyMonths > 0, product!.warrantyMonths > 0 ? '${product!.warrantyMonths}-month warranty' : 'No warranty', product!.warrantyMonths > 0 ? 'Claims handled through ShopSphere' : 'Check with the seller before buying'),
      (seller.authenticityGuarantee, 'Authenticity guarantee', seller.authenticityGuarantee ? 'Refund if the item is not genuine' : 'Not offered'),
      (seller.positivePercent >= 90, '${seller.positivePercent.toStringAsFixed(0)}% positive ratings', '${seller.ratingCount} ratings · ships in ${seller.shipsWithinHours}h'),
    ];
    return AppCard(
      onTap: onTap,
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          const Icon(Icons.verified_user_outlined, color: AppColors.success, size: 20),
          const SizedBox(width: 8),
          Expanded(child: Text('Trust Passport', style: t.titleSmall)),
          AppBadge('Score ${seller.trustScore}', tone: seller.trustScore >= 80 ? Tone.success : seller.trustScore >= 60 ? Tone.info : Tone.warning),
        ]),
        const Divider(height: 22),
        for (final r in rows)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 5),
            child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Icon(r.$1 ? Icons.check_circle_rounded : Icons.remove_circle_outline_rounded, size: 17, color: r.$1 ? AppColors.success : AppColors.disabledText),
              const SizedBox(width: 10),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(r.$2, style: t.bodyMedium!.copyWith(fontWeight: FontWeight.w600, fontSize: 13)),
                  Text(r.$3, style: t.bodySmall),
                ]),
              ),
            ]),
          ),
      ]),
    );
  }
}

/// Line chart for price history with the lowest price marked.
class PriceHistoryChart extends StatelessWidget {
  const PriceHistoryChart({super.key, required this.points, required this.currentPrice});
  final List<PricePoint> points;
  final int currentPrice;
  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final pts = points.isEmpty ? [PricePoint(currentPrice, DateTime.now())] : points;
    final lowest = pts.reduce((a, b) => a.price <= b.price ? a : b);
    final avg = pts.fold(0, (a, p) => a + p.price) / pts.length;
    final good = currentPrice <= avg;
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [
        Expanded(child: Text('Price history · 90 days', style: t.titleSmall)),
        AppBadge(good ? 'Good price' : 'Above average', tone: good ? Tone.success : Tone.warning),
      ]),
      const SizedBox(height: 12),
      SizedBox(height: 72, width: double.infinity, child: CustomPaint(painter: LineChartPainter(pts.map((p) => p.price.toDouble()).toList()))),
      const SizedBox(height: 6),
      Row(children: [
        Text(formatShortDate(pts.first.at), style: t.bodySmall),
        const Spacer(),
        Text('Today', style: t.bodySmall),
      ]),
      const Divider(height: 20),
      Text.rich(TextSpan(style: t.bodySmall, children: [
        const TextSpan(text: 'Lowest: '),
        TextSpan(text: formatPkr(lowest.price), style: const TextStyle(fontWeight: FontWeight.w700, color: AppColors.text)),
        TextSpan(text: ' on ${formatShortDate(lowest.at)}'),
      ])),
    ]);
  }
}

/// Minimal line chart: soft area, 2px line, emphasised endpoint, faint grid.
class LineChartPainter extends CustomPainter {
  LineChartPainter(this.values, {this.color = AppColors.primary, this.showGrid = true});
  final List<double> values;
  final Color color;
  final bool showGrid;
  @override
  void paint(Canvas canvas, Size size) {
    if (values.isEmpty) return;
    final mn = values.reduce(math.min), mx = values.reduce(math.max);
    final range = (mx - mn).abs() < 1 ? 1.0 : mx - mn;
    Offset pt(int i) => Offset(values.length == 1 ? size.width : i * size.width / (values.length - 1), 6 + (size.height - 12) * (1 - (values[i] - mn) / range));
    if (showGrid) {
      final grid = Paint()..color = AppColors.divider..strokeWidth = 1;
      for (var k = 0; k <= 2; k++) {
        final y = 6 + (size.height - 12) * k / 2;
        canvas.drawLine(Offset(0, y), Offset(size.width, y), grid);
      }
    }
    final path = Path()..moveTo(pt(0).dx, pt(0).dy);
    for (var i = 1; i < values.length; i++) {
      path.lineTo(pt(i).dx, pt(i).dy);
    }
    final area = Path.from(path)
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();
    canvas.drawPath(area, Paint()..color = color.withValues(alpha: 0.08));
    canvas.drawPath(path, Paint()..color = color..style = PaintingStyle.stroke..strokeWidth = 2..strokeJoin = StrokeJoin.round);
    canvas.drawCircle(pt(values.length - 1), 4, Paint()..color = color);
  }

  @override
  bool shouldRepaint(covariant LineChartPainter old) => old.values != values;
}

