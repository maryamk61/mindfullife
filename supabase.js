import { createClient } from 'https://cdn.jsdelivr.net/npm/@supabase/supabase-js@2/+esm';
export const db = createClient('https://fkkjcsshqeheltseyrrq.supabase.co','sb_publishable_g0_KDGIRsGHqR39jU9PTLw_1AFhJEbw');
export const page = name => new URL(name, location.href).href;
