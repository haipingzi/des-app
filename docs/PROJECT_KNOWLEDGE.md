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
| 本地数据库 | `lib/data/local/app_database.dart` | Drift 表：clients, design_projects, app_preferences |
| Repository | `lib/data/repositories/` | 本地优先 + Supabase upsert |
| 报价引擎 | `lib/services/quotation_engine.dart` | 纯 Dart BOM 计算，含单元测试 |
| 同步服务 | `lib/services/sync_service.dart` | push/pull 增量同步 |
| 3D 场景 | `lib/services/scene_manager.dart` | Stub 实现，P1 接入 three_dart |
| 到店速配 | `lib/ui/showcase/` | 案例筛选 + 创建任务 |
| 上门设计 | `lib/ui/design/` | 拍照 + 添加柜体 + 实时报价 |
| 客户管理 | `lib/ui/client/` | CRUD + 同步状态 |
| 任务看板 | `lib/ui/task/` | 方案列表 |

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

1. **P1** — flutter_gl + three_dart 照片融合 3D
2. **P1** — 照片透视校正（ImagePerspectiveCorrector）
3. **P2** — CabinetEditor 版型编辑器
4. **P3** — PDF 报价单生成
5. **P3** — Supabase Auth 登录页

## 环境变量

```
SUPABASE_URL=
SUPABASE_ANON_KEY=
```

未配置时 App 以纯离线模式运行，使用 Mock 案例数据和默认报价规则。
