import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/store_models.dart';
import '../services/reminder_launcher.dart';
import '../state/store_provider.dart';
import '../widgets/add_customer_dialog.dart';

class CustomerLedgerScreen extends StatefulWidget {
  final int customerId;

  const CustomerLedgerScreen({super.key, required this.customerId});

  @override
  State<CustomerLedgerScreen> createState() => _CustomerLedgerScreenState();
}

class _CustomerLedgerScreenState extends State<CustomerLedgerScreen> {
  List<LedgerEntry> _entries = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadLedger();
  }

  Future<void> _loadLedger() async {
    setState(() => _loading = true);
    try {
      final list = await context
          .read<StoreProvider>()
          .fetchCustomerLedger(widget.customerId);
      if (mounted) {
        setState(() {
          _entries = list;
          _loading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _loading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.toString()), backgroundColor: Colors.red),
        );
      }
    }
  }

  Future<void> _recordPaymentDialog(Customer customer) async {
    final amountCtrl = TextEditingController(
      text: customer.dueAmount > 0 ? customer.dueAmount.toInt().toString() : '',
    );
    final noteCtrl = TextEditingController(text: 'নগদ জমা');

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('${customer.name} — টাকা জমা'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('নিশ্চিত বাকি: ${formatTaka(customer.dueAmount)}'),
            const SizedBox(height: 12),
            TextField(
              controller: amountCtrl,
              autofocus: true,
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              decoration: const InputDecoration(
                labelText: 'জমার পরিমাণ (৳)',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: noteCtrl,
              decoration: const InputDecoration(
                labelText: 'নোট (ঐচ্ছিক)',
                border: OutlineInputBorder(),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('বাতিল'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('জমা নিন'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;
    final amount = double.tryParse(amountCtrl.text.trim());
    if (amount == null || amount <= 0) return;

    try {
      await context.read<StoreProvider>().recordPayment(
            customerId: customer.id,
            amount: amount,
            note: noteCtrl.text,
          );
      await _loadLedger();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.toString()), backgroundColor: Colors.red),
      );
    }
  }

  String _formatDate(String iso) {
    final dt = DateTime.tryParse(iso)?.toLocal();
    if (dt == null) return iso;
    final h = dt.hour.toString().padLeft(2, '0');
    final m = dt.minute.toString().padLeft(2, '0');
    return '${dt.day}/${dt.month}/${dt.year} • $h:$m';
  }

  String _statusLabel(LedgerEntry e) {
    if (e.isApproved) return 'নিশ্চিত';
    if (e.isPendingOwner) return 'পেন্ডিং (আপনার অনুমোদন বাকি)';
    if (e.isPendingCustomer) return 'পেন্ডিং (কাস্টমার OK বাকি)';
    return 'বাতিল';
  }

  Color _statusColor(LedgerEntry e) {
    if (e.isApproved) return Colors.green.shade700;
    if (e.isRejected) return Colors.red.shade700;
    return Colors.orange.shade800;
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<StoreProvider>();
    final customerMatch =
        provider.customers.where((c) => c.id == widget.customerId);
    if (customerMatch.isEmpty) {
      return Scaffold(
        appBar: AppBar(title: const Text('কাস্টমারের খাতা')),
        body: const Center(child: Text('কাস্টমার পাওয়া যায়নি')),
      );
    }
    final customer = customerMatch.first;
    final storeName = provider.user?.storeName ?? 'বিল্লাল স্টোর';

    return Scaffold(
      appBar: AppBar(
        title: Text(customer.name),
        actions: [
          IconButton(
            icon: const Icon(Icons.pin),
            tooltip: 'PIN পাঠান',
            onPressed: () => showCustomerPinInviteDialog(context, customer),
          ),
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _loadLedger,
          ),
        ],
      ),
      body: Column(
        children: [
          Container(
            margin: const EdgeInsets.all(12),
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  provider.themeChoice.primary,
                  provider.themeChoice.dark,
                ],
              ),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${customer.phone} • PIN: ${customer.pinCode}',
                  style: const TextStyle(color: Colors.white70, fontSize: 13),
                ),
                const SizedBox(height: 4),
                Text(
                  'নিশ্চিত বাকি: ${formatTaka(customer.dueAmount)}',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 23,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'পেন্ডিং: ${formatTaka(customer.pendingAmount)}',
                      style: const TextStyle(
                        color: Colors.amberAccent,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Text(
                      'মোট জমা: ${formatTaka(customer.totalPaid)}',
                      style: const TextStyle(color: Colors.white),
                    ),
                  ],
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => ReminderLauncher.sendWhatsApp(
                      customer: customer,
                      message: ReminderLauncher.buildReminderMessage(
                        storeName: storeName,
                        customer: customer,
                      ),
                    ),
                    icon: const Icon(Icons.chat, color: Colors.green),
                    label: const Text('WhatsApp'),
                  ),
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => ReminderLauncher.sendTelegram(
                      customer: customer,
                      message: ReminderLauncher.buildReminderMessage(
                        storeName: storeName,
                        customer: customer,
                      ),
                    ),
                    icon: const Icon(Icons.send, color: Colors.lightBlue),
                    label: const Text('Telegram'),
                  ),
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: FilledButton.icon(
                    onPressed: () => _recordPaymentDialog(customer),
                    icon: const Icon(Icons.payments),
                    label: const Text('জমা'),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          const Divider(height: 1),
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : _entries.isEmpty
                    ? const Center(
                        child: Text('এখনও কোনো বাকি বা জমার হিসাব নেই'),
                      )
                    : ListView.separated(
                        padding: const EdgeInsets.all(12),
                        itemCount: _entries.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 6),
                        itemBuilder: (_, i) {
                          final e = _entries[i];
                          final qtyStr = e.quantity == e.quantity.roundToDouble()
                              ? e.quantity.toInt().toString()
                              : e.quantity.toString();
                          return Card(
                            child: Padding(
                              padding: const EdgeInsets.all(10),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              e.isPayment
                                                  ? 'টাকা জমা'
                                                  : '${e.productName} × $qtyStr',
                                              style: const TextStyle(
                                                fontWeight: FontWeight.bold,
                                              ),
                                            ),
                                            Text(
                                              _formatDate(e.createdAt),
                                              style: const TextStyle(
                                                fontSize: 11.5,
                                                color: Colors.black54,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.end,
                                        children: [
                                          Text(
                                            '${e.isPayment ? '-' : '+'}${formatTaka(e.totalAmount)}',
                                            style: TextStyle(
                                              fontWeight: FontWeight.bold,
                                              fontSize: 15,
                                              color: e.isPayment
                                                  ? Colors.green.shade700
                                                  : Colors.red.shade700,
                                            ),
                                          ),
                                          Text(
                                            _statusLabel(e),
                                            style: TextStyle(
                                              fontSize: 11,
                                              fontWeight: FontWeight.bold,
                                              color: _statusColor(e),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                  if (!e.isApproved && !e.isRejected) ...[
                                    const SizedBox(height: 6),
                                    Row(
                                      children: [
                                        FilledButton.tonal(
                                          onPressed: () async {
                                            await provider.approveEntry(e.id);
                                            await _loadLedger();
                                          },
                                          child: const Text('✓ Approve করুন'),
                                        ),
                                        const SizedBox(width: 8),
                                        TextButton(
                                          onPressed: () async {
                                            await provider
                                                .deleteLedgerEntry(e.id);
                                            await _loadLedger();
                                          },
                                          child: const Text(
                                            'মুছুন',
                                            style: TextStyle(color: Colors.red),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                ],
                              ),
                            ),
                          );
                        },
                      ),
          ),
        ],
      ),
    );
  }
}
