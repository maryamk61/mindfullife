-- Safe test ordering: only explicitly allowlisted users, while live checkout remains disabled.
BEGIN;
CREATE TABLE IF NOT EXISTS private.checkout_test_users(user_id uuid PRIMARY KEY REFERENCES auth.users(id) ON DELETE CASCADE);
ALTER TABLE private.checkout_test_users ENABLE ROW LEVEL SECURITY;
REVOKE ALL ON private.checkout_test_users FROM PUBLIC,anon,authenticated;
CREATE OR REPLACE FUNCTION public.create_test_manual_order(p_package_id text)
RETURNS uuid LANGUAGE plpgsql SECURITY DEFINER SET search_path='' AS $$
DECLARE v_user uuid:=auth.uid(); v_price integer; v_order uuid;
BEGIN
 IF v_user IS NULL OR NOT EXISTS(SELECT 1 FROM private.checkout_test_users WHERE user_id=v_user) THEN RAISE EXCEPTION 'Test checkout unavailable'; END IF;
 IF EXISTS(SELECT 1 FROM private.checkout_settings WHERE singleton AND enabled) THEN RAISE EXCEPTION 'Test checkout unavailable'; END IF;
 PERFORM pg_catalog.pg_advisory_xact_lock(pg_catalog.hashtextextended(v_user::text || ':' || p_package_id,0));
 SELECT price_toman INTO v_price FROM public.packages WHERE id=p_package_id;
 IF v_price IS NULL THEN RAISE EXCEPTION 'Invalid package'; END IF;
 IF EXISTS(SELECT 1 FROM public.entitlements WHERE user_id=v_user AND package_id=p_package_id) THEN RAISE EXCEPTION 'Package already owned'; END IF;
 SELECT id INTO v_order FROM public.orders WHERE user_id=v_user AND package_id=p_package_id AND status='pending';
 IF FOUND THEN RETURN v_order; END IF;
 INSERT INTO public.orders(user_id,package_id,amount_toman,status) VALUES(v_user,p_package_id,v_price,'pending') RETURNING id INTO v_order;
 RETURN v_order;
END $$;
REVOKE ALL ON FUNCTION public.create_test_manual_order(text) FROM PUBLIC,anon,authenticated;
GRANT EXECUTE ON FUNCTION public.create_test_manual_order(text) TO authenticated;
COMMIT;
-- Add a dedicated test buyer only, using the actual UUID from Authentication > Users:
-- INSERT INTO private.checkout_test_users(user_id) VALUES ('TEST-USER-UUID') ON CONFLICT DO NOTHING;
-- Test orders are real database rows, not payments. Reject or remove them before launch.
