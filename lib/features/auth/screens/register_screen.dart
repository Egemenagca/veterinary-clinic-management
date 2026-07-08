// lib/features/auth/screens/register_screen.dart

import 'dart:io';
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:image_picker/image_picker.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:vet_app/core/theme/app_theme.dart';
import 'package:vet_app/features/home/screens/home_screen.dart';
import 'package:vet_app/core/utils/error_handler.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  // Form Kontrolcüleri
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _nameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _clinicNameController = TextEditingController();
  final _cityController = TextEditingController();
  final _addressController = TextEditingController();
  final _ibanController = TextEditingController();
  final _consultationFeeController = TextEditingController();
  final _diplomaNoController = TextEditingController();
  final _specialtyController = TextEditingController();
  File? _selectedDocument;

  bool _isLoading = false;
  bool _obscurePassword = true;
  String _userType = 'user';
  int _currentStep = 0;

  final PageController _pageController = PageController();

  Future<void> _pickDocument() async {
    final picker = ImagePicker();
    final pickedFile = await picker.pickImage(source: ImageSource.gallery);
    if (pickedFile != null) {
      if (mounted) {
        setState(() {
          _selectedDocument = File(pickedFile.path);
        });
      }
    }
  }

  void _nextStep() {
    // Adım 0 doğrulama
    if (_currentStep == 0) {
      // kullanıcı tipi zaten seçili, devam
    }
    // Adım 1 doğrulama
    if (_currentStep == 1) {
      final name = _nameController.text.trim();
      final email = _emailController.text.trim();
      final password = _passwordController.text.trim();

      if (name.isEmpty || email.isEmpty || password.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Lütfen ad soyad, e-posta ve şifre alanlarını doldurun.')),
        );
        return;
      }
      if (password.length < 6) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Şifre en az 6 karakter olmalıdır.')),
        );
        return;
      }
    }

    final maxSteps = _userType == 'vet' ? 3 : 2;
    if (_currentStep < maxSteps - 1) {
      setState(() => _currentStep++);
      _pageController.animateToPage(_currentStep, duration: const Duration(milliseconds: 350), curve: Curves.easeOutCubic);
    } else {
      _signUp();
    }
  }

  void _previousStep() {
    if (_currentStep > 0) {
      setState(() => _currentStep--);
      _pageController.animateToPage(_currentStep, duration: const Duration(milliseconds: 350), curve: Curves.easeOutCubic);
    } else {
      Navigator.pop(context);
    }
  }

  // KAYIT FONKSİYONU
  Future<void> _signUp() async {
    final email = _emailController.text.trim();
    final password = _passwordController.text.trim();
    final name = _nameController.text.trim();
    final phone = _phoneController.text.trim();
    final clinic = _clinicNameController.text.trim();
    final city = _cityController.text.trim();
    final address = _addressController.text.trim();
    final iban = _ibanController.text.trim();
    final feeStr = _consultationFeeController.text.trim();
    final consultationFee = double.tryParse(feeStr) ?? 0.0;
    final diplomaNo = _diplomaNoController.text.trim();
    final specialty = _specialtyController.text.trim();

    if (email.isEmpty || password.isEmpty || name.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Lütfen temel bilgileri doldurun.')),
      );
      return;
    }

    if (_userType == 'vet') {
      if (clinic.isEmpty || address.isEmpty || diplomaNo.isEmpty || specialty.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Lütfen klinik adı, adres, diploma no ve uzmanlık alanını girin.')),
        );
        return;
      }
      if (_selectedDocument == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Lütfen veteriner olduğunuzu doğrulayan bir belge yükleyin.')),
        );
        return;
      }
    }

    setState(() {
      _isLoading = true;
    });

    try {
      // 1. Supabase Auth ile Kullanıcı Oluştur
      final AuthResponse res = await Supabase.instance.client.auth.signUp(
        email: email,
        password: password,
        data: {
          'full_name': name,
          'role': _userType,
        },
      );

      final userId = res.user?.id;

      if (userId != null) {
        String? documentUrl;
        
        // Eğer verterinerse belgeyi storage'a yükle
        if (_userType == 'vet' && _selectedDocument != null) {
          final fileName = 'vet_${userId}_${DateTime.now().millisecondsSinceEpoch}.jpg';
          await Supabase.instance.client.storage
              .from('vet_documents')
              .upload(fileName, _selectedDocument!);
          documentUrl = Supabase.instance.client.storage
              .from('vet_documents')
              .getPublicUrl(fileName);
        }

        // 2. 'profiles' Tablosunu Güncelle veya Oluştur (Upsert)
        String? fcmToken;
        try {
          fcmToken = await FirebaseMessaging.instance.getToken();
        } catch (_) {}

        final profileData = <String, dynamic>{
          'id': userId,
          'full_name': name,
          'role': _userType == 'vet' ? 'vet' : 'owner',
          'phone': phone,
          'vet_status': _userType == 'vet' ? 'pending' : 'approved',
          'fcm_token': fcmToken,
        };

        // Veteriner ise ek alanları ekle
        if (_userType == 'vet') {
          profileData.addAll({
            'clinic_name': clinic,
            'city': city,
            'address': address,
            'iban': iban,
            'consultation_fee': consultationFee,
            'document_url': documentUrl,
          });
        }

        await Supabase.instance.client.from('profiles').upsert(profileData);

        if (_userType == 'vet') {
          // 3. 'vets' Tablosuna Veri Ekle
          await Supabase.instance.client.from('vets').insert({
            'id': userId,
            'clinic_name': clinic,
            'specialty': specialty,
            'diploma_no': diplomaNo,
            'address': address,
            'is_verified': false,
          });
        }

        if (mounted) {
          if (_userType == 'vet') {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('Kayıt Başarılı! Hesabınız admin onayından sonra aktif olacaktır.'),
                backgroundColor: AppColors.success,
                duration: Duration(seconds: 4),
              ),
            );
          } else {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('Kayıt Başarılı! Ana sayfaya yönlendiriliyor...'),
                backgroundColor: AppColors.success,
              ),
            );
          }

          // Giriş yapılmış kullanıcıyı ana sayfaya gönder
          Navigator.pushAndRemoveUntil(
            context,
            MaterialPageRoute(builder: (context) => const HomeScreen()),
            (route) => false,
          );
        }
      }
    } on AuthException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(ErrorHandler.getMessage(e)),
            backgroundColor: AppColors.error,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(ErrorHandler.getMessage(e)),
            backgroundColor: AppColors.error,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    _nameController.dispose();
    _phoneController.dispose();
    _clinicNameController.dispose();
    _cityController.dispose();
    _addressController.dispose();
    _ibanController.dispose();
    _consultationFeeController.dispose();
    _diplomaNoController.dispose();
    _specialtyController.dispose();
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final totalSteps = _userType == 'vet' ? 3 : 2;

    return Scaffold(
      body: Container(
        width: double.infinity,
        height: double.infinity,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: isDark
                ? [const Color(0xFF0A2E2E), const Color(0xFF0F1117)]
                : [const Color(0xFF1A9E9C), const Color(0xFF0A5453)],
          ),
        ),
        child: SafeArea(
          child: Column(
            children: [
              // === TOP BAR ===
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
                child: Row(
                  children: [
                    IconButton(
                      onPressed: _previousStep,
                      icon: const Icon(Icons.arrow_back_ios_new_rounded, color: Colors.white, size: 20),
                    ),
                    const Spacer(),
                    Text(
                      'Yeni Hesap',
                      style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w700),
                    ),
                    const Spacer(),
                    const SizedBox(width: 48),
                  ],
                ),
              ),

              // === STEP INDICATOR ===
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 40, vertical: 8),
                child: Row(
                  children: List.generate(totalSteps, (index) {
                    final isActive = index <= _currentStep;
                    return Expanded(
                      child: Container(
                        height: 4,
                        margin: EdgeInsets.only(right: index < totalSteps - 1 ? 8 : 0),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(2),
                          color: isActive
                              ? AppColors.accentGold
                              : Colors.white.withValues(alpha: 0.2),
                        ),
                      ),
                    );
                  }),
                ),
              ),
              const SizedBox(height: 8),

              // === PAGE CONTENT ===
              Expanded(
                child: PageView(
                  controller: _pageController,
                  physics: const NeverScrollableScrollPhysics(),
                  children: [
                    _buildStep0UserType(isDark),
                    _buildStep1BasicInfo(isDark),
                    if (_userType == 'vet') _buildStep2VetInfo(isDark),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // =============================================
  // STEP 0: Kullanıcı Tipi Seçimi
  // =============================================
  Widget _buildStep0UserType(bool isDark) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        children: [
          const SizedBox(height: 20),
          Icon(Icons.waving_hand_rounded, size: 48, color: AppColors.accentGold),
          const SizedBox(height: 16),
          Text(
            'Hoş Geldiniz!',
            style: TextStyle(fontSize: 28, fontWeight: FontWeight.w800, color: Colors.white),
          ),
          const SizedBox(height: 8),
          Text(
            'Siz hangisisiniz?',
            style: TextStyle(fontSize: 16, color: Colors.white.withValues(alpha: 0.7)),
          ),
          const SizedBox(height: 40),

          // Hayvan Sahibi Kartı
          _buildTypeCard(
            isSelected: _userType == 'user',
            icon: Icons.pets_rounded,
            title: 'Hayvan Sahibi',
            subtitle: 'Evcil hayvanlarınız için randevu alın ve sağlık takibi yapın',
            color: AppColors.primaryTealLight,
            onTap: () => setState(() => _userType = 'user'),
            isDark: isDark,
          ),
          const SizedBox(height: 16),

          // Veteriner Kartı
          _buildTypeCard(
            isSelected: _userType == 'vet',
            icon: Icons.medical_services_rounded,
            title: 'Veteriner Hekim',
            subtitle: 'Kliniğinizi kaydedin, randevuları yönetin ve hastalarınızı takip edin',
            color: AppColors.accentGold,
            onTap: () => setState(() => _userType = 'vet'),
            isDark: isDark,
          ),

          const SizedBox(height: 40),

          // Devam butonu
          _buildNextButton('Devam Et'),
        ],
      ),
    );
  }

  Widget _buildTypeCard({
    required bool isSelected,
    required IconData icon,
    required String title,
    required String subtitle,
    required Color color,
    required VoidCallback onTap,
    required bool isDark,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeOutCubic,
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: isSelected
              ? color.withValues(alpha: 0.15)
              : Colors.white.withValues(alpha: isDark ? 0.05 : 0.08),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isSelected ? color : Colors.white.withValues(alpha: 0.1),
            width: isSelected ? 2 : 1,
          ),
        ),
        child: Row(
          children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 250),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: isSelected ? color.withValues(alpha: 0.2) : Colors.white.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Icon(icon, size: 28, color: isSelected ? color : Colors.white.withValues(alpha: 0.5)),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: Colors.white)),
                  const SizedBox(height: 4),
                  Text(subtitle, style: TextStyle(fontSize: 12, color: Colors.white.withValues(alpha: 0.6))),
                ],
              ),
            ),
            AnimatedContainer(
              duration: const Duration(milliseconds: 250),
              width: 24,
              height: 24,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: isSelected ? color : Colors.white.withValues(alpha: 0.3), width: 2),
                color: isSelected ? color : Colors.transparent,
              ),
              child: isSelected
                  ? const Icon(Icons.check_rounded, size: 16, color: Colors.white)
                  : null,
            ),
          ],
        ),
      ),
    );
  }

  // =============================================
  // STEP 1: Temel Bilgiler
  // =============================================
  Widget _buildStep1BasicInfo(bool isDark) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Temel Bilgiler', style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800, color: Colors.white)),
          const SizedBox(height: 6),
          Text(
            'Hesap oluşturmak için bilgilerinizi girin',
            style: TextStyle(fontSize: 14, color: Colors.white.withValues(alpha: 0.6)),
          ),
          const SizedBox(height: 28),

          _buildGlassField(controller: _nameController, label: 'Ad Soyad', icon: Icons.person_outline_rounded, isDark: isDark),
          const SizedBox(height: 14),
          _buildGlassField(controller: _emailController, label: 'E-posta', icon: Icons.email_outlined, keyboardType: TextInputType.emailAddress, isDark: isDark),
          const SizedBox(height: 14),
          _buildGlassField(
            controller: _passwordController,
            label: 'Şifre (min. 6 karakter)',
            icon: Icons.lock_outline_rounded,
            obscureText: _obscurePassword,
            isDark: isDark,
            suffixIcon: IconButton(
              icon: Icon(_obscurePassword ? Icons.visibility_off_outlined : Icons.visibility_outlined, color: Colors.white.withValues(alpha: 0.5), size: 20),
              onPressed: () => setState(() => _obscurePassword = !_obscurePassword),
            ),
          ),
          const SizedBox(height: 14),
          _buildGlassField(controller: _phoneController, label: 'Telefon', icon: Icons.phone_outlined, keyboardType: TextInputType.phone, isDark: isDark),
          const SizedBox(height: 32),

          _buildNextButton(_userType == 'vet' ? 'Devam Et' : 'Kayıt Ol'),
        ],
      ),
    );
  }

  // =============================================
  // STEP 2: Veteriner Ek Bilgileri
  // =============================================
  Widget _buildStep2VetInfo(bool isDark) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Klinik Bilgileri', style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800, color: Colors.white)),
          const SizedBox(height: 6),
          Text(
            'Veteriner kliniğinizin bilgilerini girin',
            style: TextStyle(fontSize: 14, color: Colors.white.withValues(alpha: 0.6)),
          ),
          const SizedBox(height: 28),

          _buildGlassField(controller: _clinicNameController, label: 'Klinik Adı', icon: Icons.local_hospital_outlined, isDark: isDark),
          const SizedBox(height: 14),
          _buildGlassField(controller: _specialtyController, label: 'Uzmanlık Alanı', icon: Icons.star_outline_rounded, isDark: isDark),
          const SizedBox(height: 14),
          _buildGlassField(controller: _diplomaNoController, label: 'Diploma / Kayıt No', icon: Icons.badge_outlined, isDark: isDark),
          const SizedBox(height: 14),
          _buildGlassField(controller: _cityController, label: 'Şehir', icon: Icons.location_city_outlined, isDark: isDark),
          const SizedBox(height: 14),
          _buildGlassField(controller: _addressController, label: 'Açık Adres', icon: Icons.home_outlined, isDark: isDark, maxLines: 2),
          const SizedBox(height: 14),
          _buildGlassField(controller: _ibanController, label: 'IBAN No', icon: Icons.account_balance_outlined, isDark: isDark),
          const SizedBox(height: 14),
          _buildGlassField(controller: _consultationFeeController, label: 'Online Danışmanlık Ücreti (TL)', icon: Icons.payments_outlined, keyboardType: const TextInputType.numberWithOptions(decimal: true), isDark: isDark),
          const SizedBox(height: 20),

          // Belge Yükleme
          GestureDetector(
            onTap: _pickDocument,
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: _selectedDocument != null
                      ? AppColors.success.withValues(alpha: 0.6)
                      : Colors.white.withValues(alpha: 0.15),
                  width: 1.5,
                  strokeAlign: BorderSide.strokeAlignCenter,
                ),
              ),
              child: Column(
                children: [
                  Icon(
                    _selectedDocument != null ? Icons.check_circle_outline_rounded : Icons.cloud_upload_outlined,
                    size: 36,
                    color: _selectedDocument != null ? AppColors.success : Colors.white.withValues(alpha: 0.5),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    _selectedDocument != null ? 'Belge Yüklendi ✓ (Değiştir)' : 'Diploma veya Çalışma Belgesi Yükle',
                    style: TextStyle(
                      color: _selectedDocument != null ? AppColors.success : Colors.white.withValues(alpha: 0.7),
                      fontWeight: FontWeight.w600,
                      fontSize: 14,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Zorunlu alan',
                    style: TextStyle(color: AppColors.accentGold.withValues(alpha: 0.8), fontSize: 11),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 32),

          _buildNextButton('Kayıt Ol'),
        ],
      ),
    );
  }

  // === GLASS FIELD ===
  Widget _buildGlassField({
    required TextEditingController controller,
    required String label,
    required IconData icon,
    required bool isDark,
    bool obscureText = false,
    TextInputType? keyboardType,
    Widget? suffixIcon,
    int maxLines = 1,
  }) {
    return TextField(
      controller: controller,
      obscureText: obscureText,
      keyboardType: keyboardType,
      maxLines: maxLines,
      style: const TextStyle(color: Colors.white, fontSize: 15),
      cursorColor: AppColors.accentGold,
      decoration: InputDecoration(
        labelText: label,
        labelStyle: TextStyle(color: Colors.white.withValues(alpha: 0.6), fontWeight: FontWeight.w500, fontSize: 14),
        prefixIcon: Icon(icon, color: Colors.white.withValues(alpha: 0.5), size: 20),
        suffixIcon: suffixIcon,
        filled: true,
        fillColor: Colors.white.withValues(alpha: 0.08),
        contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: Colors.white.withValues(alpha: 0.15)),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: Colors.white.withValues(alpha: 0.15)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: AppColors.accentGold.withValues(alpha: 0.8), width: 1.5),
        ),
      ),
    );
  }

  // === NEXT BUTTON ===
  Widget _buildNextButton(String label) {
    return Container(
      width: double.infinity,
      height: 54,
      decoration: BoxDecoration(
        gradient: AppColors.primaryGradient,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: AppColors.primaryTeal.withValues(alpha: 0.4),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: ElevatedButton(
        onPressed: _isLoading ? null : _nextStep,
        style: ElevatedButton.styleFrom(
          backgroundColor: Colors.transparent,
          shadowColor: Colors.transparent,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        ),
        child: _isLoading
            ? const SizedBox(
                width: 24,
                height: 24,
                child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2.5),
              )
            : Text(
                label,
                style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: Colors.white),
              ),
      ),
    );
  }
}
