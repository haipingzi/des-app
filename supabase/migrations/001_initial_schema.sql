-- 定制家具智能设计报价 App - Supabase 初始 Schema
-- 基于详细设计文档 V1.0

CREATE EXTENSION IF NOT EXISTS "uuid-ossp";

CREATE TABLE clients (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    name TEXT NOT NULL,
    phone TEXT,
    address TEXT,
    notes TEXT,
    created_by UUID NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);
CREATE INDEX idx_clients_created_by ON clients(created_by);
CREATE INDEX idx_clients_updated_at ON clients(updated_at);

CREATE TABLE design_projects (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    client_id UUID REFERENCES clients(id) ON DELETE SET NULL,
    title TEXT,
    type TEXT NOT NULL DEFAULT 'on_site' CHECK (type IN ('in_store', 'on_site')),
    status TEXT NOT NULL DEFAULT 'draft' CHECK (status IN ('draft', 'designed', 'quoted', 'ordered')),
    photo_urls TEXT[] DEFAULT '{}',
    snapshot_data JSONB NOT NULL DEFAULT '{}',
    thumbnail_url TEXT,
    created_by UUID NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);
CREATE INDEX idx_projects_client_id ON design_projects(client_id);
CREATE INDEX idx_projects_created_by ON design_projects(created_by);
CREATE INDEX idx_projects_updated_at ON design_projects(updated_at);

CREATE TABLE showcase_items (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    title TEXT NOT NULL,
    description TEXT,
    style TEXT NOT NULL,
    room_type TEXT NOT NULL,
    area_range TEXT,
    thumbnail_url TEXT NOT NULL DEFAULT '',
    model_snapshot JSONB NOT NULL DEFAULT '{}',
    reference_price NUMERIC(10,2),
    is_published BOOLEAN DEFAULT true,
    sort_order INT DEFAULT 0,
    created_at TIMESTAMPTZ DEFAULT NOW()
);
CREATE INDEX idx_showcase_style_room ON showcase_items(style, room_type);

CREATE TABLE pricing_rules_boards (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    material_code TEXT NOT NULL UNIQUE,
    material_name TEXT NOT NULL,
    thickness NUMERIC(5,2) NOT NULL,
    unit_price_per_m2 NUMERIC(10,2) NOT NULL,
    effective_date DATE NOT NULL,
    expired_date DATE,
    extra JSONB DEFAULT '{}'
);

CREATE TABLE pricing_rules_hardware (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    hardware_type TEXT NOT NULL,
    hardware_code TEXT NOT NULL UNIQUE,
    hardware_name TEXT NOT NULL,
    unit_price NUMERIC(10,2) NOT NULL,
    effective_date DATE NOT NULL
);

ALTER TABLE clients ENABLE ROW LEVEL SECURITY;
ALTER TABLE design_projects ENABLE ROW LEVEL SECURITY;
ALTER TABLE showcase_items ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Users manage own clients" ON clients
    FOR ALL USING (created_by = auth.uid());

CREATE POLICY "Users manage own projects" ON design_projects
    FOR ALL USING (created_by = auth.uid());

CREATE POLICY "Everyone can read showcase" ON showcase_items
    FOR SELECT USING (true);
