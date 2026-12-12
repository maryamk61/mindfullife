-- MindfulLife manual checkout. Run once in Supabase SQL Editor.
-- Payment remains disabled until the owner configures real payment details.
BEGIN;
CREATE SCHEMA IF NOT EXISTS private;
REVOKE ALL ON SCHEMA private FROM PUBLIC, anon, authenticated;
CREATE TABLE private.checkout_settings (
  singleton boolean PRIMARY KEY DEFAULT true CHECK(singleton),
  enabled boolean NOT NULL DEFAULT false
);
INSERT INTO private.checkout_settings(singleton,enabled) VALUES(true,false);
REVOKE ALL ON private.checkout_settings FROM PUBLIC,anon,authenticated;
CREATE TABLE private.order_admins (
  user_id uuid PRIMARY KEY REFERENCES auth.users(id) ON DELETE CASCADE
);
REVOKE ALL ON private.order_admins FROM PUBLIC,anon,authenticated;
CREATE UNIQUE INDEX orders_one_pending_per_package ON public.orders(user_id,package_id) WHERE status='pending';
ALTER TABLE public.orders ADD COLUMN IF NOT EXISTS reviewed_by uuid REFERENCES auth.users(id);
-- Only an authenticated user can create their own pending order.
-- The server determines price and prevents duplicate pending purchases.
CREATE FUNCTION public.create_manual_order(p_package_id text)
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
  SELECT price_toman INTO v_price FROM public.packages WHERE id=p_package_id;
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
REVOKE ALL ON FUNCTION public.create_manual_order(text) FROM PUBLIC,anon,authenticated;
GRANT EXECUTE ON FUNCTION public.create_manual_order(text) TO authenticated;

CREATE FUNCTION public.review_manual_order(p_order_id uuid,p_approve boolean,p_bank_reference text DEFAULT NULL)
RETURNS void LANGUAGE plpgsql SECURITY DEFINER SET search_path = '' AS $$
DECLARE
  v_admin uuid := auth.uid();
  v_order public.orders%ROWTYPE;
BEGIN
  IF v_admin IS NULL OR NOT EXISTS(SELECT 1 FROM private.order_admins WHERE user_id=v_admin) THEN
    RAISE EXCEPTION 'Administrator required';
  END IF;
  IF p_approve IS NULL THEN RAISE EXCEPTION 'Decision required'; END IF;
  SELECT * INTO v_order FROM public.orders WHERE id=p_order_id FOR UPDATE;
  IF NOT FOUND OR v_order.status<>'pending' THEN RAISE EXCEPTION 'Pending order not found'; END IF;
  IF p_approve THEN
    IF p_bank_reference IS NULL OR pg_catalog.length(pg_catalog.btrim(p_bank_reference))=0 THEN
      RAISE EXCEPTION 'Bank reference required';
    END IF;
    UPDATE public.orders SET status='approved',reviewed_at=now(),reviewed_by=v_admin,bank_reference=pg_catalog.btrim(p_bank_reference) WHERE id=p_order_id;
    INSERT INTO public.entitlements(user_id,package_id) VALUES(v_order.user_id,v_order.package_id) ON CONFLICT DO NOTHING;
  ELSE
    UPDATE public.orders SET status='rejected',reviewed_at=now(),reviewed_by=v_admin WHERE id=p_order_id;
  END IF;
END;
$$;
REVOKE ALL ON FUNCTION public.review_manual_order(uuid,boolean,text) FROM PUBLIC,anon,authenticated;
GRANT EXECUTE ON FUNCTION public.review_manual_order(uuid,boolean,text) TO authenticated;

CREATE FUNCTION public.list_manual_orders()
RETURNS TABLE(order_id uuid,customer_email text,package_title text,amount_toman integer,status text,created_at timestamptz)
LANGUAGE plpgsql SECURITY DEFINER SET search_path = '' AS $$
BEGIN
 IF auth.uid() IS NULL OR NOT EXISTS(SELECT 1 FROM private.order_admins WHERE user_id=auth.uid()) THEN
  RAISE EXCEPTION 'Administrator required';
 END IF;
 RETURN QUERY SELECT o.id,u.email::text,p.title,o.amount_toman,o.status,o.created_at
 FROM public.orders o JOIN auth.users u ON u.id=o.user_id JOIN public.packages p ON p.id=o.package_id
 ORDER BY o.created_at DESC LIMIT 200;
END;
$$;
REVOKE ALL ON FUNCTION public.list_manual_orders() FROM PUBLIC,anon,authenticated;
GRANT EXECUTE ON FUNCTION public.list_manual_orders() TO authenticated;
COMMIT;

-- Owner setup, separately after verifying your actual auth user ID:
-- INSERT INTO private.order_admins(user_id) VALUES ('YOUR-AUTH-USER-UUID');
-- Keep checkout_settings.enabled=false until real card and WhatsApp are configured.
-- Never grant admin access via editable user metadata.
-- Verify bank deposit independently before approving any order.
