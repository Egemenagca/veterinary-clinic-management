-- ==============================================================================
-- SUNUM İÇİN KAPSAMLI ÖRNEK VERİ EKLEME BETİĞİ (ÇOKLU VERİ)
-- Bu kodu kopyalayıp Supabase Dashboard -> SQL Editor bölümünde çalıştırın.
-- ==============================================================================

CREATE EXTENSION IF NOT EXISTS pgcrypto;

DO $$ 
DECLARE
  -- Veteriner ID'leri
  v_vet1_id uuid := uuid_generate_v4();
  v_vet2_id uuid := uuid_generate_v4();
  v_vet3_id uuid := uuid_generate_v4();
  
  -- Sahip ID'leri
  v_owner1_id uuid := uuid_generate_v4();
  v_owner2_id uuid := uuid_generate_v4();
  v_owner3_id uuid := uuid_generate_v4();
  v_owner4_id uuid := uuid_generate_v4();

  -- Pet ID'leri
  v_pet1_id uuid := uuid_generate_v4();
  v_pet2_id uuid := uuid_generate_v4();
  v_pet3_id uuid := uuid_generate_v4();
  v_pet4_id uuid := uuid_generate_v4();
  v_pet5_id uuid := uuid_generate_v4();
  v_pet6_id uuid := uuid_generate_v4();
  v_pet7_id uuid := uuid_generate_v4();
  v_pet8_id uuid := uuid_generate_v4();

  -- Ürün ID'leri
  v_prod1_id uuid := uuid_generate_v4();
  v_prod2_id uuid := uuid_generate_v4();
  v_prod3_id uuid := uuid_generate_v4();
  v_prod4_id uuid := uuid_generate_v4();
  v_prod5_id uuid := uuid_generate_v4();
  v_prod6_id uuid := uuid_generate_v4();
  v_prod7_id uuid := uuid_generate_v4();
  v_prod8_id uuid := uuid_generate_v4();
  v_prod9_id uuid := uuid_generate_v4();
  v_prod10_id uuid := uuid_generate_v4();

BEGIN
  -- 1. AUTH.USERS TABLOSUNA KULLANICILARI EKLEME
  INSERT INTO auth.users (id, instance_id, aud, role, email, encrypted_password, email_confirmed_at, raw_app_meta_data, raw_user_meta_data, created_at, updated_at)
  VALUES
    -- Veterinerler
    (v_vet1_id, '00000000-0000-0000-0000-000000000000', 'authenticated', 'authenticated', 'vet1@vetapp.com', crypt('password123', gen_salt('bf')), now(), '{"provider":"email"}', '{"full_name": "Dr. Ayşe Yılmaz", "role": "vet"}', now(), now()),
    (v_vet2_id, '00000000-0000-0000-0000-000000000000', 'authenticated', 'authenticated', 'vet2@vetapp.com', crypt('password123', gen_salt('bf')), now(), '{"provider":"email"}', '{"full_name": "Dr. Burak Kaya", "role": "vet"}', now(), now()),
    (v_vet3_id, '00000000-0000-0000-0000-000000000000', 'authenticated', 'authenticated', 'vet3@vetapp.com', crypt('password123', gen_salt('bf')), now(), '{"provider":"email"}', '{"full_name": "Dr. Ceyda Demir", "role": "vet"}', now(), now()),
    
    -- Hayvan Sahipleri
    (v_owner1_id, '00000000-0000-0000-0000-000000000000', 'authenticated', 'authenticated', 'owner1@vetapp.com', crypt('password123', gen_salt('bf')), now(), '{"provider":"email"}', '{"full_name": "Ahmet Can", "role": "owner"}', now(), now()),
    (v_owner2_id, '00000000-0000-0000-0000-000000000000', 'authenticated', 'authenticated', 'owner2@vetapp.com', crypt('password123', gen_salt('bf')), now(), '{"provider":"email"}', '{"full_name": "Elif Tekin", "role": "owner"}', now(), now()),
    (v_owner3_id, '00000000-0000-0000-0000-000000000000', 'authenticated', 'authenticated', 'owner3@vetapp.com', crypt('password123', gen_salt('bf')), now(), '{"provider":"email"}', '{"full_name": "Mehmet Çelik", "role": "owner"}', now(), now()),
    (v_owner4_id, '00000000-0000-0000-0000-000000000000', 'authenticated', 'authenticated', 'owner4@vetapp.com', crypt('password123', gen_salt('bf')), now(), '{"provider":"email"}', '{"full_name": "Zeynep Şahin", "role": "owner"}', now(), now());

  -- 2. PROFİLLERİ GÜNCELLEME
  -- Veterinerler
  UPDATE public.profiles SET clinic_name = 'Mutlu Patiler Kliniği', phone = '0532 111 22 33', city = 'İstanbul', address = 'Kadıköy, Moda, İstanbul', vet_status = 'approved', consultation_fee = 350.0 WHERE id = v_vet1_id;
  UPDATE public.profiles SET clinic_name = 'Pati Dostu Veteriner', phone = '0532 222 33 44', city = 'Ankara', address = 'Çankaya, Ankara', vet_status = 'approved', consultation_fee = 250.0 WHERE id = v_vet2_id;
  UPDATE public.profiles SET clinic_name = 'Güvenilir Eller Veteriner Kliniği', phone = '0532 333 44 55', city = 'İzmir', address = 'Karşıyaka, İzmir', vet_status = 'approved', consultation_fee = 400.0 WHERE id = v_vet3_id;

  -- Sahipler
  UPDATE public.profiles SET phone = '0555 444 55 66', city = 'İstanbul', address = 'Beşiktaş, İstanbul' WHERE id = v_owner1_id;
  UPDATE public.profiles SET phone = '0555 555 66 77', city = 'Ankara', address = 'Kızılay, Ankara' WHERE id = v_owner2_id;
  UPDATE public.profiles SET phone = '0555 666 77 88', city = 'İzmir', address = 'Bornova, İzmir' WHERE id = v_owner3_id;
  UPDATE public.profiles SET phone = '0555 777 88 99', city = 'İstanbul', address = 'Şişli, İstanbul' WHERE id = v_owner4_id;

  -- 3. VETERİNER DETAYLARI TABLOSUNA EKLEME
  INSERT INTO public.vets (id, clinic_name, specialty, diploma_no, address, lat, lng, is_verified, rating)
  VALUES 
    (v_vet1_id, 'Mutlu Patiler Kliniği', 'Dahiliye ve Cerrahi', 'DIP-2024-001', 'Kadıköy, İstanbul', 40.98, 29.02, true, 4.9),
    (v_vet2_id, 'Pati Dostu Veteriner', 'Ortopedi', 'DIP-2024-002', 'Çankaya, Ankara', 39.92, 32.85, true, 4.7),
    (v_vet3_id, 'Güvenilir Eller Veteriner', 'Dermatoloji', 'DIP-2024-003', 'Karşıyaka, İzmir', 38.45, 27.12, true, 5.0);

  -- 4. EVCİL HAYVANLARI EKLEME
  INSERT INTO public.pets (id, owner_id, name, type, breed, birth_date, image_url)
  VALUES 
    (v_pet1_id, v_owner1_id, 'Pamuk', 'Kedi', 'Van Kedisi', '2021-05-10', 'https://images.unsplash.com/photo-1514888286974-6c03e2ca1dba'),
    (v_pet2_id, v_owner1_id, 'Karabaş', 'Köpek', 'Kangal', '2019-08-15', 'https://images.unsplash.com/photo-1543466835-00a7907e9de1'),
    (v_pet3_id, v_owner2_id, 'Duman', 'Kedi', 'British Shorthair', '2022-01-20', 'https://images.unsplash.com/photo-1573865526739-10659fec78a5'),
    (v_pet4_id, v_owner2_id, 'Boncuk', 'Kuş', 'Muhabbet Kuşu', '2023-03-05', 'https://images.unsplash.com/photo-1552728089-57169600a061'),
    (v_pet5_id, v_owner3_id, 'Tarçın', 'Köpek', 'Golden Retriever', '2020-11-12', 'https://images.unsplash.com/photo-1552053831-71594a27632d'),
    (v_pet6_id, v_owner3_id, 'Mia', 'Kedi', 'Tekir', '2022-07-08', 'https://images.unsplash.com/photo-1513360371669-4adf3dd7dff8'),
    (v_pet7_id, v_owner4_id, 'Max', 'Köpek', 'Terrier', '2018-04-30', 'https://images.unsplash.com/photo-1537151625747-768eb6cf92b2'),
    (v_pet8_id, v_owner4_id, 'Şanslı', 'Kedi', 'Siyam', '2023-09-01', 'https://images.unsplash.com/photo-1513245543132-31f507417b26');

  -- 5. MAĞAZA ÜRÜNLERİ EKLEME
  INSERT INTO public.shop_products (id, vet_id, name, description, category, price, stock_count, image_url)
  VALUES 
    (v_prod1_id, v_vet1_id, 'Premium Kedi Maması 1.5kg', 'Kısırlaştırılmış kediler için tavuklu özel beslenme.', 'Mama', 350.00, 25, 'https://images.unsplash.com/photo-1583337130417-3346a1be7dee'),
    (v_prod2_id, v_vet1_id, 'Kedi & Köpek Taşıma Çantası', 'Uçak standartlarına uygun, dayanıklı taşıma çantası.', 'Aksesuar', 450.00, 10, 'https://images.unsplash.com/photo-1600369671167-27b9c6a66a1d'),
    (v_prod3_id, v_vet1_id, 'Köpek Ödül Maması (Dana Etli)', 'Köpek eğitiminde kullanılabilecek yumuşak ödül.', 'Mama', 120.00, 50, 'https://images.unsplash.com/photo-1589924691995-400dc9ecc119'),
    (v_prod4_id, v_vet2_id, 'Pire ve Kene Damlası', '2-10 kg köpekler için koruyucu damla.', 'Sağlık', 180.00, 40, 'https://images.unsplash.com/photo-1628102491629-778571d893a3'),
    (v_prod5_id, v_vet2_id, 'Otomatik Kedi Su Pınarı', 'Sürekli akan taze su ile böbrek sağlığını korur.', 'Aksesuar', 650.00, 15, 'https://images.unsplash.com/photo-1548767797-d8c844163c4c'),
    (v_prod6_id, v_vet2_id, 'Köpek Şampuanı', 'Aloe vera özlü, hassas ciltler için köpek şampuanı.', 'Bakım', 95.00, 30, 'https://images.unsplash.com/photo-1583337260546-28b6bf66d004'),
    (v_prod7_id, v_vet3_id, 'Kedi Tırmalama Tahtası', 'Dayanıklı ve şık tasarımlı tırmalama direği.', 'Aksesuar', 280.00, 20, 'https://images.unsplash.com/photo-1524511751214-b0a384dc9c28'),
    (v_prod8_id, v_vet3_id, 'Eklem Destekleyici Takviye', 'Yaşlı köpekler için glukozamin takviyesi.', 'Takviye', 420.00, 12, 'https://images.unsplash.com/photo-1584308666744-24d5e165f17a'),
    (v_prod9_id, v_vet3_id, 'Yavru Kedi Süt Tozu', 'Annesiz kalmış yavru kediler için anne sütü yerine geçer.', 'Takviye', 250.00, 8, 'https://images.unsplash.com/photo-1583337130417-3346a1be7dee'),
    (v_prod10_id, v_vet1_id, 'Otomatik Mama Kabı', 'Zaman ayarlı porsiyon kontrollü mama kabı.', 'Aksesuar', 1200.00, 5, 'https://images.unsplash.com/photo-1516734212186-a967f81ad0d7');

  -- 6. KAYIP / BULUNDU İLANLARI EKLEME
  INSERT INTO public.lost_found_posts (user_id, pet_id, post_type, title, description, city, contact_phone, image_url, status)
  VALUES 
    (v_owner1_id, v_pet1_id, 'lost', 'Pamuk Kadıköy Moda''da Kayboldu!', 'Beyaz renkli, sağ gözü mavi sol gözü yeşil kedimiz kayboldu.', 'İstanbul', '0555 444 55 66', 'https://images.unsplash.com/photo-1514888286974-6c03e2ca1dba', 'active'),
    (v_owner2_id, v_pet3_id, 'lost', 'Duman Çankaya''da Görüldü!', 'Gri renkli şişman kedimiz Duman kayıp. Görenlerin ulaşması rica olunur.', 'Ankara', '0555 555 66 77', 'https://images.unsplash.com/photo-1573865526739-10659fec78a5', 'active'),
    (v_owner3_id, null, 'found', 'Bornova''da Golden Retriever Bulundu', 'Kırmızı tasmalı ve çok uysal bir köpek bulundu.', 'İzmir', '0555 666 77 88', 'https://images.unsplash.com/photo-1552053831-71594a27632d', 'active'),
    (v_owner4_id, v_pet8_id, 'lost', 'Şanslı Şişli Meydanı Civarında Kayboldu', 'Siyam cinsi kedimiz balkondan atlayıp kaçmış olabilir.', 'İstanbul', '0555 777 88 99', 'https://images.unsplash.com/photo-1513245543132-31f507417b26', 'active'),
    (v_owner1_id, null, 'found', 'Sokakta Hasta Kedi Bulundu', 'Durumu çok kötü değil ancak veteriner kliniğine teslim ettim.', 'İstanbul', '0555 444 55 66', 'https://images.unsplash.com/photo-1513360371669-4adf3dd7dff8', 'resolved');

END $$;
