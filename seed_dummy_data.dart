import 'package:supabase/supabase.dart';
import 'dart:io';

void main() async {
  // Supabase bağlantı bilgileri (test_supabase.dart'tan alınmıştır)
  final supabaseUrl = 'https://nffubsbqliggxcoozbvo.supabase.co';
  final supabaseKey = 'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6Im5mZnVic2JxbGlnZ3hjb296YnZvIiwicm9sZSI6ImFub24iLCJpYXQiOjE3NjMwNTczMDUsImV4cCI6MjA3ODYzMzMwNX0.ZssetRxNg6QUQNeP9SqvsAVMgIcIYwj75-_lRe56fxo';

  final supabase = SupabaseClient(supabaseUrl, supabaseKey);

  try {
    print('1. Sunum verileri yükleniyor...');

    // Rastgele bir benzersiz ID (Email adresi benzersiz olsun diye)
    final randomSuffix = DateTime.now().millisecondsSinceEpoch.toString().substring(8);
    
    final vetEmail = 'vet_$randomSuffix@vetapp.com';
    final ownerEmail = 'owner_$randomSuffix@vetapp.com';
    final password = 'password123';

    // 1. VETERİNER KAYDI
    print('Veteriner kaydediliyor: $vetEmail');
    final vetAuthRes = await supabase.auth.signUp(
      email: vetEmail, 
      password: password,
      data: {'full_name': 'Dr. Ayşe Yılmaz', 'role': 'vet'},
    );
    final vetUser = vetAuthRes.user;
    if (vetUser == null) throw Exception('Veteriner kaydı başarısız oldu.');
    final vetId = vetUser.id;

    // Veteriner Profil ve Vets Tablosunu Güncelleme
    await supabase.from('profiles').update({
      'clinic_name': 'Mutlu Patiler Kliniği',
      'city': 'İstanbul',
      'address': 'Kadıköy, İstanbul',
      'phone': '0532 111 22 33',
      'vet_status': 'approved',
    }).eq('id', vetId);

    await supabase.from('vets').insert({
      'id': vetId,
      'clinic_name': 'Mutlu Patiler Kliniği',
      'specialty': 'Dahiliye',
      'diploma_no': 'DIP-2024-$randomSuffix',
      'address': 'Kadıköy, İstanbul',
      'is_verified': true,
      'rating': 4.8,
    });

    // 2. HAYVAN SAHİBİ KAYDI
    print('Hayvan Sahibi kaydediliyor: $ownerEmail');
    final ownerAuthRes = await supabase.auth.signUp(
      email: ownerEmail, 
      password: password,
      data: {'full_name': 'Ahmet Can', 'role': 'owner'},
    );
    final ownerUser = ownerAuthRes.user;
    if (ownerUser == null) throw Exception('Hayvan sahibi kaydı başarısız oldu.');
    final ownerId = ownerUser.id;

    await supabase.from('profiles').update({
      'city': 'İstanbul',
      'address': 'Beşiktaş, İstanbul',
      'phone': '0555 444 55 66',
    }).eq('id', ownerId);

    // 3. EVCİL HAYVAN EKLEME
    print('Evcil hayvanlar ekleniyor...');
    final pet1Res = await supabase.from('pets').insert({
      'owner_id': ownerId,
      'name': 'Pamuk',
      'type': 'Kedi',
      'breed': 'Van Kedisi',
      'birth_date': DateTime.now().subtract(Duration(days: 365 * 2)).toIso8601String(),
      'image_url': 'https://images.unsplash.com/photo-1514888286974-6c03e2ca1dba', // Örnek resim
    }).select().single();
    final pet1Id = pet1Res['id'];

    final pet2Res = await supabase.from('pets').insert({
      'owner_id': ownerId,
      'name': 'Karabaş',
      'type': 'Köpek',
      'breed': 'Kangal',
      'birth_date': DateTime.now().subtract(Duration(days: 365 * 3)).toIso8601String(),
      'image_url': 'https://images.unsplash.com/photo-1543466835-00a7907e9de1',
    }).select().single();

    // 4. MAĞAZA ÜRÜNLERİ EKLEME
    print('Mağaza ürünleri ekleniyor...');
    await supabase.from('shop_products').insert([
      {
        'vet_id': vetId,
        'name': 'Premium Kedi Maması 1.5kg',
        'description': 'Kısırlaştırılmış kediler için tavuklu özel beslenme.',
        'category': 'Mama',
        'price': 350.00,
        'stock_count': 25,
        'image_url': 'https://images.unsplash.com/photo-1583337130417-3346a1be7dee',
      },
      {
        'vet_id': vetId,
        'name': 'Kedi & Köpek Taşıma Çantası',
        'description': 'Uçak standartlarına uygun, dayanıklı taşıma çantası.',
        'category': 'Aksesuar',
        'price': 450.00,
        'stock_count': 10,
        'image_url': 'https://images.unsplash.com/photo-1600369671167-27b9c6a66a1d',
      }
    ]);

    // 5. KAYIP İLANI EKLEME
    print('Kayıp/Bulundu ilanları ekleniyor...');
    await supabase.from('lost_found_posts').insert({
      'user_id': ownerId,
      'pet_id': pet1Id,
      'post_type': 'lost',
      'title': 'Pamuk Kadıköy Moda''da Kayboldu!',
      'description': 'Beyaz renkli, sağ gözü mavi sol gözü yeşil kedimiz kayboldu. Kırmızı bir tasması var.',
      'city': 'İstanbul',
      'contact_phone': '0555 444 55 66',
      'image_url': 'https://images.unsplash.com/photo-1514888286974-6c03e2ca1dba',
      'status': 'active',
    });

    print('===================================================');
    print('✅ BAŞARILI! SUNUM İÇİN SAHTE VERİLER EKLENDİ.');
    print('===================================================');
    print('Veteriner Girişi:');
    print('E-posta: $vetEmail');
    print('Şifre:   $password');
    print('---------------------------------------------------');
    print('Hayvan Sahibi Girişi:');
    print('E-posta: $ownerEmail');
    print('Şifre:   $password');
    print('===================================================');

  } catch (e) {
    print('Hata oluştu: $e');
  }

  exit(0);
}
