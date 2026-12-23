import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/store_models.dart';
import '../state/store_provider.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  late TextEditingController _nameCtrl;
  late TextEditingController _storeCtrl;
  late TextEditingController _serverCtrl;

  @override
  void initState() {
    super.initState();
    final provider = context.read<StoreProvider>();
    _nameCtrl = TextEditingController(text: provider.user?.name ?? 'বিল্লাল');
    _storeCtrl = TextEditingController(
      text: provider.user?.storeName ?? 'বিল্লাল স্টোর',
    );
    _serverCtrl = TextEditingController(text: provider.serverUrl);
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _storeCtrl.dispose();
    _serverCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<StoreProvider>();
    final summary = provider.summary;

    return Scaffold(
      appBar: AppBar(title: const Text('দৈনিক হিসাব ও সেটিংস')),
      body: ListView(
        padding: const EdgeInsets.all(14),
        children: [
          // Summary Tiles
          Row(
            children: [
              Expanded(
                child: _StatCard(
                  title: 'মোট পাওনা বাকি',
                  value: formatTaka(summary?.totalDue ?? 0),
                  color: Colors.red.shade700,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _StatCard(
                  title: 'আজকের বাকি',
                  value: formatTaka(summary?.todayBaki ?? 0),
                  color: Colors.orange.shade800,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: _StatCard(
                  title: 'আজকের আদায়',
                  value: formatTaka(summary?.todayPaid ?? 0),
                  color: Colors.green.shade700,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _StatCard(
                  title: 'মোট পণ্য',
                  value: '${summary?.totalProducts ?? provider.products.length} টি',
                  color: provider.themeChoice.primary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),

          // Theme Color Picker Card
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'অ্যাপের কালার পরিবর্তন',
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    'পছন্দের রঙ বাছাই করুন:',
                    style: TextStyle(fontSize: 12, color: Colors.black54),
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 12,
                    runSpacing: 8,
                    children: appThemeChoices.map((choice) {
                      final active = choice.id == provider.themeId;
                      return GestureDetector(
                        onTap: () => provider.setThemeId(choice.id),
                        child: Container(
                          width: 38,
                          height: 38,
                          decoration: BoxDecoration(
                            color: choice.primary,
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: active ? Colors.black : Colors.white,
                              width: active ? 3 : 2,
                            ),
                            boxShadow: const [
                              BoxShadow(
                                color: Colors.black12,
                                blurRadius: 4,
                              ),
                            ],
                          ),
                          child: active
                              ? const Icon(
                                  Icons.check,
                                  color: Colors.white,
                                  size: 20,
                                )
                              : null,
                        ),
                      );
                    }).toList(),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),

          // Store Profile Card
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'দোকানের তথ্য (${provider.user?.phone ?? ''})',
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _storeCtrl,
                    decoration: const InputDecoration(
                      labelText: 'দোকানের নাম',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: _nameCtrl,
                    decoration: const InputDecoration(
                      labelText: 'দোকানদারের নাম',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 10),
                  FilledButton(
                    onPressed: () async {
                      await provider.updateStoreProfile(
                        name: _nameCtrl.text,
                        storeName: _storeCtrl.text,
                      );
                      if (!context.mounted) return;
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('তথ্য আপডেট হয়েছে')),
                      );
                    },
                    child: const Text('তথ্য সেভ করুন'),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),

          // Server & Storage Mode
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text(
                    'ডাটাবেস ও সার্ভার সেটিংস',
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                  ),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('অফলাইন / লোকাল মোড'),
                    subtitle: Text(
                      provider.offlineMode
                          ? 'তথ্য শুধু এই ফোনে সংরক্ষণ হচ্ছে'
                          : 'তথ্য ক্লাউড সার্ভারে সংরক্ষণ হচ্ছে',
                    ),
                    value: provider.offlineMode,
                    onChanged: (val) => provider.updateServerSettings(
                      url: _serverCtrl.text,
                      offline: val,
                    ),
                  ),
                  TextField(
                    controller: _serverCtrl,
                    enabled: !provider.offlineMode,
                    decoration: const InputDecoration(
                      labelText: 'ক্লাউড সার্ভার URL',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 10),
                  OutlinedButton(
                    onPressed: () async {
                      await provider.updateServerSettings(
                        url: _serverCtrl.text,
                        offline: provider.offlineMode,
                      );
                      await provider.refreshAll();
                    },
                    child: const Text('সার্ভার সেভ ও সিঙ্ক করুন'),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),

          OutlinedButton.icon(
            onPressed: () => provider.logout(),
            icon: const Icon(Icons.logout, color: Colors.red),
            label: const Text(
              'লগআউট করুন',
              style: TextStyle(color: Colors.red),
            ),
          ),
        ],
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  final String title;
  final String value;
  final Color color;

  const _StatCard({
    required this.title,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: color.withOpacity(0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: const TextStyle(fontSize: 12)),
          const SizedBox(height: 4),
          Text(
            value,
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}
