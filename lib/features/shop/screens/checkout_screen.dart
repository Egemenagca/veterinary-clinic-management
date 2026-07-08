// lib/features/shop/screens/checkout_screen.dart
// Adres ve iletişim bilgisi ekranı — ödeme öncesi adım

import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:vet_app/core/theme/app_theme.dart';
import 'package:vet_app/features/shop/screens/payment_screen.dart';

class CheckoutScreen extends StatefulWidget {
  final List<Map<String, dynamic>> cart;
  final double totalAmount;
  final VoidCallback onPaymentSuccess;

  const CheckoutScreen({
    super.key,
    required this.cart,
    required this.totalAmount,
    required this.onPaymentSuccess,
  });

  @override
  State<CheckoutScreen> createState() => _CheckoutScreenState();
}

class _CheckoutScreenState extends State<CheckoutScreen> {
  final _formKey = GlobalKey<FormState>();

  final _fullNameCtrl = TextEditingController();
  final _phoneCtrl    = TextEditingController();
  final _addressCtrl  = TextEditingController();
  final _cityCtrl     = TextEditingController();
  final _districtCtrl = TextEditingController();
  final _zipCtrl      = TextEditingController();
  final _notesCtrl    = TextEditingController();

  bool _isLoadingProfile = true;

  @override
  void initState() {
    super.initState();
    _loadProfileData();
  }

  @override
  void dispose() {
    _fullNameCtrl.dispose();
    _phoneCtrl.dispose();
    _addressCtrl.dispose();
    _cityCtrl.dispose();
    _districtCtrl.dispose();
    _zipCtrl.dispose();
    _notesCtrl.dispose();
    super.dispose();
  }

  /// Profil bilgilerini otomatik doldur
  Future<void> _loadProfileData() async {
    try {
      final user = Supabase.instance.client.auth.currentUser;
      if (user == null) return;

      final profile = await Supabase.instance.client
          .from('profiles')
          .select('full_name, phone, city, address')
          .eq('id', user.id)
          .single();

      if (mounted) {
        _fullNameCtrl.text = profile['full_name'] ?? '';
        _phoneCtrl.text    = profile['phone'] ?? '';
        _cityCtrl.text     = profile['city'] ?? '';
        // address alanını parçalayabiliriz ya da direkt kullanalım
        _addressCtrl.text  = profile['address'] ?? '';
      }
    } catch (_) {
      // Sessizce geç, kullanıcı kendisi doldurur
    } finally {
      if (mounted) setState(() => _isLoadingProfile = false);
    }
  }

  void _goToPayment() {
    if (!_formKey.currentState!.validate()) return;

    // Adres bilgisini birleştir
    final fullAddress = [
      _addressCtrl.text.trim(),
      _districtCtrl.text.trim(),
      _cityCtrl.text.trim(),
      if (_zipCtrl.text.trim().isNotEmpty) _zipCtrl.text.trim(),
    ].where((s) => s.isNotEmpty).join(', ');

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => PaymentScreen(
          cart: widget.cart,
          totalAmount: widget.totalAmount,
          onPaymentSuccess: widget.onPaymentSuccess,
          deliveryAddress: fullAddress,
          deliveryPhone: _phoneCtrl.text.trim(),
          deliveryName: _fullNameCtrl.text.trim(),
          deliveryNotes: _notesCtrl.text.trim(),
        ),
      ),
    ).then((success) {
      if (success == true && mounted) {
        Navigator.pop(context, true);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        title: const Text('Teslimat Bilgileri', style: TextStyle(fontWeight: FontWeight.bold)),
        centerTitle: true,
      ),
      body: _isLoadingProfile
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                // ── İLERLEME ADIM GÖSTERGESİ ──
                _buildStepIndicator(isDark),

                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(20, 24, 20, 0),
                    child: Form(
                      key: _formKey,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // ── SİPARİŞ ÖZETİ ──
                          _buildOrderSummary(isDark),
                          const SizedBox(height: 28),

                          // ── KİŞİSEL BİLGİLER ──
                          _buildSectionTitle(context, Icons.person_outline_rounded, 'Alıcı Bilgileri'),
                          const SizedBox(height: 14),

                          _buildTextField(
                            controller: _fullNameCtrl,
                            label: 'Ad Soyad',
                            icon: Icons.badge_outlined,
                            validator: (v) => (v == null || v.trim().isEmpty) ? 'Ad soyad gerekli' : null,
                          ),
                          const SizedBox(height: 14),

                          _buildTextField(
                            controller: _phoneCtrl,
                            label: 'Telefon Numarası',
                            icon: Icons.phone_outlined,
                            keyboardType: TextInputType.phone,
                            hint: '05XX XXX XX XX',
                            validator: (v) {
                              if (v == null || v.trim().isEmpty) return 'Telefon gerekli';
                              if (v.trim().length < 10) return 'Geçerli telefon girin';
                              return null;
                            },
                          ),
                          const SizedBox(height: 28),

                          // ── TESLİMAT ADRESİ ──
                          _buildSectionTitle(context, Icons.location_on_outlined, 'Teslimat Adresi'),
                          const SizedBox(height: 14),

                          _buildTextField(
                            controller: _addressCtrl,
                            label: 'Açık Adres (Sokak, Bina No, Daire)',
                            icon: Icons.home_outlined,
                            maxLines: 2,
                            validator: (v) => (v == null || v.trim().isEmpty) ? 'Adres gerekli' : null,
                          ),
                          const SizedBox(height: 14),

                          Row(
                            children: [
                              Expanded(
                                child: _buildTextField(
                                  controller: _districtCtrl,
                                  label: 'İlçe / Semt',
                                  icon: Icons.location_city_outlined,
                                  validator: (v) => (v == null || v.trim().isEmpty) ? 'İlçe gerekli' : null,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: _buildTextField(
                                  controller: _cityCtrl,
                                  label: 'Şehir',
                                  icon: Icons.map_outlined,
                                  validator: (v) => (v == null || v.trim().isEmpty) ? 'Şehir gerekli' : null,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 14),

                          _buildTextField(
                            controller: _zipCtrl,
                            label: 'Posta Kodu (isteğe bağlı)',
                            icon: Icons.markunread_mailbox_outlined,
                            keyboardType: TextInputType.number,
                            maxLength: 5,
                          ),
                          const SizedBox(height: 14),

                          _buildTextField(
                            controller: _notesCtrl,
                            label: 'Sipariş Notu (isteğe bağlı)',
                            icon: Icons.sticky_note_2_outlined,
                            hint: 'Kapıya bırakın, zil çalmayın vs.',
                            maxLines: 2,
                          ),
                          const SizedBox(height: 32),
                        ],
                      ),
                    ),
                  ),
                ),

                // ── DEVAM ET BUTONU ──
                _buildBottomBar(isDark),
              ],
            ),
    );
  }

  Widget _buildStepIndicator(bool isDark) {
    return Container(
      color: Theme.of(context).cardColor,
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
      child: Row(
        children: [
          _buildStep(1, 'Sepet', isCompleted: true, isDark: isDark),
          _buildStepLine(isCompleted: true),
          _buildStep(2, 'Adres', isActive: true, isDark: isDark),
          _buildStepLine(isCompleted: false),
          _buildStep(3, 'Ödeme', isDark: isDark),
        ],
      ),
    );
  }

  Widget _buildStep(int number, String label, {bool isCompleted = false, bool isActive = false, required bool isDark}) {
    final color = isCompleted
        ? AppColors.success
        : isActive
            ? AppColors.primaryTeal
            : Colors.grey;

    return Column(
      children: [
        Container(
          width: 32,
          height: 32,
          decoration: BoxDecoration(
            color: isCompleted || isActive ? color : color.withValues(alpha: 0.1),
            shape: BoxShape.circle,
            border: Border.all(color: color, width: 2),
          ),
          child: Center(
            child: isCompleted
                ? const Icon(Icons.check_rounded, color: Colors.white, size: 16)
                : Text(
                    '$number',
                    style: TextStyle(
                      color: isActive ? Colors.white : color,
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                    ),
                  ),
          ),
        ),
        const SizedBox(height: 4),
        Text(
          label,
          style: TextStyle(
            fontSize: 11,
            fontWeight: isActive ? FontWeight.bold : FontWeight.normal,
            color: isActive ? AppColors.primaryTeal : Colors.grey,
          ),
        ),
      ],
    );
  }

  Widget _buildStepLine({required bool isCompleted}) {
    return Expanded(
      child: Container(
        height: 2,
        margin: const EdgeInsets.only(bottom: 20),
        color: isCompleted ? AppColors.success : Colors.grey.withValues(alpha: 0.3),
      ),
    );
  }

  Widget _buildOrderSummary(bool isDark) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Theme.of(context).dividerColor),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.2 : 0.04),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: AppColors.accentPurple.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(Icons.shopping_bag_outlined, color: AppColors.accentPurple, size: 20),
              ),
              const SizedBox(width: 10),
              Text('Sipariş Özeti', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: AppColors.primaryTeal.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  '${widget.cart.length} ürün',
                  style: const TextStyle(color: AppColors.primaryTeal, fontWeight: FontWeight.bold, fontSize: 12),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          const Divider(height: 1),
          const SizedBox(height: 12),
          ...widget.cart.map((item) {
            final price = double.tryParse(item['price']?.toString() ?? '0') ?? 0.0;
            final qty   = item['quantity'] as int;
            return Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      item['name'] ?? 'Ürün',
                      style: const TextStyle(fontWeight: FontWeight.w500, fontSize: 14),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    '$qty × ₺${price.toStringAsFixed(2)}',
                    style: TextStyle(color: Theme.of(context).textTheme.bodySmall?.color, fontSize: 13),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    '₺${(price * qty).toStringAsFixed(2)}',
                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: AppColors.primaryTeal),
                  ),
                ],
              ),
            );
          }),
          const Divider(height: 1),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Toplam', style: TextStyle(fontSize: 16, color: Theme.of(context).textTheme.bodySmall?.color)),
              Text(
                '₺${widget.totalAmount.toStringAsFixed(2)}',
                style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: AppColors.primaryTeal),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildSectionTitle(BuildContext context, IconData icon, String title) {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: AppColors.primaryTeal.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(icon, color: AppColors.primaryTeal, size: 20),
        ),
        const SizedBox(width: 10),
        Text(title, style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
      ],
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String label,
    required IconData icon,
    String? hint,
    TextInputType keyboardType = TextInputType.text,
    int maxLines = 1,
    int? maxLength,
    String? Function(String?)? validator,
  }) {
    return TextFormField(
      controller: controller,
      keyboardType: keyboardType,
      maxLines: maxLines,
      maxLength: maxLength,
      validator: validator,
      decoration: InputDecoration(
        labelText: label,
        hintText: hint,
        prefixIcon: Icon(icon),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: Theme.of(context).dividerColor),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: AppColors.primaryTeal, width: 2),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: AppColors.error),
        ),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      ),
    );
  }

  Widget _buildBottomBar(bool isDark) {
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        border: Border(top: BorderSide(color: Theme.of(context).dividerColor)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.3 : 0.06),
            blurRadius: 12,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('Toplam Tutar', style: TextStyle(color: Theme.of(context).textTheme.bodySmall?.color)),
                Text(
                  '₺${widget.totalAmount.toStringAsFixed(2)}',
                  style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: AppColors.primaryTeal),
                ),
              ],
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: _goToPayment,
                icon: const Icon(Icons.credit_card_rounded),
                label: const Text(
                  'Ödeme Adımına Geç',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primaryTeal,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                  elevation: 2,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
