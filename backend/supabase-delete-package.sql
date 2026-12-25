BEGIN;
-- Only hidden packages with no orders or entitlements can be removed.
-- Keep storage deletion separate: use Storage API, never delete storage.objects directly.
CREATE OR REPLACE FUNCTION public.admin_deletable_packages()
RETURNS TABLE(package_id text)
LANGUAGE plpgsql SECURITY DEFINER SET search_path='' AS $$
BEGIN
 IF NOT public.is_package_admin() THEN RAISE EXCEPTION 'Administrator required'; END IF;
 RETURN QUERY SELECT p.id FROM public.packages p WHERE NOT p.published
 AND NOT EXISTS(SELECT 1 FROM public.orders o WHERE o.package_id=p.id)
 AND NOT EXISTS(SELECT 1 FROM public.entitlements e WHERE e.package_id=p.id);
END; $$;
REVOKE ALL ON FUNCTION public.admin_deletable_packages() FROM PUBLIC,anon,authenticated;
GRANT EXECUTE ON FUNCTION public.admin_deletable_packages() TO authenticated;
CREATE OR REPLACE FUNCTION public.admin_delete_package(p_id text)
RETURNS void LANGUAGE plpgsql SECURITY DEFINER SET search_path='' AS $$
DECLARE v_published boolean;
BEGIN
 IF NOT public.is_package_admin() THEN RAISE EXCEPTION 'Administrator required'; END IF;
 -- Serialize against concurrent order/entitlement creation, including pending purchases.
 LOCK TABLE public.orders, public.entitlements IN SHARE ROW EXCLUSIVE MODE;
 SELECT p.published INTO v_published FROM public.packages p WHERE p.id=p_id FOR UPDATE;
 IF NOT FOUND THEN RAISE EXCEPTION 'Package not found'; END IF;
 IF v_published THEN RAISE EXCEPTION 'Hide package first'; END IF;
 IF EXISTS(SELECT 1 FROM public.orders WHERE package_id=p_id) OR EXISTS(SELECT 1 FROM public.entitlements WHERE package_id=p_id) THEN RAISE EXCEPTION 'Package has purchase history'; END IF;
 DELETE FROM public.packages WHERE id=p_id;
END; $$;
REVOKE ALL ON FUNCTION public.admin_delete_package(text) FROM PUBLIC,anon,authenticated;
GRANT EXECUTE ON FUNCTION public.admin_delete_package(text) TO authenticated;
COMMIT;
