-- ============================================================================
-- Migration 006: Multi-Target Savings Pockets (Kantong Impian)
-- Allows users to create multiple savings targets/pockets with allocated funds,
-- custom icons, accent colors, and optional deadlines.
-- ============================================================================

CREATE TABLE IF NOT EXISTS public.savings_pockets (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id UUID NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
  title TEXT NOT NULL CHECK (char_length(trim(title)) BETWEEN 1 AND 80),
  target_amount NUMERIC(14, 2) NOT NULL CHECK (target_amount > 0 AND target_amount <= 999999999999.99),
  allocated_amount NUMERIC(14, 2) NOT NULL DEFAULT 0 CHECK (allocated_amount >= 0),
  deadline DATE,
  icon_key TEXT NOT NULL DEFAULT 'savings',
  color_hex BIGINT NOT NULL DEFAULT 1092193, -- 0xFF10B981
  is_primary BOOLEAN NOT NULL DEFAULT FALSE,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS idx_savings_pockets_user_created
  ON public.savings_pockets (user_id, created_at ASC);

ALTER TABLE public.savings_pockets ENABLE ROW LEVEL SECURITY;

REVOKE ALL ON public.savings_pockets FROM anon, authenticated;
GRANT SELECT, INSERT, UPDATE, DELETE ON public.savings_pockets TO authenticated;
GRANT ALL ON public.savings_pockets TO service_role;

DROP POLICY IF EXISTS "pockets_select_own" ON public.savings_pockets;
CREATE POLICY "pockets_select_own"
  ON public.savings_pockets
  FOR SELECT
  TO authenticated
  USING ((SELECT auth.uid()) = user_id);

DROP POLICY IF EXISTS "pockets_insert_own" ON public.savings_pockets;
CREATE POLICY "pockets_insert_own"
  ON public.savings_pockets
  FOR INSERT
  TO authenticated
  WITH CHECK ((SELECT auth.uid()) = user_id);

DROP POLICY IF EXISTS "pockets_update_own" ON public.savings_pockets;
CREATE POLICY "pockets_update_own"
  ON public.savings_pockets
  FOR UPDATE
  TO authenticated
  USING ((SELECT auth.uid()) = user_id)
  WITH CHECK ((SELECT auth.uid()) = user_id);

DROP POLICY IF EXISTS "pockets_delete_own" ON public.savings_pockets;
CREATE POLICY "pockets_delete_own"
  ON public.savings_pockets
  FOR DELETE
  TO authenticated
  USING ((SELECT auth.uid()) = user_id);

DROP POLICY IF EXISTS "pockets_service_role" ON public.savings_pockets;
CREATE POLICY "pockets_service_role"
  ON public.savings_pockets
  FOR ALL
  TO service_role
  USING (true)
  WITH CHECK (true);
