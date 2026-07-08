-- ============================================================
-- REVIEWS TABLOSU — Veteriner Değerlendirme Sistemi
-- Bu SQL'i Supabase Dashboard > SQL Editor'e yapıştırın ve Run'a basın
-- ============================================================

CREATE TABLE IF NOT EXISTS public.reviews (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    vet_id UUID REFERENCES public.profiles(id) ON DELETE CASCADE,
    owner_id UUID REFERENCES public.profiles(id) ON DELETE CASCADE,
    appointment_id UUID REFERENCES public.appointments(id) ON DELETE SET NULL,
    rating INTEGER NOT NULL CHECK (rating BETWEEN 1 AND 5),
    comment TEXT,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT timezone('utc'::text, now()),
    UNIQUE(vet_id, owner_id)  -- Her kullanıcı bir veterinere bir kez yorum yapabilir
);

-- Veterinerin ortalama puanını otomatik güncelleyen Trigger (opsiyonel)
CREATE OR REPLACE FUNCTION public.update_vet_rating()
RETURNS trigger AS $$
DECLARE
  avg_rating DECIMAL(3,2);
BEGIN
  SELECT AVG(rating) INTO avg_rating
  FROM public.reviews
  WHERE vet_id = NEW.vet_id;
  
  -- vets tablosuna upsert et
  INSERT INTO public.vets (id, rating)
  VALUES (NEW.vet_id, avg_rating)
  ON CONFLICT (id) DO UPDATE SET rating = avg_rating;
  
  RETURN NEW;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

DROP TRIGGER IF EXISTS on_review_created ON public.reviews;
CREATE TRIGGER on_review_created
  AFTER INSERT OR UPDATE ON public.reviews
  FOR EACH ROW EXECUTE PROCEDURE public.update_vet_rating();
