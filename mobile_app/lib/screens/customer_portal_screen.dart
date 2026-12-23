import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/store_models.dart';
import '../state/store_provider.dart';
import '../widgets/bill_card.dart';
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

  Future<void> _showRequestEditDialog(
    StoreProvider provider,
    BillGroup bill,
  ) async {
    final noteCtrl = TextEditingController();
    final send = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('দোকানদারকে সংশোধনের অনুরোধ'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'কী ভুল হয়েছে লিখুন — দোকানদার দেখে বিলটি এডিট করে দেবে:',
              style: TextStyle(fontSize: 13),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: noteCtrl,
              autofocus: true,
              decoration: const InputDecoration(
                hintText: 'যেমন: দুধ চা ২ কাপ না ১ কাপ হবে',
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
            child: const Text('অনুরোধ পাঠান'),
          ),
        ],
      ),
    );
    if (send == true) {
      await provider.customerRequestBillEdit(
        billRef: bill.billRef.isNotEmpty ? bill.billRef : null,
        entryId: bill.billRef.isEmpty ? bill.items.first.id : null,
        note: noteCtrl.text,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('সংশোধনের অনুরোধ দোকানদারের কাছে পাঠানো হয়েছে'),
        ),
      );
    }
  }

  Future<void> _showSubmitPaymentDialog(
    StoreProvider provider,
    Customer customer,
  ) async {
    final amountCtrl = TextEditingController(
      text: customer.dueAmount > 0 ? customer.dueAmount.toInt().toString() : '',
    );
    final noteCtrl = TextEditingController();
    String selectedMethod = 'নগদ';
    const methods = ['নগদ', 'বিকাশ', 'নগদ অ্যাপ', 'রকেট'];

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: const Text('বিল জমা দিন'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'জমা পাঠালে এটি পেন্ডিং থাকবে — দোকানদার অনুমোদন করলেই মোট বাকি থেকে কমবে।',
                  style: TextStyle(fontSize: 12.5, color: Colors.black54),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: amountCtrl,
                  autofocus: true,
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  decoration: const InputDecoration(
                    labelText: 'টাকার পরিমাণ (৳)',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 10),
                const Text(
                  'মাধ্যম',
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: methods.map((m) {
                    return ChoiceChip(
                      label: Text(m),
                      selected: selectedMethod == m,
                      onSelected: (_) =>
                          setDialogState(() => selectedMethod = m),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: noteCtrl,
                  decoration: const InputDecoration(
                    labelText: 'নোট / ট্রানজেকশন (ঐচ্ছিক)',
                    border: OutlineInputBorder(),
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('বাতিল'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('জমা পাঠান'),
            ),
          ],
        ),
      ),
    );

    if (confirmed != true) return;
    final amount = double.tryParse(amountCtrl.text.trim());
    if (amount == null || amount <= 0) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('সঠিক টাকার পরিমাণ লিখুন')),
      );
      return;
    }

    try {
      await provider.customerSubmitPayment(
        amount: amount,
        method: selectedMethod,
        note: noteCtrl.text,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            '${formatTaka(amount)} জমার অনুরোধ পাঠানো হয়েছে (দোকানদার অনুমোদন বাকি)',
          ),
        ),
      );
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
    final customer = provider.portalCustomer;
    final themeChoice = provider.themeChoice;

    if (customer == null) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    final allBills = groupEntriesIntoBills(provider.portalEntries);
    final needsOkBills =
        allBills.where((b) => b.status == 'pending_customer').toList();

    final categories = provider.categories;
    final filteredProducts = provider.products.where((p) {
      if (_selectedCat != 'সব' && p.category != _selectedCat) return false;
      if (_search.isNotEmpty &&
          !p.name.toLowerCase().contains(_search.toLowerCase())) {
        return false;
      }
      return true;
    }).toList();
    final topIds = customer.topProductIds;
    final shopProducts = sortProductsForCustomer(filteredProducts, topIds);
    final topSet = topIds.take(4).toSet();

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
              isLabelVisible: needsOkBills.isNotEmpty,
              label: Text('${needsOkBills.length}'),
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
          // Tab 0: Customer Ledger (Grouped Bills)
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
                      'মোট বাকি: ${formatTaka(customer.dueAmount)}',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 23,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'এর মধ্যে পেন্ডিং: ${formatTaka(customer.pendingAmount)} • মোট জমা: ${formatTaka(customer.totalPaid)}${customer.pendingPaymentAmount > 0 ? ' • জমা পেন্ডিং: ${formatTaka(customer.pendingPaymentAmount)}' : ''}',
                      style: const TextStyle(color: Colors.white),
                    ),
                    const SizedBox(height: 10),
                    FilledButton.tonalIcon(
                      style: FilledButton.styleFrom(
                        backgroundColor: Colors.white,
                        foregroundColor: themeChoice.dark,
                      ),
                      onPressed: () =>
                          _showSubmitPaymentDialog(provider, customer),
                      icon: const Icon(Icons.payments_outlined),
                      label: const Text(
                        'বিল জমা দিন',
                        style: TextStyle(fontWeight: FontWeight.bold),
                      ),
                    ),
                  ],
                ),
              ),
              if (needsOkBills.isNotEmpty) ...[
                const SizedBox(height: 12),
                const Text(
                  'দোকানদারের পাঠানো বিল (চেক করে নিশ্চিত করুন)',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                ),
                const SizedBox(height: 6),
                ...needsOkBills.map(
                  (b) => BillGroupCard(
                    bill: b,
                    isOwnerView: false,
                    onCustomerConfirm: () {
                      if (b.billRef.isNotEmpty) {
                        provider.customerConfirmBill(b.billRef);
                      } else {
                        provider.customerConfirmEntry(b.items.first.id);
                      }
                    },
                    onCustomerRequestEdit: () =>
                        _showRequestEditDialog(provider, b),
                  ),
                ),
              ],
              const SizedBox(height: 12),
              const Text(
                'আপনার সম্পূর্ণ হিসাব (বিল অনুযায়ী)',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
              ),
              const SizedBox(height: 6),
              if (allBills.isEmpty)
                const Center(
                  child: Padding(
                    padding: EdgeInsets.all(24),
                    child: Text('এখনও কোনো হিসাব নেই'),
                  ),
                )
              else
                ...allBills.map(
                  (b) => BillGroupCard(
                    bill: b,
                    isOwnerView: false,
                    onCustomerConfirm: () {
                      if (b.billRef.isNotEmpty) {
                        provider.customerConfirmBill(b.billRef);
                      } else {
                        provider.customerConfirmEntry(b.items.first.id);
                      }
                    },
                    onCustomerRequestEdit: () =>
                        _showRequestEditDialog(provider, b),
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
                    final isFav = topSet.contains(p.id);
                    return Material(
                      color: isFav ? const Color(0xFFFFFDF7) : Colors.white,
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
                        child: Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(
                              color: isFav
                                  ? Colors.amber.shade400
                                  : Colors.grey.shade200,
                            ),
                          ),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                isFav ? '★ বেশি নেন' : p.subcategory,
                                style: TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.bold,
                                  color: isFav
                                      ? Colors.amber.shade900
                                      : Colors.black54,
                                ),
                              ),
                              ProductVisual(product: p, size: 60),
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
