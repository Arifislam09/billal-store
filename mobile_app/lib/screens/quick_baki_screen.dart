import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../models/store_models.dart';
import '../state/store_provider.dart';
import '../widgets/add_customer_dialog.dart';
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
  final _searchCtrl = TextEditingController();

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickCustomerSheet(StoreProvider provider) async {
    String filter = '';
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) {
          final filtered = provider.customers.where((c) {
            if (filter.isEmpty) return true;
            return c.name.toLowerCase().contains(filter.toLowerCase()) ||
                c.phone.contains(filter);
          }).toList();

          return DraggableScrollableSheet(
            initialChildSize: 0.72,
            minChildSize: 0.45,
            maxChildSize: 0.92,
            expand: false,
            builder: (_, scrollCtrl) => Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  Row(
                    children: [
                      const Expanded(
                        child: Text(
                          'কাস্টমার বাছাই করুন',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      FilledButton.icon(
                        onPressed: () async {
                          Navigator.pop(ctx);
                          await showAddCustomerDialog(context);
                        },
                        icon: const Icon(Icons.person_add),
                        label: const Text('নতুন'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    decoration: const InputDecoration(
                      hintText: 'নাম বা নম্বর দিয়ে খুঁজুন...',
                      prefixIcon: Icon(Icons.search),
                      border: OutlineInputBorder(),
                      isDense: true,
                    ),
                    onChanged: (v) => setModalState(() => filter = v.trim()),
                  ),
                  const SizedBox(height: 10),
                  Expanded(
                    child: filtered.isEmpty
                        ? const Center(
                            child: Text(
                              'কোনো কাস্টমার পাওয়া যায়নি। নতুন যোগ করুন।',
                            ),
                          )
                        : ListView.separated(
                            controller: scrollCtrl,
                            itemCount: filtered.length,
                            separatorBuilder: (_, __) =>
                                const Divider(height: 1),
                            itemBuilder: (_, i) {
                              final c = filtered[i];
                              final selected =
                                  provider.selectedCustomer?.id == c.id;
                              return ListTile(
                                selected: selected,
                                leading: CircleAvatar(
                                  backgroundColor: selected
                                      ? const Color(0xFF0F766E)
                                      : Colors.teal.shade50,
                                  child: Text(
                                    c.name.isNotEmpty ? c.name[0] : 'ক',
                                    style: TextStyle(
                                      color: selected
                                          ? Colors.white
                                          : const Color(0xFF0F766E),
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                                title: Text(
                                  c.name,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                subtitle: Text(c.phone),
                                trailing: Text(
                                  formatTaka(c.dueAmount),
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    color: c.dueAmount > 0
                                        ? Colors.red.shade700
                                        : Colors.green.shade700,
                                  ),
                                ),
                                onTap: () {
                                  provider.selectCustomer(c);
                                  Navigator.pop(ctx);
                                },
                              );
                            },
                          ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Future<void> _tapProduct(
    StoreProvider provider,
    Product product, {
    double quantity = 1,
  }) async {
    var customer = provider.selectedCustomer;
    if (customer == null) {
      if (provider.customers.isEmpty) {
        customer = await showAddCustomerDialog(context);
        if (customer == null) return;
      } else {
        await _pickCustomerSheet(provider);
        customer = provider.selectedCustomer;
        if (customer == null) return;
      }
    }

    HapticFeedback.lightImpact();
    try {
      final entry = await provider.addProductBaki(
        customer: customer,
        product: product,
        quantity: quantity,
      );
      if (!mounted) return;
      final qtyLabel = quantity == quantity.roundToDouble()
          ? quantity.toInt().toString()
          : quantity.toString();
      ScaffoldMessenger.of(context).hideCurrentSnackBar();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          duration: const Duration(seconds: 3),
          content: Text(
            '${product.name} × $qtyLabel (${formatTaka(entry.totalAmount)}) — ${customer.name}-এর বাকিতে যোগ হয়েছে',
          ),
          action: SnackBarAction(
            label: 'বাতিল',
            onPressed: () {
              provider.deleteLedgerEntry(entry.id);
            },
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

  Future<void> _showQuantityPicker(
    StoreProvider provider,
    Product product,
  ) async {
    final qtyCtrl = TextEditingController(text: '2');
    final qty = await showDialog<double>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('${product.name} (${formatTaka(product.price)})'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('কয়টি নিয়েছে?'),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              children: [1, 2, 3, 4, 5, 10]
                  .map(
                    (n) => ActionChip(
                      label: Text('$n ${product.unit}'),
                      onPressed: () => Navigator.pop(ctx, n.toDouble()),
                    ),
                  )
                  .toList(),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: qtyCtrl,
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              decoration: InputDecoration(
                labelText: 'অন্য পরিমাণ (${product.unit})',
                border: const OutlineInputBorder(),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('বন্ধ'),
          ),
          FilledButton(
            onPressed: () {
              final parsed = double.tryParse(qtyCtrl.text.trim());
              if (parsed != null && parsed > 0) {
                Navigator.pop(ctx, parsed);
              }
            },
            child: const Text('বাকিতে যোগ করুন'),
          ),
        ],
      ),
    );
    if (qty != null) {
      await _tapProduct(provider, product, quantity: qty);
    }
  }

  Future<void> _showCustomBakiDialog(StoreProvider provider) async {
    final customer = provider.selectedCustomer;
    if (customer == null) {
      await _pickCustomerSheet(provider);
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
            child: const Text('যোগ করুন'),
          ),
        ],
      ),
    );
  }

  Color _categoryColor(String category) {
    switch (category) {
      case 'চা':
        return Colors.brown;
      case 'সিগারেট':
        return Colors.deepOrange;
      case 'পান':
        return Colors.green.shade700;
      case 'বিস্কুট':
        return Colors.amber.shade800;
      default:
        return const Color(0xFF0F766E);
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<StoreProvider>();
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

    final selected = provider.selectedCustomer;

    return Scaffold(
      appBar: AppBar(
        title: Text(provider.user?.storeName ?? 'বিল্লাল স্টোর'),
        actions: [
          IconButton(
            tooltip: 'রিফ্রেশ',
            icon: const Icon(Icons.refresh),
            onPressed: () => provider.refreshAll(),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showCustomBakiDialog(provider),
        icon: const Icon(Icons.edit_note),
        label: const Text('কাস্টম বাকি'),
      ),
      body: Column(
        children: [
          // Active Customer Selector Card
          Container(
            margin: const EdgeInsets.fromLTRB(12, 8, 12, 6),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: selected != null
                  ? const Color(0xFFCCFBF1)
                  : Colors.orange.shade50,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: selected != null
                    ? const Color(0xFF0F766E)
                    : Colors.orange.shade400,
              ),
            ),
            child: Row(
              children: [
                CircleAvatar(
                  backgroundColor: selected != null
                      ? const Color(0xFF0F766E)
                      : Colors.orange.shade700,
                  child: Icon(
                    selected != null ? Icons.person : Icons.person_search,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(width: 12),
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
                              'পণ্যে চাপ দিলেই কাস্টমারের খাতায় উঠবে',
                              style: TextStyle(fontSize: 12),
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
                              Text(
                                selected.name,
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 16,
                                ),
                              ),
                              Text(
                                '${selected.phone}  •  মোট বাকি: ${formatTaka(selected.dueAmount)}',
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                  color: selected.dueAmount > 0
                                      ? Colors.red.shade800
                                      : Colors.teal.shade900,
                                ),
                              ),
                            ],
                          ),
                        ),
                ),
                FilledButton.tonal(
                  onPressed: () => _pickCustomerSheet(provider),
                  child: Text(selected == null ? 'বাছাই' : 'বদলান'),
                ),
              ],
            ),
          ),

          // Search Box
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
            child: TextField(
              controller: _searchCtrl,
              decoration: InputDecoration(
                hintText: 'পণ্য খুঁজুন (যেমন: দুধ চা, বেনসন, পান, টোস্ট)...',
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
            height: 44,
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

          // Subcategory Pills (Cigarette / Biscuit / Tea subcategories)
          if (subcategories.isNotEmpty)
            SizedBox(
              height: 40,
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
          // Tap hint
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 14),
            child: Align(
              alignment: Alignment.centerLeft,
              child: Text(
                'টিপস: পণ্যে একবার চাপলে ১টি যোগ হবে, চেপে ধরলে পরিমাণ বাছাই করা যাবে।',
                style: TextStyle(fontSize: 11, color: Colors.black54),
              ),
            ),
          ),
          const SizedBox(height: 4),

          // Product Tap Grid
          Expanded(
            child: visibleProducts.isEmpty
                ? const Center(child: Text('কোনো পণ্য পাওয়া যায়নি'))
                : GridView.builder(
                    padding: const EdgeInsets.fromLTRB(12, 4, 12, 84),
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 2,
                      childAspectRatio: 1.45,
                      crossAxisSpacing: 10,
                      mainAxisSpacing: 10,
                    ),
                    itemCount: visibleProducts.length,
                    itemBuilder: (_, i) {
                      final p = visibleProducts[i];
                      final color = _categoryColor(p.category);
                      return Material(
                        color: Colors.white,
                        elevation: 1.5,
                        borderRadius: BorderRadius.circular(14),
                        child: InkWell(
                          borderRadius: BorderRadius.circular(14),
                          onTap: () => _tapProduct(provider, p),
                          onLongPress: () => _showQuantityPicker(provider, p),
                          child: Container(
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(color: Colors.grey.shade200),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 7,
                                        vertical: 2,
                                      ),
                                      decoration: BoxDecoration(
                                        color: color.withValues(alpha: 0.12),
                                        borderRadius: BorderRadius.circular(6),
                                      ),
                                      child: Text(
                                        p.subcategory,
                                        style: TextStyle(
                                          fontSize: 10,
                                          fontWeight: FontWeight.w600,
                                          color: color,
                                        ),
                                      ),
                                    ),
                                    Icon(
                                      Icons.add_circle_outline,
                                      size: 18,
                                      color: color,
                                    ),
                                  ],
                                ),
                                Text(
                                  p.name,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 14,
                                  ),
                                ),
                                Text(
                                  '${formatTaka(p.price)} / ${p.unit}',
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 15,
                                    color: color,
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
        ],
      ),
    );
  }
}
