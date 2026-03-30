-- Phase 2 addition: run this in Supabase SQL Editor
-- Adds trip_invites table and RLS policies

-- ============================================
-- TRIP INVITES
-- ============================================
CREATE TABLE IF NOT EXISTS trip_invites (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    trip_id UUID NOT NULL REFERENCES trips(id) ON DELETE CASCADE,
    created_by UUID NOT NULL REFERENCES auth.users(id),
    token TEXT NOT NULL UNIQUE,
    expires_at TIMESTAMPTZ NOT NULL,
    used_count INT NOT NULL DEFAULT 0
);

CREATE INDEX IF NOT EXISTS idx_trip_invites_token ON trip_invites(token);
CREATE INDEX IF NOT EXISTS idx_trip_invites_trip ON trip_invites(trip_id);

ALTER TABLE trip_invites ENABLE ROW LEVEL SECURITY;

-- Any authenticated user can read an invite (needed to validate token before joining)
CREATE POLICY "Anyone authenticated can read invites"
    ON trip_invites FOR SELECT
    USING (auth.role() = 'authenticated');

-- Only trip members can create invites
CREATE POLICY "Trip members can create invites"
    ON trip_invites FOR INSERT
    WITH CHECK (is_trip_member(trip_id));

-- Trip members can update used_count
CREATE POLICY "Trip members can update invites"
    ON trip_invites FOR UPDATE
    USING (is_trip_member(trip_id));

-- Only creator can delete invites
CREATE POLICY "Trip creator can delete invites"
    ON trip_invites FOR DELETE
    USING (auth.uid() = created_by);
