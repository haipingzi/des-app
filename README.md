# 定制家具智能设计报价 App

平板端 Flutter 应用 — **到店速配 · 上门量尺 · 即时报价 · 离线优先**

## 技术栈

| 层级 | 技术 |
|------|------|
| 框架 | Flutter 3.41+ / Dart 3.11+ |
| 状态管理 | Riverpod 2.x |
| 路由 | GoRouter |
| 本地数据库 | Drift (SQLite) |
| 后端 BaaS | Supabase（可选） |
| 实体模型 | Freezed 3.x + json_serializable |
| PDF | pdf + share_plus |
| 3D 渲染 | flutter_gl + three_dart + three_dart_jsm（glTF 优先，程序化几何回退） |

## 项目结构

```
lib/
├── main.dart                 # 入口：横屏锁定、Supabase 初始化
├── app.dart                  # MaterialApp + 主题
├── core/                     # 常量、主题、错误类型
├── domain/                   # 实体 + Repository 抽象 + 目录
├── data/                     # Drift 本地库 + Supabase 远程实现
├── services/                 # 报价引擎、同步、3D、PDF、透视校正
├── providers/                # Riverpod 依赖注入
└── ui/                       # 页面与组件
    ├── showcase/             # 到店速配
    ├── design/               # 上门设计
    ├── client/               # 客户管理
    ├── task/                 # 任务看板
    └── auth/                 # 登录
```

## 快速开始

### 1. 安装依赖

```bash
flutter pub get
dart run build_runner build
```

### 2. 配置 Supabase（可选，纯离线模式可跳过）

```bash
cp .env.example .env
# 编辑 .env 填入 SUPABASE_URL 和 SUPABASE_ANON_KEY
```

在 Supabase Dashboard → SQL Editor 依次执行：

1. `supabase/migrations/001_initial_schema.sql` — 表结构 + RLS
2. `supabase/migrations/002_soft_delete_storage.sql` — 软删除 + `project-photos` bucket

将 URL 与 anon key 写入 `.env` 后重启 App 即可启用同步。详见 `docs/PROJECT_KNOWLEDGE.md`。

### 3. 运行

```bash
flutter run
```

推荐在 **iPad / Android 平板模拟器** 横屏模式下运行（Android minSdk 24）。

### 4. 运行测试

```bash
flutter test
```

## 功能模块

- **到店速配**：案例筛选、详情、创建量尺任务
- **客户管理**：本地 CRUD、下拉同步、软删除
- **任务看板**：状态筛选、缩略图、删除、新建上门任务
- **上门设计**：拍照 → 透视校正 → 比例尺校准 → 添加/编辑柜体与板件 → 3D 融合预览（点击选中）→ 材质预设/快捷切换 → 报价/导出
- **报价引擎**：BOM 计算、阶梯折扣、PDF 导出、状态流转（已报价/已下单）
- **同步**：Drift 离线优先，Supabase 增量 push/pull

## 开发阶段

| 阶段 | 内容 | 状态 |
|------|------|------|
| P0 | 项目骨架、Drift、Riverpod、客户/任务 CRUD | ✅ |
| P1 | 照片融合 3D、透视校正、比例尺校准 | ✅ |
| P2 | 柜体/板件编辑器、材质目录、五金拉手 | ✅ |
| P3 | PDF 报价、Auth、Sync + Storage、软删除 | ✅ |
| P3+ | 报价历史、BOM 分组、3D 拾取、材质预设 | ✅ |
| P1+ | glTF 模型加载（three_dart_jsm） | ✅（占位 .glb，可替换真实模型） |
| P4 | E2E、性能优化、上架 | 🔜 |

## 设计文档

完整设计文档位于 `/docs` 目录。

## AI 开发指南

每次向 AI 编码助手提交任务时，请附带：

1. `docs/PROJECT_KNOWLEDGE.md` — 项目知识库
2. 相关模块的设计文档章节
3. 明确的技术栈版本约束
