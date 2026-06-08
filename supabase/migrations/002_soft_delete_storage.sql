-- 软删除 + Storage bucket for project photos

ALTER TABLE clients ADD COLUMN IF NOT EXISTS deleted_at TIMESTAMPTZ;
ALTER TABLE design_projects ADD COLUMN IF NOT EXISTS deleted_at TIMESTAMPTZ;

CREATE INDEX IF NOT EXISTS idx_clients_deleted_at ON clients(deleted_at);
CREATE INDEX IF NOT EXISTS idx_projects_deleted_at ON design_projects(deleted_at);

-- Storage bucket（需在 Supabase Dashboard 启用 Storage 后执行）
INSERT INTO storage.buckets (id, name, public)
VALUES ('project-photos', 'project-photos', true)
ON CONFLICT (id) DO NOTHING;

-- 认证用户可上传/读取自己目录下的照片（路径：{user_id}/{project_id}/...）
CREATE POLICY "Users upload own project photos"
ON storage.objects FOR INSERT TO authenticated
WITH CHECK (
  bucket_id = 'project-photos'
  AND (storage.foldername(name))[1] = auth.uid()::text
);

CREATE POLICY "Users read own project photos"
ON storage.objects FOR SELECT TO authenticated
USING (
  bucket_id = 'project-photos'
  AND (storage.foldername(name))[1] = auth.uid()::text
);

CREATE POLICY "Users delete own project photos"
ON storage.objects FOR DELETE TO authenticated
USING (
  bucket_id = 'project-photos'
  AND (storage.foldername(name))[1] = auth.uid()::text
);

-- 报价规则只读
ALTER TABLE pricing_rules_boards ENABLE ROW LEVEL SECURITY;
ALTER TABLE pricing_rules_hardware ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Anyone read board pricing" ON pricing_rules_boards
  FOR SELECT USING (true);

CREATE POLICY "Anyone read hardware pricing" ON pricing_rules_hardware
  FOR SELECT USING (true);
