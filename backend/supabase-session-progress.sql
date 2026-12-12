-- Supabase migration: progress is private and limited to purchased packages.
BEGIN;
CREATE TABLE public.session_progress (
 user_id uuid NOT NULL DEFAULT auth.uid(),
 package_id text NOT NULL,
 session_number integer NOT NULL,
 completed_at timestamptz NOT NULL DEFAULT now(),
 PRIMARY KEY(user_id,package_id,session_number),
 FOREIGN KEY(user_id,package_id) REFERENCES public.entitlements(user_id,package_id) ON DELETE CASCADE,
 CHECK ((package_id IN ('letting-go','self-love') AND session_number BETWEEN 1 AND 7) OR (package_id='sleep' AND session_number BETWEEN 1 AND 5))
);
ALTER TABLE public.session_progress ENABLE ROW LEVEL SECURITY;
REVOKE ALL ON public.session_progress FROM PUBLIC, anon, authenticated;
GRANT SELECT, DELETE ON public.session_progress TO authenticated;
GRANT INSERT(package_id,session_number) ON public.session_progress TO authenticated;
CREATE POLICY "Read own progress" ON public.session_progress FOR SELECT TO authenticated USING ((SELECT auth.uid())=user_id);
CREATE POLICY "Record own purchased session" ON public.session_progress FOR INSERT TO authenticated WITH CHECK ((SELECT auth.uid())=user_id AND EXISTS (SELECT 1 FROM public.entitlements e WHERE e.user_id=(SELECT auth.uid()) AND e.package_id=session_progress.package_id));
CREATE POLICY "Remove own progress" ON public.session_progress FOR DELETE TO authenticated USING ((SELECT auth.uid())=user_id);
COMMIT;
