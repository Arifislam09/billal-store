import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/store_models.dart';
import '../state/store_provider.dart';

Future<bool> showEditLedgerEntryDialog(
  BuildContext context,
  LedgerEntry item,
) async {
  final nameCtrl = TextEditingController(text: item.productName);
  final qtyCtrl = TextEditingController(
    text: item.quantity == item.quantity.roundToDouble()
        ? item.quantity.toInt().toString()
        : item.quantity.toString(),
  );
  final priceCtrl = TextEditingController(text: item.unitPrice.toString());

  final saved = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: const Text('বিল সংশোধন করুন'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(
            controller: nameCtrl,
            decoration: const InputDecoration(
              labelText: 'পণ্যের নাম',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: qtyCtrl,
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  decoration: const InputDecoration(
                    labelText: 'পরিমাণ',
                    border: OutlineInputBorder(),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: TextField(
                  controller: priceCtrl,
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  decoration: const InputDecoration(
                    labelText: 'একক দাম (৳)',
                    border: OutlineInputBorder(),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx, false),
          child: const Text('বাতিল'),
        ),
        FilledButton(
          onPressed: () async {
            final q = double.tryParse(qtyCtrl.text.trim());
            final p = double.tryParse(priceCtrl.text.trim());
            if (nameCtrl.text.trim().isEmpty ||
                q == null ||
                q <= 0 ||
                p == null ||
                p < 0) {
              return;
            }
            await context.read<StoreProvider>().editLedgerEntry(
                  entryId: item.id,
                  productName: nameCtrl.text,
                  quantity: q,
                  unitPrice: p,
                );
            if (ctx.mounted) Navigator.pop(ctx, true);
          },
          child: const Text('সেভ করুন'),
        ),
      ],
    ),
  );
  return saved == true;
}

/// Grouped Bill Card showing total bill, status, single confirm/approve button,
/// and itemized product details underneath.
class BillGroupCard extends StatelessWidget {
  final BillGroup bill;
  final bool isOwnerView;
  final bool showCustomerName;
  final VoidCallback? onOwnerApprove;
  final VoidCallback? onOwnerReject;
  final void Function(LedgerEntry item)? onOwnerEditItem;
  final VoidCallback? onCustomerConfirm;
  final VoidCallback? onCustomerRequestEdit;

  const BillGroupCard({
    super.key,
    required this.bill,
    required this.isOwnerView,
    this.showCustomerName = false,
    this.onOwnerApprove,
    this.onOwnerReject,
    this.onOwnerEditItem,
    this.onCustomerConfirm,
    this.onCustomerRequestEdit,
  });

  String _qtyStr(double q) =>
      q == q.roundToDouble() ? q.toInt().toString() : q.toStringAsFixed(1);

  String _formatDate(String iso) {
    final dt = DateTime.tryParse(iso)?.toLocal();
    if (dt == null) return iso;
    final h = dt.hour.toString().padLeft(2, '0');
    final m = dt.minute.toString().padLeft(2, '0');
    return '${dt.day}/${dt.month}/${dt.year} • $h:$m';
  }

  String _statusLabel() {
    switch (bill.status) {
      case 'approved':
        return 'নিশ্চিত';
      case 'pending_owner':
        return isOwnerView
            ? 'পেন্ডিং (আপনার অনুমোদন বাকি)'
            : 'পেন্ডিং (দোকানদার অনুমোদন বাকি)';
      case 'pending_customer':
        return isOwnerView
            ? 'পেন্ডিং (কাস্টমার OK বাকি)'
            : 'পেন্ডিং (আপনার OK বাকি)';
      case 'revision_requested':
        return 'সংশোধন চেয়েছে';
      default:
        return 'বাতিল';
    }
  }

  Color _statusColor() {
    switch (bill.status) {
      case 'approved':
        return Colors.green.shade700;
      case 'rejected':
        return Colors.red.shade700;
      case 'revision_requested':
        return Colors.deepOrange.shade700;
      default:
        return Colors.orange.shade800;
    }
  }

  @override
  Widget build(BuildContext context) {
    final isPending = bill.status != 'approved' && bill.status != 'rejected';

    return Card(
      color: isPending ? Colors.amber.shade50 : Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(
          color: isPending ? Colors.amber.shade400 : Colors.grey.shade200,
        ),
      ),
      margin: const EdgeInsets.only(bottom: 10),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header: Title + Total + Status
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${showCustomerName && bill.customerName.isNotEmpty ? '${bill.customerName} — ' : ''}${bill.isPayment ? 'টাকা জমা' : 'বিল (${bill.items.length} আইটেম)'}',
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 14.5,
                        ),
                      ),
                      Text(
                        _formatDate(bill.createdAt),
                        style: const TextStyle(
                          fontSize: 11.5,
                          color: Colors.black54,
                        ),
                      ),
                    ],
                  ),
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      '${bill.isPayment ? '-' : '+'}${formatTaka(bill.totalAmount)}',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                        color: bill.isPayment
                            ? Colors.green.shade700
                            : Colors.red.shade700,
                      ),
                    ),
                    Text(
                      _statusLabel(),
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                        color: _statusColor(),
                      ),
                    ),
                  ],
                ),
              ],
            ),

            if (bill.customerNote.isNotEmpty) ...[
              const SizedBox(height: 6),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Colors.deepOrange.shade50,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  'কাস্টমারের নোট: ${bill.customerNote}',
                  style: TextStyle(
                    fontSize: 12,
                    color: Colors.deepOrange.shade900,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],

            const Divider(height: 14),

            // Details underneath
            ...bill.items.map(
              (item) => Padding(
                padding: const EdgeInsets.symmetric(vertical: 2),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        bill.isPayment
                            ? '${item.productName}${item.note.isNotEmpty ? ' — ${item.note}' : ''}'
                            : '${item.productName} × ${_qtyStr(item.quantity)} (${formatTaka(item.unitPrice)})',
                        style: const TextStyle(fontSize: 13),
                      ),
                    ),
                    Text(
                      formatTaka(item.totalAmount),
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 13,
                      ),
                    ),
                    if (isOwnerView &&
                        !bill.isPayment &&
                        !item.isRejected &&
                        onOwnerEditItem != null)
                      IconButton(
                        visualDensity: VisualDensity.compact,
                        iconSize: 18,
                        tooltip: 'এডিট',
                        onPressed: () => onOwnerEditItem!(item),
                        icon: const Icon(Icons.edit_outlined),
                      ),
                  ],
                ),
              ),
            ),

            // Single Confirm / Approve Row
            if (isOwnerView && isPending) ...[
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: FilledButton.icon(
                      onPressed: onOwnerApprove,
                      style: FilledButton.styleFrom(
                        backgroundColor: Colors.green,
                      ),
                      icon: const Icon(Icons.check, size: 18),
                      label: const Text('✓ নিশ্চিত (Approve)'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  OutlinedButton(
                    onPressed: onOwnerReject,
                    child: const Text(
                      'বাতিল',
                      style: TextStyle(color: Colors.red),
                    ),
                  ),
                ],
              ),
            ] else if (!isOwnerView && bill.status == 'pending_customer') ...[
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: FilledButton.icon(
                      onPressed: onCustomerConfirm,
                      style: FilledButton.styleFrom(
                        backgroundColor: Colors.green,
                      ),
                      icon: const Icon(Icons.check, size: 18),
                      label: const Text('✓ নিশ্চিত (OK)'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  OutlinedButton(
                    onPressed: onCustomerRequestEdit,
                    child: const Text('✎ ঠিক করতে বলুন'),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}
