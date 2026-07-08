import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:intl/intl.dart';
import 'package:vet_app/core/utils/error_handler.dart';
import 'package:vet_app/features/shop/screens/checkout_screen.dart';
import 'package:vet_app/core/theme/app_theme.dart';

class PetShopScreen extends StatefulWidget {
  const PetShopScreen({super.key});

  @override
  State<PetShopScreen> createState() => _PetShopScreenState();
}

class _PetShopScreenState extends State<PetShopScreen> {
  List<Map<String, dynamic>> _products = [];
  final List<Map<String, dynamic>> _cart = [];
  bool _isLoading = true;
  String _selectedCategory = 'Tümü';
  final List<String> _categories = ['Tümü', 'Mama', 'Aksesuar', 'Sağlık', 'Bakım', 'Takviye'];

  @override
  void initState() {
    super.initState();
    _loadProducts();
  }

  Future<void> _loadProducts() async {
    setState(() => _isLoading = true);
    try {
      var query = Supabase.instance.client
          .from('shop_products')
          .select('*, profiles:vet_id(full_name, clinic_name)')
          .eq('is_active', true)
          .order('created_at', ascending: false);

      final response = await query;
      if (mounted) {
        setState(() {
          var fetchedProducts = (response as List).map((e) => e as Map<String, dynamic>).toList();
          
          if (fetchedProducts.isEmpty) {
            fetchedProducts = _getDemoProducts();
          }

          _products = fetchedProducts;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _products = _getDemoProducts();
          _isLoading = false;
        });
      }
    }
  }

  List<Map<String, dynamic>> _getDemoProducts() {
    return [
      {
        'id': 'demo_prod_1',
        'name': 'Premium Kedi Maması 1.5kg',
        'category': 'Mama',
        'price': 350.00,
        'stock_count': 25,
        'image_url': 'https://images.unsplash.com/photo-1583337130417-3346a1be7dee?w=400',
        'profiles': {'clinic_name': 'Mutlu Patiler Kliniği'},
      },
      {
        'id': 'demo_prod_2',
        'name': 'Kedi & Köpek Taşıma Çantası',
        'category': 'Aksesuar',
        'price': 450.00,
        'stock_count': 10,
        'image_url': 'https://images.unsplash.com/photo-1601758125946-6ec2ef64daf8?w=400',
        'profiles': {'clinic_name': 'Mutlu Patiler Kliniği'},
      },
      {
        'id': 'demo_prod_3',
        'name': 'Köpek Ödül Maması (Dana Etli)',
        'category': 'Mama',
        'price': 120.00,
        'stock_count': 50,
        'image_url': 'https://images.unsplash.com/photo-1589924691995-400dc9ecc119?w=400',
        'profiles': {'clinic_name': 'Mutlu Patiler Kliniği'},
      },
      {
        'id': 'demo_prod_4',
        'name': 'Pire ve Kene Damlası',
        'category': 'Sağlık',
        'price': 180.00,
        'stock_count': 40,
        'image_url': 'https://images.unsplash.com/photo-1628102491629-778571d893a3?w=400',
        'profiles': {'clinic_name': 'Pati Dostu Veteriner'},
      },
      {
        'id': 'demo_prod_5',
        'name': 'Otomatik Kedi Su Pınarı',
        'category': 'Aksesuar',
        'price': 650.00,
        'stock_count': 15,
        'image_url': 'https://images.unsplash.com/photo-1548767797-d8c844163c4c?w=400',
        'profiles': {'clinic_name': 'Pati Dostu Veteriner'},
      },
      {
        'id': 'demo_prod_6',
        'name': 'Köpek Şampuanı 500ml',
        'category': 'Bakım',
        'price': 95.00,
        'stock_count': 30,
        'image_url': 'https://images.unsplash.com/photo-1583337260546-28b6bf66d004?w=400',
        'profiles': {'clinic_name': 'Pati Dostu Veteriner'},
      },
      {
        'id': 'demo_prod_7',
        'name': 'Kedi Tırmalama Tahtası',
        'category': 'Aksesuar',
        'price': 280.00,
        'stock_count': 20,
        'image_url': 'https://images.unsplash.com/photo-1524511751214-b0a384dc9c28?w=400',
        'profiles': {'clinic_name': 'Güvenilir Eller Veteriner Kliniği'},
      },
      {
        'id': 'demo_prod_8',
        'name': 'Eklem Destekleyici Takviye',
        'category': 'Takviye',
        'price': 420.00,
        'stock_count': 12,
        'image_url': 'https://images.unsplash.com/photo-1584308666744-24d5e165f17a?w=400',
        'profiles': {'clinic_name': 'Güvenilir Eller Veteriner Kliniği'},
      },
      {
        'id': 'demo_prod_9',
        'name': 'Yavru Kedi Süt Tozu 250g',
        'category': 'Takviye',
        'price': 250.00,
        'stock_count': 8,
        'image_url': 'https://images.unsplash.com/photo-1583337130417-3346a1be7dee?w=400',
        'profiles': {'clinic_name': 'Güvenilir Eller Veteriner Kliniği'},
      },
      {
        'id': 'demo_prod_10',
        'name': 'Otomatik Mama Kabı (Zamanlayıcılı)',
        'category': 'Aksesuar',
        'price': 1200.00,
        'stock_count': 5,
        'image_url': 'https://images.unsplash.com/photo-1516734212186-a967f81ad0d7?w=400',
        'profiles': {'clinic_name': 'Mutlu Patiler Kliniği'},
      },
      {
        'id': 'demo_prod_11',
        'name': 'Royal Canin Medium Adult 4kg',
        'category': 'Mama',
        'price': 780.00,
        'stock_count': 18,
        'image_url': 'https://images.unsplash.com/photo-1589924691995-400dc9ecc119?w=400',
        'profiles': {'clinic_name': 'Pati Dostu Veteriner'},
      },
      {
        'id': 'demo_prod_12',
        'name': 'LED Işıklı Köpek Boyun Tasması',
        'category': 'Aksesuar',
        'price': 320.00,
        'stock_count': 22,
        'image_url': 'https://images.unsplash.com/photo-1601758125946-6ec2ef64daf8?w=400',
        'profiles': {'clinic_name': 'Güvenilir Eller Veteriner Kliniği'},
      },
    ];
  }

  List<Map<String, dynamic>> get _filteredProducts {
    if (_selectedCategory == 'Tümü') return _products;
    return _products.where((p) => p['category'] == _selectedCategory).toList();
  }

  void _addToCart(Map<String, dynamic> product) {
    setState(() {
      final existing = _cart.where((c) => c['id'] == product['id']).toList();
      if (existing.isEmpty) {
        _cart.add({...product, 'quantity': 1});
      } else {
        existing.first['quantity'] = (existing.first['quantity'] as int) + 1;
      }
    });
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('${product['name']} sepete eklendi!'),
        backgroundColor: Colors.green,
        duration: const Duration(seconds: 1),
      ),
    );
  }

  int get _cartItemCount => _cart.fold(0, (sum, item) => sum + (item['quantity'] as int));

  double get _cartTotal => _cart.fold(
        0.0,
        (sum, item) =>
            sum + (double.tryParse(item['price']?.toString() ?? '0') ?? 0) * (item['quantity'] as int),
      );

  void _openCart() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _CartSheet(
        cart: _cart,
        total: _cartTotal,
        onChanged: () => setState(() {}),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Pet Shop'),
        actions: [
          Stack(
            children: [
              IconButton(
                icon: const Icon(Icons.shopping_cart),
                onPressed: _openCart,
              ),
              if (_cartItemCount > 0)
                Positioned(
                  right: 6,
                  top: 6,
                  child: Container(
                    padding: const EdgeInsets.all(2),
                    decoration: const BoxDecoration(color: Colors.red, shape: BoxShape.circle),
                    constraints: const BoxConstraints(minWidth: 16, minHeight: 16),
                    child: Text(
                      '$_cartItemCount',
                      style: const TextStyle(color: Colors.white, fontSize: 10),
                      textAlign: TextAlign.center,
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
      body: Column(
        children: [
          // Kategori filtresi
          SizedBox(
            height: 50,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              itemCount: _categories.length,
              itemBuilder: (context, index) {
                final cat = _categories[index];
                final selected = cat == _selectedCategory;
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: FilterChip(
                    label: Text(cat),
                    selected: selected,
                    onSelected: (_) => setState(() => _selectedCategory = cat),
                    selectedColor: Colors.deepPurple[100],
                    checkmarkColor: Colors.deepPurple,
                  ),
                );
              },
            ),
          ),

          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : _filteredProducts.isEmpty
                    ? Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.store_mall_directory_outlined, size: 72, color: Colors.grey[400]),
                            const SizedBox(height: 16),
                            const Text('Bu kategoride ürün yok', style: TextStyle(color: Colors.grey, fontSize: 16)),
                          ],
                        ),
                      )
                    : RefreshIndicator(
                        onRefresh: _loadProducts,
                        child: GridView.builder(
                          padding: const EdgeInsets.all(16),
                          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: 2,
                            childAspectRatio: 0.72,
                            crossAxisSpacing: 12,
                            mainAxisSpacing: 12,
                          ),
                          itemCount: _filteredProducts.length,
                          itemBuilder: (context, index) {
                            final product = _filteredProducts[index];
                            final price = double.tryParse(product['price']?.toString() ?? '0') ?? 0.0;
                            final stock = product['stock_count'] as int? ?? 0;
                            final seller = product['profiles'] as Map<String, dynamic>?;

                            return Card(
                              elevation: 3,
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  // Ürün Görseli
                                  ClipRRect(
                                    borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
                                    child: product['image_url'] != null
                                        ? Image.network(
                                            product['image_url'],
                                            height: 110,
                                            width: double.infinity,
                                            fit: BoxFit.cover,
                                            errorBuilder: (_, __, ___) => Container(
                                              height: 110,
                                              color: Colors.grey[200],
                                              child: const Icon(Icons.image, color: Colors.grey, size: 40),
                                            ),
                                          )
                                        : Container(
                                            height: 110,
                                            color: Colors.deepPurple[50],
                                            child: const Center(child: Icon(Icons.shopping_bag, color: Colors.deepPurple, size: 40)),
                                          ),
                                  ),
                                  Padding(
                                    padding: const EdgeInsets.all(10),
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          product['name'],
                                          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                                          maxLines: 2,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                        if (seller != null) ...[
                                          const SizedBox(height: 2),
                                          Text(
                                            seller['clinic_name'] ?? seller['full_name'] ?? '',
                                            style: const TextStyle(fontSize: 10, color: Colors.grey),
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                        ],
                                        const SizedBox(height: 6),
                                        Row(
                                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                          children: [
                                            Text(
                                              '₺${price.toStringAsFixed(2)}',
                                              style: const TextStyle(
                                                color: Colors.deepPurple,
                                                fontWeight: FontWeight.bold,
                                                fontSize: 15,
                                              ),
                                            ),
                                            if (stock > 0)
                                              GestureDetector(
                                                onTap: () => _addToCart(product),
                                                child: Container(
                                                  padding: const EdgeInsets.all(6),
                                                  decoration: const BoxDecoration(
                                                    color: Colors.deepPurple,
                                                    shape: BoxShape.circle,
                                                  ),
                                                  child: const Icon(Icons.add, color: Colors.white, size: 16),
                                                ),
                                              )
                                            else
                                              const Text('Stok Yok', style: TextStyle(color: Colors.red, fontSize: 10)),
                                          ],
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            );
                          },
                        ),
                      ),
          ),
        ],
      ),
    );
  }
}

// ============================================
// SEPET BOTTOM SHEET
// ============================================
class _CartSheet extends StatefulWidget {
  final List<Map<String, dynamic>> cart;
  final double total;
  final VoidCallback onChanged;

  const _CartSheet({required this.cart, required this.total, required this.onChanged});

  @override
  State<_CartSheet> createState() => _CartSheetState();
}

class _CartSheetState extends State<_CartSheet> {
  // Checkout ekranına yönlendirme — önce adres/telefon, sonra ödeme
  void _goToPayment() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => CheckoutScreen(
          cart: widget.cart,
          totalAmount: widget.total,
          onPaymentSuccess: () {
            widget.cart.clear();
            widget.onChanged();
          },
        ),
      ),
    ).then((success) {
      if (success == true) {
        // Tüm akış tamamlandıysa bottom sheet'i kapat
        Navigator.pop(context);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      decoration: BoxDecoration(
        color: Theme.of(context).scaffoldBackgroundColor,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('Sepetim', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
                IconButton(icon: const Icon(Icons.close), onPressed: () => Navigator.pop(context)),
              ],
            ),
            const Divider(),
            if (widget.cart.isEmpty)
              const Padding(
                padding: EdgeInsets.all(24),
                child: Text('Sepetiniz boş', style: TextStyle(color: Colors.grey)),
              )
            else ...[
              ...widget.cart.map((item) {
                final price = double.tryParse(item['price']?.toString() ?? '0') ?? 0.0;
                final qty = item['quantity'] as int;
                return ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(item['name'], style: const TextStyle(fontWeight: FontWeight.w600)),
                  subtitle: Text('₺${price.toStringAsFixed(2)} × $qty'),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text('₺${(price * qty).toStringAsFixed(2)}', style: const TextStyle(fontWeight: FontWeight.bold)),
                      IconButton(
                        icon: const Icon(Icons.remove_circle_outline, color: Colors.red, size: 20),
                        onPressed: () {
                          setState(() {
                            if (qty > 1) {
                              item['quantity'] = qty - 1;
                            } else {
                              widget.cart.remove(item);
                            }
                          });
                          widget.onChanged();
                        },
                      ),
                    ],
                  ),
                );
              }),
              const Divider(),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('Toplam Tutar', style: TextStyle(color: Colors.grey[600], fontSize: 14)),
                  Text('₺${widget.total.toStringAsFixed(2)}', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18, color: AppColors.primaryTeal)),
                ],
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: _goToPayment, // Ödeme ekranına yönlendir
                  icon: const Icon(Icons.payment),
                  label: const Text('Ödeme Adımına Geç', style: TextStyle(fontSize: 15)),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primaryTeal,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
