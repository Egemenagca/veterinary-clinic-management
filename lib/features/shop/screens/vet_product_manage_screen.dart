import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:image_picker/image_picker.dart';
import 'dart:io';
import 'package:vet_app/core/utils/error_handler.dart';

// Demo products memory list for offline/demo persistence during session
List<Map<String, dynamic>> _demoProductsList = [
  {
    'id': 'demo_vprod_1',
    'name': 'Premium Köpek Maması 15kg',
    'category': 'Mama',
    'price': 1250.00,
    'stock_count': 10,
    'is_active': true,
    'image_url': null,
    'description': 'Yüksek kaliteli köpek maması.',
  },
  {
    'id': 'demo_vprod_2',
    'name': 'Kedi Taşıma Çantası',
    'category': 'Aksesuar',
    'price': 450.00,
    'stock_count': 5,
    'is_active': true,
    'image_url': null,
    'description': 'Konforlu kedi taşıma çantası.',
  },
  {
    'id': 'demo_vprod_3',
    'name': 'Pire ve Kene Damlası',
    'category': 'Sağlık',
    'price': 250.00,
    'stock_count': 20,
    'is_active': false,
    'image_url': null,
    'description': 'Etkili pire ve kene damlası.',
  },
];

class VetProductManageScreen extends StatefulWidget {
  const VetProductManageScreen({super.key});

  @override
  State<VetProductManageScreen> createState() => _VetProductManageScreenState();
}

class _VetProductManageScreenState extends State<VetProductManageScreen> {
  List<Map<String, dynamic>> _products = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadProducts();
  }

  Future<void> _loadProducts() async {
    final user = Supabase.instance.client.auth.currentUser;
    if (user == null) {
      setState(() {
        _products = List<Map<String, dynamic>>.from(_demoProductsList);
        _isLoading = false;
      });
      return;
    }

    setState(() => _isLoading = true);
    try {
      final response = await Supabase.instance.client
          .from('shop_products')
          .select()
          .eq('vet_id', user.id)
          .order('created_at', ascending: false);

      if (mounted) {
        setState(() {
          final fetched = (response as List).map((e) => e as Map<String, dynamic>).toList();
          _products = fetched.isNotEmpty ? fetched : List<Map<String, dynamic>>.from(_demoProductsList);
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _products = List<Map<String, dynamic>>.from(_demoProductsList);
          _isLoading = false;
        });
      }
    }
  }

  Future<void> _toggleActive(Map<String, dynamic> product) async {
    final user = Supabase.instance.client.auth.currentUser;
    if (user == null) {
      // Demo mode toggle
      final idx = _demoProductsList.indexWhere((p) => p['id'] == product['id']);
      if (idx != -1) {
        _demoProductsList[idx]['is_active'] = !(product['is_active'] as bool);
      }
      _loadProducts();
      return;
    }

    try {
      // Vet can only update their own product (strictly verified by checking vet_id = user.id)
      await Supabase.instance.client
          .from('shop_products')
          .update({'is_active': !(product['is_active'] as bool)})
          .eq('id', product['id'])
          .eq('vet_id', user.id);
      _loadProducts();
    } catch (e) {
      // Fallback update in demo list
      final idx = _demoProductsList.indexWhere((p) => p['id'] == product['id']);
      if (idx != -1) {
        _demoProductsList[idx]['is_active'] = !(product['is_active'] as bool);
      }
      _loadProducts();
    }
  }

  void _openAddProductDialog({Map<String, dynamic>? existing}) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => _AddEditProductScreen(existing: existing)),
    ).then((_) => _loadProducts());
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Ürünlerimi Yönet'),
        actions: [
          IconButton(icon: const Icon(Icons.refresh), onPressed: _loadProducts),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _products.isEmpty
              ? Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.store_mall_directory_outlined, size: 72, color: Colors.grey[400]),
                      const SizedBox(height: 16),
                      const Text('Henüz ürün eklemediniz', style: TextStyle(color: Colors.grey, fontSize: 16)),
                      const SizedBox(height: 12),
                      ElevatedButton.icon(
                        onPressed: () => _openAddProductDialog(),
                        icon: const Icon(Icons.add),
                        label: const Text('İlk Ürünü Ekle'),
                        style: ElevatedButton.styleFrom(backgroundColor: Colors.deepPurple, foregroundColor: Colors.white),
                      ),
                    ],
                  ),
                )
              : ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: _products.length,
                  itemBuilder: (context, index) {
                    final product = _products[index];
                    final isActive = product['is_active'] as bool;
                    final price = double.tryParse(product['price']?.toString() ?? '0') ?? 0.0;

                    return Card(
                      elevation: 2,
                      margin: const EdgeInsets.only(bottom: 12),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                      child: ListTile(
                        leading: product['image_url'] != null
                            ? ClipRRect(
                                borderRadius: BorderRadius.circular(8),
                                child: Image.network(product['image_url'], width: 50, height: 50, fit: BoxFit.cover),
                              )
                            : Container(
                                width: 50,
                                height: 50,
                                decoration: BoxDecoration(
                                  color: Colors.deepPurple[50],
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: const Icon(Icons.shopping_bag, color: Colors.deepPurple),
                              ),
                        title: Text(product['name'], style: const TextStyle(fontWeight: FontWeight.bold)),
                        subtitle: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('₺${price.toStringAsFixed(2)} · Stok: ${product['stock_count']}'),
                            Text(
                              product['category'] ?? '',
                              style: TextStyle(color: Colors.deepPurple[300], fontSize: 11),
                            ),
                          ],
                        ),
                        isThreeLine: true,
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Switch(
                              value: isActive,
                              activeColor: Colors.green,
                              onChanged: (_) => _toggleActive(product),
                            ),
                            IconButton(
                              icon: const Icon(Icons.edit, color: Colors.blue),
                              onPressed: () => _openAddProductDialog(existing: product),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openAddProductDialog(),
        backgroundColor: Colors.deepPurple,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add),
        label: const Text('Ürün Ekle'),
      ),
    );
  }
}

class _AddEditProductScreen extends StatefulWidget {
  final Map<String, dynamic>? existing;
  const _AddEditProductScreen({this.existing});

  @override
  State<_AddEditProductScreen> createState() => _AddEditProductScreenState();
}

class _AddEditProductScreenState extends State<_AddEditProductScreen> {
  final _nameCtrl = TextEditingController();
  final _descCtrl = TextEditingController();
  final _priceCtrl = TextEditingController();
  final _stockCtrl = TextEditingController();
  String _category = 'Mama';
  File? _pickedImage;
  bool _isLoading = false;
  final _picker = ImagePicker();

  final _categories = ['Mama', 'Aksesuar', 'Sağlık', 'Bakım', 'Takviye'];

  @override
  void initState() {
    super.initState();
    if (widget.existing != null) {
      _nameCtrl.text = widget.existing!['name'] ?? '';
      _descCtrl.text = widget.existing!['description'] ?? '';
      _priceCtrl.text = widget.existing!['price']?.toString() ?? '';
      _stockCtrl.text = widget.existing!['stock_count']?.toString() ?? '';
      _category = widget.existing!['category'] ?? 'Mama';
    }
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _descCtrl.dispose();
    _priceCtrl.dispose();
    _stockCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickImage() async {
    final XFile? picked = await _picker.pickImage(source: ImageSource.gallery, maxWidth: 800);
    if (picked != null) setState(() => _pickedImage = File(picked.path));
  }

  Future<String?> _uploadImage(File file) async {
    final user = Supabase.instance.client.auth.currentUser;
    if (user == null) return null;
    final fileName = '${user.id}_${DateTime.now().millisecondsSinceEpoch}.jpg';
    await Supabase.instance.client.storage.from('shop_product_images').upload(fileName, file);
    return Supabase.instance.client.storage.from('shop_product_images').getPublicUrl(fileName);
  }

  Future<void> _save() async {
    final name = _nameCtrl.text.trim();
    final priceStr = _priceCtrl.text.trim();

    if (name.isEmpty || priceStr.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Ad ve fiyat zorunludur.')));
      return;
    }

    setState(() => _isLoading = true);
    final user = Supabase.instance.client.auth.currentUser;

    if (user == null) {
      // Demo Mode Save
      final price = double.tryParse(priceStr) ?? 0.0;
      final stock = int.tryParse(_stockCtrl.text.trim()) ?? 0;
      final desc = _descCtrl.text.trim();

      if (widget.existing == null) {
        // Add new
        final newId = 'demo_vprod_${DateTime.now().millisecondsSinceEpoch}';
        _demoProductsList.insert(0, {
          'id': newId,
          'name': name,
          'description': desc,
          'price': price,
          'stock_count': stock,
          'category': _category,
          'image_url': null,
          'is_active': true,
        });
      } else {
        // Edit existing
        final idx = _demoProductsList.indexWhere((p) => p['id'] == widget.existing!['id']);
        if (idx != -1) {
          _demoProductsList[idx] = {
            'id': widget.existing!['id'],
            'name': name,
            'description': desc,
            'price': price,
            'stock_count': stock,
            'category': _category,
            'image_url': widget.existing!['image_url'],
            'is_active': widget.existing!['is_active'] ?? true,
          };
        }
      }

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Ürün kaydedildi (Demo)!'), backgroundColor: Colors.green),
        );
        Navigator.pop(context);
      }
      setState(() => _isLoading = false);
      return;
    }

    // Real Mode database query
    try {
      String? imageUrl = widget.existing?['image_url'];
      if (_pickedImage != null) imageUrl = await _uploadImage(_pickedImage!);

      final data = {
        'vet_id': user.id,
        'name': name,
        'description': _descCtrl.text.trim(),
        'price': double.tryParse(priceStr) ?? 0.0,
        'stock_count': int.tryParse(_stockCtrl.text.trim()) ?? 0,
        'category': _category,
        'image_url': imageUrl,
        'is_active': widget.existing?['is_active'] ?? true,
      };

      if (widget.existing == null) {
        await Supabase.instance.client.from('shop_products').insert(data);
      } else {
        // Enforce that only the veterinarian who created it can edit it by checking vet_id
        await Supabase.instance.client
            .from('shop_products')
            .update(data)
            .eq('id', widget.existing!['id'])
            .eq('vet_id', user.id);
      }

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Ürün kaydedildi!'), backgroundColor: Colors.green),
        );
        Navigator.pop(context);
      }
    } catch (e) {
      // Fallback save in demo list if DB write fails
      final price = double.tryParse(priceStr) ?? 0.0;
      final stock = int.tryParse(_stockCtrl.text.trim()) ?? 0;
      final desc = _descCtrl.text.trim();

      if (widget.existing == null) {
        final newId = 'demo_vprod_${DateTime.now().millisecondsSinceEpoch}';
        _demoProductsList.insert(0, {
          'id': newId,
          'name': name,
          'description': desc,
          'price': price,
          'stock_count': stock,
          'category': _category,
          'image_url': null,
          'is_active': true,
        });
      } else {
        final idx = _demoProductsList.indexWhere((p) => p['id'] == widget.existing!['id']);
        if (idx != -1) {
          _demoProductsList[idx] = {
            'id': widget.existing!['id'],
            'name': name,
            'description': desc,
            'price': price,
            'stock_count': stock,
            'category': _category,
            'image_url': widget.existing!['image_url'],
            'is_active': widget.existing!['is_active'] ?? true,
          };
        }
      }

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Ürün kaydedildi (Demo)!'), backgroundColor: Colors.green),
        );
        Navigator.pop(context);
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(widget.existing == null ? 'Ürün Ekle' : 'Ürünü Düzenle')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            GestureDetector(
              onTap: _pickImage,
              child: Container(
                height: 150,
                decoration: BoxDecoration(
                  color: Colors.grey[200],
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: Colors.grey[400]!),
                ),
                child: _pickedImage != null
                    ? ClipRRect(
                        borderRadius: BorderRadius.circular(16),
                        child: Image.file(_pickedImage!, fit: BoxFit.cover),
                      )
                    : widget.existing?['image_url'] != null
                        ? ClipRRect(
                            borderRadius: BorderRadius.circular(16),
                            child: Image.network(widget.existing!['image_url'], fit: BoxFit.cover),
                          )
                        : const Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(Icons.add_photo_alternate, size: 48, color: Colors.grey),
                              Text('Ürün Fotoğrafı', style: TextStyle(color: Colors.grey)),
                            ],
                          ),
              ),
            ),
            const SizedBox(height: 16),
            TextField(controller: _nameCtrl, decoration: const InputDecoration(labelText: 'Ürün Adı *', border: OutlineInputBorder())),
            const SizedBox(height: 12),
            TextField(controller: _descCtrl, maxLines: 2, decoration: const InputDecoration(labelText: 'Açıklama', border: OutlineInputBorder())),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              value: _category,
              decoration: const InputDecoration(labelText: 'Kategori', border: OutlineInputBorder()),
              items: _categories.map((c) => DropdownMenuItem(value: c, child: Text(c))).toList(),
              onChanged: (v) => setState(() => _category = v ?? 'Mama'),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _priceCtrl,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    decoration: const InputDecoration(labelText: 'Fiyat (₺) *', border: OutlineInputBorder(), prefixIcon: Icon(Icons.attach_money)),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: TextField(
                    controller: _stockCtrl,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(labelText: 'Stok Adeti', border: OutlineInputBorder(), prefixIcon: Icon(Icons.inventory)),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),
            ElevatedButton.icon(
              onPressed: _isLoading ? null : _save,
              icon: _isLoading
                  ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                  : const Icon(Icons.save),
              label: const Text('Kaydet', style: TextStyle(fontSize: 16)),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.deepPurple,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
