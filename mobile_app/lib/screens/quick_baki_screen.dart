import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../models/store_models.dart';
import '../state/store_provider.dart';
import '../widgets/add_customer_dialog.dart';
import '../widgets/product_visual.dart';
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
  double _selectedQty = 1;
  bool _qtyPanelOpen = false;
  final _searchCtrl = TextEditingController();

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  String _qtyLabel(double q) {
    if (q == q.roundToDouble()) return q.toInt().toString();
    return q.toStringAsFixed(1);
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
          final primary = provider.themeChoice.primary;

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
                                      ? primary
                                      : provider.themeChoice.soft,
                                  child: Text(
                                    c.name.isNotEmpty ? c.name[0] : 'ক',
                                    style: TextStyle(
                                      color: selected ? Colors.white : primary,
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

  Future<void> _tapProduct(StoreProvider provider, Product product) async {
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

    final quantity = _selectedQty;
    HapticFeedback.lightImpact();
    try {
      final entry = await provider.addProductBaki(
        customer: customer,
        product: product,
        quantity: quantity,
      );
      if (!mounted) return;
      setState(() {
        _selectedQty = 1;
        _qtyPanelOpen = false;
      });
      final qtyLabel = _qtyLabel(quantity);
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

  Future<void> _showCustomQtyDialog() async {
    final qtyCtrl = TextEditingController(text: _qtyLabel(_selectedQty));
    final qty = await showDialog<double>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('পরিমাণ লিখুন'),
        content: TextField(
          controller: qtyCtrl,
          autofocus: true,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: const InputDecoration(
            labelText: 'কয়টি / কতটুকু?',
            border: OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('বাতিল'),
          ),
          FilledButton(
            onPressed: () {
              final parsed = double.tryParse(qtyCtrl.text.trim());
              if (parsed != null && parsed > 0) {
                Navigator.pop(ctx, parsed);
              }
            },
            child: const Text('সেট করুন'),
          ),
        ],
      ),
    );
    if (qty != null) {
      setState(() {
        _selectedQty = qty;
        _qtyPanelOpen = false;
      });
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
          // Active Customer Banner
          Container(
            margin: const EdgeInsets.fromLTRB(12, 8, 12, 4),
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: selected != null
                  ? themeChoice.soft
                  : Colors.orange.shade50,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: selected != null
                    ? themeChoice.primary
                    : Colors.orange.shade400,
              ),
            ),
            child: Row(
              children: [
                CircleAvatar(
                  backgroundColor: selected != null
                      ? themeChoice.primary
                      : Colors.orange.shade700,
                  child: Icon(
                    selected != null ? Icons.person : Icons.person_search,
                    color: Colors.white,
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
                              'নিচের তালিকা থেকে ১ ট্যাপে কাস্টমার বাছাই করুন',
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
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w700,
                                  color: selected.dueAmount > 0
                                      ? Colors.red.shade800
                                      : themeChoice.dark,
                                ),
                              ),
                            ],
                          ),
                        ),
                ),
                FilledButton.tonal(
                  onPressed: () => _pickCustomerSheet(provider),
                  child: Text(selected == null ? 'বাছাই' : 'খুঁজুন'),
                ),
              ],
            ),
          ),

          // 1-Tap Quick Customer Horizontal Strip
          SizedBox(
            height: 40,
            child: ListView.separated(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              scrollDirection: Axis.horizontal,
              itemCount: provider.customers.length + 1,
              separatorBuilder: (_, __) => const SizedBox(width: 6),
              itemBuilder: (_, i) {
                if (i == provider.customers.length) {
                  return ActionChip(
                    avatar: const Icon(Icons.person_add, size: 16),
                    label: const Text('+ নতুন কাস্টমার'),
                    onPressed: () => showAddCustomerDialog(context),
                  );
                }
                final c = provider.customers[i];
                final isSelected = selected?.id == c.id;
                return ChoiceChip(
                  label: Text('${c.name} (${formatTaka(c.dueAmount)})'),
                  selected: isSelected,
                  onSelected: (_) => provider.selectCustomer(c),
                );
              },
            ),
          ),

          // Top Quantity Selector Bar (Default 1, tap to open choices)
          Container(
            margin: const EdgeInsets.fromLTRB(12, 4, 12, 6),
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.grey.shade300),
            ),
            child: Column(
              children: [
                Row(
                  children: [
                    InkWell(
                      onTap: () =>
                          setState(() => _qtyPanelOpen = !_qtyPanelOpen),
                      borderRadius: BorderRadius.circular(10),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: themeChoice.soft,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: themeChoice.primary),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              'পরিমাণ: ${_qtyLabel(_selectedQty)}',
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                color: themeChoice.dark,
                              ),
                            ),
                            const SizedBox(width: 4),
                            Icon(
                              _qtyPanelOpen
                                  ? Icons.arrow_drop_up
                                  : Icons.arrow_drop_down,
                              color: themeChoice.dark,
                            ),
                          ],
                        ),
                      ),
                    ),
                    const Spacer(),
                    IconButton(
                      visualDensity: VisualDensity.compact,
                      onPressed: () {
                        if (_selectedQty > 1) {
                          setState(() => _selectedQty = _selectedQty - 1);
                        }
                      },
                      icon: const Icon(Icons.remove_circle_outline),
                    ),
                    Text(
                      _qtyLabel(_selectedQty),
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                      ),
                    ),
                    IconButton(
                      visualDensity: VisualDensity.compact,
                      onPressed: () =>
                          setState(() => _selectedQty = _selectedQty + 1),
                      icon: const Icon(Icons.add_circle_outline),
                    ),
                  ],
                ),
                if (_qtyPanelOpen) ...[
                  const Divider(height: 10),
                  Wrap(
                    spacing: 6,
                    runSpacing: 4,
                    children: [
                      ...[1, 2, 3, 4, 5, 10].map(
                        (n) => ChoiceChip(
                          label: Text(n == 1 ? '1 (ডিফল্ট)' : '$n'),
                          selected: _selectedQty == n.toDouble(),
                          onSelected: (_) => setState(() {
                            _selectedQty = n.toDouble();
                            _qtyPanelOpen = false;
                          }),
                        ),
                      ),
                      ActionChip(
                        label: const Text('অন্য পরিমাণ'),
                        onPressed: _showCustomQtyDialog,
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),

          // Search Box
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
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

          // Product Tap Grid with Pictures
          Expanded(
            child: visibleProducts.isEmpty
                ? const Center(child: Text('কোনো পণ্য পাওয়া যায়নি'))
                : GridView.builder(
                    padding: const EdgeInsets.fromLTRB(12, 4, 12, 84),
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 2,
                      childAspectRatio: 1.05,
                      crossAxisSpacing: 10,
                      mainAxisSpacing: 10,
                    ),
                    itemCount: visibleProducts.length,
                    itemBuilder: (_, i) {
                      final p = visibleProducts[i];
                      return Material(
                        color: Colors.white,
                        elevation: 1.5,
                        borderRadius: BorderRadius.circular(16),
                        child: InkWell(
                          borderRadius: BorderRadius.circular(16),
                          onTap: () => _tapProduct(provider, p),
                          child: Container(
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(color: Colors.grey.shade200),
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
                                        color: Colors.grey.shade100,
                                        borderRadius: BorderRadius.circular(6),
                                      ),
                                      child: Text(
                                        p.subcategory,
                                        style: const TextStyle(
                                          fontSize: 10,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ),
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 6,
                                        vertical: 2,
                                      ),
                                      decoration: BoxDecoration(
                                        color: themeChoice.soft,
                                        borderRadius: BorderRadius.circular(6),
                                      ),
                                      child: Text(
                                        '× ${_qtyLabel(_selectedQty)}',
                                        style: TextStyle(
                                          fontSize: 10.5,
                                          fontWeight: FontWeight.bold,
                                          color: themeChoice.dark,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                ProductVisual(product: p, size: 54),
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
                                      '${formatTaka(p.price)} / ${p.unit}',
                                      style: TextStyle(
                                        fontWeight: FontWeight.bold,
                                        fontSize: 13.5,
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
        ],
      ),
    );
  }
}
