-- 1. PROFILES TABLOSUNA YENİ SÜTUNLAR EKLENMESİ
ALTER TABLE public.profiles 
ADD COLUMN IF NOT EXISTS address TEXT,
ADD COLUMN IF NOT EXISTS iban TEXT,
ADD COLUMN IF NOT EXISTS document_url TEXT,
ADD COLUMN IF NOT EXISTS vet_status TEXT DEFAULT 'approved',
ADD COLUMN IF NOT EXISTS consultation_fee DECIMAL(10, 2) DEFAULT 0.0;

-- 2. VET STATUS TRIGGER (Veteriner ise pending yap, değilse approved)
-- Not: Kayıt sırasında backend'den de (vet_status: 'pending') göndereceğiz, bu sadece bir güvenlik/default adımıdır.

-- 3. HAYVANLAR (PETS) TABLOSUNA SOFT DELETE EKLENMESİ
ALTER TABLE public.pets
ADD COLUMN IF NOT EXISTS is_deleted BOOLEAN DEFAULT false;

-- 4. HAYVAN TÜRLERİ (PET SPECIES) TABLOSU
CREATE TABLE IF NOT EXISTS public.pet_species (
    id SERIAL PRIMARY KEY,
    name TEXT NOT NULL UNIQUE,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT timezone('utc'::text, now())
);

-- Admin için örnek türler:
INSERT INTO public.pet_species (name) VALUES ('Köpek'), ('Kedi'), ('Kuş'), ('Kemirgen'), ('Sürüngen') ON CONFLICT DO NOTHING;

-- 4.1. MAĞAZA KATEGORİLERİ (SHOP CATEGORIES) TABLOSU
CREATE TABLE IF NOT EXISTS public.shop_categories (
    id SERIAL PRIMARY KEY,
    name TEXT NOT NULL UNIQUE,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT timezone('utc'::text, now())
);

-- Admin için örnek kategoriler:
INSERT INTO public.shop_categories (name) VALUES ('Mama'), ('Aksesuar'), ('Sağlık'), ('Bakım'), ('Takviye') ON CONFLICT DO NOTHING;

-- 5. TIBBİ KAYITLAR (MEDICAL RECORDS) TABLOSU
CREATE TABLE IF NOT EXISTS public.medical_records (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    pet_id UUID REFERENCES public.pets(id) ON DELETE CASCADE,
    vet_id UUID REFERENCES public.profiles(id),
    record_type TEXT NOT NULL, -- 'Muayene', 'Tahlil', 'Röntgen'
    title TEXT NOT NULL,
    description TEXT,
    attachment_url TEXT,
    cost DECIMAL(10, 2), -- Ücret (Ödeme/PDF için kullanılacak)
    created_at TIMESTAMP WITH TIME ZONE DEFAULT timezone('utc'::text, now())
);

-- 6. STORAGE BUCKET EKLEMESİ (Eğer Supabase'den manuel oluşturulmazsa)
-- Supabase Dashboard -> Storage -> "vet_documents" adında Public BİR bucket oluşturmanız gerekmektedir.
-- Supabase Dashboard -> Storage -> "medical_attachments" adında Public BİR bucket oluşturmanız gerekmektedir.

-- 7. ONLINE DANIŞMANLIK SEANSLARI
CREATE TABLE IF NOT EXISTS public.chat_sessions (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    owner_id UUID REFERENCES public.profiles(id),
    vet_id UUID REFERENCES public.profiles(id),
    session_price DECIMAL(10, 2) DEFAULT 0.0,
    status TEXT DEFAULT 'pending_payment', -- pending_payment, active, closed
    created_at TIMESTAMP WITH TIME ZONE DEFAULT timezone('utc'::text, now())
);

-- 8. SOHBET MESAJLARI
CREATE TABLE IF NOT EXISTS public.chat_messages (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    session_id UUID REFERENCES public.chat_sessions(id) ON DELETE CASCADE,
    sender_id UUID REFERENCES public.profiles(id),
    content TEXT NOT NULL,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT timezone('utc'::text, now())
);

-- Mesajların Realtime çalışabilmesi için replica izni (İsteğe bağlı, Dashboard'dan açılabilir)
-- alter publication supabase_realtime add table chat_messages;

-- 9. Firebase Cloud Messaging Arka Plan Jetonları için Kolon 
-- (Kullanıcılar cihaz değiştirirse loginde güncellenecektir)
alter table profiles add column if not exists fcm_token text;

-- 10. VETERİNER HASTALARI İÇİN BENZERSİZ GÖRÜNÜM (PERFORMANS İÇİN)
CREATE OR REPLACE VIEW unique_patients_by_vet AS
SELECT DISTINCT ON (pets.id)
    pets.id,
    pets.owner_id,
    pets.name,
    pets.type,
    pets.breed,
    pets.birth_date,
    pets.image_url,
    appointments.vet_id
FROM pets
JOIN appointments ON appointments.pet_id = pets.id
WHERE appointments.status = 'confirmed';

-- ================================================================
-- FAZ 1: BESLENME TAKİBİ
-- ================================================================

-- 11. BESLENME GÜNLÜKLERİ (PET DIETS) TABLOSU
CREATE TABLE IF NOT EXISTS public.pet_diets (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    pet_id UUID REFERENCES public.pets(id) ON DELETE CASCADE,
    food_name TEXT NOT NULL,              -- Mama/yemek adı
    food_type TEXT DEFAULT 'Kuru Mama',   -- 'Kuru Mama', 'Yaş Mama', 'Ev Yapımı', 'Takviye'
    daily_amount_grams DECIMAL(10, 2),    -- Günlük verilen gram
    calories_per_100g DECIMAL(10, 2),     -- 100g başına kalori
    notes TEXT,                           -- Ek notlar
    is_active BOOLEAN DEFAULT true,       -- Aktif diyet mi?
    created_at TIMESTAMP WITH TIME ZONE DEFAULT timezone('utc'::text, now())
);

-- ================================================================
-- FAZ 2: KAYIP İLANLARI (LOST & FOUND)
-- ================================================================

-- 12. KAYIP / BULUNDU İLANLARI TABLOSU
CREATE TABLE IF NOT EXISTS public.lost_found_posts (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    user_id UUID REFERENCES public.profiles(id),
    pet_id UUID REFERENCES public.pets(id) ON DELETE SET NULL,  -- Opsiyonel: Kayıtlı hayvanla eşleştir
    post_type TEXT NOT NULL DEFAULT 'lost',  -- 'lost' veya 'found'
    title TEXT NOT NULL,
    description TEXT,
    image_url TEXT,                          -- Hayvan fotoğrafı
    latitude DOUBLE PRECISION,              -- Kaybolma/Bulunma konumu
    longitude DOUBLE PRECISION,
    city TEXT,
    contact_phone TEXT,
    status TEXT DEFAULT 'active',           -- 'active', 'resolved'
    is_deleted BOOLEAN DEFAULT false,       -- Soft delete flag
    created_at TIMESTAMP WITH TIME ZONE DEFAULT timezone('utc'::text, now())
);

ALTER TABLE public.lost_found_posts
ADD COLUMN IF NOT EXISTS is_deleted BOOLEAN DEFAULT false;

-- ================================================================
-- FAZ 3: GÖRÜNTÜLÜ GÖRÜŞME SEANSLARI
-- ================================================================

-- 13. VİDEO GÖRÜŞME SEANSLARI TABLOSU
CREATE TABLE IF NOT EXISTS public.video_call_sessions (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    owner_id UUID REFERENCES public.profiles(id),
    vet_id UUID REFERENCES public.profiles(id),
    session_price DECIMAL(10, 2) DEFAULT 0.0,
    room_name TEXT NOT NULL,                -- Jitsi/WebRTC oda adı
    status TEXT DEFAULT 'pending_payment',  -- 'pending_payment', 'active', 'completed'
    started_at TIMESTAMP WITH TIME ZONE,
    ended_at TIMESTAMP WITH TIME ZONE,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT timezone('utc'::text, now())
);

-- ================================================================
-- FAZ 4: E-TİCARET (PET SHOP)
-- ================================================================

-- 14. MAĞAZA ÜRÜNLERİ TABLOSU
CREATE TABLE IF NOT EXISTS public.shop_products (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    vet_id UUID REFERENCES public.profiles(id),  -- Ürünü satan veteriner/klinik
    name TEXT NOT NULL,
    description TEXT,
    category TEXT DEFAULT 'Mama',           -- 'Mama', 'Aksesuar', 'Sağlık', 'Bakım', 'Takviye'
    price DECIMAL(10, 2) NOT NULL,
    stock_count INTEGER DEFAULT 0,
    image_url TEXT,
    is_active BOOLEAN DEFAULT true,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT timezone('utc'::text, now())
);

-- 15. SİPARİŞLER TABLOSU
CREATE TABLE IF NOT EXISTS public.shop_orders (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    buyer_id UUID REFERENCES public.profiles(id),     -- Satın alan hayvan sahibi
    product_id UUID REFERENCES public.shop_products(id),
    seller_vet_id UUID REFERENCES public.profiles(id), -- Satan veteriner
    quantity INTEGER DEFAULT 1,
    total_price DECIMAL(10, 2) NOT NULL,
    status TEXT DEFAULT 'pending',          -- 'pending', 'confirmed', 'shipped', 'delivered', 'cancelled'
    address TEXT,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT timezone('utc'::text, now())
);

-- ================================================================
-- STORAGE BUCKET NOTLARI
-- ================================================================
-- Supabase Dashboard -> Storage bölümünden şu bucket'ları oluşturun:
-- 1. "lost_found_images"  (Public) -> Kayıp ilan fotoğrafları
-- 2. "shop_product_images" (Public) -> Mağaza ürün fotoğrafları
