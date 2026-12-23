import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/store_models.dart';
import '../services/reminder_launcher.dart';
import '../state/store_provider.dart';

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
            Text('বর্তমান বাকি: ${formatTaka(customer.dueAmount)}'),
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

  Future<void> _sendReminder({
    required Customer customer,
    required String storeName,
    required bool viaWhatsApp,
  }) async {
    final msgCtrl = TextEditingController(
      text: ReminderLauncher.buildReminderMessage(
        storeName: storeName,
        customer: customer,
      ),
    );

    final send = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(
          viaWhatsApp ? 'WhatsApp-এ তাগাদা পাঠান' : 'SMS-এ তাগাদা পাঠান',
        ),
        content: TextField(
          controller: msgCtrl,
          maxLines: 5,
          decoration: const InputDecoration(
            labelText: 'বার্তা',
            border: OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('বাতিল'),
          ),
          FilledButton.icon(
            onPressed: () => Navigator.pop(ctx, true),
            icon: Icon(viaWhatsApp ? Icons.chat : Icons.sms),
            label: Text(viaWhatsApp ? 'WhatsApp খুলুন' : 'SMS পাঠান'),
          ),
        ],
      ),
    );

    if (send != true) return;
    final ok = viaWhatsApp
        ? await ReminderLauncher.sendWhatsApp(
            customer: customer,
            message: msgCtrl.text.trim(),
          )
        : await ReminderLauncher.sendSms(
            customer: customer,
            message: msgCtrl.text.trim(),
          );
    if (!ok && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            viaWhatsApp
                ? 'ফোনে WhatsApp অ্যাপ খোলা যায়নি'
                : 'ফোনে SMS অ্যাপ খোলা যায়নি',
          ),
        ),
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
            icon: const Icon(Icons.phone),
            tooltip: 'কল করুন',
            onPressed: () => ReminderLauncher.callCustomer(customer),
          ),
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _loadLedger,
          ),
        ],
      ),
      body: Column(
        children: [
          // Summary Card
          Container(
            margin: const EdgeInsets.all(12),
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: customer.dueAmount > 0
                    ? [Colors.red.shade700, Colors.deepOrange.shade600]
                    : [Colors.teal.shade700, Colors.green.shade700],
              ),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  customer.phone,
                  style: const TextStyle(color: Colors.white70, fontSize: 13),
                ),
                const SizedBox(height: 4),
                Text(
                  'বর্তমান বাকি: ${formatTaka(customer.dueAmount)}',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'মোট বাকি: ${formatTaka(customer.totalBaki)}',
                      style: const TextStyle(color: Colors.white),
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

          // Action Buttons (WhatsApp, SMS, Payment)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => _sendReminder(
                      customer: customer,
                      storeName: storeName,
                      viaWhatsApp: true,
                    ),
                    icon: const Icon(Icons.chat, color: Colors.green),
                    label: const Text('WhatsApp'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => _sendReminder(
                      customer: customer,
                      storeName: storeName,
                      viaWhatsApp: false,
                    ),
                    icon: const Icon(Icons.sms, color: Colors.blue),
                    label: const Text('SMS'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: FilledButton.icon(
                    onPressed: () => _recordPaymentDialog(customer),
                    icon: const Icon(Icons.payments),
                    label: const Text('জমা নিন'),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          const Divider(height: 1),

          // Ledger Entries List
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
                            child: ListTile(
                              leading: CircleAvatar(
                                backgroundColor: e.isPayment
                                    ? Colors.green.shade50
                                    : Colors.red.shade50,
                                child: Icon(
                                  e.isPayment
                                      ? Icons.arrow_downward
                                      : Icons.shopping_bag_outlined,
                                  color: e.isPayment
                                      ? Colors.green.shade700
                                      : Colors.red.shade700,
                                ),
                              ),
                              title: Text(
                                e.isPayment
                                    ? 'টাকা জমা'
                                    : '${e.productName} × $qtyStr',
                                style: const TextStyle(
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              subtitle: Text(
                                '${_formatDate(e.createdAt)}${e.note.isNotEmpty ? ' • ${e.note}' : ''}',
                                style: const TextStyle(fontSize: 12),
                              ),
                              trailing: Row(
                                mainAxisSize: MainAxisSize.min,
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
                                  IconButton(
                                    icon: const Icon(
                                      Icons.delete_outline,
                                      size: 20,
                                    ),
                                    onPressed: () async {
                                      await provider.deleteLedgerEntry(e.id);
                                      await _loadLedger();
                                    },
                                  ),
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
