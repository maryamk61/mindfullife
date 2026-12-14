BEGIN;
INSERT INTO storage.buckets (id,name,public) VALUES ('meditation-audio','meditation-audio',false)
ON CONFLICT (id) DO UPDATE SET public=false;
CREATE POLICY "Purchased meditation audio read" ON storage.objects FOR SELECT TO authenticated
USING (bucket_id='meditation-audio' AND EXISTS (SELECT 1 FROM public.entitlements e WHERE e.user_id=(SELECT auth.uid()) AND e.package_id=(storage.foldername(name))[1]));
COMMIT;
-- Upload only via dashboard or a trusted administrator. Never make this bucket public.
-- File layout: letting-go/day-01.mp3 through day-07.mp3, sleep/day-01.mp3 through day-05.mp3, self-love/day-01.mp3 through day-07.mp3.
-- Before production inspect all other storage.objects SELECT policies for broader access.
