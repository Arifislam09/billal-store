import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import '../models/store_models.dart';
import '../state/store_provider.dart';
import '../widgets/product_visual.dart';

class ProductsScreen extends StatefulWidget {
  const ProductsScreen({super.key});

  @override
  State<ProductsScreen> createState() => _ProductsScreenState();
}

class _ProductsScreenState extends State<ProductsScreen> {
  String _selectedCategory = 'সব';
  String _search = '';

  Future<void> _showProductForm(
    BuildContext context, {
    Product? existing,
  }) async {
    final nameCtrl = TextEditingController(text: existing?.name ?? '');
    final subCtrl = TextEditingController(
      text: existing?.subcategory ?? 'সাধারণ',
    );
    final priceCtrl = TextEditingController(
      text: existing != null ? existing.price.toString() : '',
    );
    final unitCtrl = TextEditingController(text: existing?.unit ?? 'পিস');
    final imgUrlCtrl = TextEditingController(text: existing?.imageUrl ?? '');
    String imageKey = existing?.imageKey ?? '';
    bool uploading = false;

    String category = existing?.category ?? 'চা';
    const categoryChoices = ['চা', 'সিগারেট', 'পান', 'বিস্কুট', 'অন্যান্য'];
    if (!categoryChoices.contains(category)) {
      category = 'অন্যান্য';
    }

    Future<void> pickAndUpload(
      ImageSource source,
      StateSetter setModalState,
    ) async {
      final picker = ImagePicker();
      final picked = await picker.pickImage(
        source: source,
        maxWidth: 720,
        maxHeight: 720,
        imageQuality: 84,
      );
      if (picked == null) return;
      final bytes = await picked.readAsBytes();
      setModalState(() => uploading = true);
      try {
        if (!context.mounted) return;
        final newKey = await context
            .read<StoreProvider>()
            .uploadProductImage(bytes, mimeType: 'image/jpeg');
        setModalState(() {
          imageKey = newKey;
          imgUrlCtrl.clear();
          uploading = false;
        });
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('ছবি ডাটাবেজে আপলোড হয়েছে — এখন সেভ করুন'),
            ),
          );
        }
      } catch (e) {
        setModalState(() => uploading = false);
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(e.toString()), backgroundColor: Colors.red),
          );
        }
      }
    }

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) {
          final previewProd = Product(
            id: existing?.id ?? 0,
            name: nameCtrl.text,
            category: category,
            subcategory: subCtrl.text,
            price: 0,
            unit: unitCtrl.text,
            imageKey: imageKey,
            imageUrl: imgUrlCtrl.text.trim(),
          );
          return AlertDialog(
            title: Text(
              existing == null ? 'নতুন পণ্য যোগ করুন' : 'পণ্য পরিবর্তন করুন',
            ),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    children: [
                      ProductVisual(product: previewProd, size: 64),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Wrap(
                              spacing: 6,
                              runSpacing: 6,
                              children: [
                                OutlinedButton.icon(
                                  onPressed: uploading
                                      ? null
                                      : () => pickAndUpload(
                                            ImageSource.gallery,
                                            setModalState,
                                          ),
                                  icon: const Icon(Icons.photo_library, size: 16),
                                  label: const Text('গ্যালারি'),
                                ),
                                OutlinedButton.icon(
                                  onPressed: uploading
                                      ? null
                                      : () => pickAndUpload(
                                            ImageSource.camera,
                                            setModalState,
                                          ),
                                  icon: const Icon(Icons.camera_alt, size: 16),
                                  label: const Text('ক্যামেরা'),
                                ),
                              ],
                            ),
                            if (uploading)
                              const Padding(
                                padding: EdgeInsets.only(top: 4),
                                child: LinearProgressIndicator(),
                              ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: nameCtrl,
                    decoration: const InputDecoration(
                      labelText: 'পণ্যের নাম *',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 10),
                  DropdownButtonFormField<String>(
                    value: category,
                    decoration: const InputDecoration(
                      labelText: 'মূল ক্যাটাগরি',
                      border: OutlineInputBorder(),
                    ),
                    items: categoryChoices
                        .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                        .toList(),
                    onChanged: (v) {
                      if (v != null) setModalState(() => category = v);
                    },
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: subCtrl,
                    decoration: const InputDecoration(
                      labelText: 'সাব-ক্যাটাগরি (যেমন: প্রিমিয়াম, ক্রিম বিস্কুট)',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: priceCtrl,
                          keyboardType: const TextInputType.numberWithOptions(
                            decimal: true,
                          ),
                          decoration: const InputDecoration(
                            labelText: 'দাম (৳) *',
                            border: OutlineInputBorder(),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: TextField(
                          controller: unitCtrl,
                          decoration: const InputDecoration(
                            labelText: 'একক (কাপ/পিস)',
                            border: OutlineInputBorder(),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: imgUrlCtrl,
                    onChanged: (_) => setModalState(() {}),
                    decoration: const InputDecoration(
                      labelText: 'অথবা ছবির লিংক (ঐচ্ছিক https://...)',
                      border: OutlineInputBorder(),
                    ),
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('বাতিল'),
              ),
              FilledButton(
                onPressed: uploading
                    ? null
                    : () async {
                        final price = double.tryParse(priceCtrl.text.trim());
                        if (nameCtrl.text.trim().isEmpty || price == null) return;
                        final provider = context.read<StoreProvider>();
                        Navigator.pop(ctx);
                        if (existing == null) {
                          await provider.addProduct(
                            name: nameCtrl.text,
                            category: category,
                            subcategory: subCtrl.text.trim().isEmpty
                                ? 'সাধারণ'
                                : subCtrl.text.trim(),
                            price: price,
                            unit: unitCtrl.text.trim().isEmpty
                                ? 'পিস'
                                : unitCtrl.text.trim(),
                            imageKey: imageKey,
                            imageUrl: imgUrlCtrl.text.trim(),
                          );
                        } else {
                          await provider.updateProduct(
                            existing.id,
                            name: nameCtrl.text,
                            category: category,
                            subcategory: subCtrl.text.trim(),
                            price: price,
                            unit: unitCtrl.text.trim(),
                            imageKey: imageKey,
                            imageUrl: imgUrlCtrl.text.trim(),
                          );
                        }
                      },
                child: const Text('সেভ করুন'),
              ),
            ],
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<StoreProvider>();
    final categories = provider.categories;
    if (!categories.contains(_selectedCategory)) {
      _selectedCategory = 'সব';
    }

    final list = provider.products.where((p) {
      if (_selectedCategory != 'সব' && p.category != _selectedCategory) {
        return false;
      }
      if (_search.isNotEmpty) {
        final q = _search.toLowerCase();
        return p.name.toLowerCase().contains(q) ||
            p.subcategory.toLowerCase().contains(q);
      }
      return true;
    }).toList();

    return Scaffold(
      appBar: AppBar(
        title: const Text('পণ্যের মূল্য তালিকা'),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showProductForm(context),
        icon: const Icon(Icons.add),
        label: const Text('নতুন পণ্য'),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 8, 12, 6),
            child: TextField(
              decoration: InputDecoration(
                hintText: 'পণ্যের নাম বা ক্যাটাগরি খুঁজুন...',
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
            height: 44,
            child: ListView.separated(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              scrollDirection: Axis.horizontal,
              itemCount: categories.length,
              separatorBuilder: (_, __) => const SizedBox(width: 8),
              itemBuilder: (_, i) {
                final cat = categories[i];
                return ChoiceChip(
                  label: Text(cat),
                  selected: cat == _selectedCategory,
                  onSelected: (_) => setState(() => _selectedCategory = cat),
                );
              },
            ),
          ),
          Expanded(
            child: ListView.separated(
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 84),
              itemCount: list.length,
              separatorBuilder: (_, __) => const SizedBox(height: 6),
              itemBuilder: (_, i) {
                final p = list[i];
                return Card(
                  child: ListTile(
                    leading: ProductVisual(product: p, size: 46),
                    title: Text(
                      p.name,
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                    subtitle: Text('${p.category} • ${p.subcategory}'),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          '${formatTaka(p.price)} / ${p.unit}',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 15,
                            color: provider.themeChoice.primary,
                          ),
                        ),
                        PopupMenuButton<String>(
                          onSelected: (action) {
                            if (action == 'edit') {
                              _showProductForm(context, existing: p);
                            } else if (action == 'delete') {
                              provider.deleteProduct(p.id);
                            }
                          },
                          itemBuilder: (_) => const [
                            PopupMenuItem(
                              value: 'edit',
                              child: Text('দাম/নাম পরিবর্তন'),
                            ),
                            PopupMenuItem(
                              value: 'delete',
                              child: Text('মুছে ফেলুন'),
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
