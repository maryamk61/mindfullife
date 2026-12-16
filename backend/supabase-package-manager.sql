BEGIN;
ALTER TABLE public.packages ADD COLUMN IF NOT EXISTS card_label text NOT NULL DEFAULT '', ADD COLUMN IF NOT EXISTS description text NOT NULL DEFAULT '', ADD COLUMN IF NOT EXISTS features jsonb NOT NULL DEFAULT '[]', ADD COLUMN IF NOT EXISTS sessions jsonb NOT NULL DEFAULT '[]', ADD COLUMN IF NOT EXISTS theme text NOT NULL DEFAULT 'sage', ADD COLUMN IF NOT EXISTS sort_order integer NOT NULL DEFAULT 100, ADD COLUMN IF NOT EXISTS published boolean NOT NULL DEFAULT false;
UPDATE public.packages SET card_label='برنامه ۷ روزه', description='یک مسیر هفت‌روزه برای سبک‌تر شدن؛ برای رها کردن آنچه نمی‌توانی تغییر بدهی و برگشتن به آرامش خودت.', features='["۷ مدیتیشن روزانه","هر جلسه حدود ۱۵ دقیقه","فایل تمرین نوشتن احساسات روزانه","دسترسی همیشگی و قابل دانلود"]'::jsonb, sessions='[{"title":"پذیرفتن آنچه هست","description":"به جای جنگیدن با آنچه نمی‌توانیم تغییر دهیم، تمرین می‌کنیم آن را ببینیم و بپذیریم."},{"title":"رها کردن نیاز به کنترل","description":"از تلاش برای کنترل همه‌چیز فاصله می‌گیریم."},{"title":"رها کردن گذشته","description":"تمرین می‌کنیم فاصله گرفتن از حسرت‌ها و خاطرات سنگین را، پذیرفتن آنچه تغییرناپذیر است و بازگشت آرام به لحظه‌ی حال."},{"title":"رها کردن سرزنش خود و احساس گناه","description":"یاد می‌گیریم با خودمان، با اشتباه‌هایمان و با آن بخش‌هایی از وجودمان که هنوز بابت بعضی اتفاق‌ها احساس پشیمانی می‌کنند، مهربان‌تر باشیم."},{"title":"رها کردن رنجش‌ها","description":"یاد می‌گیریم بدون انکار دردها و توجیه رفتار دیگران، از سنگینی رنجش‌ها فاصله بگیریم."},{"title":"به زندگی اعتماد کن","description":"تمرین می‌کنیم از نگرانی‌های مداوم درباره آینده فاصله بگیریم و به جای زندگی کردن در اتفاق‌های احتمالی فردا، به لحظه‌ی حال برگردیم."},{"title":"رها می‌کنم و به زندگی بازمی‌گردم","description":"جمع‌بندی مسیر هفت‌روزه، پذیرفتن آنچه نمی‌توانیم تغییر دهیم، احساس سبکی درونی و بازگشت آگاهانه به زندگی امروز."}]'::jsonb, theme='sage', sort_order=1, published=true WHERE id='letting-go';
UPDATE public.packages SET card_label='برنامه ۵ شبه', description='مدیتیشن‌های شبانه برای آرام کردن ذهن پیش از خواب؛ برای شب‌هایی که فکرها ساکت نمی‌شوند.', features='["۵ مدیتیشن شبانه","هر جلسه حدود ۲۵ دقیقه","دسترسی همیشگی و قابل دانلود"]'::jsonb, sessions='[{"title":"مدیتیشن شب 1","description":""},{"title":"مدیتیشن شب 2","description":""},{"title":"مدیتیشن شب 3","description":""},{"title":"مدیتیشن شب 4","description":""},{"title":"مدیتیشن شب 5","description":""}]'::jsonb, theme='sea', sort_order=2, published=true WHERE id='sleep';
UPDATE public.packages SET card_label='برنامه ۷ روزه', description='یک مسیر هفت‌روزه برای مهربان‌تر شدن با خودت؛ برای پذیرفتن خودت، همان‌طور که هستی.', features='["۷ مدیتیشن روزانه","هر جلسه حدود ۱۵ دقیقه","فایل تمرین نوشتن احساسات روزانه","دسترسی همیشگی و قابل دانلود"]'::jsonb, sessions='[{"title":"مدیتیشن روز 1","description":""},{"title":"مدیتیشن روز 2","description":""},{"title":"مدیتیشن روز 3","description":""},{"title":"مدیتیشن روز 4","description":""},{"title":"مدیتیشن روز 5","description":""},{"title":"مدیتیشن روز 6","description":""},{"title":"مدیتیشن روز 7","description":""}]'::jsonb, theme='rose', sort_order=3, published=true WHERE id='self-love';
-- Keep existing package IDs and order amounts.
CREATE OR REPLACE FUNCTION public.list_catalog()
RETURNS SETOF public.packages LANGUAGE sql STABLE SECURITY DEFINER SET search_path='' AS $$
 SELECT p.* FROM public.packages p WHERE p.published ORDER BY p.sort_order,p.id;
$$;
REVOKE ALL ON FUNCTION public.list_catalog() FROM PUBLIC,anon,authenticated;
GRANT EXECUTE ON FUNCTION public.list_catalog() TO anon,authenticated;
CREATE OR REPLACE FUNCTION public.admin_list_packages()
RETURNS SETOF public.packages LANGUAGE plpgsql SECURITY DEFINER SET search_path='' AS $$
BEGIN
 IF NOT EXISTS(SELECT 1 FROM private.order_admins WHERE user_id=auth.uid()) THEN RAISE EXCEPTION 'Administrator required'; END IF;
 RETURN QUERY SELECT p.* FROM public.packages p ORDER BY p.sort_order,p.id;
END $$;
REVOKE ALL ON FUNCTION public.admin_list_packages() FROM PUBLIC,anon,authenticated;
GRANT EXECUTE ON FUNCTION public.admin_list_packages() TO authenticated;
CREATE OR REPLACE FUNCTION public.admin_save_package(p_id text,p_title text,p_price integer,p_label text,p_description text,p_features jsonb,p_sessions jsonb,p_theme text,p_sort integer,p_published boolean)
RETURNS text LANGUAGE plpgsql SECURITY DEFINER SET search_path='' AS $$
DECLARE v_id text; v_old_count integer;
BEGIN
 IF NOT EXISTS(SELECT 1 FROM private.order_admins WHERE user_id=auth.uid()) THEN RAISE EXCEPTION 'Administrator required'; END IF;
 IF p_title IS NULL OR length(trim(p_title)) NOT BETWEEN 1 AND 150 OR p_price IS NULL OR p_price NOT BETWEEN 1000 AND 100000000 OR p_label IS NULL OR length(p_label)>100 OR p_description IS NULL OR length(p_description)>3000 OR p_theme IS NULL OR p_theme NOT IN ('sage','sea','rose','cream','lavender') OR p_sort IS NULL OR p_sort NOT BETWEEN 0 AND 9999 OR p_published IS NULL THEN RAISE EXCEPTION 'Invalid package'; END IF;
 IF jsonb_typeof(p_features) IS DISTINCT FROM 'array' OR jsonb_typeof(p_sessions) IS DISTINCT FROM 'array' THEN RAISE EXCEPTION 'Invalid content'; END IF;
 IF jsonb_array_length(p_features)>20 OR jsonb_array_length(p_sessions) NOT BETWEEN 1 AND 60 THEN RAISE EXCEPTION 'Invalid content count'; END IF;
 IF EXISTS(SELECT 1 FROM jsonb_array_elements(p_features) f WHERE jsonb_typeof(f)<>'string' OR length(f#>>'{}')>500) OR EXISTS(SELECT 1 FROM jsonb_array_elements(p_sessions) s WHERE jsonb_typeof(s) IS DISTINCT FROM 'object' OR jsonb_typeof(s->'title') IS DISTINCT FROM 'string' OR length(trim(s->>'title')) NOT BETWEEN 1 AND 200 OR jsonb_typeof(s->'description') IS DISTINCT FROM 'string' OR length(s->>'description')>3000) THEN RAISE EXCEPTION 'Invalid content'; END IF;
 IF p_id IS NULL THEN
  v_id:='pkg-'||gen_random_uuid()::text;
  INSERT INTO public.packages(id,title,price_toman,card_label,description,features,sessions,theme,sort_order,published) VALUES(v_id,trim(p_title),p_price,p_label,p_description,p_features,p_sessions,p_theme,p_sort,p_published);
 ELSE
  v_id:=p_id;
  SELECT jsonb_array_length(sessions) INTO v_old_count FROM public.packages WHERE id=v_id FOR UPDATE;
  IF NOT FOUND THEN RAISE EXCEPTION 'Package not found'; END IF;
  IF jsonb_array_length(p_sessions)<v_old_count AND EXISTS(SELECT 1 FROM public.entitlements WHERE package_id=v_id) THEN RAISE EXCEPTION 'Cannot remove purchased sessions'; END IF;
  UPDATE public.packages SET title=trim(p_title),price_toman=p_price,card_label=p_label,description=p_description,features=p_features,sessions=p_sessions,theme=p_theme,sort_order=p_sort,published=p_published WHERE id=v_id;
 END IF;
 RETURN v_id;
END $$;
REVOKE ALL ON FUNCTION public.admin_save_package(text,text,integer,text,text,jsonb,jsonb,text,integer,boolean) FROM PUBLIC,anon,authenticated;
GRANT EXECUTE ON FUNCTION public.admin_save_package(text,text,integer,text,text,jsonb,jsonb,text,integer,boolean) TO authenticated;
-- Replace only the original fixed-package progress CHECK.
DO $$ DECLARE c record; BEGIN
 FOR c IN SELECT conname FROM pg_constraint WHERE conrelid='public.session_progress'::regclass AND contype='c' AND pg_get_constraintdef(oid) LIKE '%letting-go%' LOOP
 EXECUTE format('ALTER TABLE public.session_progress DROP CONSTRAINT %I',c.conname);
 END LOOP;
END $$;
ALTER TABLE public.session_progress ADD CONSTRAINT dynamic_session_number_range CHECK(session_number BETWEEN 1 AND 60);
CREATE OR REPLACE FUNCTION public.valid_package_session(p_id text,p_number integer)
RETURNS boolean LANGUAGE sql STABLE SECURITY DEFINER SET search_path='' AS $$
 SELECT EXISTS(SELECT 1 FROM public.packages p WHERE p.id=p_id AND p_number BETWEEN 1 AND jsonb_array_length(p.sessions));
$$;
REVOKE ALL ON FUNCTION public.valid_package_session(text,integer) FROM PUBLIC,anon,authenticated;
GRANT EXECUTE ON FUNCTION public.valid_package_session(text,integer) TO authenticated;
DROP POLICY "Record own purchased session" ON public.session_progress;
CREATE POLICY "Record own purchased session" ON public.session_progress FOR INSERT TO authenticated WITH CHECK ((SELECT auth.uid())=user_id AND public.valid_package_session(package_id,session_number) AND EXISTS(SELECT 1 FROM public.entitlements e WHERE e.user_id=(SELECT auth.uid()) AND e.package_id=session_progress.package_id));
-- Hide unpublished products except from existing customers and administrators.
CREATE OR REPLACE FUNCTION public.can_read_package(p_id text)
RETURNS boolean LANGUAGE sql STABLE SECURITY DEFINER SET search_path='' AS $$
 SELECT EXISTS(SELECT 1 FROM public.entitlements WHERE user_id=auth.uid() AND package_id=p_id)
 OR EXISTS(SELECT 1 FROM public.orders WHERE user_id=auth.uid() AND package_id=p_id)
 OR EXISTS(SELECT 1 FROM private.order_admins WHERE user_id=auth.uid());
$$;
REVOKE ALL ON FUNCTION public.can_read_package(text) FROM PUBLIC,anon,authenticated;
GRANT EXECUTE ON FUNCTION public.can_read_package(text) TO anon,authenticated;
ALTER TABLE public.packages ENABLE ROW LEVEL SECURITY;
CREATE POLICY "Published or customer package boundary" ON public.packages AS RESTRICTIVE FOR SELECT TO anon,authenticated USING (published OR public.can_read_package(id));
REVOKE INSERT,UPDATE,DELETE ON public.packages FROM anon,authenticated;
CREATE OR REPLACE FUNCTION public.create_manual_order(p_package_id text)
RETURNS uuid LANGUAGE plpgsql SECURITY DEFINER SET search_path = '' AS $$
DECLARE
  v_user uuid := auth.uid();
  v_price integer;
  v_order uuid;
BEGIN
  IF v_user IS NULL THEN RAISE EXCEPTION 'Authentication required'; END IF;
  IF NOT EXISTS(SELECT 1 FROM private.checkout_settings WHERE singleton AND enabled) THEN
    RAISE EXCEPTION 'Checkout is disabled';
  END IF;
  PERFORM pg_catalog.pg_advisory_xact_lock(pg_catalog.hashtextextended(v_user::text || ':' || p_package_id,0));
  SELECT price_toman INTO v_price FROM public.packages WHERE id=p_package_id AND published;
  IF v_price IS NULL THEN RAISE EXCEPTION 'Invalid package'; END IF;
  IF EXISTS(SELECT 1 FROM public.entitlements WHERE user_id=v_user AND package_id=p_package_id) THEN
    RAISE EXCEPTION 'Package already owned';
  END IF;
  SELECT id INTO v_order FROM public.orders WHERE user_id=v_user AND package_id=p_package_id AND status='pending';
  IF FOUND THEN RETURN v_order; END IF;
  INSERT INTO public.orders(user_id,package_id,amount_toman,status)
    VALUES(v_user,p_package_id,v_price,'pending') RETURNING id INTO v_order;
  RETURN v_order;
END;
$$;
CREATE OR REPLACE FUNCTION public.create_test_manual_order(p_package_id text)
RETURNS uuid LANGUAGE plpgsql SECURITY DEFINER SET search_path='' AS $$
DECLARE v_user uuid:=auth.uid(); v_price integer; v_order uuid;
BEGIN
 IF v_user IS NULL OR NOT EXISTS(SELECT 1 FROM private.checkout_test_users WHERE user_id=v_user) THEN RAISE EXCEPTION 'Test checkout unavailable'; END IF;
 IF EXISTS(SELECT 1 FROM private.checkout_settings WHERE singleton AND enabled) THEN RAISE EXCEPTION 'Test checkout unavailable'; END IF;
 PERFORM pg_catalog.pg_advisory_xact_lock(pg_catalog.hashtextextended(v_user::text || ':' || p_package_id,0));
 SELECT price_toman INTO v_price FROM public.packages WHERE id=p_package_id AND published;
 IF v_price IS NULL THEN RAISE EXCEPTION 'Invalid package'; END IF;
 IF EXISTS(SELECT 1 FROM public.entitlements WHERE user_id=v_user AND package_id=p_package_id) THEN RAISE EXCEPTION 'Package already owned'; END IF;
 SELECT id INTO v_order FROM public.orders WHERE user_id=v_user AND package_id=p_package_id AND status='pending';
 IF FOUND THEN RETURN v_order; END IF;
 INSERT INTO public.orders(user_id,package_id,amount_toman,status) VALUES(v_user,p_package_id,v_price,'pending') RETURNING id INTO v_order;
 RETURN v_order;
END $$;
GRANT SELECT ON public.packages TO anon,authenticated;
CREATE POLICY "Catalog and customer package read" ON public.packages FOR SELECT TO anon,authenticated USING (published OR public.can_read_package(id));
CREATE OR REPLACE FUNCTION public.is_package_admin()
RETURNS boolean LANGUAGE sql STABLE SECURITY DEFINER SET search_path='' AS $$
 SELECT EXISTS(SELECT 1 FROM private.order_admins WHERE user_id=auth.uid());
$$;
REVOKE ALL ON FUNCTION public.is_package_admin() FROM PUBLIC,anon,authenticated;
GRANT EXECUTE ON FUNCTION public.is_package_admin() TO authenticated;
CREATE POLICY "Admin read meditation audio" ON storage.objects FOR SELECT TO authenticated USING (bucket_id='meditation-audio' AND public.is_package_admin());
CREATE POLICY "Admin insert meditation audio" ON storage.objects FOR INSERT TO authenticated WITH CHECK (bucket_id='meditation-audio' AND public.is_package_admin() AND name ~ '^[a-z0-9-]+/day-[0-9]{2}[.]mp3$');
CREATE POLICY "Admin update meditation audio" ON storage.objects FOR UPDATE TO authenticated USING (bucket_id='meditation-audio' AND public.is_package_admin()) WITH CHECK (bucket_id='meditation-audio' AND public.is_package_admin() AND name ~ '^[a-z0-9-]+/day-[0-9]{2}[.]mp3$');
CREATE POLICY "Admin delete meditation audio" ON storage.objects FOR DELETE TO authenticated USING (bucket_id='meditation-audio' AND public.is_package_admin());
COMMIT;
