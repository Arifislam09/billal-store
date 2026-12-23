import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/store_models.dart';
import '../services/reminder_launcher.dart';
import '../state/store_provider.dart';

Future<Customer?> showAddCustomerDialog(BuildContext context) async {
  final nameCtrl = TextEditingController();
  final phoneCtrl = TextEditingController();
  final tgCtrl = TextEditingController();
  final addressCtrl = TextEditingController();
  String channel = 'whatsapp';
  bool saving = false;

  final created = await showDialog<Customer>(
    context: context,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setState) => AlertDialog(
        title: const Text('নতুন কাস্টমার যোগ করুন'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: nameCtrl,
                autofocus: true,
                decoration: const InputDecoration(
                  labelText: 'কাস্টমারের নাম *',
                  hintText: 'যেমন: করিম মিয়া',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: phoneCtrl,
                keyboardType: TextInputType.phone,
                decoration: const InputDecoration(
                  labelText: 'WhatsApp / Telegram নম্বর *',
                  hintText: '017XXXXXXXX',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 10),
              DropdownButtonFormField<String>(
                value: channel,
                decoration: const InputDecoration(
                  labelText: 'মেসেজ পাঠানোর মাধ্যম',
                  border: OutlineInputBorder(),
                ),
                items: const [
                  DropdownMenuItem(
                    value: 'whatsapp',
                    child: Text('WhatsApp'),
                  ),
                  DropdownMenuItem(
                    value: 'telegram',
                    child: Text('Telegram'),
                  ),
                ],
                onChanged: (v) {
                  if (v != null) setState(() => channel = v);
                },
              ),
              const SizedBox(height: 10),
              TextField(
                controller: tgCtrl,
                decoration: const InputDecoration(
                  labelText: 'Telegram ইউজারনেম (ঐচ্ছিক)',
                  hintText: '@username',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: addressCtrl,
                decoration: const InputDecoration(
                  labelText: 'ঠিকানা / পরিচয় (ঐচ্ছিক)',
                  border: OutlineInputBorder(),
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: saving ? null : () => Navigator.pop(ctx),
            child: const Text('বাতিল'),
          ),
          FilledButton(
            onPressed: saving
                ? null
                : () async {
                    if (nameCtrl.text.trim().isEmpty ||
                        phoneCtrl.text.trim().isEmpty) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('নাম ও মোবাইল নম্বর দিন'),
                        ),
                      );
                      return;
                    }
                    setState(() => saving = true);
                    try {
                      final cust =
                          await context.read<StoreProvider>().createCustomer(
                                name: nameCtrl.text,
                                rawPhone: phoneCtrl.text,
                                telegram: tgCtrl.text,
                                preferredChannel: channel,
                                address: addressCtrl.text,
                              );
                      if (ctx.mounted) Navigator.pop(ctx, cust);
                    } catch (e) {
                      if (ctx.mounted) {
                        setState(() => saving = false);
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(e.toString()),
                            backgroundColor: Colors.red,
                          ),
                        );
                      }
                    }
                  },
            child: saving
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : const Text('সেভ ও PIN তৈরি'),
          ),
        ],
      ),
    ),
  );

  if (created != null && context.mounted) {
    await showCustomerPinInviteDialog(context, created);
  }
  return created;
}

Future<void> showCustomerPinInviteDialog(
  BuildContext context,
  Customer customer,
) async {
  final msg = customer.welcomeMessage.isNotEmpty
      ? customer.welcomeMessage
      : 'আসসালামু আলাইকুম ${customer.name}, বিল্লাল স্টোরে আপনার হিসাব খোলা হয়েছে।\n'
          'লগইন নম্বর: ${customer.phone}\n'
          'আপনার গোপন PIN: ${customer.pinCode}';

  await showDialog<void>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: const Text('কাস্টমারের PIN তৈরি হয়েছে!'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text('${customer.name} (${customer.phone})'),
          const SizedBox(height: 8),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Colors.blue.shade50,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.blue.shade300),
            ),
            child: Column(
              children: [
                Text(
                  'PIN: ${customer.pinCode}',
                  style: const TextStyle(
                    fontSize: 26,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 3,
                  ),
                ),
                const SizedBox(height: 4),
                const Text(
                  'এই নম্বর ও PIN দিয়ে সে একবার লগইন করলেই নিজের হিসাব দেখতে পারবে',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 12),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => ReminderLauncher.sendWhatsApp(
                    customer: customer,
                    message: msg,
                  ),
                  icon: const Icon(Icons.chat, color: Colors.green),
                  label: const Text('WhatsApp'),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => ReminderLauncher.sendTelegram(
                    customer: customer,
                    message: msg,
                  ),
                  icon: const Icon(Icons.send, color: Colors.lightBlue),
                  label: const Text('Telegram'),
                ),
              ),
            ],
          ),
        ],
      ),
      actions: [
        FilledButton(
          onPressed: () => Navigator.pop(ctx),
          child: const Text('ঠিক আছে'),
        ),
      ],
    ),
  );
}
