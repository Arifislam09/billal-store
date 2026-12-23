import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/store_models.dart';
import '../services/reminder_launcher.dart';
import '../state/store_provider.dart';
import '../widgets/add_customer_dialog.dart';
import '../widgets/bill_card.dart';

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
            Text('মোট বাকি: ${formatTaka(customer.dueAmount)}'),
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
    final bills = groupEntriesIntoBills(_entries);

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
                  'মোট বাকি: ${formatTaka(customer.dueAmount)}',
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
                      'এর মধ্যে পেন্ডিং: ${formatTaka(customer.pendingAmount)}',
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
                : bills.isEmpty
                    ? const Center(
                        child: Text('এখনও কোনো বাকি বা জমার হিসাব নেই'),
                      )
                    : ListView.builder(
                        padding: const EdgeInsets.all(12),
                        itemCount: bills.length,
                        itemBuilder: (_, i) {
                          final b = bills[i];
                          return BillGroupCard(
                            bill: b,
                            isOwnerView: true,
                            onOwnerEditItem: (item) async {
                              final ok =
                                  await showEditLedgerEntryDialog(context, item);
                              if (ok) await _loadLedger();
                            },
                            onOwnerApprove: () async {
                              if (b.billRef.isNotEmpty) {
                                await provider.approveBill(b.billRef);
                              } else {
                                await provider.approveEntry(b.items.first.id);
                              }
                              await _loadLedger();
                            },
                            onOwnerReject: () async {
                              if (b.billRef.isNotEmpty) {
                                await provider.rejectBill(b.billRef);
                              } else {
                                await provider.deleteLedgerEntry(b.items.first.id);
                              }
                              await _loadLedger();
                            },
                          );
                        },
                      ),
          ),
        ],
      ),
    );
  }
}
