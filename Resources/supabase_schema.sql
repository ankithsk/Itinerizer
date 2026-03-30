-- supabase_schema.sql
-- Itinerizer — Full PostgreSQL schema
-- Run this in your Supabase SQL Editor (Dashboard → SQL Editor → New Query)

-- ============================================
-- EXTENSIONS
-- ============================================
CREATE EXTENSION IF NOT EXISTS "uuid-ossp";

-- ============================================
-- PROFILES
-- ============================================
CREATE TABLE profiles (
    id UUID PRIMARY KEY REFERENCES auth.users(id) ON DELETE CASCADE,
    display_name TEXT NOT NULL,
    avatar_emoji TEXT NOT NULL DEFAULT '😎',
    email TEXT,
    created_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

-- ============================================
-- TRIPS
-- ============================================
CREATE TABLE trips (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    name TEXT NOT NULL,
    destination TEXT NOT NULL DEFAULT '',
    start_date DATE NOT NULL,
    end_date DATE NOT NULL,
    cover_emoji TEXT NOT NULL DEFAULT '✈️',
    cover_color TEXT NOT NULL DEFAULT '#2D6BE4',
    created_by UUID NOT NULL REFERENCES auth.users(id),
    created_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

-- ============================================
-- TRIP MEMBERS
-- ============================================
CREATE TABLE trip_members (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    trip_id UUID NOT NULL REFERENCES trips(id) ON DELETE CASCADE,
    user_id UUID NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
    role TEXT NOT NULL DEFAULT 'member' CHECK (role IN ('creator', 'member')),
    joined_at TIMESTAMPTZ NOT NULL DEFAULT now(),
    UNIQUE(trip_id, user_id)
);

-- ============================================
-- TRIP DAYS
-- ============================================
CREATE TABLE trip_days (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    trip_id UUID NOT NULL REFERENCES trips(id) ON DELETE CASCADE,
    date DATE NOT NULL,
    day_number INT NOT NULL,
    notes TEXT,
    UNIQUE(trip_id, day_number)
);

-- ============================================
-- ACTIVITIES
-- ============================================
CREATE TABLE activities (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    day_id UUID NOT NULL REFERENCES trip_days(id) ON DELETE CASCADE,
    title TEXT NOT NULL,
    start_time TIMESTAMPTZ,
    end_time TIMESTAMPTZ,
    location TEXT,
    notes TEXT,
    link_url TEXT,
    activity_type TEXT NOT NULL DEFAULT 'other'
        CHECK (activity_type IN ('food', 'transport', 'activity', 'accommodation', 'shopping', 'other')),
    sort_order INT NOT NULL DEFAULT 0,
    estimated_cost NUMERIC(10,2),
    actual_cost NUMERIC(10,2),
    created_by UUID NOT NULL REFERENCES auth.users(id)
);

-- ============================================
-- LINK PREVIEWS (cached OG metadata)
-- ============================================
CREATE TABLE link_previews (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    url TEXT NOT NULL UNIQUE,
    title TEXT,
    description TEXT,
    image_url TEXT,
    favicon_url TEXT,
    domain TEXT,
    fetched_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

-- ============================================
-- PACKING ITEMS
-- ============================================
CREATE TABLE packing_items (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    trip_id UUID NOT NULL REFERENCES trips(id) ON DELETE CASCADE,
    name TEXT NOT NULL,
    is_packed BOOLEAN NOT NULL DEFAULT false,
    assigned_to UUID REFERENCES auth.users(id),
    category TEXT,
    sort_order INT NOT NULL DEFAULT 0
);

-- ============================================
-- OUTFIT ENTRIES
-- ============================================
CREATE TABLE outfit_entries (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    day_id UUID NOT NULL REFERENCES trip_days(id) ON DELETE CASCADE,
    image_url TEXT,
    text_description TEXT,
    label TEXT,
    sort_order INT NOT NULL DEFAULT 0,
    created_by UUID NOT NULL REFERENCES auth.users(id)
);

-- ============================================
-- INDEXES
-- ============================================
CREATE INDEX idx_trip_members_user ON trip_members(user_id);
CREATE INDEX idx_trip_members_trip ON trip_members(trip_id);
CREATE INDEX idx_trip_days_trip ON trip_days(trip_id);
CREATE INDEX idx_activities_day ON activities(day_id);
CREATE INDEX idx_activities_sort ON activities(day_id, sort_order);
CREATE INDEX idx_packing_items_trip ON packing_items(trip_id);
CREATE INDEX idx_outfit_entries_day ON outfit_entries(day_id);
CREATE INDEX idx_link_previews_url ON link_previews(url);

-- ============================================
-- ROW LEVEL SECURITY (RLS)
-- ============================================

-- Enable RLS on all tables
ALTER TABLE profiles ENABLE ROW LEVEL SECURITY;
ALTER TABLE trips ENABLE ROW LEVEL SECURITY;
ALTER TABLE trip_members ENABLE ROW LEVEL SECURITY;
ALTER TABLE trip_days ENABLE ROW LEVEL SECURITY;
ALTER TABLE activities ENABLE ROW LEVEL SECURITY;
ALTER TABLE link_previews ENABLE ROW LEVEL SECURITY;
ALTER TABLE packing_items ENABLE ROW LEVEL SECURITY;
ALTER TABLE outfit_entries ENABLE ROW LEVEL SECURITY;


-- ============================================
-- RLS POLICIES: PROFILES
-- ============================================
CREATE POLICY "Users can view any profile"
    ON profiles FOR SELECT
    USING (true);

CREATE POLICY "Users can update own profile"
    ON profiles FOR UPDATE
    USING (auth.uid() = id);

CREATE POLICY "Users can insert own profile"
    ON profiles FOR INSERT
    WITH CHECK (auth.uid() = id);

-- ============================================
-- RLS POLICIES: TRIPS
-- ============================================
-- Helper function: check if user is a member of a trip
CREATE OR REPLACE FUNCTION is_trip_member(trip_uuid UUID)
RETURNS BOOLEAN AS $$
    SELECT EXISTS (
        SELECT 1 FROM trip_members
        WHERE trip_id = trip_uuid
        AND user_id = auth.uid()
    );
$$ LANGUAGE sql SECURITY DEFINER;

CREATE POLICY "Trip members can view trips"
    ON trips FOR SELECT
    USING (is_trip_member(id));

CREATE POLICY "Authenticated users can create trips"
    ON trips FOR INSERT
    WITH CHECK (auth.uid() = created_by);

CREATE POLICY "Trip members can update trips"
    ON trips FOR UPDATE
    USING (is_trip_member(id));

CREATE POLICY "Trip creator can delete trips"
    ON trips FOR DELETE
    USING (auth.uid() = created_by);

-- ============================================
-- RLS POLICIES: TRIP MEMBERS
-- ============================================
CREATE POLICY "Trip members can view members"
    ON trip_members FOR SELECT
    USING (is_trip_member(trip_id));

CREATE POLICY "Trip creator can add members"
    ON trip_members FOR INSERT
    WITH CHECK (
        auth.uid() = user_id
        OR is_trip_member(trip_id)
    );

CREATE POLICY "Trip creator can remove members"
    ON trip_members FOR DELETE
    USING (
        EXISTS (
            SELECT 1 FROM trip_members tm
            WHERE tm.trip_id = trip_members.trip_id
            AND tm.user_id = auth.uid()
            AND tm.role = 'creator'
        )
        OR auth.uid() = user_id
    );

-- ============================================
-- RLS POLICIES: TRIP DAYS
-- ============================================
CREATE POLICY "Trip members can view days"
    ON trip_days FOR SELECT
    USING (is_trip_member(trip_id));

CREATE POLICY "Trip members can insert days"
    ON trip_days FOR INSERT
    WITH CHECK (is_trip_member(trip_id));

CREATE POLICY "Trip members can update days"
    ON trip_days FOR UPDATE
    USING (is_trip_member(trip_id));

CREATE POLICY "Trip members can delete days"
    ON trip_days FOR DELETE
    USING (is_trip_member(trip_id));

-- ============================================
-- RLS POLICIES: ACTIVITIES
-- ============================================
-- Helper: check membership via day → trip
CREATE OR REPLACE FUNCTION is_day_member(day_uuid UUID)
RETURNS BOOLEAN AS $$
    SELECT EXISTS (
        SELECT 1 FROM trip_days td
        JOIN trip_members tm ON tm.trip_id = td.trip_id
        WHERE td.id = day_uuid
        AND tm.user_id = auth.uid()
    );
$$ LANGUAGE sql SECURITY DEFINER;

CREATE POLICY "Trip members can view activities"
    ON activities FOR SELECT
    USING (is_day_member(day_id));

CREATE POLICY "Trip members can insert activities"
    ON activities FOR INSERT
    WITH CHECK (is_day_member(day_id));

CREATE POLICY "Trip members can update activities"
    ON activities FOR UPDATE
    USING (is_day_member(day_id));

CREATE POLICY "Trip members can delete activities"
    ON activities FOR DELETE
    USING (is_day_member(day_id));

-- ============================================
-- RLS POLICIES: PACKING ITEMS
-- ============================================
CREATE POLICY "Trip members can view packing items"
    ON packing_items FOR SELECT
    USING (is_trip_member(trip_id));

CREATE POLICY "Trip members can insert packing items"
    ON packing_items FOR INSERT
    WITH CHECK (is_trip_member(trip_id));

CREATE POLICY "Trip members can update packing items"
    ON packing_items FOR UPDATE
    USING (is_trip_member(trip_id));

CREATE POLICY "Trip members can delete packing items"
    ON packing_items FOR DELETE
    USING (is_trip_member(trip_id));

-- ============================================
-- RLS POLICIES: OUTFIT ENTRIES
-- ============================================
CREATE POLICY "Trip members can view outfits"
    ON outfit_entries FOR SELECT
    USING (is_day_member(day_id));

CREATE POLICY "Trip members can insert outfits"
    ON outfit_entries FOR INSERT
    WITH CHECK (is_day_member(day_id));

CREATE POLICY "Trip members can update outfits"
    ON outfit_entries FOR UPDATE
    USING (is_day_member(day_id));

CREATE POLICY "Trip members can delete outfits"
    ON outfit_entries FOR DELETE
    USING (is_day_member(day_id));

-- ============================================
-- RLS POLICIES: LINK PREVIEWS (public read, auth insert)
-- ============================================
CREATE POLICY "Anyone can view link previews"
    ON link_previews FOR SELECT
    USING (true);

CREATE POLICY "Authenticated users can insert link previews"
    ON link_previews FOR INSERT
    WITH CHECK (auth.role() = 'authenticated');

-- ============================================
-- STORAGE BUCKETS (run in Supabase Dashboard → Storage)
-- ============================================
-- Create bucket: outfit-images (public read, auth write)
-- Create bucket: attachments (auth read/write)
--
-- Storage policies (set in Dashboard → Storage → Policies):
--   outfit-images:
--     SELECT: true (public thumbnails)
--     INSERT: auth.role() = 'authenticated'
--     UPDATE: auth.uid() = owner
--     DELETE: auth.uid() = owner
--
--   attachments:
--     SELECT: auth.role() = 'authenticated'
--     INSERT: auth.role() = 'authenticated'
--     UPDATE: auth.uid() = owner
--     DELETE: auth.uid() = owner

-- ============================================
-- REALTIME: Enable for collaborative tables
-- ============================================
-- In Supabase Dashboard → Database → Replication:
-- Enable realtime for: activities, trip_days, packing_items, outfit_entries, trip_members
