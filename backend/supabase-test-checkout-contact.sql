-- Allow only explicitly authorized test buyers to test the real receipt contact.
BEGIN;
CREATE OR REPLACE FUNCTION public.get_test_checkout_contact(p_order_id uuid)
RETURNS TABLE(whatsapp text)
LANGUAGE sql SECURITY DEFINER SET search_path='' AS $$
 SELECT s.whatsapp FROM private.checkout_settings s
 JOIN public.orders o ON o.id=p_order_id
 WHERE s.singleton AND NOT s.enabled
 AND o.user_id=auth.uid() AND o.status='pending'
 AND EXISTS(SELECT 1 FROM private.checkout_test_users t WHERE t.user_id=auth.uid())
 AND s.whatsapp ~ '^[1-9][0-9]{7,14}$';
$$;
REVOKE ALL ON FUNCTION public.get_test_checkout_contact(uuid) FROM PUBLIC,anon,authenticated;
GRANT EXECUTE ON FUNCTION public.get_test_checkout_contact(uuid) TO authenticated;
COMMIT;
