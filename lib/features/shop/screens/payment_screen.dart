// lib/features/shop/screens/payment_screen.dart
// Kredi kartı bilgileri girişi — Checkout sonrası ödeme adımı

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:vet_app/core/theme/app_theme.dart';
import 'package:vet_app/core/utils/error_handler.dart';

class PaymentScreen extends StatefulWidget {
  final List<Map<String, dynamic>> cart;
  final double totalAmount;
  final VoidCallback onPaymentSuccess;
  final String deliveryAddress;
  final String deliveryPhone;
  final String deliveryName;
  final String deliveryNotes;

  const PaymentScreen({
    super.key,
    required this.cart,
    required this.totalAmount,
    required this.onPaymentSuccess,
    this.deliveryAddress = '',
    this.deliveryPhone   = '',
    this.deliveryName    = '',
    this.deliveryNotes   = '',
  });

  @override
  State<PaymentScreen> createState() => _PaymentScreenState();
}

class _PaymentScreenState extends State<PaymentScreen> {
  final _formKey = GlobalKey<FormState>();

  final _cardNameCtrl   = TextEditingController();
  final _cardNumberCtrl = TextEditingController();
  final _expiryCtrl     = TextEditingController();
  final _cvvCtrl        = TextEditingController();

  bool _isProcessing   = false;
  bool _showCvvInfo    = false;
  int  _selectedMethod = 0; // 0: Kart, 1: Kapıda Ödeme

  @override
  void dispose() {
    _cardNameCtrl.dispose();
    _cardNumberCtrl.dispose();
    _expiryCtrl.dispose();
    _cvvCtrl.dispose();
    super.dispose();
  }

  /// Kart numarasını 4'lü gruplar halinde formatla
  String _formatCardNumber(String value) {
    value = value.replaceAll(' ', '');
    final buffer = StringBuffer();
    for (int i = 0; i < value.length; i++) {
      if (i > 0 && i % 4 == 0) buffer.write(' ');
      buffer.write(value[i]);
    }
    return buffer.toString();
  }

  Future<void> _processPayment() async {
    if (_selectedMethod == 0 && !_formKey.currentState!.validate()) return;

    setState(() => _isProcessing = true);

    try {
      final user = Supabase.instance.client.auth.currentUser;
      if (user == null) throw Exception('Kullanıcı oturumu bulunamadı.');

      // Simüle bekleme (gerçek ödeme altyapısı entegrasyonu için)
      await Future.delayed(const Duration(seconds: 2));

      // Siparişleri veritabanına ekle
      final orders = widget.cart.map((item) {
        return {
          'buyer_id':      user.id,
          'product_id':    item['id'],
          'seller_vet_id': item['vet_id'],
          'quantity':      item['quantity'],
          'total_price':   (double.tryParse(item['price']?.toString() ?? '0') ?? 0.0) *
                           (item['quantity'] as int),
          'status':  _selectedMethod == 1 ? 'pending' : 'confirmed',
          'address': widget.deliveryAddress,
        };
      }).toList();

      await Supabase.instance.client.from('shop_orders').insert(orders);

      // Stok düşürme
      for (var item in widget.cart) {
        final productId       = item['id'];
        final quantityToDeduct = item['quantity'] as int;

        try {
          final productRes = await Supabase.instance.client
              .from('shop_products')
              .select('stock_count')
              .eq('id', productId)
              .single();

          int currentStock = productRes['stock_count'] ?? 0;
          int newStock = (currentStock - quantityToDeduct).clamp(0, 999999);

          await Supabase.instance.client
              .from('shop_products')
              .update({'stock_count': newStock})
              .eq('id', productId);
        } catch (_) {
          // Demo ürün ise stok güncellemesi başarısız olabilir, geç
        }
      }

      if (mounted) {
        widget.onPaymentSuccess();
        _showSuccessBottomSheet();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Ödeme Hatası: ${ErrorHandler.getMessage(e)}'),
            backgroundColor: AppColors.error,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isProcessing = false);
    }
  }

  void _showSuccessBottomSheet() {
    showModalBottomSheet(
      context: context,
      isDismissible: false,
      enableDrag: false,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (_) => Container(
        padding: const EdgeInsets.all(32),
        decoration: BoxDecoration(
          color: Theme.of(context).scaffoldBackgroundColor,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(32)),
        ),
        child: SafeArea(
          top: false,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 80,
                height: 80,
                decoration: BoxDecoration(
                  color: AppColors.success.withValues(alpha: 0.12),
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.check_circle_rounded, color: AppColors.success, size: 48),
              ),
              const SizedBox(height: 20),
              const Text(
                'Siparişiniz Alındı! 🎉',
                style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              Text(
                _selectedMethod == 1
                    ? 'Siparişiniz kapıda ödeme ile gönderilecek.'
                    : 'Ödemeniz başarıyla tamamlandı.',
                textAlign: TextAlign.center,
                style: TextStyle(color: Theme.of(context).textTheme.bodySmall?.color, fontSize: 15),
              ),
              if (widget.deliveryAddress.isNotEmpty) ...[
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Theme.of(context).cardColor,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: Theme.of(context).dividerColor),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.local_shipping_outlined, color: AppColors.primaryTeal),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text('Teslimat Adresi', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                            const SizedBox(height: 2),
                            Text(widget.deliveryAddress, style: TextStyle(color: Theme.of(context).textTheme.bodySmall?.color, fontSize: 13)),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 28),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () {
                    Navigator.pop(context);     // bottom sheet kapat
                    Navigator.pop(context, true); // payment screen kapat
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primaryTeal,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                  ),
                  child: const Text('Ana Sayfaya Dön', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        title: const Text('Ödeme', style: TextStyle(fontWeight: FontWeight.bold)),
        centerTitle: true,
      ),
      body: Column(
        children: [
          // ── İLERLEME ADIMI ──
          _buildStepIndicator(isDark),

          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 24, 20, 0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [

                  // ── TESLİMAT BİLGİSİ ÖZETİ ──
                  if (widget.deliveryAddress.isNotEmpty || widget.deliveryName.isNotEmpty)
                    _buildDeliverySummary(isDark),
                  if (widget.deliveryAddress.isNotEmpty || widget.deliveryName.isNotEmpty)
                    const SizedBox(height: 24),

                  // ── ÖDEME YÖNTEMİ SEÇİMİ ──
                  _buildSectionTitle(context, Icons.payment_rounded, 'Ödeme Yöntemi'),
                  const SizedBox(height: 14),
                  _buildPaymentMethodSelector(isDark),
                  const SizedBox(height: 24),

                  // ── KART FORMU ──
                  if (_selectedMethod == 0) ...[
                    _buildSectionTitle(context, Icons.credit_card_rounded, 'Kart Bilgileri'),
                    const SizedBox(height: 14),
                    _buildCardForm(isDark),
                    const SizedBox(height: 24),
                  ],

                  // ── KAPIDA ÖDEME BİLGİ KUTUSU ──
                  if (_selectedMethod == 1) ...[
                    _buildCashOnDeliveryInfo(isDark),
                    const SizedBox(height: 24),
                  ],

                  // ── TUTAR ──
                  _buildAmountCard(isDark),
                  const SizedBox(height: 32),
                ],
              ),
            ),
          ),

          // ── ÖDE BUTONU ──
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
          _buildStep(2, 'Adres', isCompleted: true, isDark: isDark),
          _buildStepLine(isCompleted: true),
          _buildStep(3, 'Ödeme', isActive: true, isDark: isDark),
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
            color: isActive ? AppColors.primaryTeal : isCompleted ? AppColors.success : Colors.grey,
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

  Widget _buildDeliverySummary(bool isDark) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.primaryTeal.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.primaryTeal.withValues(alpha: 0.2)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.location_on_rounded, color: AppColors.primaryTeal, size: 22),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Teslimat Bilgileri', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: AppColors.primaryTeal)),
                if (widget.deliveryName.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text(widget.deliveryName, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
                ],
                if (widget.deliveryPhone.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Row(
                    children: [
                      const Icon(Icons.phone_outlined, size: 13, color: Colors.grey),
                      const SizedBox(width: 4),
                      Text(widget.deliveryPhone, style: const TextStyle(fontSize: 13, color: Colors.grey)),
                    ],
                  ),
                ],
                if (widget.deliveryAddress.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(widget.deliveryAddress, style: TextStyle(color: Theme.of(context).textTheme.bodySmall?.color, fontSize: 13)),
                ],
                if (widget.deliveryNotes.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      const Icon(Icons.sticky_note_2_outlined, size: 13, color: Colors.grey),
                      const SizedBox(width: 4),
                      Expanded(child: Text(widget.deliveryNotes, style: const TextStyle(fontSize: 12, color: Colors.grey))),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPaymentMethodSelector(bool isDark) {
    return Row(
      children: [
        Expanded(child: _buildMethodCard(0, Icons.credit_card_rounded, 'Kredi / Banka\nKartı', isDark)),
        const SizedBox(width: 12),
        Expanded(child: _buildMethodCard(1, Icons.local_shipping_outlined, 'Kapıda\nÖdeme', isDark)),
      ],
    );
  }

  Widget _buildMethodCard(int index, IconData icon, String label, bool isDark) {
    final isSelected = _selectedMethod == index;
    return GestureDetector(
      onTap: () => setState(() => _selectedMethod = index),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(vertical: 18, horizontal: 12),
        decoration: BoxDecoration(
          color: isSelected
              ? AppColors.primaryTeal.withValues(alpha: 0.1)
              : Theme.of(context).cardColor,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isSelected ? AppColors.primaryTeal : Theme.of(context).dividerColor,
            width: isSelected ? 2 : 1,
          ),
          boxShadow: isSelected
              ? [BoxShadow(color: AppColors.primaryTeal.withValues(alpha: 0.15), blurRadius: 8, offset: const Offset(0, 4))]
              : [],
        ),
        child: Column(
          children: [
            Icon(icon, color: isSelected ? AppColors.primaryTeal : Colors.grey, size: 28),
            const SizedBox(height: 8),
            Text(
              label,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 12,
                fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                color: isSelected ? AppColors.primaryTeal : Colors.grey,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCardForm(bool isDark) {
    return Form(
      key: _formKey,
      child: Column(
        children: [
          // Kart önizlemesi
          _buildCardPreview(isDark),
          const SizedBox(height: 20),

          // Kart üzerindeki isim
          TextFormField(
            controller: _cardNameCtrl,
            textCapitalization: TextCapitalization.characters,
            decoration: _inputDecoration('Kart Üzerindeki İsim', Icons.badge_outlined),
            validator: (v) => (v == null || v.trim().isEmpty) ? 'İsim gerekli' : null,
          ),
          const SizedBox(height: 14),

          // Kart numarası
          TextFormField(
            controller: _cardNumberCtrl,
            keyboardType: TextInputType.number,
            inputFormatters: [
              FilteringTextInputFormatter.digitsOnly,
              LengthLimitingTextInputFormatter(16),
              _CardNumberFormatter(),
            ],
            decoration: _inputDecoration('Kart Numarası', Icons.credit_card_rounded, hint: '0000 0000 0000 0000'),
            onChanged: (_) => setState(() {}),
            validator: (v) {
              final clean = v?.replaceAll(' ', '') ?? '';
              return clean.length < 16 ? 'Geçerli kart numarası girin' : null;
            },
          ),
          const SizedBox(height: 14),

          Row(
            children: [
              Expanded(
                child: TextFormField(
                  controller: _expiryCtrl,
                  keyboardType: TextInputType.datetime,
                  inputFormatters: [
                    FilteringTextInputFormatter.digitsOnly,
                    LengthLimitingTextInputFormatter(4),
                    _ExpiryDateFormatter(),
                  ],
                  decoration: _inputDecoration('Son Kull. Tarihi', Icons.date_range_rounded, hint: 'AA/YY'),
                  validator: (v) => (v == null || v.length < 5) ? 'Eksik' : null,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: TextFormField(
                  controller: _cvvCtrl,
                  keyboardType: TextInputType.number,
                  obscureText: true,
                  inputFormatters: [
                    FilteringTextInputFormatter.digitsOnly,
                    LengthLimitingTextInputFormatter(3),
                  ],
                  decoration: _inputDecoration('CVV', Icons.security_rounded).copyWith(
                    suffixIcon: GestureDetector(
                      onTap: () => setState(() => _showCvvInfo = !_showCvvInfo),
                      child: const Icon(Icons.help_outline_rounded, size: 18, color: Colors.grey),
                    ),
                  ),
                  validator: (v) => (v == null || v.length < 3) ? 'Eksik' : null,
                ),
              ),
            ],
          ),
          if (_showCvvInfo) ...[
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              decoration: BoxDecoration(
                color: AppColors.primaryTeal.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Row(
                children: const [
                  Icon(Icons.info_outline, color: AppColors.primaryTeal, size: 16),
                  SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'CVV kartınızın arka yüzündeki 3 haneli güvenlik kodudur.',
                      style: TextStyle(fontSize: 12, color: AppColors.primaryTeal),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildCardPreview(bool isDark) {
    final cardText = _cardNumberCtrl.text.isEmpty
        ? '•••• •••• •••• ••••'
        : _cardNumberCtrl.text.padRight(19, '•').substring(0, 19);
    final nameText = _cardNameCtrl.text.isEmpty ? 'AD SOYAD' : _cardNameCtrl.text.toUpperCase();
    final expiryText = _expiryCtrl.text.isEmpty ? 'AA/YY' : _expiryCtrl.text;

    return Container(
      width: double.infinity,
      height: 180,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF1A73E8), Color(0xFF0D47A1)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.blue.withValues(alpha: 0.35),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('VetApp Card', style: TextStyle(color: Colors.white70, fontSize: 14, fontWeight: FontWeight.w500)),
              Container(
                width: 44,
                height: 28,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: const Icon(Icons.credit_card, color: Colors.white, size: 20),
              ),
            ],
          ),
          const Spacer(),
          Text(
            cardText,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 20,
              fontWeight: FontWeight.bold,
              letterSpacing: 2,
              fontFamily: 'monospace',
            ),
          ),
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Kart Sahibi', style: TextStyle(color: Colors.white54, fontSize: 10)),
                  Text(nameText, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13)),
                ],
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  const Text('Son Kull.', style: TextStyle(color: Colors.white54, fontSize: 10)),
                  Text(expiryText, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13)),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildCashOnDeliveryInfo(bool isDark) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.accentGold.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.accentGold.withValues(alpha: 0.3)),
      ),
      child: Column(
        children: [
          const Icon(Icons.local_shipping_rounded, color: AppColors.accentGold, size: 40),
          const SizedBox(height: 12),
          const Text('Kapıda Ödeme', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18, color: AppColors.accentGold)),
          const SizedBox(height: 8),
          Text(
            'Ürünleriniz teslimat adresinize gönderilecek ve kapıda ödeme yapabileceksiniz. Nakit veya kart ile ödeme kabul edilmektedir.',
            textAlign: TextAlign.center,
            style: TextStyle(color: Theme.of(context).textTheme.bodySmall?.color, fontSize: 13),
          ),
        ],
      ),
    );
  }

  Widget _buildAmountCard(bool isDark) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.primaryTeal.withValues(alpha: 0.25)),
        boxShadow: [
          BoxShadow(
            color: AppColors.primaryTeal.withValues(alpha: isDark ? 0.15 : 0.06),
            blurRadius: 12,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Ürün Tutarı', style: TextStyle(color: Theme.of(context).textTheme.bodySmall?.color)),
              Text('₺${widget.totalAmount.toStringAsFixed(2)}'),
            ],
          ),
          const SizedBox(height: 6),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Kargo', style: TextStyle(color: Theme.of(context).textTheme.bodySmall?.color)),
              const Text('Ücretsiz', style: TextStyle(color: AppColors.success, fontWeight: FontWeight.bold)),
            ],
          ),
          const SizedBox(height: 10),
          const Divider(height: 1),
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('TOPLAM', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
              Text(
                '₺${widget.totalAmount.toStringAsFixed(2)}',
                style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: AppColors.primaryTeal),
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

  InputDecoration _inputDecoration(String label, IconData icon, {String? hint}) {
    return InputDecoration(
      labelText: label,
      hintText: hint,
      prefixIcon: Icon(icon),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(16)),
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
    );
  }

  Widget _buildBottomBar(bool isDark) {
    final label = _selectedMethod == 1
        ? 'Siparişi Onayla'
        : '₺${widget.totalAmount.toStringAsFixed(2)} Öde';

    return Container(
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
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
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: _isProcessing ? null : _processPayment,
                icon: _isProcessing
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                      )
                    : Icon(_selectedMethod == 1 ? Icons.local_shipping_rounded : Icons.lock_rounded, size: 20),
                label: Text(
                  _isProcessing ? 'İşleniyor...' : label,
                  style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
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
            const SizedBox(height: 10),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.shield_rounded, color: AppColors.success, size: 14),
                const SizedBox(width: 6),
                const Text('256-bit SSL ile Güvenli Ödeme', style: TextStyle(color: Colors.grey, fontSize: 11)),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

// ── Kart Numarası Formatlayıcı ──
class _CardNumberFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(TextEditingValue old, TextEditingValue newValue) {
    final text = newValue.text.replaceAll(' ', '');
    final buffer = StringBuffer();
    for (int i = 0; i < text.length; i++) {
      if (i > 0 && i % 4 == 0) buffer.write(' ');
      buffer.write(text[i]);
    }
    final formatted = buffer.toString();
    return newValue.copyWith(
      text: formatted,
      selection: TextSelection.collapsed(offset: formatted.length),
    );
  }
}

// ── Son Kullanma Tarihi Formatlayıcı ──
class _ExpiryDateFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(TextEditingValue old, TextEditingValue newValue) {
    var text = newValue.text;
    if (text.length == 2 && old.text.length == 1) {
      text = '$text/';
    }
    return newValue.copyWith(
      text: text,
      selection: TextSelection.collapsed(offset: text.length),
    );
  }
}
