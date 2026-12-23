import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../models/store_models.dart';
import '../state/store_provider.dart';
import '../widgets/add_customer_dialog.dart';
import '../widgets/cart_dock.dart';
import '../widgets/product_visual.dart';
import '../widgets/qty_popup_dialog.dart';
import 'customer_ledger_screen.dart';

class QuickBakiScreen extends StatefulWidget {
  const QuickBakiScreen({super.key});

  @override
  State<QuickBakiScreen> createState() => _QuickBakiScreenState();
}

class _QuickBakiScreenState extends State<QuickBakiScreen> {
  String _selectedCategory = 'সব';
  String _selectedSubcategory = 'সব';
  String _searchQuery = '';
  String _custFilter = '';
  final _searchCtrl = TextEditingController();

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _tapProduct(StoreProvider provider, Product product) async {
    if (provider.selectedCustomer == null) {
      if (provider.customers.isEmpty) {
        final created = await showAddCustomerDialog(context);
        if (created == null) return;
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('আগে উপরে থেকে কাস্টমার বাছাই করুন'),
          ),
        );
        return;
      }
    }

    if (!mounted) return;
    final qty = await showProductQtyPopup(
      context,
      product: product,
      themeChoice: provider.themeChoice,
    );
    if (qty == null || qty <= 0) return;

    HapticFeedback.lightImpact();
    provider.addToCart(product, qty);
    if (!mounted) return;
    final qtyStr =
        qty == qty.roundToDouble() ? qty.toInt().toString() : qty.toString();
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        duration: const Duration(seconds: 2),
        content: Text('${product.name} × $qtyStr বিলের তালিকায় যোগ হয়েছে'),
      ),
    );
  }

  Future<void> _showCustomBakiDialog(StoreProvider provider) async {
    final customer = provider.selectedCustomer;
    if (customer == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('আগে কাস্টমার বাছাই করুন')),
      );
      return;
    }
    final nameCtrl = TextEditingController();
    final amountCtrl = TextEditingController();

    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('${customer.name} — কাস্টম বাকি'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: nameCtrl,
              autofocus: true,
              decoration: const InputDecoration(
                labelText: 'কী নিয়েছে?',
                hintText: 'যেমন: নাস্তা / অন্যান্য',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: amountCtrl,
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              decoration: const InputDecoration(
                labelText: 'টাকার পরিমাণ (৳)',
                border: OutlineInputBorder(),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('বাতিল'),
          ),
          FilledButton(
            onPressed: () async {
              final amount = double.tryParse(amountCtrl.text.trim());
              if (nameCtrl.text.trim().isEmpty ||
                  amount == null ||
                  amount <= 0) {
                return;
              }
              Navigator.pop(ctx);
              await provider.addCustomBaki(
                customer: customer,
                productName: nameCtrl.text,
                amount: amount,
              );
            },
            child: const Text('বিল যোগ করুন'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<StoreProvider>();
    final themeChoice = provider.themeChoice;
    final categories = provider.categories;
    if (!categories.contains(_selectedCategory)) {
      _selectedCategory = 'সব';
    }
    final subcategories = provider.subcategoriesFor(_selectedCategory);
    if (!subcategories.contains(_selectedSubcategory)) {
      _selectedSubcategory = 'সব';
    }

    final visibleProducts = provider.products.where((p) {
      if (!p.isActive) return false;
      if (_selectedCategory != 'সব' && p.category != _selectedCategory) {
        return false;
      }
      if (_selectedSubcategory != 'সব' &&
          p.subcategory != _selectedSubcategory) {
        return false;
      }
      if (_searchQuery.isNotEmpty) {
        final q = _searchQuery.toLowerCase();
        return p.name.toLowerCase().contains(q) ||
            p.category.toLowerCase().contains(q) ||
            p.subcategory.toLowerCase().contains(q);
      }
      return true;
    }).toList();

    final filteredCustomers = provider.customers.where((c) {
      if (_custFilter.isEmpty) return true;
      return c.name.toLowerCase().contains(_custFilter.toLowerCase()) ||
          c.phone.contains(_custFilter);
    }).toList();

    final selected = provider.selectedCustomer;
    final topIds = selected?.topProductIds ?? const <int>[];
    final sortedProducts = sortProductsForCustomer(visibleProducts, topIds);
    final topSet = topIds.take(4).toSet();

    return Scaffold(
      appBar: AppBar(
        title: Text(provider.user?.storeName ?? 'বিল্লাল স্টোর'),
        actions: [
          TextButton.icon(
            onPressed: () => _showCustomBakiDialog(provider),
            icon: const Icon(Icons.edit_note, color: Colors.white),
            label: const Text(
              'কাস্টম',
              style: TextStyle(color: Colors.white),
            ),
          ),
          IconButton(
            tooltip: 'রিফ্রেশ',
            icon: const Icon(Icons.refresh),
            onPressed: () => provider.refreshAll(),
          ),
        ],
      ),
      body: Column(
        children: [
          // Upgraded Customer Selector Card
          Container(
            margin: const EdgeInsets.fromLTRB(12, 8, 12, 6),
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: selected != null
                    ? themeChoice.primary
                    : Colors.orange.shade400,
                width: 1.5,
              ),
              boxShadow: const [
                BoxShadow(
                  color: Colors.black12,
                  blurRadius: 6,
                  offset: Offset(0, 2),
                ),
              ],
            ),
            child: Column(
              children: [
                Row(
                  children: [
                    CircleAvatar(
                      backgroundColor: selected != null
                          ? themeChoice.primary
                          : Colors.orange.shade700,
                      child: Text(
                        selected != null && selected.name.isNotEmpty
                            ? selected.name[0]
                            : '?',
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: selected == null
                          ? const Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'কাস্টমার বাছাই করুন',
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 15,
                                  ),
                                ),
                                Text(
                                  'নিচের কার্ডে চাপুন বা নতুন যোগ করুন',
                                  style: TextStyle(fontSize: 11.5),
                                ),
                              ],
                            )
                          : InkWell(
                              onTap: () {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) => CustomerLedgerScreen(
                                      customerId: selected.id,
                                    ),
                                  ),
                                );
                              },
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Flexible(
                                        child: Text(
                                          selected.name,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(
                                            fontWeight: FontWeight.bold,
                                            fontSize: 15.5,
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 6),
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 6,
                                          vertical: 1,
                                        ),
                                        decoration: BoxDecoration(
                                          color: Colors.grey.shade100,
                                          borderRadius:
                                              BorderRadius.circular(6),
                                        ),
                                        child: Text(
                                          selected.preferredChannel ==
                                                  'telegram'
                                              ? 'Telegram'
                                              : 'WhatsApp',
                                          style: const TextStyle(fontSize: 10),
                                        ),
                                      ),
                                    ],
                                  ),
                                  Text(
                                    'নিশ্চিত: ${formatTaka(selected.dueAmount)}'
                                    '${selected.pendingAmount > 0 ? ' • পেন্ডিং: ${formatTaka(selected.pendingAmount)}' : ''}',
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w700,
                                      color: selected.dueAmount > 0
                                          ? Colors.red.shade700
                                          : themeChoice.dark,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                    ),
                    if (selected != null)
                      FilledButton.tonal(
                        onPressed: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) =>
                                  CustomerLedgerScreen(customerId: selected.id),
                            ),
                          );
                        },
                        child: const Text('খাতা'),
                      ),
                  ],
                ),
                const SizedBox(height: 8),
                TextField(
                  decoration: InputDecoration(
                    hintText: 'কাস্টমার নাম/নম্বর দিয়ে ফিল্টার...',
                    prefixIcon: const Icon(Icons.search, size: 18),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                    isDense: true,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 8,
                    ),
                  ),
                  onChanged: (v) => setState(() => _custFilter = v.trim()),
                ),
                const SizedBox(height: 8),
                SizedBox(
                  height: 46,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: filteredCustomers.length + 1,
                    separatorBuilder: (_, __) => const SizedBox(width: 6),
                    itemBuilder: (_, i) {
                      if (i == filteredCustomers.length) {
                        return OutlinedButton.icon(
                          onPressed: () => showAddCustomerDialog(context),
                          icon: const Icon(Icons.person_add, size: 16),
                          label: const Text('+ নতুন'),
                          style: OutlinedButton.styleFrom(
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                        );
                      }
                      final c = filteredCustomers[i];
                      final isSel = selected?.id == c.id;
                      return InkWell(
                        onTap: () => provider.selectCustomer(c),
                        borderRadius: BorderRadius.circular(12),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: isSel
                                ? themeChoice.primary
                                : const Color(0xFFF8FAFC),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: isSel
                                  ? themeChoice.primary
                                  : Colors.grey.shade300,
                            ),
                          ),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                c.name,
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 12.5,
                                  color: isSel ? Colors.white : Colors.black87,
                                ),
                              ),
                              Text(
                                '${formatTaka(c.dueAmount)}${c.pendingAmount > 0 ? ' (+${formatTaka(c.pendingAmount)})' : ''}',
                                style: TextStyle(
                                  fontSize: 10.5,
                                  color: isSel
                                      ? Colors.white70
                                      : Colors.black54,
                                ),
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
          ),

          // Product Search Box
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
            child: TextField(
              controller: _searchCtrl,
              decoration: InputDecoration(
                hintText: 'পণ্য খুঁজুন (দুধ চা, বেনসন, পান, টোস্ট)...',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: _searchQuery.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear),
                        onPressed: () {
                          _searchCtrl.clear();
                          setState(() => _searchQuery = '');
                        },
                      )
                    : null,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                isDense: true,
              ),
              onChanged: (v) => setState(() => _searchQuery = v.trim()),
            ),
          ),

          // Category Tabs
          SizedBox(
            height: 42,
            child: ListView.separated(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              scrollDirection: Axis.horizontal,
              itemCount: categories.length,
              separatorBuilder: (_, __) => const SizedBox(width: 8),
              itemBuilder: (_, i) {
                final cat = categories[i];
                final isSelected = cat == _selectedCategory;
                return ChoiceChip(
                  label: Text(cat),
                  selected: isSelected,
                  onSelected: (_) => setState(() {
                    _selectedCategory = cat;
                    _selectedSubcategory = 'সব';
                  }),
                );
              },
            ),
          ),

          // Subcategory Pills
          if (subcategories.isNotEmpty)
            SizedBox(
              height: 38,
              child: ListView.separated(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                scrollDirection: Axis.horizontal,
                itemCount: subcategories.length,
                separatorBuilder: (_, __) => const SizedBox(width: 6),
                itemBuilder: (_, i) {
                  final sub = subcategories[i];
                  final isSelected = sub == _selectedSubcategory;
                  return FilterChip(
                    label: Text(sub, style: const TextStyle(fontSize: 12)),
                    selected: isSelected,
                    onSelected: (_) =>
                        setState(() => _selectedSubcategory = sub),
                  );
                },
              ),
            ),

          const SizedBox(height: 4),

          // Product Tap Grid
          Expanded(
            child: visibleProducts.isEmpty
                ? const Center(child: Text('কোনো পণ্য পাওয়া যায়নি'))
                : GridView.builder(
                    padding: const EdgeInsets.fromLTRB(12, 4, 12, 16),
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 2,
                      childAspectRatio: 1.05,
                      crossAxisSpacing: 10,
                      mainAxisSpacing: 10,
                    ),
                    itemCount: sortedProducts.length,
                    itemBuilder: (_, i) {
                      final p = sortedProducts[i];
                      final isFav = topSet.contains(p.id);
                      return Material(
                        color: isFav ? const Color(0xFFFFFDF7) : Colors.white,
                        elevation: 1.5,
                        borderRadius: BorderRadius.circular(16),
                        child: InkWell(
                          borderRadius: BorderRadius.circular(16),
                          onTap: () => _tapProduct(provider, p),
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
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 6,
                                        vertical: 2,
                                      ),
                                      decoration: BoxDecoration(
                                        color: isFav
                                            ? Colors.amber.shade100
                                            : Colors.grey.shade100,
                                        borderRadius: BorderRadius.circular(6),
                                      ),
                                      child: Text(
                                        isFav ? '★ বেশি নেয়' : p.subcategory,
                                        style: TextStyle(
                                          fontSize: 10,
                                          fontWeight: FontWeight.w700,
                                          color: isFav
                                              ? Colors.amber.shade900
                                              : Colors.black87,
                                        ),
                                      ),
                                    ),
                                    Text(
                                      p.unit,
                                      style: const TextStyle(
                                        fontSize: 10.5,
                                        color: Colors.black54,
                                      ),
                                    ),
                                  ],
                                ),
                                ProductVisual(product: p, size: 62),
                                Text(
                                  p.name,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  textAlign: TextAlign.center,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 13.5,
                                  ),
                                ),
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text(
                                      formatTaka(p.price),
                                      style: TextStyle(
                                        fontWeight: FontWeight.bold,
                                        fontSize: 14,
                                        color: themeChoice.primary,
                                      ),
                                    ),
                                    Icon(
                                      Icons.add_circle,
                                      size: 20,
                                      color: themeChoice.primary,
                                    ),
                                  ],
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
    );
  }
}
