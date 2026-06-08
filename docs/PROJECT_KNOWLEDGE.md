# 项目知识库

> 供 AI 编码助手和开发者快速了解项目上下文。每次完成重要模块后请更新此文件。

## 基本信息

- **项目名**: des_app（定制家具智能设计报价 App）
- **目标平台**: iPad / Android 平板，横屏优先
- **架构**: Clean Architecture（domain / data / services / ui）
- **数据策略**: 离线优先，Drift 为单一数据源，Supabase 后台同步

## 已实现模块

| 模块 | 路径 | 说明 |
|------|------|------|
| 实体模型 | `lib/domain/entities/` | Client, DesignProject, Cabinet, QuotationResult 等 |
| 本地数据库 | `lib/data/local/app_database.dart` | Drift v2：clients, design_projects（含软删除 deletedAt） |
| Repository | `lib/data/repositories/` | 本地优先 + Supabase upsert |
| 报价引擎 | `lib/services/quotation_engine.dart` | BOM 计算，背板不重复计价，含单元测试 |
| PDF 报价 | `lib/services/pdf_quotation_service.dart` | pdf 按柜体分组，share_plus 分享 |
| BOM 导出 | `lib/services/bom_export_service.dart` | CSV 清单 + 板件汇总，share_plus 分享 |
| 同步服务 | `lib/services/sync_service.dart` | push/pull + 软删除 + Storage 清理 |
| 照片 Storage | `lib/services/photo_storage_service.dart` | bucket `project-photos`，含缩略图 |
| 透视校正 | `lib/services/image_corrector.dart` | 单应矩阵（纯 Dart，无 OpenCV） |
| 3D 场景 | `lib/services/photo_fusion/` | flutter_gl + three_dart + **glTF（three_dart_jsm）**，失败时回退 Box/Group |
| BOM 分组 | `lib/services/bom_grouping.dart` | 报价/导出按柜体分组 |
| 板件统计 | `lib/services/board_stats.dart` | 侧板/层板/门板数量摘要 |
| 报价历史 | `lib/services/quotation_snapshot_service.dart` | 写入 `DesignProject.quotationHistory`，随方案同步 |
| 材质预设 | `lib/domain/catalog/material_preset_catalog.dart` | 内置预设 + 用户自定义（Drift 持久化，最多 10 条） |
| Auth | `lib/ui/auth/login_page.dart` | Supabase 登录，路由守卫 |
| 到店速配 | `lib/ui/showcase/` | 案例筛选 + 预置柜体（尺寸/材质）+ 预估报价 |
| 上门设计 | `lib/ui/design/` | 拍照/校准/柜体编辑/材质快捷切换/报价历史/截图 |
| 客户管理 | `lib/ui/client/` | CRUD + 详情页（方案 + 报价历史） |
| 任务看板 | `lib/ui/task/` | 筛选/缩略图/报价显示/状态流转 |

## 任务状态流转

```
draft → designed（拍照或添加柜体）
designed → quoted（导出 PDF）
quoted → ordered（确认下单）
```

UI 入口：`QuotationSheet` 导出 PDF / 保存快照 / 确认下单；`DesignPage` AppBar 确认下单。

## Riverpod Provider 层级

```
core_providers → repository_providers → business_providers
```

关键 Provider：
- `clientListProvider` — 客户列表
- `projectListProvider` — 方案/任务列表
- `currentProjectProvider` — 当前编辑方案
- `quotationProvider` — 自动报价（依赖 currentProject）
- `syncServiceProvider` — 同步引擎

## 命名约定

- 实体：PascalCase（`DesignProject`）
- Repository 接口：`domain/repositories/`
- Repository 实现：`*_repo_impl.dart`
- 页面：`*_page.dart`
- Widget 组件：`widgets/` 子目录

## 待实现（按优先级）

1. **P1+** — 替换 `assets/models/glb/*.glb` 为设计师提供的真实柜体模型（当前为 2m 立方体占位，已接通 GLTFLoader）
2. **P4** — 蓝牙打印、Draco 压缩 glTF、更多柜型精细 mesh
3. **P4** — E2E 测试（真机/集成）、性能优化

## 环境变量

```
SUPABASE_URL=
SUPABASE_ANON_KEY=
```

未配置时 App 以纯离线模式运行。

### Supabase 部署步骤

1. 创建 Supabase 项目，复制 URL 与 anon key 到 `.env`
2. SQL Editor 依次执行：
   - `supabase/migrations/001_initial_schema.sql`
   - `supabase/migrations/002_soft_delete_storage.sql`（含 Storage bucket 与 RLS）
3. Authentication 启用 Email 登录（或按需配置 OAuth）
4. Storage 确认 bucket `project-photos` 已创建（migration 002 会自动插入）
5. 可选：在 `showcase_items` 表插入案例数据，`model_snapshot` 示例：

```json
{"cabinetType": "wardrobe", "count": 2, "spacing": 0.3, "dimensions": {"width": 2400, "height": 2600, "depth": 600}}
```

方案完整 JSON（含柜体、报价历史）存储在 `design_projects.snapshot_data` JSONB 字段，由 App 端序列化/反序列化。

### glTF 柜体模型

- 依赖：`three_dart` + `three_dart_jsm`（[Knightro63 fork](https://github.com/Knightro63/three_dart_jsm)，pub.dev 0.0.10 存在 `_markDefs` 缺陷）+ `image ^4.3.0`
- 加载器：`lib/services/photo_fusion/gltf_model_loader.dart`
- 资产路径：`assets/models/glb/{modelId}.glb`（与 `Cabinet.modelId` 对应）
- 启动时 `GltfModelLoader.preloadKnownModels()` 预加载模板
- 加载失败时自动回退 `FurnitureMeshFactory` 程序化 Box 几何
- 3D 同步加载时 `PhotoSceneController.isSyncingMeshes` 驱动画布 overlay
- 设计页柜体列表 Chip 显示 glTF / 程序化来源（按 `modelId` 是否支持 glTF）
- 重新生成占位 GLB：`python3 tools/generate_gltf_placeholders.py`
- 替换真实模型：用 Blender 等导出 glTF 2.0 / GLB，覆盖同名文件并保持原点在底部中心、Y 轴向上；门板 mesh 命名含 `door`/`panel`/`drawer` 可自动区分材质
