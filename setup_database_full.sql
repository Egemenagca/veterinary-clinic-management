-- ==============================================================================
-- VETAPP - SIFIRDAN VERİTABANI KURULUM DOSYASI (FULL SCHEMA)
-- Bu SQL kodunun tamamını kopyalayıp Supabase Dashboard -> SQL Editor
-- bölümüne yapıştırın ve "Run" butonuna basın.
-- ==============================================================================

-- 1. UZANTILAR VE TEMEL FONKSİYONLAR
CREATE EXTENSION IF NOT EXISTS "uuid-ossp";

-- ==============================================================================
-- TABLOLAR
-- ==============================================================================

-- 2. PROFILES (Kullanıcı Profilleri) TABLOSU
CREATE TABLE IF NOT EXISTS public.profiles (
    id UUID PRIMARY KEY REFERENCES auth.users(id) ON DELETE CASCADE,
    full_name TEXT,
    role TEXT DEFAULT 'owner', -- 'owner', 'vet'
    phone TEXT,
    city TEXT,
    address TEXT,
    clinic_name TEXT,
    iban TEXT,
    document_url TEXT,
    vet_status TEXT DEFAULT 'approved', -- 'pending', 'approved', 'rejected'
    consultation_fee DECIMAL(10, 2) DEFAULT 0.0,
    fcm_token TEXT,
    is_banned BOOLEAN DEFAULT false,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT timezone('utc'::text, now())
);

-- Profiles tablosunu Auth ile senkronize etmek için Trigger
CREATE OR REPLACE FUNCTION public.handle_new_user() 
RETURNS trigger AS $$
BEGIN
  INSERT INTO public.profiles (id, full_name, role)
  VALUES (
    new.id, 
    new.raw_user_meta_data->>'full_name', 
    new.raw_user_meta_data->>'role'
  );
  RETURN new;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- Trigger'ı sadece yoksa oluştur
DROP TRIGGER IF EXISTS on_auth_user_created ON auth.users;
CREATE TRIGGER on_auth_user_created
  AFTER INSERT ON auth.users
  FOR EACH ROW EXECUTE PROCEDURE public.handle_new_user();


-- 3. VETS (Veteriner Detayları) TABLOSU
CREATE TABLE IF NOT EXISTS public.vets (
    id UUID PRIMARY KEY REFERENCES public.profiles(id) ON DELETE CASCADE,
    clinic_name TEXT,
    specialty TEXT,
    diploma_no TEXT,
    address TEXT,
    lat DOUBLE PRECISION,
    lng DOUBLE PRECISION,
    is_verified BOOLEAN DEFAULT false,
    rating DECIMAL(3, 2) DEFAULT 5.0,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT timezone('utc'::text, now())
);


-- 4. PET SPECIES (Hayvan Türleri) TABLOSU
CREATE TABLE IF NOT EXISTS public.pet_species (
    id SERIAL PRIMARY KEY,
    name TEXT NOT NULL UNIQUE,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT timezone('utc'::text, now())
);

-- Temel türleri ekle
INSERT INTO public.pet_species (name) 
VALUES ('Köpek'), ('Kedi'), ('Kuş'), ('Kemirgen'), ('Sürüngen') 
ON CONFLICT DO NOTHING;


-- 4.1. SHOP CATEGORIES (Ürün Kategorileri) TABLOSU
CREATE TABLE IF NOT EXISTS public.shop_categories (
    id SERIAL PRIMARY KEY,
    name TEXT NOT NULL UNIQUE,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT timezone('utc'::text, now())
);

-- Temel kategorileri ekle
INSERT INTO public.shop_categories (name) 
VALUES ('Mama'), ('Aksesuar'), ('Sağlık'), ('Bakım'), ('Takviye') 
ON CONFLICT DO NOTHING;


-- 5. PETS (Evcil Hayvanlar) TABLOSU
CREATE TABLE IF NOT EXISTS public.pets (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    owner_id UUID REFERENCES public.profiles(id) ON DELETE CASCADE,
    name TEXT NOT NULL,
    type TEXT NOT NULL,
    breed TEXT,
    birth_date TIMESTAMP WITH TIME ZONE,
    image_url TEXT,
    vaccine_info JSONB DEFAULT '[]'::jsonb,
    weight_info JSONB DEFAULT '[]'::jsonb,
    medication_info JSONB DEFAULT '[]'::jsonb,
    is_deleted BOOLEAN DEFAULT false,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT timezone('utc'::text, now())
);


-- 6. APPOINTMENTS (Randevular) TABLOSU
CREATE TABLE IF NOT EXISTS public.appointments (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    owner_id UUID REFERENCES public.profiles(id),
    vet_id UUID REFERENCES public.profiles(id),
    pet_id UUID REFERENCES public.pets(id) ON DELETE CASCADE,
    appointment_date TIMESTAMP WITH TIME ZONE NOT NULL,
    status TEXT DEFAULT 'pending', -- 'pending', 'confirmed', 'cancelled', 'completed'
    notes TEXT,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT timezone('utc'::text, now())
);


-- 7. MEDICAL RECORDS (Tıbbi Kayıtlar) TABLOSU
CREATE TABLE IF NOT EXISTS public.medical_records (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    pet_id UUID REFERENCES public.pets(id) ON DELETE CASCADE,
    vet_id UUID REFERENCES public.profiles(id),
    record_type TEXT NOT NULL, -- 'Muayene', 'Tahlil', 'Röntgen' vb.
    title TEXT NOT NULL,
    description TEXT,
    attachment_url TEXT,
    cost DECIMAL(10, 2),
    created_at TIMESTAMP WITH TIME ZONE DEFAULT timezone('utc'::text, now())
);


-- 8. PET DIETS (Beslenme Günlükleri) TABLOSU
CREATE TABLE IF NOT EXISTS public.pet_diets (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    pet_id UUID REFERENCES public.pets(id) ON DELETE CASCADE,
    food_name TEXT NOT NULL,              
    food_type TEXT DEFAULT 'Kuru Mama',   
    daily_amount_grams DECIMAL(10, 2),    
    calories_per_100g DECIMAL(10, 2),     
    notes TEXT,                           
    is_active BOOLEAN DEFAULT true,       
    created_at TIMESTAMP WITH TIME ZONE DEFAULT timezone('utc'::text, now())
);


-- 9. LOST FOUND POSTS (Kayıp/Bulundu İlanları) TABLOSU
CREATE TABLE IF NOT EXISTS public.lost_found_posts (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    user_id UUID REFERENCES public.profiles(id) ON DELETE CASCADE,
    pet_id UUID REFERENCES public.pets(id) ON DELETE SET NULL,
    post_type TEXT NOT NULL DEFAULT 'lost',  -- 'lost', 'found'
    title TEXT NOT NULL,
    description TEXT,
    image_url TEXT,
    latitude DOUBLE PRECISION,
    longitude DOUBLE PRECISION,
    city TEXT,
    contact_phone TEXT,
    status TEXT DEFAULT 'active', -- 'active', 'resolved'
    is_deleted BOOLEAN DEFAULT false, -- Soft delete flag
    created_at TIMESTAMP WITH TIME ZONE DEFAULT timezone('utc'::text, now())
);


-- 10. CHAT SESSIONS & MESSAGES (Mesajlaşma) TABLOLARI
CREATE TABLE IF NOT EXISTS public.chat_sessions (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    owner_id UUID REFERENCES public.profiles(id),
    vet_id UUID REFERENCES public.profiles(id),
    pet_id UUID REFERENCES public.pets(id) ON DELETE SET NULL,
    session_price DECIMAL(10, 2) DEFAULT 0.0,
    status TEXT DEFAULT 'pending_payment', -- 'pending_payment', 'active', 'closed'
    created_at TIMESTAMP WITH TIME ZONE DEFAULT timezone('utc'::text, now())
);

CREATE TABLE IF NOT EXISTS public.chat_messages (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    session_id UUID REFERENCES public.chat_sessions(id) ON DELETE CASCADE,
    sender_id UUID REFERENCES public.profiles(id),
    content TEXT NOT NULL,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT timezone('utc'::text, now())
);

-- Mesajların Realtime çalışabilmesi için (Eğer hata verirse bu satırı yorum satırı yapın)
-- alter publication supabase_realtime add table chat_messages;


-- 11. VIDEO CALL SESSIONS (Görüntülü Görüşme) TABLOSU
CREATE TABLE IF NOT EXISTS public.video_call_sessions (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    owner_id UUID REFERENCES public.profiles(id),
    vet_id UUID REFERENCES public.profiles(id),
    session_price DECIMAL(10, 2) DEFAULT 0.0,
    room_name TEXT NOT NULL,
    status TEXT DEFAULT 'pending_payment',
    started_at TIMESTAMP WITH TIME ZONE,
    ended_at TIMESTAMP WITH TIME ZONE,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT timezone('utc'::text, now())
);


-- 12. SHOP PRODUCTS & ORDERS (E-Ticaret) TABLOLARI
CREATE TABLE IF NOT EXISTS public.shop_products (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    vet_id UUID REFERENCES public.profiles(id) ON DELETE CASCADE,
    name TEXT NOT NULL,
    description TEXT,
    category TEXT DEFAULT 'Mama',
    price DECIMAL(10, 2) NOT NULL,
    stock_count INTEGER DEFAULT 0,
    image_url TEXT,
    is_active BOOLEAN DEFAULT true,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT timezone('utc'::text, now())
);

CREATE TABLE IF NOT EXISTS public.shop_orders (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    buyer_id UUID REFERENCES public.profiles(id),
    product_id UUID REFERENCES public.shop_products(id),
    seller_vet_id UUID REFERENCES public.profiles(id),
    quantity INTEGER DEFAULT 1,
    total_price DECIMAL(10, 2) NOT NULL,
    status TEXT DEFAULT 'pending', -- 'pending', 'confirmed', 'shipped', 'delivered', 'cancelled'
    address TEXT,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT timezone('utc'::text, now())
);

-- ==============================================================================
-- GÖRÜNÜMLER (VIEWS)
-- ==============================================================================

-- 13. UNIQUE PATIENTS BY VET VIEW (Veteriner Hastaları Performans Görünümü)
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

-- ==============================================================================
-- GÜVENLİK (RLS POLICIES) - TEMEL KURALLAR
-- ==============================================================================
-- Uyarı: Geliştirme aşamasında olduğunuz için tabloları RLS kapalı (açık erişim) 
-- bırakmak en kolayıdır. Ancak uygulamanın çalışması için aşağıdaki gibi 
-- yetkilendirme (RLS) kuralları gerekiyorsa aktifleştirebilirsiniz. 
-- ŞU ANDA RLS KAPALIDIR (Herkes okuyup yazabilir). 
-- Eğer üretim (production) ortamına geçecekseniz her tablo için:
-- ALTER TABLE public.tablo_adi ENABLE ROW LEVEL SECURITY; 
-- çalıştırıp kurallar yazmanız gerekir.

-- ==============================================================================
-- STORAGE BUCKETS (DEPOLAMA)
-- ==============================================================================
-- Not: Supabase SQL Editor'den bucket oluşturmak her zaman desteklenmeyebilir.
-- Hata alırsanız, Dashboard > Storage menüsünden bucketları manuel oluşturun.
-- Gereken Public Bucketlar:
-- 1. pet_photos
-- 2. vet_documents
-- 3. medical_attachments
-- 4. lost_found_images
-- 5. shop_product_images

INSERT INTO storage.buckets (id, name, public) VALUES ('pet_photos', 'pet_photos', true) ON CONFLICT DO NOTHING;
INSERT INTO storage.buckets (id, name, public) VALUES ('vet_documents', 'vet_documents', true) ON CONFLICT DO NOTHING;
INSERT INTO storage.buckets (id, name, public) VALUES ('medical_attachments', 'medical_attachments', true) ON CONFLICT DO NOTHING;
INSERT INTO storage.buckets (id, name, public) VALUES ('lost_found_images', 'lost_found_images', true) ON CONFLICT DO NOTHING;
INSERT INTO storage.buckets (id, name, public) VALUES ('shop_product_images', 'shop_product_images', true) ON CONFLICT DO NOTHING;
