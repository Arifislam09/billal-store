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
    required bool viaWhatsApp,
  }) async {
    final msg = ReminderLauncher.buildReminderMessage(
      storeName: storeName,
      customer: customer,
    );
    final ok = viaWhatsApp
        ? await ReminderLauncher.sendWhatsApp(customer: customer, message: msg)
        : await ReminderLauncher.sendSms(customer: customer, message: msg);
    if (!ok && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            viaWhatsApp
                ? 'WhatsApp খোলা যায়নি'
                : 'SMS অ্যাপ খোলা যায়নি',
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
      if (_dueOnly && c.dueAmount <= 0) return false;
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
          // Summary Strip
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
                      'মোট পাওনা বাকি',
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
                      'বাকি আছে: ${provider.summary?.customersWithDue ?? 0} জন',
                      style: const TextStyle(color: Colors.white, fontSize: 13),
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

          // Search + Filter
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    decoration: InputDecoration(
                      hintText: 'নাম বা মোবাইল নম্বর খুঁজুন...',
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

          // Customer List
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
                                title: Text(
                                  c.name,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 16,
                                  ),
                                ),
                                subtitle: Text(
                                  c.address.isNotEmpty
                                      ? '${c.phone} • ${c.address}'
                                      : c.phone,
                                ),
                                trailing: Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  crossAxisAlignment: CrossAxisAlignment.end,
                                  children: [
                                    Text(
                                      formatTaka(c.dueAmount),
                                      style: TextStyle(
                                        fontWeight: FontWeight.bold,
                                        fontSize: 16,
                                        color: c.dueAmount > 0
                                            ? Colors.red.shade700
                                            : Colors.green.shade700,
                                      ),
                                    ),
                                    const Text(
                                      'বাকি',
                                      style: TextStyle(
                                        fontSize: 11,
                                        color: Colors.black54,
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
                                      viaWhatsApp: true,
                                    ),
                                    icon: const Icon(
                                      Icons.chat,
                                      size: 18,
                                      color: Colors.green,
                                    ),
                                    label: const Text('WhatsApp'),
                                  ),
                                  TextButton.icon(
                                    onPressed: () => _sendQuickReminder(
                                      customer: c,
                                      storeName: storeName,
                                      viaWhatsApp: false,
                                    ),
                                    icon: const Icon(
                                      Icons.sms,
                                      size: 18,
                                      color: Colors.blue,
                                    ),
                                    label: const Text('SMS'),
                                  ),
                                  const Spacer(),
                                  FilledButton.tonalIcon(
                                    onPressed: () {
                                      provider.selectCustomer(c);
                                      widget.onJumpToQuickBaki();
                                    },
                                    icon: const Icon(Icons.add_shopping_cart,
                                        size: 18),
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
