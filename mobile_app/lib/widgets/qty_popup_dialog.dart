import 'package:flutter/material.dart';

import '../models/store_models.dart';
import '../state/store_provider.dart';
import 'product_visual.dart';

/// Opens a quantity popup immediately after tapping a product card.
/// Shows 1, 2, 3, 4, 5, 10 choices (without -/+ or "ডিফল্ট") plus a direct number box.
Future<double?> showProductQtyPopup(
  BuildContext context, {
  required Product product,
  required AppThemeChoice themeChoice,
}) async {
  final customCtrl = TextEditingController();

  return showDialog<double>(
    context: context,
    builder: (ctx) => AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      contentPadding: const EdgeInsets.fromLTRB(18, 18, 18, 12),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                ProductVisual(product: product, size: 52),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        product.name,
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${formatTaka(product.price)} / ${product.unit}',
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          color: themeChoice.primary,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            const Text(
              'পরিমাণ সিলেক্ট করুন:',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13.5),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [1, 2, 3, 4, 5, 10].map((n) {
                final isOne = n == 1;
                return SizedBox(
                  height: 40,
                  child: isOne
                      ? FilledButton(
                          onPressed: () => Navigator.pop(ctx, n.toDouble()),
                          style: FilledButton.styleFrom(
                            shape: const StadiumBorder(),
                          ),
                          child: Text(
                            '$n',
                            style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        )
                      : OutlinedButton(
                          onPressed: () => Navigator.pop(ctx, n.toDouble()),
                          style: OutlinedButton.styleFrom(
                            shape: const StadiumBorder(),
                          ),
                          child: Text(
                            '$n',
                            style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                );
              }).toList(),
            ),
            const SizedBox(height: 14),
            const Text(
              'অন্য পরিমাণ (সংখ্যা লিখুন):',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
            ),
            const SizedBox(height: 6),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: customCtrl,
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true),
                    decoration: const InputDecoration(
                      hintText: 'যেমন: 7 বা 12',
                      border: OutlineInputBorder(),
                      isDense: true,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                FilledButton(
                  onPressed: () {
                    final txt = customCtrl.text.trim();
                    final parsed =
                        txt.isEmpty ? 1.0 : double.tryParse(txt);
                    if (parsed != null && parsed > 0) {
                      Navigator.pop(ctx, parsed);
                    }
                  },
                  child: const Text('যোগ করুন'),
                ),
              ],
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx),
          child: const Text('বন্ধ'),
        ),
      ],
    ),
  );
}
