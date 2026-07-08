-- supabase/migrations/add_pet_id_to_chat_sessions.sql

ALTER TABLE public.chat_sessions 
ADD COLUMN pet_id UUID REFERENCES public.pets(id) ON DELETE SET NULL;
