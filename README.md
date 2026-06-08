# 定制家具智能设计报价 App

平板端 Flutter 应用 — **到店速配 · 上门量尺 · 即时报价 · 离线优先**

## 技术栈

| 层级 | 技术 |
|------|------|
| 框架 | Flutter 3.41+ / Dart 3.11+ |
| 状态管理 | Riverpod 2.x |
| 路由 | GoRouter |
| 本地数据库 | Drift (SQLite) |
| 后端 BaaS | Supabase |
| 实体模型 | Freezed + json_serializable |
| PDF | pdf + printing（P3 阶段） |
| 3D 渲染 | flutter_gl + three_dart（P1 阶段，当前为 Stub） |

## 项目结构

```
lib/
├── main.dart                 # 入口：横屏锁定、Supabase 初始化
├── app.dart                  # MaterialApp + 主题
├── core/                     # 常量、主题、错误类型
├── domain/                   # 实体 + Repository 抽象接口
├── data/                     # Drift 本地库 + Supabase 远程实现
├── services/                 # 报价引擎、同步、3D 场景
├── providers/                # Riverpod 依赖注入
└── ui/                       # 页面与组件
    ├── showcase/             # 到店速配
    ├── design/               # 上门设计
    ├── client/               # 客户管理
    └── task/                 # 任务看板
```

## 快速开始

### 1. 安装依赖

```bash
flutter pub get
dart run build_runner build --delete-conflicting-outputs
```

### 2. 配置 Supabase（可选，纯离线模式可跳过）

```bash
cp .env.example .env
# 编辑 .env 填入 SUPABASE_URL 和 SUPABASE_ANON_KEY
```

在 Supabase Dashboard 执行 `supabase/migrations/001_initial_schema.sql`。

### 3. 运行

```bash
flutter run
```

推荐在 **iPad / Android 平板模拟器** 横屏模式下运行。

### 4. 运行测试

```bash
flutter test
```

## 功能模块（MVP 骨架）

- **到店速配**：案例筛选、详情、创建量尺任务
- **客户管理**：本地 CRUD、下拉同步
- **任务看板**：设计方案列表、进入设计页
- **上门设计**：拍照、添加柜体、实时报价
- **报价引擎**：BOM 计算、阶梯折扣（含单元测试）

## 开发阶段

| 阶段 | 内容 | 状态 |
|------|------|------|
| P0 | 项目骨架、Drift、Riverpod、客户/任务 CRUD | ✅ 当前 |
| P1 | 照片融合 3D（flutter_gl + three_dart） | 🔜 |
| P2 | 版型编辑器、材质替换 | 🔜 |
| P3 | PDF 报价单、蓝牙打印 | 🔜 |
| P4 | 测试优化、上架 | 🔜 |

## 设计文档

完整设计文档位于 `/docs` 目录（从原始 HTML 文档整理）。

## AI 开发指南

每次向 AI 编码助手提交任务时，请附带：

1. `docs/PROJECT_KNOWLEDGE.md` — 项目知识库
2. 相关模块的设计文档章节
3. 明确的技术栈版本约束
