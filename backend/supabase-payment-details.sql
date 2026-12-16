-- Payment details remain private until a live order is permitted.
BEGIN;
ALTER TABLE private.checkout_settings ADD COLUMN IF NOT EXISTS card_number text, ADD COLUMN IF NOT EXISTS cardholder text, ADD COLUMN IF NOT EXISTS bank_name text, ADD COLUMN IF NOT EXISTS whatsapp text;
CREATE OR REPLACE FUNCTION public.get_manual_payment_details(p_order_id uuid)
RETURNS TABLE(card_number text,cardholder text,bank_name text,whatsapp text)
LANGUAGE sql SECURITY DEFINER SET search_path='' AS $$
 SELECT s.card_number,s.cardholder,s.bank_name,s.whatsapp
 FROM private.checkout_settings s
 JOIN public.orders o ON o.id=p_order_id
 WHERE s.singleton AND s.enabled AND o.user_id=auth.uid() AND o.status='pending'
 AND s.card_number ~ '^[0-9]{16}$' AND s.whatsapp ~ '^[1-9][0-9]{7,14}$'
 AND length(trim(s.cardholder))>0 AND length(trim(s.bank_name))>0;
$$;
REVOKE ALL ON FUNCTION public.get_manual_payment_details(uuid) FROM PUBLIC,anon,authenticated;
GRANT EXECUTE ON FUNCTION public.get_manual_payment_details(uuid) TO authenticated;
CREATE OR REPLACE FUNCTION public.manual_checkout_enabled()
RETURNS boolean LANGUAGE sql SECURITY DEFINER SET search_path='' AS $$
 SELECT EXISTS(SELECT 1 FROM private.checkout_settings s WHERE s.singleton AND s.enabled AND s.card_number ~ '^[0-9]{16}$' AND s.whatsapp ~ '^[1-9][0-9]{7,14}$' AND length(trim(s.cardholder))>0 AND length(trim(s.bank_name))>0);
$$;
REVOKE ALL ON FUNCTION public.manual_checkout_enabled() FROM PUBLIC,anon,authenticated;
GRANT EXECUTE ON FUNCTION public.manual_checkout_enabled() TO authenticated;
COMMIT;
-- Set actual payment details privately in SQL Editor. Leave enabled=false until launch.
