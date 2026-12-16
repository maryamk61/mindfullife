BEGIN;
-- Public covers contain only marketing images; exercises remain in the private audio bucket.
INSERT INTO storage.buckets(id,name,public,allowed_mime_types,file_size_limit)
VALUES('package-covers','package-covers',true,ARRAY['image/jpeg','image/png','image/webp'],5242880)
ON CONFLICT(id) DO NOTHING;
ALTER TABLE public.packages ADD COLUMN IF NOT EXISTS cover_path text;
CREATE POLICY "Admin manage package covers" ON storage.objects FOR ALL TO authenticated
USING(bucket_id='package-covers' AND public.is_package_admin())
WITH CHECK(bucket_id='package-covers' AND public.is_package_admin() AND name ~ '^[a-z0-9-]+/cover-[a-z0-9-]+[.](jpg|png|webp)$');
CREATE POLICY "Admin insert exercises" ON storage.objects FOR INSERT TO authenticated
WITH CHECK(bucket_id='meditation-audio' AND public.is_package_admin() AND name ~ '^[a-z0-9-]+/exercise[.]pdf$');
CREATE POLICY "Admin update exercises" ON storage.objects FOR UPDATE TO authenticated
USING(bucket_id='meditation-audio' AND public.is_package_admin() AND name ~ '^[a-z0-9-]+/exercise[.]pdf$')
WITH CHECK(bucket_id='meditation-audio' AND public.is_package_admin() AND name ~ '^[a-z0-9-]+/exercise[.]pdf$');
CREATE OR REPLACE FUNCTION public.admin_set_cover(p_id text,p_path text)
RETURNS void LANGUAGE plpgsql SECURITY DEFINER SET search_path='' AS $$
BEGIN
 IF NOT public.is_package_admin() THEN RAISE EXCEPTION 'Administrator required'; END IF;
 IF p_path IS NOT NULL AND (split_part(p_path,'/',1)<>p_id OR p_path !~ '^[a-z0-9-]+/cover-[a-z0-9-]+[.](jpg|png|webp)$') THEN RAISE EXCEPTION 'Invalid cover'; END IF;
 UPDATE public.packages SET cover_path=p_path WHERE id=p_id;
 IF NOT FOUND THEN RAISE EXCEPTION 'Package not found'; END IF;
END; $$;
REVOKE ALL ON FUNCTION public.admin_set_cover(text,text) FROM PUBLIC,anon,authenticated;
GRANT EXECUTE ON FUNCTION public.admin_set_cover(text,text) TO authenticated;
CREATE OR REPLACE FUNCTION public.admin_payment_settings()
RETURNS TABLE(card_number text,cardholder text,bank_name text,whatsapp text,enabled boolean)
LANGUAGE plpgsql SECURITY DEFINER SET search_path='' AS $$
BEGIN
 IF NOT public.is_package_admin() THEN RAISE EXCEPTION 'Administrator required'; END IF;
 RETURN QUERY SELECT s.card_number,s.cardholder,s.bank_name,s.whatsapp,s.enabled FROM private.checkout_settings s WHERE s.singleton;
END; $$;
REVOKE ALL ON FUNCTION public.admin_payment_settings() FROM PUBLIC,anon,authenticated;
GRANT EXECUTE ON FUNCTION public.admin_payment_settings() TO authenticated;
CREATE OR REPLACE FUNCTION public.admin_save_payment_settings(p_card text,p_holder text,p_bank text,p_whatsapp text,p_enabled boolean)
RETURNS void LANGUAGE plpgsql SECURITY DEFINER SET search_path='' AS $$
BEGIN
 IF NOT public.is_package_admin() THEN RAISE EXCEPTION 'Administrator required'; END IF;
 IF p_card IS NULL OR p_card !~ '^[0-9]{16}$' OR p_whatsapp IS NULL OR p_whatsapp !~ '^[1-9][0-9]{7,14}$' OR coalesce(length(trim(p_holder)),0) NOT BETWEEN 1 AND 150 OR coalesce(length(trim(p_bank)),0) NOT BETWEEN 1 AND 100 OR p_enabled IS NULL THEN RAISE EXCEPTION 'Invalid payment settings'; END IF;
 IF p_enabled AND EXISTS(SELECT 1 FROM public.orders WHERE status='pending' AND user_id IN (SELECT user_id FROM private.checkout_test_users)) THEN RAISE EXCEPTION 'Resolve test pending orders first'; END IF;
 IF p_enabled AND NOT EXISTS(SELECT 1 FROM public.packages WHERE published) THEN RAISE EXCEPTION 'No published packages'; END IF;
 IF p_enabled AND EXISTS(SELECT 1 FROM public.packages p CROSS JOIN LATERAL generate_series(1,jsonb_array_length(p.sessions)) n WHERE p.published AND NOT EXISTS(SELECT 1 FROM storage.objects o WHERE o.bucket_id='meditation-audio' AND o.name=p.id||'/day-'||lpad(n::text,2,'0')||'.mp3')) THEN RAISE EXCEPTION 'Published packages have missing audio'; END IF;
 UPDATE private.checkout_settings SET card_number=p_card,cardholder=trim(p_holder),bank_name=trim(p_bank),whatsapp=p_whatsapp,enabled=p_enabled WHERE singleton;
 IF NOT FOUND THEN RAISE EXCEPTION 'Settings not found'; END IF;
END; $$;
REVOKE ALL ON FUNCTION public.admin_save_payment_settings(text,text,text,text,boolean) FROM PUBLIC,anon,authenticated;
GRANT EXECUTE ON FUNCTION public.admin_save_payment_settings(text,text,text,text,boolean) TO authenticated;
COMMIT;
