import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/store_models.dart';
import '../services/reminder_launcher.dart';
import '../state/store_provider.dart';
import '../widgets/add_customer_dialog.dart';
import 'customer_ledger_screen.dart';

class CustomersScreen extends StatefulWidget {
  final VoidCallback onJumpToQuickBaki;

  const CustomersScreen({super.key, required this.onJumpToQuickBaki});

  @override
  State<CustomersScreen> createState() => _CustomersScreenState();
}

class _CustomersScreenState extends State<CustomersScreen> {
  String _search = '';
  bool _dueOnly = false;

  Future<void> _sendQuickReminder({
    required Customer customer,
    required String storeName,
    required String channel,
  }) async {
    final msg = ReminderLauncher.buildReminderMessage(
      storeName: storeName,
      customer: customer,
    );
    final ok = channel == 'telegram'
        ? await ReminderLauncher.sendTelegram(customer: customer, message: msg)
        : await ReminderLauncher.sendWhatsApp(customer: customer, message: msg);
    if (!ok && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            channel == 'telegram'
                ? 'Telegram খোলা যায়নি'
                : 'WhatsApp খোলা যায়নি',
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<StoreProvider>();
    final storeName = provider.user?.storeName ?? 'বিল্লাল স্টোর';

    final filtered = provider.customers.where((c) {
      if (_dueOnly && c.dueAmount <= 0 && c.pendingAmount <= 0) return false;
      if (_search.isNotEmpty) {
        final q = _search.toLowerCase();
        return c.name.toLowerCase().contains(q) || c.phone.contains(q);
      }
      return true;
    }).toList();

    return Scaffold(
      appBar: AppBar(
        title: const Text('কাস্টমার তালিকা'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () => provider.refreshAll(),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => showAddCustomerDialog(context),
        icon: const Icon(Icons.person_add),
        label: const Text('নতুন কাস্টমার'),
      ),
      body: Column(
        children: [
          Container(
            margin: const EdgeInsets.fromLTRB(12, 8, 12, 6),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  provider.themeChoice.primary,
                  provider.themeChoice.dark,
                ],
              ),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'নিশ্চিত পাওনা বাকি',
                      style: TextStyle(color: Colors.white70, fontSize: 12),
                    ),
                    Text(
                      formatTaka(provider.summary?.totalDue ?? 0),
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      'পেন্ডিং: ${formatTaka(provider.summary?.pendingTotal ?? 0)}',
                      style: const TextStyle(
                        color: Colors.amberAccent,
                        fontSize: 13,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Text(
                      'মোট কাস্টমার: ${provider.customers.length} জন',
                      style: const TextStyle(
                        color: Colors.white70,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),

          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    decoration: InputDecoration(
                      hintText: 'নাম বা নম্বর খুঁজুন...',
                      prefixIcon: const Icon(Icons.search),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      isDense: true,
                    ),
                    onChanged: (v) => setState(() => _search = v.trim()),
                  ),
                ),
                const SizedBox(width: 8),
                FilterChip(
                  label: const Text('বাকি আছে'),
                  selected: _dueOnly,
                  onSelected: (v) => setState(() => _dueOnly = v),
                ),
              ],
            ),
          ),

          Expanded(
            child: filtered.isEmpty
                ? const Center(
                    child: Text(
                      'কোনো কাস্টমার নেই। নিচে "+ নতুন কাস্টমার" বোতামে চাপুন।',
                      textAlign: TextAlign.center,
                    ),
                  )
                : ListView.builder(
                    padding: const EdgeInsets.fromLTRB(12, 4, 12, 84),
                    itemCount: filtered.length,
                    itemBuilder: (_, i) {
                      final c = filtered[i];
                      return Card(
                        margin: const EdgeInsets.only(bottom: 8),
                        child: Padding(
                          padding: const EdgeInsets.all(10),
                          child: Column(
                            children: [
                              ListTile(
                                contentPadding: EdgeInsets.zero,
                                leading: CircleAvatar(
                                  backgroundColor: c.dueAmount > 0
                                      ? Colors.red.shade50
                                      : Colors.green.shade50,
                                  child: Text(
                                    c.name.isNotEmpty ? c.name[0] : 'ক',
                                    style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                      color: c.dueAmount > 0
                                          ? Colors.red.shade700
                                          : Colors.green.shade700,
                                    ),
                                  ),
                                ),
                                title: Row(
                                  children: [
                                    Flexible(
                                      child: Text(
                                        c.name,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                          fontWeight: FontWeight.bold,
                                          fontSize: 16,
                                        ),
                                      ),
                                    ),
                                    if (c.pinCode.isNotEmpty) ...[
                                      const SizedBox(width: 6),
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 6,
                                          vertical: 2,
                                        ),
                                        decoration: BoxDecoration(
                                          color: Colors.grey.shade100,
                                          borderRadius:
                                              BorderRadius.circular(6),
                                        ),
                                        child: Text(
                                          'PIN: ${c.pinCode}',
                                          style: const TextStyle(fontSize: 10),
                                        ),
                                      ),
                                    ],
                                  ],
                                ),
                                subtitle: Text(c.phone),
                                trailing: Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  crossAxisAlignment: CrossAxisAlignment.end,
                                  children: [
                                    Text(
                                      formatTaka(c.dueAmount),
                                      style: TextStyle(
                                        fontWeight: FontWeight.bold,
                                        fontSize: 15.5,
                                        color: c.dueAmount > 0
                                            ? Colors.red.shade700
                                            : Colors.green.shade700,
                                      ),
                                    ),
                                    Text(
                                      c.pendingAmount > 0
                                          ? 'পেন্ডিং: ${formatTaka(c.pendingAmount)}'
                                          : 'নিশ্চিত',
                                      style: TextStyle(
                                        fontSize: 11,
                                        color: c.pendingAmount > 0
                                            ? Colors.orange.shade800
                                            : Colors.black54,
                                      ),
                                    ),
                                  ],
                                ),
                                onTap: () {
                                  Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (_) => CustomerLedgerScreen(
                                        customerId: c.id,
                                      ),
                                    ),
                                  );
                                },
                              ),
                              const Divider(height: 8),
                              Row(
                                children: [
                                  TextButton.icon(
                                    onPressed: () => _sendQuickReminder(
                                      customer: c,
                                      storeName: storeName,
                                      channel: 'whatsapp',
                                    ),
                                    icon: const Icon(
                                      Icons.chat,
                                      size: 17,
                                      color: Colors.green,
                                    ),
                                    label: const Text('WhatsApp'),
                                  ),
                                  TextButton.icon(
                                    onPressed: () => _sendQuickReminder(
                                      customer: c,
                                      storeName: storeName,
                                      channel: 'telegram',
                                    ),
                                    icon: const Icon(
                                      Icons.send,
                                      size: 17,
                                      color: Colors.lightBlue,
                                    ),
                                    label: const Text('Telegram'),
                                  ),
                                  const Spacer(),
                                  FilledButton.tonalIcon(
                                    onPressed: () {
                                      provider.selectCustomer(c);
                                      widget.onJumpToQuickBaki();
                                    },
                                    icon: const Icon(Icons.add_shopping_cart,
                                        size: 17),
                                    label: const Text('বাকি তুলুন'),
                                  ),
                                ],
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
