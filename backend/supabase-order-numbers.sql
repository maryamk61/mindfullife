-- Run once after the manual orders migration.
BEGIN;
LOCK TABLE public.orders IN ACCESS EXCLUSIVE MODE;
CREATE SEQUENCE public.order_number_seq AS bigint START WITH 1001;
REVOKE ALL ON SEQUENCE public.order_number_seq FROM PUBLIC,anon,authenticated;
ALTER TABLE public.orders ADD COLUMN order_number bigint;
DO $$
DECLARE r record;
BEGIN
 FOR r IN SELECT id FROM public.orders ORDER BY created_at,id LOOP
  UPDATE public.orders SET order_number=nextval('public.order_number_seq'::regclass) WHERE id=r.id;
 END LOOP;
END $$;
ALTER TABLE public.orders ALTER COLUMN order_number SET DEFAULT nextval('public.order_number_seq'::regclass);
ALTER SEQUENCE public.order_number_seq OWNED BY public.orders.order_number;
ALTER TABLE public.orders ALTER COLUMN order_number SET NOT NULL;
ALTER TABLE public.orders ADD CONSTRAINT orders_order_number_unique UNIQUE(order_number);
ALTER TABLE public.orders ADD CONSTRAINT orders_order_number_min CHECK(order_number>=1001);
-- Keep the existing RPC intact for backwards compatibility.
CREATE FUNCTION public.list_manual_orders_numbered()
RETURNS TABLE(order_id uuid,order_number bigint,customer_email text,package_title text,amount_toman integer,status text,created_at timestamptz)
LANGUAGE plpgsql SECURITY DEFINER SET search_path = '' AS $$
BEGIN
 IF auth.uid() IS NULL OR NOT EXISTS(SELECT 1 FROM private.order_admins WHERE user_id=auth.uid()) THEN
  RAISE EXCEPTION 'Administrator required';
 END IF;
 RETURN QUERY SELECT o.id,o.order_number,u.email::text,p.title,o.amount_toman,o.status,o.created_at
 FROM public.orders o JOIN auth.users u ON u.id=o.user_id JOIN public.packages p ON p.id=o.package_id
 ORDER BY o.created_at DESC,o.order_number DESC LIMIT 200;
END;
$$;
REVOKE ALL ON FUNCTION public.list_manual_orders_numbered() FROM PUBLIC,anon,authenticated;
GRANT EXECUTE ON FUNCTION public.list_manual_orders_numbered() TO authenticated;
COMMIT;
