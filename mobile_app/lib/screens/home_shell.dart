import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../state/store_provider.dart';
import 'customers_screen.dart';
import 'products_screen.dart';
import 'quick_baki_screen.dart';
import 'settings_screen.dart';

class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _index = 0;

  @override
  Widget build(BuildContext context) {
    final pendingCount = context.watch<StoreProvider>().pendingApprovals.length;
    final pages = [
      const QuickBakiScreen(),
      CustomersScreen(onJumpToQuickBaki: () => setState(() => _index = 0)),
      const ProductsScreen(),
      const SettingsScreen(),
    ];

    return Scaffold(
      body: IndexedStack(index: _index, children: pages),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (idx) => setState(() => _index = idx),
        destinations: [
          const NavigationDestination(
            icon: Icon(Icons.touch_app_outlined),
            selectedIcon: Icon(Icons.touch_app),
            label: 'বাকি দিন',
          ),
          const NavigationDestination(
            icon: Icon(Icons.people_outline),
            selectedIcon: Icon(Icons.people),
            label: 'কাস্টমার',
          ),
          const NavigationDestination(
            icon: Icon(Icons.inventory_2_outlined),
            selectedIcon: Icon(Icons.inventory_2),
            label: 'পণ্য তালিকা',
          ),
          NavigationDestination(
            icon: Badge(
              isLabelVisible: pendingCount > 0,
              label: Text('$pendingCount'),
              child: const Icon(Icons.analytics_outlined),
            ),
            selectedIcon: const Icon(Icons.analytics),
            label: 'হিসাব',
          ),
        ],
      ),
    );
  }
}
