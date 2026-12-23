import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/store_models.dart';
import '../state/store_provider.dart';
import '../widgets/cart_dock.dart';
import '../widgets/product_visual.dart';
import '../widgets/qty_popup_dialog.dart';

class CustomerPortalScreen extends StatefulWidget {
  const CustomerPortalScreen({super.key});

  @override
  State<CustomerPortalScreen> createState() => _CustomerPortalScreenState();
}

class _CustomerPortalScreenState extends State<CustomerPortalScreen> {
  int _tab = 0;
  String _selectedCat = 'সব';
  String _search = '';

  String _statusText(LedgerEntry e) {
    if (e.isApproved) return 'নিশ্চিত';
    if (e.isPendingOwner) return 'পেন্ডিং (বিল্লালের অনুমোদন বাকি)';
    if (e.isPendingCustomer) return 'পেন্ডিং (আপনার OK বাকি)';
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
    final customer = provider.portalCustomer;
    final themeChoice = provider.themeChoice;

    if (customer == null) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    final needsOk =
        provider.portalEntries.where((e) => e.isPendingCustomer).toList();
    final categories = provider.categories;
    final shopProducts = provider.products.where((p) {
      if (_selectedCat != 'সব' && p.category != _selectedCat) return false;
      if (_search.isNotEmpty &&
          !p.name.toLowerCase().contains(_search.toLowerCase())) {
        return false;
      }
      return true;
    }).toList();

    return Scaffold(
      appBar: AppBar(
        title: Text(provider.portalStoreName),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () => provider.refreshCustomerPortal(),
          ),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tab,
        onDestinationSelected: (i) => setState(() => _tab = i),
        destinations: [
          NavigationDestination(
            icon: Badge(
              isLabelVisible: needsOk.isNotEmpty,
              label: Text('${needsOk.length}'),
              child: const Icon(Icons.receipt_long),
            ),
            label: 'আমার হিসাব',
          ),
          const NavigationDestination(
            icon: Icon(Icons.shopping_cart_outlined),
            label: 'বিল পাঠান',
          ),
          const NavigationDestination(
            icon: Icon(Icons.person_outline),
            label: 'প্রোফাইল',
          ),
        ],
      ),
      body: IndexedStack(
        index: _tab,
        children: [
          // Tab 0: Customer Ledger & Confirmations
          ListView(
            padding: const EdgeInsets.all(12),
            children: [
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [themeChoice.primary, themeChoice.dark],
                  ),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'স্বাগতম, ${customer.name}',
                      style: const TextStyle(color: Colors.white70),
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
                    const SizedBox(height: 6),
                    Text(
                      'পেন্ডিং: ${formatTaka(customer.pendingAmount)} • মোট জমা: ${formatTaka(customer.totalPaid)}',
                      style: const TextStyle(color: Colors.white),
                    ),
                  ],
                ),
              ),
              if (needsOk.isNotEmpty) ...[
                const SizedBox(height: 12),
                Card(
                  color: Colors.amber.shade50,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                    side: BorderSide(color: Colors.amber.shade400),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'দোকানদারের পাঠানো বিল (চেক করে OK দিন)',
                          style: TextStyle(fontWeight: FontWeight.bold),
                        ),
                        const SizedBox(height: 8),
                        ...needsOk.map(
                          (e) => Card(
                            child: Padding(
                              padding: const EdgeInsets.all(10),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    children: [
                                      Text(
                                        '${e.productName} × ${e.quantity}',
                                        style: const TextStyle(
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                      Text(
                                        formatTaka(e.totalAmount),
                                        style: const TextStyle(
                                          fontWeight: FontWeight.bold,
                                          color: Colors.red,
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 8),
                                  Row(
                                    children: [
                                      Expanded(
                                        child: FilledButton(
                                          onPressed: () => provider
                                              .customerConfirmEntry(e.id),
                                          style: FilledButton.styleFrom(
                                            backgroundColor: Colors.green,
                                          ),
                                          child: const Text('✓ OK (ঠিক আছে)'),
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      OutlinedButton(
                                        onPressed: () => provider
                                            .customerRejectEntry(e.id),
                                        child: const Text(
                                          'ভুল আছে',
                                          style: TextStyle(color: Colors.red),
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 12),
              const Text(
                'আপনার সম্পূর্ণ হিসাব',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
              ),
              const SizedBox(height: 6),
              ...provider.portalEntries.map(
                (e) => Card(
                  child: ListTile(
                    title: Text(
                      e.isPayment
                          ? 'টাকা জমা'
                          : '${e.productName} × ${e.quantity}',
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                    subtitle: Text(
                      _statusText(e),
                      style: TextStyle(
                        color: _statusColor(e),
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    trailing: Text(
                      '${e.isPayment ? '-' : '+'}${formatTaka(e.totalAmount)}',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 15,
                        color: e.isPayment
                            ? Colors.green.shade700
                            : Colors.red.shade700,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),

          // Tab 1: Self-Bill Builder
          Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 10, 12, 6),
                child: TextField(
                  decoration: InputDecoration(
                    hintText: 'পণ্য খুঁজুন...',
                    prefixIcon: const Icon(Icons.search),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    isDense: true,
                  ),
                  onChanged: (v) => setState(() => _search = v.trim()),
                ),
              ),
              SizedBox(
                height: 42,
                child: ListView.separated(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  scrollDirection: Axis.horizontal,
                  itemCount: categories.length,
                  separatorBuilder: (_, __) => const SizedBox(width: 8),
                  itemBuilder: (_, i) {
                    final c = categories[i];
                    return ChoiceChip(
                      label: Text(c),
                      selected: c == _selectedCat,
                      onSelected: (_) => setState(() => _selectedCat = c),
                    );
                  },
                ),
              ),
              Expanded(
                child: GridView.builder(
                  padding: const EdgeInsets.all(12),
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    childAspectRatio: 1.05,
                    crossAxisSpacing: 10,
                    mainAxisSpacing: 10,
                  ),
                  itemCount: shopProducts.length,
                  itemBuilder: (_, i) {
                    final p = shopProducts[i];
                    return Material(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      elevation: 1.5,
                      child: InkWell(
                        borderRadius: BorderRadius.circular(16),
                        onTap: () async {
                          final qty = await showProductQtyPopup(
                            context,
                            product: p,
                            themeChoice: themeChoice,
                          );
                          if (qty != null && qty > 0) {
                            provider.addToCart(p, qty);
                          }
                        },
                        child: Padding(
                          padding: const EdgeInsets.all(10),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                p.subcategory,
                                style: const TextStyle(
                                  fontSize: 10,
                                  color: Colors.black54,
                                ),
                              ),
                              ProductVisual(product: p, size: 54),
                              Text(
                                p.name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 13.5,
                                ),
                              ),
                              Text(
                                '${formatTaka(p.price)} / ${p.unit}',
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  color: themeChoice.primary,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
              const CartDock(),
            ],
          ),

          // Tab 2: Profile & Logout
          ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('নাম: ${customer.name}'),
                      const SizedBox(height: 6),
                      Text('মোবাইল: ${customer.phone}'),
                      const SizedBox(height: 6),
                      Text(
                        'দোকান: ${provider.portalStoreName} (${provider.portalStorePhone})',
                      ),
                      const SizedBox(height: 6),
                      Text('আপনার PIN: ${customer.pinCode}'),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 14),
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
        ],
      ),
    );
  }
}
