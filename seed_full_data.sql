-- ==============================================================================
-- VETAPP - KAPSAMLI DEMO VERİ EKLEMESİ (FULL SEED)
-- Tüm tabloları dolduran tam seed script'i.
-- Supabase Dashboard -> SQL Editor'e yapıştırıp "Run" butonuna basın.
-- ==============================================================================

CREATE EXTENSION IF NOT EXISTS pgcrypto;
CREATE EXTENSION IF NOT EXISTS "uuid-ossp";

DO $$
DECLARE
  -- ── Veteriner ID'leri ──
  v_vet1_id  uuid := 'a1000000-0000-0000-0000-000000000001';
  v_vet2_id  uuid := 'a1000000-0000-0000-0000-000000000002';
  v_vet3_id  uuid := 'a1000000-0000-0000-0000-000000000003';

  -- ── Hayvan Sahibi ID'leri ──
  v_owner1_id uuid := 'b2000000-0000-0000-0000-000000000001';
  v_owner2_id uuid := 'b2000000-0000-0000-0000-000000000002';
  v_owner3_id uuid := 'b2000000-0000-0000-0000-000000000003';
  v_owner4_id uuid := 'b2000000-0000-0000-0000-000000000004';

  -- ── Hayvan ID'leri ──
  v_pet1_id  uuid := 'c3000000-0000-0000-0000-000000000001';
  v_pet2_id  uuid := 'c3000000-0000-0000-0000-000000000002';
  v_pet3_id  uuid := 'c3000000-0000-0000-0000-000000000003';
  v_pet4_id  uuid := 'c3000000-0000-0000-0000-000000000004';
  v_pet5_id  uuid := 'c3000000-0000-0000-0000-000000000005';
  v_pet6_id  uuid := 'c3000000-0000-0000-0000-000000000006';
  v_pet7_id  uuid := 'c3000000-0000-0000-0000-000000000007';
  v_pet8_id  uuid := 'c3000000-0000-0000-0000-000000000008';

  -- ── Randevu ID'leri ──
  v_appt1_id uuid := 'd4000000-0000-0000-0000-000000000001';
  v_appt2_id uuid := 'd4000000-0000-0000-0000-000000000002';
  v_appt3_id uuid := 'd4000000-0000-0000-0000-000000000003';
  v_appt4_id uuid := 'd4000000-0000-0000-0000-000000000004';
  v_appt5_id uuid := 'd4000000-0000-0000-0000-000000000005';
  v_appt6_id uuid := 'd4000000-0000-0000-0000-000000000006';
  v_appt7_id uuid := 'd4000000-0000-0000-0000-000000000007';
  v_appt8_id uuid := 'd4000000-0000-0000-0000-000000000008';
  v_appt9_id uuid := 'd4000000-0000-0000-0000-000000000009';
  v_appt10_id uuid := 'd4000000-0000-0000-0000-000000000010';
  v_appt11_id uuid := 'd4000000-0000-0000-0000-000000000011';
  v_appt12_id uuid := 'd4000000-0000-0000-0000-000000000012';

  -- ── Ürün ID'leri ──
  v_prod1_id  uuid := 'e5000000-0000-0000-0000-000000000001';
  v_prod2_id  uuid := 'e5000000-0000-0000-0000-000000000002';
  v_prod3_id  uuid := 'e5000000-0000-0000-0000-000000000003';
  v_prod4_id  uuid := 'e5000000-0000-0000-0000-000000000004';
  v_prod5_id  uuid := 'e5000000-0000-0000-0000-000000000005';
  v_prod6_id  uuid := 'e5000000-0000-0000-0000-000000000006';
  v_prod7_id  uuid := 'e5000000-0000-0000-0000-000000000007';
  v_prod8_id  uuid := 'e5000000-0000-0000-0000-000000000008';
  v_prod9_id  uuid := 'e5000000-0000-0000-0000-000000000009';
  v_prod10_id uuid := 'e5000000-0000-0000-0000-000000000010';
  v_prod11_id uuid := 'e5000000-0000-0000-0000-000000000011';
  v_prod12_id uuid := 'e5000000-0000-0000-0000-000000000012';

  -- ── Sohbet Oturumu ID'leri ──
  v_sess1_id  uuid := 'f6000000-0000-0000-0000-000000000001';
  v_sess2_id  uuid := 'f6000000-0000-0000-0000-000000000002';
  v_sess3_id  uuid := 'f6000000-0000-0000-0000-000000000003';
  v_sess4_id  uuid := 'f6000000-0000-0000-0000-000000000004';

  -- ── Kayıp İlan ID'leri ──
  v_lost1_id  uuid := 'a7000000-0000-0000-0000-000000000001';
  v_lost2_id  uuid := 'a7000000-0000-0000-0000-000000000002';
  v_lost3_id  uuid := 'a7000000-0000-0000-0000-000000000003';
  v_lost4_id  uuid := 'a7000000-0000-0000-0000-000000000004';
  v_lost5_id  uuid := 'a7000000-0000-0000-0000-000000000005';

BEGIN

-- ==============================================================================
-- 1. AUTH.USERS — Kullanıcı hesapları
-- ==============================================================================
INSERT INTO auth.users (
  id, instance_id, aud, role, email,
  encrypted_password, email_confirmed_at,
  raw_app_meta_data, raw_user_meta_data,
  created_at, updated_at
)
VALUES
  -- Veterinerler
  (v_vet1_id, '00000000-0000-0000-0000-000000000000', 'authenticated', 'authenticated',
   'vet1@vetapp.com', crypt('password123', gen_salt('bf')), now(),
   '{"provider":"email"}', '{"full_name":"Dr. Ayşe Yılmaz","role":"vet"}', now(), now()),

  (v_vet2_id, '00000000-0000-0000-0000-000000000000', 'authenticated', 'authenticated',
   'vet2@vetapp.com', crypt('password123', gen_salt('bf')), now(),
   '{"provider":"email"}', '{"full_name":"Dr. Burak Kaya","role":"vet"}', now(), now()),

  (v_vet3_id, '00000000-0000-0000-0000-000000000000', 'authenticated', 'authenticated',
   'vet3@vetapp.com', crypt('password123', gen_salt('bf')), now(),
   '{"provider":"email"}', '{"full_name":"Dr. Ceyda Demir","role":"vet"}', now(), now()),

  -- Hayvan Sahipleri
  (v_owner1_id, '00000000-0000-0000-0000-000000000000', 'authenticated', 'authenticated',
   'owner1@vetapp.com', crypt('password123', gen_salt('bf')), now(),
   '{"provider":"email"}', '{"full_name":"Ahmet Can","role":"owner"}', now(), now()),

  (v_owner2_id, '00000000-0000-0000-0000-000000000000', 'authenticated', 'authenticated',
   'owner2@vetapp.com', crypt('password123', gen_salt('bf')), now(),
   '{"provider":"email"}', '{"full_name":"Elif Tekin","role":"owner"}', now(), now()),

  (v_owner3_id, '00000000-0000-0000-0000-000000000000', 'authenticated', 'authenticated',
   'owner3@vetapp.com', crypt('password123', gen_salt('bf')), now(),
   '{"provider":"email"}', '{"full_name":"Mehmet Çelik","role":"owner"}', now(), now()),

  (v_owner4_id, '00000000-0000-0000-0000-000000000000', 'authenticated', 'authenticated',
   'owner4@vetapp.com', crypt('password123', gen_salt('bf')), now(),
   '{"provider":"email"}', '{"full_name":"Zeynep Şahin","role":"owner"}', now(), now())

ON CONFLICT (id) DO NOTHING;


-- ==============================================================================
-- 2. PROFILES — Profil bilgileri (Trigger varsa zaten oluşur, yoksa elle)
-- ==============================================================================
INSERT INTO public.profiles (id, full_name, role, phone, city, address, clinic_name, vet_status, consultation_fee)
VALUES
  (v_vet1_id,   'Dr. Ayşe Yılmaz',  'vet',   '0532 111 22 33', 'İstanbul', 'Kadıköy, Moda, İstanbul',   'Mutlu Patiler Kliniği',           'approved', 350.00),
  (v_vet2_id,   'Dr. Burak Kaya',   'vet',   '0532 222 33 44', 'Ankara',   'Çankaya, Ankara',             'Pati Dostu Veteriner',            'approved', 250.00),
  (v_vet3_id,   'Dr. Ceyda Demir',  'vet',   '0532 333 44 55', 'İzmir',    'Karşıyaka, İzmir',            'Güvenilir Eller Veteriner Kliniği','approved', 400.00),
  (v_owner1_id, 'Ahmet Can',        'owner', '0555 444 55 66', 'İstanbul', 'Beşiktaş, İstanbul',          NULL, 'approved', 0),
  (v_owner2_id, 'Elif Tekin',       'owner', '0555 555 66 77', 'Ankara',   'Kızılay, Ankara',             NULL, 'approved', 0),
  (v_owner3_id, 'Mehmet Çelik',     'owner', '0555 666 77 88', 'İzmir',    'Bornova, İzmir',              NULL, 'approved', 0),
  (v_owner4_id, 'Zeynep Şahin',     'owner', '0555 777 88 99', 'İstanbul', 'Şişli, İstanbul',             NULL, 'approved', 0)
ON CONFLICT (id) DO UPDATE SET
  full_name = EXCLUDED.full_name,
  role = EXCLUDED.role,
  phone = EXCLUDED.phone,
  city = EXCLUDED.city,
  address = EXCLUDED.address,
  clinic_name = EXCLUDED.clinic_name,
  vet_status = EXCLUDED.vet_status,
  consultation_fee = EXCLUDED.consultation_fee;


-- ==============================================================================
-- 3. VETS — Veteriner detayları
-- ==============================================================================
INSERT INTO public.vets (id, clinic_name, specialty, diploma_no, address, lat, lng, is_verified, rating)
VALUES
  (v_vet1_id, 'Mutlu Patiler Kliniği',            'Dahiliye ve Cerrahi', 'DIP-2024-001', 'Kadıköy, İstanbul', 40.9803, 29.0221, true, 4.9),
  (v_vet2_id, 'Pati Dostu Veteriner',             'Ortopedi',            'DIP-2024-002', 'Çankaya, Ankara',   39.9208, 32.8541, true, 4.7),
  (v_vet3_id, 'Güvenilir Eller Veteriner Kliniği','Dermatoloji',         'DIP-2024-003', 'Karşıyaka, İzmir',  38.4530, 27.1128, true, 4.8)
ON CONFLICT (id) DO UPDATE SET
  clinic_name = EXCLUDED.clinic_name,
  specialty   = EXCLUDED.specialty,
  lat = EXCLUDED.lat,
  lng = EXCLUDED.lng,
  is_verified = EXCLUDED.is_verified,
  rating = EXCLUDED.rating;


-- ==============================================================================
-- 4. PETS — Evcil hayvanlar (aşı, kilo, ilaç JSONB bilgileri dahil)
-- ==============================================================================
INSERT INTO public.pets (
  id, owner_id, name, type, breed, birth_date, image_url,
  vaccine_info, weight_info, medication_info, is_deleted
)
VALUES
  -- Ahmet Can'ın hayvanları
  (v_pet1_id, v_owner1_id, 'Pamuk', 'Kedi', 'Van Kedisi', '2021-05-10',
   'https://images.unsplash.com/photo-1514888286974-6c03e2ca1dba?w=400',
   '[
     {"id":"vac_p1_1","name":"Karma Aşı (DHPPi)","date":"2024-03-15T10:00:00Z","next_date":"2025-03-15T10:00:00Z"},
     {"id":"vac_p1_2","name":"Kuduz Aşısı","date":"2024-01-10T10:00:00Z","next_date":"2025-01-10T10:00:00Z"},
     {"id":"vac_p1_3","name":"FeLV (Kedi Lösemi)","date":"2023-11-05T10:00:00Z","next_date":"2024-11-05T10:00:00Z"}
   ]'::jsonb,
   '[
     {"id":"w_p1_1","date":"2024-01-01T10:00:00Z","weight":3.8},
     {"id":"w_p1_2","date":"2024-02-01T10:00:00Z","weight":3.9},
     {"id":"w_p1_3","date":"2024-03-01T10:00:00Z","weight":4.1},
     {"id":"w_p1_4","date":"2024-04-01T10:00:00Z","weight":4.2},
     {"id":"w_p1_5","date":"2024-05-01T10:00:00Z","weight":4.0},
     {"id":"w_p1_6","date":"2024-06-01T10:00:00Z","weight":4.3}
   ]'::jsonb,
   '[
     {"id":"m_p1_1","name":"Omega-3 Takviye","dosage":"1 kapsül / gün","frequency":"Günlük","is_active":true},
     {"id":"m_p1_2","name":"Probiyotik","dosage":"2 ml","frequency":"Haftada 3 kez","is_active":false}
   ]'::jsonb,
   false),

  (v_pet2_id, v_owner1_id, 'Karabaş', 'Köpek', 'Kangal', '2019-08-15',
   'https://images.unsplash.com/photo-1543466835-00a7907e9de1?w=400',
   '[
     {"id":"vac_p2_1","name":"Karma Aşı (DHPPiL)","date":"2024-04-20T10:00:00Z","next_date":"2025-04-20T10:00:00Z"},
     {"id":"vac_p2_2","name":"Kuduz Aşısı","date":"2024-02-14T10:00:00Z","next_date":"2025-02-14T10:00:00Z"},
     {"id":"vac_p2_3","name":"Bordetella","date":"2023-09-01T10:00:00Z","next_date":"2024-09-01T10:00:00Z"}
   ]'::jsonb,
   '[
     {"id":"w_p2_1","date":"2024-01-01T10:00:00Z","weight":35.0},
     {"id":"w_p2_2","date":"2024-02-01T10:00:00Z","weight":35.5},
     {"id":"w_p2_3","date":"2024-03-01T10:00:00Z","weight":36.1},
     {"id":"w_p2_4","date":"2024-04-01T10:00:00Z","weight":36.0},
     {"id":"w_p2_5","date":"2024-05-01T10:00:00Z","weight":35.8},
     {"id":"w_p2_6","date":"2024-06-01T10:00:00Z","weight":36.2}
   ]'::jsonb,
   '[
     {"id":"m_p2_1","name":"Eklem Destekleyici (Glukozamin)","dosage":"1 tablet / gün","frequency":"Günlük","is_active":true},
     {"id":"m_p2_2","name":"Pire Damlası","dosage":"1 pipet","frequency":"Aylık","is_active":true}
   ]'::jsonb,
   false),

  -- Elif Tekin'in hayvanları
  (v_pet3_id, v_owner2_id, 'Duman', 'Kedi', 'British Shorthair', '2022-01-20',
   'https://images.unsplash.com/photo-1573865526739-10659fec78a5?w=400',
   '[
     {"id":"vac_p3_1","name":"Karma Aşı (DHPPi)","date":"2024-05-05T10:00:00Z","next_date":"2025-05-05T10:00:00Z"},
     {"id":"vac_p3_2","name":"FeLV (Kedi Lösemi)","date":"2024-01-20T10:00:00Z","next_date":"2025-01-20T10:00:00Z"}
   ]'::jsonb,
   '[
     {"id":"w_p3_1","date":"2024-01-01T10:00:00Z","weight":5.2},
     {"id":"w_p3_2","date":"2024-02-01T10:00:00Z","weight":5.4},
     {"id":"w_p3_3","date":"2024-03-01T10:00:00Z","weight":5.5},
     {"id":"w_p3_4","date":"2024-04-01T10:00:00Z","weight":5.3},
     {"id":"w_p3_5","date":"2024-05-01T10:00:00Z","weight":5.6},
     {"id":"w_p3_6","date":"2024-06-01T10:00:00Z","weight":5.7}
   ]'::jsonb,
   '[
     {"id":"m_p3_1","name":"Taurin Takviye","dosage":"0.5 ml / gün","frequency":"Günlük","is_active":true}
   ]'::jsonb,
   false),

  (v_pet4_id, v_owner2_id, 'Boncuk', 'Kuş', 'Muhabbet Kuşu', '2023-03-05',
   'https://images.unsplash.com/photo-1552728089-57169600a061?w=400',
   '[
     {"id":"vac_p4_1","name":"Newcastle Hastalığı Aşısı","date":"2024-03-05T10:00:00Z","next_date":"2025-03-05T10:00:00Z"}
   ]'::jsonb,
   '[
     {"id":"w_p4_1","date":"2024-01-01T10:00:00Z","weight":0.045},
     {"id":"w_p4_2","date":"2024-03-01T10:00:00Z","weight":0.047},
     {"id":"w_p4_3","date":"2024-05-01T10:00:00Z","weight":0.050}
   ]'::jsonb,
   '[]'::jsonb,
   false),

  -- Mehmet Çelik'in hayvanları
  (v_pet5_id, v_owner3_id, 'Tarçın', 'Köpek', 'Golden Retriever', '2020-11-12',
   'https://images.unsplash.com/photo-1552053831-71594a27632d?w=400',
   '[
     {"id":"vac_p5_1","name":"Karma Aşı (DHPPiL)","date":"2024-02-28T10:00:00Z","next_date":"2025-02-28T10:00:00Z"},
     {"id":"vac_p5_2","name":"Kuduz Aşısı","date":"2023-11-12T10:00:00Z","next_date":"2024-11-12T10:00:00Z"},
     {"id":"vac_p5_3","name":"Lyme Hastalığı","date":"2024-04-10T10:00:00Z","next_date":"2025-04-10T10:00:00Z"}
   ]'::jsonb,
   '[
     {"id":"w_p5_1","date":"2024-01-01T10:00:00Z","weight":28.5},
     {"id":"w_p5_2","date":"2024-02-01T10:00:00Z","weight":29.0},
     {"id":"w_p5_3","date":"2024-03-01T10:00:00Z","weight":29.2},
     {"id":"w_p5_4","date":"2024-04-01T10:00:00Z","weight":29.5},
     {"id":"w_p5_5","date":"2024-05-01T10:00:00Z","weight":29.3},
     {"id":"w_p5_6","date":"2024-06-01T10:00:00Z","weight":29.8}
   ]'::jsonb,
   '[
     {"id":"m_p5_1","name":"Balık Yağı Kapsülü","dosage":"2 kapsül / gün","frequency":"Günlük","is_active":true},
     {"id":"m_p5_2","name":"Kene ve Pire Tableti","dosage":"1 tablet","frequency":"Aylık","is_active":true},
     {"id":"m_p5_3","name":"Sakinleştirici (Stres için)","dosage":"1 tablet","frequency":"Gerektiğinde","is_active":false}
   ]'::jsonb,
   false),

  (v_pet6_id, v_owner3_id, 'Mia', 'Kedi', 'Tekir', '2022-07-08',
   'https://images.unsplash.com/photo-1513360371669-4adf3dd7dff8?w=400',
   '[
     {"id":"vac_p6_1","name":"Karma Aşı (DHPPi)","date":"2024-07-08T10:00:00Z","next_date":"2025-07-08T10:00:00Z"},
     {"id":"vac_p6_2","name":"FeLV (Kedi Lösemi)","date":"2024-01-15T10:00:00Z","next_date":"2025-01-15T10:00:00Z"},
     {"id":"vac_p6_3","name":"FIV (Kedi AIDS)","date":"2023-07-08T10:00:00Z","next_date":"2024-07-08T10:00:00Z"}
   ]'::jsonb,
   '[
     {"id":"w_p6_1","date":"2024-01-01T10:00:00Z","weight":3.5},
     {"id":"w_p6_2","date":"2024-02-01T10:00:00Z","weight":3.6},
     {"id":"w_p6_3","date":"2024-03-01T10:00:00Z","weight":3.7},
     {"id":"w_p6_4","date":"2024-04-01T10:00:00Z","weight":3.7},
     {"id":"w_p6_5","date":"2024-05-01T10:00:00Z","weight":3.8},
     {"id":"w_p6_6","date":"2024-06-01T10:00:00Z","weight":3.9}
   ]'::jsonb,
   '[
     {"id":"m_p6_1","name":"Vitamin B Kompleks","dosage":"1 ml / gün","frequency":"Günlük","is_active":true}
   ]'::jsonb,
   false),

  -- Zeynep Şahin'in hayvanları
  (v_pet7_id, v_owner4_id, 'Max', 'Köpek', 'Yorkshire Terrier', '2018-04-30',
   'https://images.unsplash.com/photo-1537151625747-768eb6cf92b2?w=400',
   '[
     {"id":"vac_p7_1","name":"Karma Aşı (DHPPiL)","date":"2024-05-10T10:00:00Z","next_date":"2025-05-10T10:00:00Z"},
     {"id":"vac_p7_2","name":"Kuduz Aşısı","date":"2024-04-30T10:00:00Z","next_date":"2025-04-30T10:00:00Z"}
   ]'::jsonb,
   '[
     {"id":"w_p7_1","date":"2024-01-01T10:00:00Z","weight":4.8},
     {"id":"w_p7_2","date":"2024-02-01T10:00:00Z","weight":4.7},
     {"id":"w_p7_3","date":"2024-03-01T10:00:00Z","weight":4.9},
     {"id":"w_p7_4","date":"2024-04-01T10:00:00Z","weight":5.0},
     {"id":"w_p7_5","date":"2024-05-01T10:00:00Z","weight":4.9},
     {"id":"w_p7_6","date":"2024-06-01T10:00:00Z","weight":5.1}
   ]'::jsonb,
   '[
     {"id":"m_p7_1","name":"Eklem Destekleyici","dosage":"0.5 tablet / gün","frequency":"Günlük","is_active":true},
     {"id":"m_p7_2","name":"Diş Macunu Tableti","dosage":"1 tablet","frequency":"Haftada 3 kez","is_active":true},
     {"id":"m_p7_3","name":"Kalp İlacı (Önleyici)","dosage":"1 tablet","frequency":"Aylık","is_active":true}
   ]'::jsonb,
   false),

  (v_pet8_id, v_owner4_id, 'Şanslı', 'Kedi', 'Siyam', '2023-09-01',
   'https://images.unsplash.com/photo-1513245543132-31f507417b26?w=400',
   '[
     {"id":"vac_p8_1","name":"Karma Aşı (DHPPi)","date":"2024-09-01T10:00:00Z","next_date":"2025-09-01T10:00:00Z"},
     {"id":"vac_p8_2","name":"FeLV (Kedi Lösemi)","date":"2024-03-01T10:00:00Z","next_date":"2025-03-01T10:00:00Z"}
   ]'::jsonb,
   '[
     {"id":"w_p8_1","date":"2024-01-01T10:00:00Z","weight":2.8},
     {"id":"w_p8_2","date":"2024-02-01T10:00:00Z","weight":3.0},
     {"id":"w_p8_3","date":"2024-03-01T10:00:00Z","weight":3.2},
     {"id":"w_p8_4","date":"2024-04-01T10:00:00Z","weight":3.3},
     {"id":"w_p8_5","date":"2024-05-01T10:00:00Z","weight":3.5},
     {"id":"w_p8_6","date":"2024-06-01T10:00:00Z","weight":3.6}
   ]'::jsonb,
   '[
     {"id":"m_p8_1","name":"Yavru Kedi Vitamini","dosage":"1 ml / gün","frequency":"Günlük","is_active":true}
   ]'::jsonb,
   false)

ON CONFLICT (id) DO UPDATE SET
  vaccine_info    = EXCLUDED.vaccine_info,
  weight_info     = EXCLUDED.weight_info,
  medication_info = EXCLUDED.medication_info;


-- ==============================================================================
-- 5. APPOINTMENTS — Randevular (geçmiş + gelecek, farklı statüler)
-- ==============================================================================
INSERT INTO public.appointments (id, owner_id, vet_id, pet_id, appointment_date, status, notes)
VALUES
  -- Onaylanmış / Gelecek
  (v_appt1_id,  v_owner1_id, v_vet1_id, v_pet1_id,  NOW() + INTERVAL '2 days',   'confirmed', 'Yıllık genel kontrol'),
  (v_appt2_id,  v_owner1_id, v_vet2_id, v_pet2_id,  NOW() + INTERVAL '5 days',   'confirmed', 'Aşı takviyesi'),
  (v_appt3_id,  v_owner2_id, v_vet1_id, v_pet3_id,  NOW() + INTERVAL '1 day',    'pending',   'İlk muayene'),
  (v_appt4_id,  v_owner2_id, v_vet3_id, v_pet4_id,  NOW() + INTERVAL '10 days',  'confirmed', 'Tüy dökülmesi şikayeti'),
  (v_appt5_id,  v_owner3_id, v_vet1_id, v_pet5_id,  NOW() + INTERVAL '3 days',   'confirmed', 'Kene tedavisi'),
  (v_appt6_id,  v_owner3_id, v_vet2_id, v_pet6_id,  NOW() + INTERVAL '7 days',   'pending',   NULL),
  (v_appt7_id,  v_owner4_id, v_vet3_id, v_pet7_id,  NOW() + INTERVAL '4 days',   'confirmed', 'Yaşlı köpek kontrolü'),
  (v_appt8_id,  v_owner4_id, v_vet1_id, v_pet8_id,  NOW() + INTERVAL '14 days',  'pending',   'Sterilizasyon öncesi muayene'),

  -- Tamamlanmış / Geçmiş
  (v_appt9_id,  v_owner1_id, v_vet1_id, v_pet1_id,  NOW() - INTERVAL '30 days',  'completed', 'Kuduz aşısı yapıldı'),
  (v_appt10_id, v_owner2_id, v_vet2_id, v_pet3_id,  NOW() - INTERVAL '15 days',  'completed', 'Genel muayene — sağlıklı'),
  (v_appt11_id, v_owner3_id, v_vet1_id, v_pet5_id,  NOW() - INTERVAL '45 days',  'completed', 'Karma aşı uygulandı'),
  (v_appt12_id, v_owner4_id, v_vet3_id, v_pet7_id,  NOW() - INTERVAL '7 days',   'cancelled', 'Randevu iptal - hasta hasta')

ON CONFLICT (id) DO NOTHING;


-- ==============================================================================
-- 6. MEDICAL RECORDS — Tıbbi kayıtlar
-- ==============================================================================
INSERT INTO public.medical_records (pet_id, vet_id, record_type, title, description, cost)
VALUES
  -- Pamuk
  (v_pet1_id, v_vet1_id, 'Muayene',  'Yıllık Genel Muayene',         'Tüm sistemler sağlıklı. Kilo normal.', 350.00),
  (v_pet1_id, v_vet1_id, 'Tahlil',   'Kan Tahlili',                  'Hemogram ve biyokimya parametreleri normal sınırlarda.', 250.00),

  -- Karabaş
  (v_pet2_id, v_vet1_id, 'Muayene',  'Ortopedi Kontrolü',            'Sol arka bacakta hafif topallık. İstirahat önerildi.', 400.00),
  (v_pet2_id, v_vet2_id, 'Röntgen',  'Sol Arka Bacak Röntgeni',      'Eklem bölgesinde minimal dejenerasyon gözlemlendi.', 600.00),
  (v_pet2_id, v_vet2_id, 'Tahlil',   'Eklem Sıvısı Analizi',        'İnflamasyon göstergesi hafif yüksek. İlaç başlandı.', 300.00),

  -- Duman
  (v_pet3_id, v_vet1_id, 'Muayene',  'İlk Muayene',                  'Genç ve sağlıklı kedi. Aşı takvimi tamamlandı.', 300.00),
  (v_pet3_id, v_vet3_id, 'Tahlil',   'FeLV / FIV Testi',            'Her iki test negatif. Olumlu sonuç.', 200.00),

  -- Tarçın
  (v_pet5_id, v_vet1_id, 'Muayene',  'Kene Tespiti Sonrası Muayene', 'Kene çıkarıldı. Bölge temizlendi. Antibiyotik başlandı.', 450.00),
  (v_pet5_id, v_vet1_id, 'Tahlil',   'Lyme Hastalığı Testi',        'Negatif. Harika haber!', 280.00),

  -- Max
  (v_pet7_id, v_vet3_id, 'Muayene',  'Yaşlı Köpek Sağlık Taraması', '6 yaşlı köpek için kapsamlı tarama yapıldı.', 500.00),
  (v_pet7_id, v_vet3_id, 'Tahlil',   'Kalp Fonksiyon Testi',        'EKG normal sınırlarda. 6 ayda bir kontrol önerildi.', 400.00),
  (v_pet7_id, v_vet3_id, 'Röntgen',  'Göğüs Röntgeni',              'Kalp boyutu normal, akciğerler temiz.', 550.00),

  -- Şanslı
  (v_pet8_id, v_vet1_id, 'Muayene',  'Sterilizasyon Öncesi Muayene','Genel anestezi riski düşük. Operasyon onaylandı.', 350.00);


-- ==============================================================================
-- 7. PET DIETS — Beslenme planları
-- ==============================================================================
INSERT INTO public.pet_diets (pet_id, food_name, food_type, daily_amount_grams, calories_per_100g, notes, is_active)
VALUES
  -- Pamuk (kedi)
  (v_pet1_id, 'Royal Canin Indoor Adult', 'Kuru Mama', 60.0, 370.0, 'Sabah 30g, Akşam 30g', true),
  (v_pet1_id, 'Sheba Tavuklu Yaş Mama',  'Yaş Mama',  85.0, 85.0,  'Öğlen ara öğün olarak', false),

  -- Karabaş (köpek)
  (v_pet2_id, 'Pro Plan Large Breed',     'Kuru Mama', 450.0, 355.0, 'Sabah 200g, Akşam 250g. Su yanında bulundurulmalı.', true),
  (v_pet2_id, 'Tavuk ve Pirinç (Ev Yapımı)', 'Ev Yapımı', 200.0, 180.0, 'Haftada 2 kez ek öğün', false),
  (v_pet2_id, 'Omega-3 Balık Yağı Kapsülü', 'Takviye', 5.0, 900.0, 'Günlük 1 kapsül mama ile karıştır', true),

  -- Duman (kedi)
  (v_pet3_id, 'Hill''s Science Diet Kedi', 'Kuru Mama', 70.0, 360.0, 'Serbest besleme', true),

  -- Tarçın (köpek)
  (v_pet5_id, 'Eukanuba Large Breed Adult', 'Kuru Mama', 380.0, 350.0, 'Sabah 180g, Akşam 200g', true),
  (v_pet5_id, 'Kaynak Suyu ile Haşlanmış Tavuk', 'Ev Yapımı', 100.0, 165.0, 'Haftada 3 kez ekstra protein', false),
  (v_pet5_id, 'Glukozamin Takviyesi', 'Takviye', 3.0, 0.0, 'Eklem desteği için sabahları', true),

  -- Mia (kedi)
  (v_pet6_id, 'Whiskas Genç Kedi Maması', 'Kuru Mama', 55.0, 375.0, 'Sabah 25g, Akşam 30g', true),

  -- Max (köpek)
  (v_pet7_id, 'Royal Canin Small Adult',  'Kuru Mama', 90.0, 380.0, 'Sabah 40g, Akşam 50g', true),
  (v_pet7_id, 'Probiyotik Takviye',       'Takviye',   2.0, 0.0,  'Bağırsak sağlığı için akşam mamasına ekle', true),

  -- Şanslı (kedi yavru)
  (v_pet8_id, 'Royal Canin Kitten',       'Kuru Mama', 40.0, 390.0, 'Küçük öğünler halinde gün içinde 3 kez', true);


-- ==============================================================================
-- 8. SHOP PRODUCTS — Mağaza ürünleri
-- ==============================================================================
INSERT INTO public.shop_products (id, vet_id, name, description, category, price, stock_count, image_url, is_active)
VALUES
  (v_prod1_id,  v_vet1_id, 'Premium Kedi Maması 1.5kg',
   'Kısırlaştırılmış kediler için tavuklu özel beslenme formülü. Düşük kalori.',
   'Mama', 350.00, 25, 'https://images.unsplash.com/photo-1583337130417-3346a1be7dee?w=400', true),

  (v_prod2_id,  v_vet1_id, 'Kedi & Köpek Taşıma Çantası',
   'Uçak standartlarına uygun, dayanıklı fermuarlı taşıma çantası.',
   'Aksesuar', 450.00, 10, 'https://images.unsplash.com/photo-1601758125946-6ec2ef64daf8?w=400', true),

  (v_prod3_id,  v_vet1_id, 'Köpek Ödül Maması (Dana Etli)',
   'Köpek eğitiminde kullanılabilecek yumuşak ve lezzetli ödül parçacıkları.',
   'Mama', 120.00, 50, 'https://images.unsplash.com/photo-1589924691995-400dc9ecc119?w=400', true),

  (v_prod4_id,  v_vet2_id, 'Pire ve Kene Damlası',
   '2-10 kg köpekler için 3 aylık koruyucu damla. Veteriner onaylı.',
   'Sağlık', 180.00, 40, 'https://images.unsplash.com/photo-1628102491629-778571d893a3?w=400', true),

  (v_prod5_id,  v_vet2_id, 'Otomatik Kedi Su Pınarı',
   'Sürekli akan taze su sistemi. Böbrek sağlığını korur. Sessiz motor.',
   'Aksesuar', 650.00, 15, 'https://images.unsplash.com/photo-1548767797-d8c844163c4c?w=400', true),

  (v_prod6_id,  v_vet2_id, 'Köpek Şampuanı 500ml',
   'Aloe vera ve buğday proteini özlü, hassas ciltler için pH dengeli köpek şampuanı.',
   'Bakım', 95.00, 30, 'https://images.unsplash.com/photo-1583337260546-28b6bf66d004?w=400', true),

  (v_prod7_id,  v_vet3_id, 'Kedi Tırmalama Tahtası',
   'Dayanıklı sisal ip ve ahşap tasarım. Hem tırmalama hem dinlenme platformu.',
   'Aksesuar', 280.00, 20, 'https://images.unsplash.com/photo-1524511751214-b0a384dc9c28?w=400', true),

  (v_prod8_id,  v_vet3_id, 'Eklem Destekleyici Takviye (Glukozamin)',
   'Yaşlı köpekler için glukozamin + kondroitin kombinasyonu. 60 tablet.',
   'Takviye', 420.00, 12, 'https://images.unsplash.com/photo-1584308666744-24d5e165f17a?w=400', true),

  (v_prod9_id,  v_vet3_id, 'Yavru Kedi Süt Tozu',
   'Annesiz kalmış yavru kediler için anne sütü yerine geçen özel formül. 250g.',
   'Takviye', 250.00, 8, 'https://images.unsplash.com/photo-1583337130417-3346a1be7dee?w=400', true),

  (v_prod10_id, v_vet1_id, 'Otomatik Mama Kabı (Zamanlayıcılı)',
   'Zaman ayarlı, porsiyon kontrollü mama kabı. Seyahatte ideal.',
   'Aksesuar', 1200.00, 5, 'https://images.unsplash.com/photo-1516734212186-a967f81ad0d7?w=400', true),

  (v_prod11_id, v_vet2_id, 'Royal Canin Medium Adult 4kg',
   'Orta ırklar için hassas sindirim formulasyonu. Sağlıklı bağışıklık sistemi desteği.',
   'Mama', 780.00, 18, 'https://images.unsplash.com/photo-1589924691995-400dc9ecc119?w=400', true),

  (v_prod12_id, v_vet3_id, 'LED Işıklı Köpek Boyun Tasması',
   'Geceleri görünürlük için USB şarjlı LED tasma. 3 parlaklık ayarı.',
   'Aksesuar', 320.00, 22, 'https://images.unsplash.com/photo-1601758125946-6ec2ef64daf8?w=400', true)

ON CONFLICT (id) DO NOTHING;


-- ==============================================================================
-- 9. SHOP ORDERS — Siparişler
-- ==============================================================================
INSERT INTO public.shop_orders (buyer_id, product_id, seller_vet_id, quantity, total_price, status, address)
VALUES
  (v_owner1_id, v_prod1_id,  v_vet1_id, 2, 700.00,  'delivered',  'Beşiktaş, İstanbul'),
  (v_owner1_id, v_prod5_id,  v_vet2_id, 1, 650.00,  'shipped',    'Beşiktaş, İstanbul'),
  (v_owner2_id, v_prod4_id,  v_vet2_id, 1, 180.00,  'delivered',  'Kızılay, Ankara'),
  (v_owner2_id, v_prod7_id,  v_vet3_id, 1, 280.00,  'confirmed',  'Kızılay, Ankara'),
  (v_owner3_id, v_prod3_id,  v_vet1_id, 3, 360.00,  'delivered',  'Bornova, İzmir'),
  (v_owner3_id, v_prod8_id,  v_vet3_id, 1, 420.00,  'delivered',  'Bornova, İzmir'),
  (v_owner4_id, v_prod10_id, v_vet1_id, 1, 1200.00, 'shipped',    'Şişli, İstanbul'),
  (v_owner4_id, v_prod6_id,  v_vet2_id, 2, 190.00,  'pending',    'Şişli, İstanbul'),
  (v_owner1_id, v_prod11_id, v_vet2_id, 1, 780.00,  'confirmed',  'Beşiktaş, İstanbul'),
  (v_owner2_id, v_prod12_id, v_vet3_id, 1, 320.00,  'delivered',  'Kızılay, Ankara');


-- ==============================================================================
-- 10. REVIEWS — Veteriner değerlendirmeleri
-- ==============================================================================
INSERT INTO public.reviews (vet_id, owner_id, appointment_id, rating, comment)
VALUES
  (v_vet1_id, v_owner1_id, v_appt9_id,  5, 'Dr. Ayşe Hanım son derece ilgili ve sabırlı. Pamuk çok rahat hissetti. Kesinlikle tavsiye ederim!'),
  (v_vet1_id, v_owner3_id, v_appt11_id, 5, 'Harika bir klinik, çok temiz ortam. Tarçın''ı çok iyi ağırladılar.'),
  (v_vet2_id, v_owner2_id, v_appt10_id, 4, 'Güvenilir bir veteriner. Randevu saatine uyuldu, muayene kapsamlıydı.'),
  (v_vet3_id, v_owner4_id, v_appt12_id, 4, 'Telefonda bilgilendirme çok iyiydi. Max için özel beslenme planı hazırlandı.')

ON CONFLICT (vet_id, owner_id) DO UPDATE SET
  rating  = EXCLUDED.rating,
  comment = EXCLUDED.comment;


-- ==============================================================================
-- 11. CHAT SESSIONS — Online danışmanlık oturumları
-- ==============================================================================
INSERT INTO public.chat_sessions (id, owner_id, vet_id, session_price, status)
VALUES
  (v_sess1_id, v_owner1_id, v_vet1_id, 350.00, 'active'),
  (v_sess2_id, v_owner2_id, v_vet2_id, 250.00, 'active'),
  (v_sess3_id, v_owner3_id, v_vet1_id, 350.00, 'closed'),
  (v_sess4_id, v_owner4_id, v_vet3_id, 400.00, 'active')
ON CONFLICT (id) DO NOTHING;


-- ==============================================================================
-- 12. CHAT MESSAGES — Sohbet mesajları
-- ==============================================================================
INSERT INTO public.chat_messages (session_id, sender_id, content, created_at)
VALUES
  -- Oturum 1: Ahmet Can <-> Dr. Ayşe Yılmaz
  (v_sess1_id, v_owner1_id, 'Merhaba Dr. Ayşe Hanım, Pamuk''un yeme alışkanlıkları değişti, endişeliyim.', NOW() - INTERVAL '2 hours'),
  (v_sess1_id, v_vet1_id,   'Merhaba Ahmet Bey! Anlıyorum. Ne zaman başladı bu durum?', NOW() - INTERVAL '1 hour 55 minutes'),
  (v_sess1_id, v_owner1_id, 'Yaklaşık 3 gündür mama yemek istemiyor. Sadece su içiyor.', NOW() - INTERVAL '1 hour 50 minutes'),
  (v_sess1_id, v_vet1_id,   'Başka bir belirti var mı? Kusma, ishal veya uyuşukluk?', NOW() - INTERVAL '1 hour 45 minutes'),
  (v_sess1_id, v_owner1_id, 'Hayır, sadece iştahsızlık. Normal oynuyor ama az yiyor.', NOW() - INTERVAL '1 hour 40 minutes'),
  (v_sess1_id, v_vet1_id,   'Anlaşıldı. Büyük ihtimalle stres kaynaklı olabilir. Evde yeni bir değişiklik oldu mu? Taşınma, misafir gibi?', NOW() - INTERVAL '1 hour 30 minutes'),
  (v_sess1_id, v_owner1_id, 'Geçen hafta ev arkadaşım köpek getirdi. İlişkilendirebildim şimdi!', NOW() - INTERVAL '1 hour 20 minutes'),
  (v_sess1_id, v_vet1_id,   'Evet, tam olarak bu olabilir. Onlara ayrı beslenme alanı açın. 2-3 gün içinde geçmezse lütfen kliniğe getirin.', NOW() - INTERVAL '1 hour 10 minutes'),
  (v_sess1_id, v_owner1_id, 'Çok teşekkür ederim, çok yardımcı oldunuz!', NOW() - INTERVAL '1 hour'),

  -- Oturum 2: Elif Tekin <-> Dr. Burak Kaya
  (v_sess2_id, v_owner2_id, 'Dr. Burak Bey, Duman''ın tüyleri dökülüyor ve cildinde kızarıklık var.', NOW() - INTERVAL '1 day 2 hours'),
  (v_sess2_id, v_vet2_id,   'Merhaba Elif Hanım. Fotoğraf gönderebilir misiniz?', NOW() - INTERVAL '1 day 1 hour 55 minutes'),
  (v_sess2_id, v_owner2_id, 'Evet tabii, hemen gönderiyorum. [Fotoğraf ekte]', NOW() - INTERVAL '1 day 1 hour 50 minutes'),
  (v_sess2_id, v_vet2_id,   'Gördüm. Bu görünüm dermatolojik bir sorun gibi. Allerji olabilir. Mama markasını değiştirdiniz mi son dönemde?', NOW() - INTERVAL '1 day 1 hour 40 minutes'),
  (v_sess2_id, v_owner2_id, 'Evet 2 hafta önce farklı bir mama denedim.', NOW() - INTERVAL '1 day 1 hour 35 minutes'),
  (v_sess2_id, v_vet2_id,   'O zaman eski mamaya dönün. Eğer 1 hafta içinde düzelmezse kliniğe gelin, deri testi yapalım.', NOW() - INTERVAL '1 day 1 hour 25 minutes'),
  (v_sess2_id, v_owner2_id, 'Anladım, hemen değiştireceğim. İyi günler!', NOW() - INTERVAL '1 day 1 hour 20 minutes'),

  -- Oturum 4: Zeynep Şahin <-> Dr. Ceyda Demir
  (v_sess4_id, v_owner4_id, 'Merhaba, Max''in sık sık öksürdüğünü fark ettim.', NOW() - INTERVAL '3 hours'),
  (v_sess4_id, v_vet3_id,   'Merhaba Zeynep Hanım. Öksürük ne zaman oluyor? Yemek sonrası mı, geceleri mi?', NOW() - INTERVAL '2 hours 55 minutes'),
  (v_sess4_id, v_owner4_id, 'Daha çok egzersiz sonrası öksürüyor. Yürüyüşten dönünce başlıyor.', NOW() - INTERVAL '2 hours 50 minutes'),
  (v_sess4_id, v_vet3_id,   'Yaşlı köpeklerde görülen bir tablo. Kalp kontrolü önerebilirim. Ne zaman randevu alabiliriz?', NOW() - INTERVAL '2 hours 40 minutes'),
  (v_sess4_id, v_owner4_id, 'Hafta sonuna randevu alabilir miyim?', NOW() - INTERVAL '2 hours 35 minutes'),
  (v_sess4_id, v_vet3_id,   'Cumartesi 14:00 uygun olur. Sisteme işliyorum.', NOW() - INTERVAL '2 hours 30 minutes'),
  (v_sess4_id, v_owner4_id, 'Mükemmel, çok teşekkürler!', NOW() - INTERVAL '2 hours 25 minutes');


-- ==============================================================================
-- 13. LOST & FOUND POSTS — Kayıp/Bulundu ilanları
-- ==============================================================================
INSERT INTO public.lost_found_posts (
  id, user_id, pet_id, post_type, title, description,
  city, contact_phone, image_url, status,
  latitude, longitude, is_deleted
)
VALUES
  (v_lost1_id, v_owner1_id, v_pet1_id,  'lost',
   'Pamuk Kadıköy Moda''da Kayboldu!',
   'Beyaz renkli, sağ gözü mavi sol gözü yeşil Van kedimiz kayboldu. Tasmasında isim etiketi var. Çok uysal, insanlara yaklaşır. Görenlerin arama yapması rica olunur.',
   'İstanbul', '0555 444 55 66', 'https://images.unsplash.com/photo-1514888286974-6c03e2ca1dba?w=400',
   'active', 40.9833, 29.0249, false),

  (v_lost2_id, v_owner2_id, v_pet3_id,  'lost',
   'Duman Çankaya''da Görüldü Mü?',
   'Gri renkli, şişman İngiliz kısa tüylü kedimiz kayıp. Kısık sesi vardır. Görenlerin iletişime geçmesi rica olunur. Maddi ödül verilecektir.',
   'Ankara', '0555 555 66 77', 'https://images.unsplash.com/photo-1573865526739-10659fec78a5?w=400',
   'active', 39.9208, 32.8541, false),

  (v_lost3_id, v_owner3_id, NULL, 'found',
   'Bornova''da Kırmızı Tasmalı Golden Retriever Bulundu',
   'Bornova parkında sahipsiz Golden Retriever cinsi köpek bulundu. Çok uysal ve terbiyeli. Veteriner kontrolünden geçirildi, sağlıklı. Sahibi varsa lütfen iletişime geçsin.',
   'İzmir', '0555 666 77 88', 'https://images.unsplash.com/photo-1552053831-71594a27632d?w=400',
   'active', 38.4590, 27.2234, false),

  (v_lost4_id, v_owner4_id, v_pet8_id,  'lost',
   'Şanslı Şişli Meydanı Civarında Kayboldu',
   'Siyam cinsi, mavi gözlü, krem-kahverengi renkli kedimiz balkondan atlayıp kaçtı. İsmine tepki verir. Çok sosyal bir kedi. Lütfen 7/24 aranabilir.',
   'İstanbul', '0555 777 88 99', 'https://images.unsplash.com/photo-1513245543132-31f507417b26?w=400',
   'active', 41.0603, 28.9877, false),

  (v_lost5_id, v_owner1_id, NULL, 'found',
   'Beşiktaş''ta Hasta Sokak Kedisi Bulundu',
   'Beşiktaş meydanında yaralı halde sokak kedisi bulundu. Veteriner kliniğine teslim edildi. Tedavisi devam ediyor. Sahiplenebilecek olan varsa iletişime geçsin.',
   'İstanbul', '0555 444 55 66', 'https://images.unsplash.com/photo-1513360371669-4adf3dd7dff8?w=400',
   'resolved', 41.0428, 29.0069, false)

ON CONFLICT (id) DO NOTHING;


-- ==============================================================================
-- 14. LOST & FOUND COMMENTS — İlan yorumları (ihbarlar)
-- ==============================================================================
INSERT INTO public.lost_found_comments (lost_found_id, user_id, content)
VALUES
  -- Pamuk için yorumlar
  (v_lost1_id, v_owner2_id, 'Bu sabah Moda sahilinde beyaz bir kedi gördüm, sizinki olabilir! Tasması vardı.'),
  (v_lost1_id, v_owner3_id, 'Kadıköy çarşısı yakınında göründüğünü bir komşum söyledi. Arayın belki.'),
  (v_lost1_id, v_owner4_id, 'Geçen akşam Moda parkında oynarken gördüm buna benzer bir kedi. İyi şanslar!'),

  -- Duman için yorumlar
  (v_lost2_id, v_owner1_id, 'Çankaya belediye binası önünde gördüm buna benzer gri bir kedi, kontrol edin.'),
  (v_lost2_id, v_owner4_id, 'Kızılay metro çıkışında oturuyordu gri bir kedi. Yanına gittiğimde kaçtı.'),

  -- Bornova Golden için yorumlar
  (v_lost3_id, v_owner2_id, 'Bu köpek bizim sokağa girdi dün! Bornova Bostanlı yönünde görüldü.'),

  -- Şanslı için yorumlar
  (v_lost4_id, v_owner2_id, 'Şişli tarafında siyam cinsi kedi gördüm. Çok güzeldi, sizinki olabilir!'),
  (v_lost4_id, v_owner3_id, 'Nişantaşı''nda bir kafe önünde oturuyordu dün. Fotoğrafınıza benziyor.'),
  (v_lost4_id, v_owner1_id, 'Geçen hafta Osmanbey''de mavi gözlü bir kedi görmüştüm. Bakın bir.');


-- ==============================================================================
-- 15. VIDEO CALL SESSIONS — Görüntülü görüşme geçmişi
-- ==============================================================================
INSERT INTO public.video_call_sessions (owner_id, vet_id, session_price, room_name, status, started_at, ended_at)
VALUES
  (v_owner1_id, v_vet1_id, 350.00, 'vetapp-room-ahmet-ayse-001', 'completed',
   NOW() - INTERVAL '5 days 2 hours', NOW() - INTERVAL '5 days 1 hour 30 minutes'),

  (v_owner3_id, v_vet2_id, 250.00, 'vetapp-room-mehmet-burak-002', 'completed',
   NOW() - INTERVAL '10 days 3 hours', NOW() - INTERVAL '10 days 2 hours 45 minutes'),

  (v_owner4_id, v_vet3_id, 400.00, 'vetapp-room-zeynep-ceyda-003', 'active',
   NOW() - INTERVAL '20 minutes', NULL);


END $$;

-- ==============================================================================
-- VET RATINGLERINI GÜNCELLE (Trigger yoksa manuel)
-- ==============================================================================
UPDATE public.vets v
SET rating = sub.avg_rating
FROM (
  SELECT vet_id, ROUND(AVG(rating)::numeric, 2) AS avg_rating
  FROM public.reviews
  GROUP BY vet_id
) sub
WHERE v.id = sub.vet_id;


-- ==============================================================================
-- KONTROL SORGUSU — Kaç satır eklendi?
-- ==============================================================================
SELECT 'profiles'          AS tablo, COUNT(*) AS adet FROM public.profiles
UNION ALL SELECT 'vets',              COUNT(*) FROM public.vets
UNION ALL SELECT 'pets',              COUNT(*) FROM public.pets
UNION ALL SELECT 'appointments',      COUNT(*) FROM public.appointments
UNION ALL SELECT 'medical_records',   COUNT(*) FROM public.medical_records
UNION ALL SELECT 'pet_diets',         COUNT(*) FROM public.pet_diets
UNION ALL SELECT 'shop_products',     COUNT(*) FROM public.shop_products
UNION ALL SELECT 'shop_orders',       COUNT(*) FROM public.shop_orders
UNION ALL SELECT 'reviews',           COUNT(*) FROM public.reviews
UNION ALL SELECT 'chat_sessions',     COUNT(*) FROM public.chat_sessions
UNION ALL SELECT 'chat_messages',     COUNT(*) FROM public.chat_messages
UNION ALL SELECT 'lost_found_posts',  COUNT(*) FROM public.lost_found_posts
UNION ALL SELECT 'lost_found_comments', COUNT(*) FROM public.lost_found_comments
UNION ALL SELECT 'video_call_sessions', COUNT(*) FROM public.video_call_sessions
ORDER BY tablo;
