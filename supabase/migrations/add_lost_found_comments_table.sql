-- Kayıp/Bulunan İlanlarına Yorum (İhbar) Tablosu
CREATE TABLE public.lost_found_comments (
    id UUID DEFAULT uuid_generate_v4() PRIMARY KEY,
    lost_found_id UUID REFERENCES public.lost_found_posts(id) ON DELETE CASCADE,
    user_id UUID REFERENCES auth.users(id) ON DELETE CASCADE,
    content TEXT NOT NULL,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT TIMEZONE('utc', NOW())
);

-- RLS (Row Level Security) Aktifleştir
ALTER TABLE public.lost_found_comments ENABLE ROW LEVEL SECURITY;

-- Herkes yorumları okuyabilir
CREATE POLICY "Herkes yorumları okuyabilir" 
ON public.lost_found_comments FOR SELECT 
USING (true);

-- Oturum açmış kullanıcılar kendi yorumlarını oluşturabilir
CREATE POLICY "Kullanıcılar yorum ekleyebilir" 
ON public.lost_found_comments FOR INSERT 
WITH CHECK (auth.uid() = user_id);

-- Kullanıcılar kendi yorumlarını silebilir
CREATE POLICY "Kullanıcılar kendi yorumunu silebilir" 
ON public.lost_found_comments FOR DELETE 
USING (auth.uid() = user_id);
