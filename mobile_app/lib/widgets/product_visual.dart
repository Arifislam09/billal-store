import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/store_models.dart';
import '../state/store_provider.dart';

/// Draws recognizable, colorful visual artwork for every product in Billal Store.
class ProductVisual extends StatelessWidget {
  final Product product;
  final double size;
  final bool fullBleed;

  const ProductVisual({
    super.key,
    required this.product,
    this.size = 52,
    this.fullBleed = false,
  });

  String _resolveKey() {
    if (product.imageKey.isNotEmpty) return product.imageKey;
    final n = product.name.toLowerCase();
    if (n.contains('লাল চা')) return 'tea_red';
    if (n.contains('দুধ চা')) return 'tea_milk';
    if (n.contains('আদা')) return 'tea_ginger';
    if (n.contains('লেবু')) return 'tea_lemon';
    if (n.contains('মালাই')) return 'tea_malai';
    if (n.contains('কফি')) return 'coffee';
    if (n.contains('পানি')) return 'water';
    if (n.contains('বেনসন')) return 'cig_benson';
    if (n.contains('মার্লবোরো')) return 'cig_marlboro';
    if (n.contains('গোল্ডলিফ')) return 'cig_goldleaf';
    if (n.contains('জন')) return 'cig_johnplayer';
    if (n.contains('নেভি')) return 'cig_navy';
    if (n.contains('ডার্বি')) return 'cig_derby';
    if (n.contains('পাইলট')) return 'cig_pilot';
    if (n.contains('হলিউড')) return 'cig_hollywood';
    if (n.contains('রয়্যাল')) return 'cig_royal';
    if (n.contains('শেখ')) return 'cig_sheikh';
    if (n.contains('বিড়ি')) return 'bidi_akij';
    if (product.category == 'পান') return 'pan_sweet';
    if (n.contains('ওরিও')) return 'biscuit_oreo';
    if (n.contains('টোস্ট')) return 'biscuit_toast';
    if (product.category == 'বিস্কুট') return 'biscuit_milk';
    if (product.category == 'চা') return 'tea_milk';
    if (product.category == 'সিগারেট') return 'cig_goldleaf';
    return 'snack_bun';
  }

  @override
  Widget build(BuildContext context) {
    final key = _resolveKey();
    String serverBase = '';
    try {
      serverBase = Provider.of<StoreProvider>(context, listen: false)
          .serverUrl
          .replaceAll(RegExp(r'/+$'), '');
    } catch (_) {
      serverBase = '';
    }

    final customUrl = product.imageUrl.trim();
    Widget imageWidget;
    if (customUrl.isNotEmpty) {
      imageWidget = Image.network(
        customUrl,
        fit: BoxFit.cover,
        alignment: const Alignment(0, -0.35),
        width: double.infinity,
        height: double.infinity,
        errorBuilder: (_, __, ___) => Center(child: _buildArtwork(key)),
      );
    } else if (key.startsWith('custom_') && serverBase.isNotEmpty) {
      imageWidget = Image.network(
        '$serverBase/product-images/$key.jpg',
        fit: BoxFit.cover,
        alignment: const Alignment(0, -0.35),
        width: double.infinity,
        height: double.infinity,
        errorBuilder: (_, __, ___) => Center(child: _buildArtwork(key)),
      );
    } else {
      imageWidget = Image.asset(
        'assets/products/$key.jpg',
        fit: BoxFit.cover,
        alignment: const Alignment(0, -0.35),
        width: double.infinity,
        height: double.infinity,
        errorBuilder: (_, __, ___) {
          if (serverBase.isNotEmpty) {
            return Image.network(
              '$serverBase/product-images/$key.jpg',
              fit: BoxFit.cover,
              alignment: const Alignment(0, -0.35),
              width: double.infinity,
              height: double.infinity,
              errorBuilder: (_, __, ___) => Center(child: _buildArtwork(key)),
            );
          }
          return Center(child: _buildArtwork(key));
        },
      );
    }

    if (fullBleed) {
      return Container(
        color: const Color(0xFFF8FAFC),
        child: imageWidget,
      );
    }
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(11),
        child: imageWidget,
      ),
    );
  }

  Widget _buildArtwork(String k) {
    if (k.startsWith('cig_')) {
      final pack = _cigPackStyle(k);
      return Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: size * 0.48,
            height: size * 0.68,
            decoration: BoxDecoration(
              color: pack.body,
              borderRadius: BorderRadius.circular(5),
              border: Border.all(color: const Color(0xFF334155), width: 1.5),
            ),
            child: Column(
              children: [
                Container(
                  height: size * 0.19,
                  decoration: BoxDecoration(
                    color: pack.cap,
                    borderRadius: const BorderRadius.vertical(
                      top: Radius.circular(3.5),
                    ),
                  ),
                ),
                Expanded(
                  child: Center(
                    child: Text(
                      pack.label,
                      style: TextStyle(
                        color: pack.text,
                        fontWeight: FontWeight.w900,
                        fontSize: size * 0.2,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          SizedBox(width: size * 0.06),
          Container(
            width: size * 0.11,
            height: size * 0.56,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(2),
              border: Border.all(color: const Color(0xFF94A3B8)),
            ),
            alignment: Alignment.bottomCenter,
            child: Container(
              height: size * 0.18,
              color: const Color(0xFFEA580C),
            ),
          ),
        ],
      );
    }

    if (k.startsWith('bidi_')) {
      final badgeColor =
          k == 'bidi_abul' ? const Color(0xFFEA580C) : const Color(0xFF15803D);
      return Container(
        width: size * 0.62,
        height: size * 0.66,
        decoration: BoxDecoration(
          color: const Color(0xFFFEF3C7),
          borderRadius: BorderRadius.circular(6),
          border: Border.all(color: const Color(0xFF92400E), width: 1.5),
        ),
        alignment: Alignment.center,
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(vertical: 2),
          color: badgeColor,
          child: Text(
            'বিড়ি',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.bold,
              fontSize: size * 0.18,
            ),
          ),
        ),
      );
    }

    if (k.startsWith('tea_') || k == 'coffee') {
      final cupColor = switch (k) {
        'tea_red' => const Color(0xFFB91C1C),
        'tea_ginger' => const Color(0xFFC27829),
        'tea_lemon' => const Color(0xFFEAB308),
        'tea_malai' => const Color(0xFFF5DEB3),
        'coffee' => const Color(0xFF5C3317),
        _ => const Color(0xFFD99B66),
      };
      return CustomPaint(
        size: Size(size * 0.78, size * 0.78),
        painter: _TeaCupPainter(liquidColor: cupColor),
      );
    }

    if (k == 'water') {
      return Icon(
        Icons.water_drop_rounded,
        size: size * 0.62,
        color: const Color(0xFF0284C7),
      );
    }

    if (k.startsWith('pan_')) {
      final dot = k == 'pan_sweet'
          ? const Color(0xFFEC4899)
          : (k == 'pan_plain'
              ? const Color(0xFFFEF08A)
              : const Color(0xFFDC2626));
      return CustomPaint(
        size: Size(size * 0.74, size * 0.74),
        painter: _PanLeafPainter(dotColor: dot),
      );
    }

    if (k == 'biscuit_oreo') {
      return Container(
        width: size * 0.64,
        height: size * 0.64,
        decoration: BoxDecoration(
          color: const Color(0xFF1E293B),
          shape: BoxShape.circle,
          border: Border.all(color: const Color(0xFF0F172A), width: 2),
        ),
        alignment: Alignment.center,
        child: Container(
          width: size * 0.56,
          height: size * 0.12,
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(4),
          ),
        ),
      );
    }

    if (k == 'biscuit_strawberry' ||
        k == 'biscuit_choc' ||
        k == 'biscuit_lexus') {
      final cream = k == 'biscuit_strawberry'
          ? const Color(0xFFF472B6)
          : (k == 'biscuit_choc'
              ? const Color(0xFF78350F)
              : const Color(0xFFFEF08A));
      final shell = k == 'biscuit_choc'
          ? const Color(0xFF451A03)
          : const Color(0xFFEAB308);
      return SizedBox(
        width: size * 0.7,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              height: size * 0.16,
              decoration: BoxDecoration(
                color: shell,
                borderRadius: BorderRadius.circular(5),
              ),
            ),
            Container(
              height: size * 0.12,
              margin: const EdgeInsets.symmetric(horizontal: 2),
              color: cream,
            ),
            Container(
              height: size * 0.16,
              decoration: BoxDecoration(
                color: shell,
                borderRadius: BorderRadius.circular(5),
              ),
            ),
          ],
        ),
      );
    }

    if (k.startsWith('biscuit_')) {
      final bg = k == 'biscuit_toast'
          ? const Color(0xFFF59E0B)
          : const Color(0xFFFCD34D);
      return Container(
        width: size * 0.62,
        height: size * 0.62,
        decoration: BoxDecoration(
          color: bg,
          borderRadius:
              BorderRadius.circular(k == 'biscuit_toast' ? 8 : size * 0.31),
          border: Border.all(color: const Color(0xFF92400E), width: 1.8),
        ),
        child: Icon(
          Icons.cookie_outlined,
          size: size * 0.38,
          color: const Color(0xFF78350F),
        ),
      );
    }

    if (k == 'other_lighter') {
      return Icon(
        Icons.local_fire_department_rounded,
        size: size * 0.6,
        color: const Color(0xFFEA580C),
      );
    }

    if (k == 'other_match') {
      return Icon(
        Icons.fireplace_rounded,
        size: size * 0.56,
        color: const Color(0xFF991B1B),
      );
    }

    return Icon(
      Icons.bakery_dining_rounded,
      size: size * 0.6,
      color: const Color(0xFFD97706),
    );
  }

  _CigPack _cigPackStyle(String k) {
    switch (k) {
      case 'cig_benson':
      case 'cig_benson_pack':
        return const _CigPack(
            Color(0xFFEAB308), Color(0xFFCA8A04), Color(0xFF422006), 'B&H');
      case 'cig_marlboro':
        return const _CigPack(
            Colors.white, Color(0xFFDC2626), Color(0xFF111827), 'M');
      case 'cig_goldleaf':
      case 'cig_goldleaf_pack':
        return const _CigPack(
            Color(0xFF14532D), Color(0xFFEAB308), Color(0xFFFEF08A), 'GL');
      case 'cig_johnplayer':
        return const _CigPack(
            Color(0xFF1E3A8A), Color(0xFF60A5FA), Colors.white, 'JP');
      case 'cig_navy':
        return const _CigPack(
            Color(0xFF1E293B), Color(0xFF38BDF8), Colors.white, 'NV');
      case 'cig_derby':
        return const _CigPack(
            Color(0xFFDC2626), Color(0xFFFDE047), Colors.white, 'DB');
      case 'cig_pilot':
        return const _CigPack(
            Color(0xFF0284C7), Color(0xFFBAE6FD), Colors.white, 'PL');
      case 'cig_hollywood':
        return const _CigPack(
            Color(0xFF7C2D12), Color(0xFFFDBA74), Colors.white, 'HW');
      case 'cig_royal':
        return const _CigPack(
            Color(0xFF6B21A8), Color(0xFFF5D0FE), Colors.white, 'RY');
      case 'cig_sheikh':
        return const _CigPack(
            Color(0xFF0F766E), Color(0xFF99F6E4), Colors.white, 'SK');
      default:
        return const _CigPack(
            Color(0xFF14532D), Color(0xFFEAB308), Color(0xFFFEF08A), 'GL');
    }
  }
}

class _CigPack {
  final Color body;
  final Color cap;
  final Color text;
  final String label;
  const _CigPack(this.body, this.cap, this.text, this.label);
}

class _TeaCupPainter extends CustomPainter {
  final Color liquidColor;
  _TeaCupPainter({required this.liquidColor});

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final stroke = Paint()
      ..color = const Color(0xFF334155)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;

    // Saucer
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(w * 0.46, h * 0.86),
        width: w * 0.72,
        height: h * 0.14,
      ),
      Paint()..color = const Color(0xFFCBD5E1),
    );

    // Cup body
    final cupRect = RRect.fromRectAndCorners(
      Rect.fromLTWH(w * 0.16, h * 0.34, w * 0.56, h * 0.46),
      bottomLeft: Radius.circular(w * 0.24),
      bottomRight: Radius.circular(w * 0.24),
    );
    canvas.drawRRect(cupRect, Paint()..color = Colors.white);
    canvas.drawRRect(cupRect, stroke);

    // Tea liquid
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(w * 0.44, h * 0.36),
        width: w * 0.5,
        height: h * 0.14,
      ),
      Paint()..color = liquidColor,
    );

    // Handle
    canvas.drawArc(
      Rect.fromLTWH(w * 0.68, h * 0.42, w * 0.18, h * 0.22),
      -1.5,
      3.14,
      false,
      stroke,
    );
  }

  @override
  bool shouldRepaint(covariant _TeaCupPainter old) =>
      old.liquidColor != liquidColor;
}

class _PanLeafPainter extends CustomPainter {
  final Color dotColor;
  _PanLeafPainter({required this.dotColor});

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final path = Path()
      ..moveTo(w * 0.5, h * 0.12)
      ..cubicTo(w * 0.88, h * 0.28, w * 0.92, h * 0.64, w * 0.5, h * 0.9)
      ..cubicTo(w * 0.08, h * 0.64, w * 0.12, h * 0.28, w * 0.5, h * 0.12)
      ..close();

    canvas.drawPath(path, Paint()..color = const Color(0xFF16A34A));
    canvas.drawPath(
      path,
      Paint()
        ..color = const Color(0xFF14532D)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.8,
    );
    canvas.drawCircle(
      Offset(w * 0.5, h * 0.5),
      w * 0.14,
      Paint()..color = dotColor,
    );
  }

  @override
  bool shouldRepaint(covariant _PanLeafPainter old) => old.dotColor != dotColor;
}

/// Full-bleed branding-first product card where the photo fills the card and
/// compact labels sit cleanly along the top/bottom edges.
class ProductGridCard extends StatelessWidget {
  final Product product;
  final bool isFav;
  final String favLabel;
  final Color primaryColor;
  final VoidCallback onTap;

  const ProductGridCard({
    super.key,
    required this.product,
    required this.isFav,
    required this.primaryColor,
    required this.onTap,
    this.favLabel = '★ বেশি নেয়',
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: const Color(0xFF0F172A),
      elevation: isFav ? 3 : 1.5,
      borderRadius: BorderRadius.circular(16),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: isFav ? Colors.amber.shade400 : Colors.grey.shade300,
              width: isFav ? 2.2 : 1.2,
            ),
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(15),
            child: Stack(
              fit: StackFit.expand,
              children: [
                ProductVisual(product: product, fullBleed: true),
                // Top corner pills (subcategory / fav & unit)
                Positioned(
                  top: 6,
                  left: 6,
                  right: 6,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Flexible(
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 7,
                            vertical: 2.5,
                          ),
                          decoration: BoxDecoration(
                            color: isFav
                                ? const Color(0xF5FEF3C7)
                                : const Color(0xA60F172A),
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            isFav ? favLabel : product.subcategory,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                              color: isFav
                                  ? const Color(0xFF92400E)
                                  : Colors.white,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 4),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 7,
                          vertical: 2.5,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xA60F172A),
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          product.unit,
                          style: const TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                // Bottom edge overlay bar (Product Name + Price)
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: 0,
                  child: Container(
                    padding: const EdgeInsets.fromLTRB(8, 22, 8, 7),
                    decoration: const BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          Color(0x000F172A),
                          Color(0xB30F172A),
                          Color(0xEB0F172A),
                        ],
                      ),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Expanded(
                          child: Text(
                            product.name,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                              fontSize: 12.5,
                              height: 1.15,
                              shadows: [
                                Shadow(color: Colors.black87, blurRadius: 4),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 7,
                            vertical: 2.5,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xF5FFFFFF),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            formatTaka(product.price),
                            style: TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: 12,
                              color: primaryColor,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
