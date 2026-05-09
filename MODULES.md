# HabitTracker — 模块设计方案

## 一、回顾模块 (History)

### 1.1 数据源

| 数据 | 来源 | 查询方式 |
|---|---|---|
| 个人习惯 | `HabitService.fetchActiveHabits()` | SwiftData FetchDescriptor, 过滤 `sharingStatus != .shared` |
| 共享习惯 | `SharingManager.fetchActiveMetas()` | SharedHabitMeta, 过滤 `isActive == true` |
| 个人打卡 | `Habit.entries` (Entry 模型) | 通过 HabitService.fetchEntries(for:, from:, to:) |
| 共享打卡 | `SharingManager.fetchSharedEntries(for:, on:)` | SharedEntry, 按 metaID + 日期过滤 |
| 月度统计 | 聚合本月所有 Entry + SharedEntry | 遍历本月每天, 按 scheduledDays 判断排期, 统计 done 比例 |

### 1.2 第一层：HistoryListView（全局回顾）

**布局（从上到下）**

```
┌─────────────────────────────┐
│  月度卡片                    │
│  ┌───────────────────────┐  │
│  │ 82%     ○ ○ ○ ○ ○    │  │  ← 完成率 + 7×5 点阵
│  │  本月完成率   ○ ○ ○ ○ ○ │  │
│  └───────────────────────┘  │
│                             │
│  [习惯卡片1]                │  ← 图标+名称+7天火花+连击数
│  [习惯卡片2]  👥            │  ← 共享习惯有紫色 person.2 居中
│  [习惯卡片3]                │
└─────────────────────────────┘
```

**习惯卡片字段**
| 位置 | 内容 | 数据来源 |
|---|---|---|
| 左侧 | 图标(带彩色圆角背景) | `habit.icon` / `habit.color` |
| 中间 | 习惯名称 | `habit.name` |
| 右侧 | 7天迷你火花(7个8×8方块) + 连击天数 | `StreakCalculator` + `Entry` |
| 共享标识 | 紫色 `person.2.fill` 居中 overlay | `sharingStatus == .shared` |

**月度点阵**
- 7列 × 5行 = 35格
- 完成 → 品牌色实心圆(5pt)
- 未完成 → `.separator` 描边空心圆(6pt)
- 前导/尾部空白 → 透明

### 1.3 第二层：HistoryDetailView（单习惯洞察）

**点击习惯卡片后 Push 进入**

```
┌─────────────────────────────┐
│       [习惯图标]            │  ← 72×72, 彩色圆角背景
│     习惯名称                │
│                             │
│        14                   │  ← 当前连击, 64pt Heavy, 品牌色
│    目前连续保持              │
│                             │
│   21          156           │  ← 最长连续 / 总完成, 24pt Bold
│ 最长连续      总完成         │
│                             │
│ ┌─ 年度记录 ────────────┐  │
│ │ ■■■□■□□□□... (365格) │  │  ← Year in Pixels, 单色透明度
│ └──────────────────────┘  │
│                             │
│ ┌─ 趋势洞察 ────────────┐  │
│ │ 你的完成率非常出色...   │  │  ← 文字解读, 16pt
│ └──────────────────────┘  │
└─────────────────────────────┘
```

**数据展示**
| 模块 | 数据 | 计算方式 |
|---|---|---|
| 当前连击 | `StreakCalculator.currentStreak` | 从今天往回数连续 done 的天数 |
| 最长连击 | `StreakCalculator.longestStreak` | 365天内最长连续 done 天数 |
| 总完成 | `StreakCalculator.totalCompletions` | 365天内 done 的 Entry 总数 |
| 年度点阵 | 365天 × 单元格 | Entry 查询, done=品牌色, skipped=灰, 空=浅灰 |
| 趋势洞察 | 文字段落 | 根据完成率/连击数/最佳记录生成文案 |

---

## 二、账户模块 (Profile)

### 2.1 入口

Today 页面右上角 32pt 圆形按钮 → 弹出 `ProfileSheetView` (sheet)

### 2.2 未登录状态

```
┌─────────────────────┐
│ 账户                │
│ [使用Apple登录]     │  ← 黑底白字, 44pt高
├─────────────────────┤
│ 偏好                │
│ 通知 >              │
│ 重新查看引导        │
├─────────────────────┤
│ 关于                │
│ 版本       1.0.0    │
└─────────────────────┘
```

### 2.3 已登录状态

```
┌──────────────────────────┐
│ 账户                     │
│ [头像/照片] 张三    [✏️] │  ← 44pt 圆形头像, 名称, 编辑按钮
├──────────────────────────┤
│ 偏好                     │
│ 通知 >                   │
│ 重新查看引导              │
├──────────────────────────┤
│ 关于                     │
│ 版本           1.0.0     │
├──────────────────────────┤
│       [退出登录]         │  ← 红色, 全宽居中
└──────────────────────────┘
```

### 2.4 编辑资料 (EditProfileSheet)

点击 ✏️ → sheet 弹出:
- **头像区**: 点击圆形 → 系统相册选择 + 裁切
- **名称**: TextField, 默认显示当前名称
- **保存**: 写入 UserDefaults + 磁盘文件

### 2.5 数据持久化

| 字段 | 存储位置 | 加载时机 |
|---|---|---|
| userID | UserDefaults `habit_user_id` | `UserIdentity.init()` |
| displayName | UserDefaults `habit_display_name` | `UserIdentity.init()` |
| avatarImage | `Documents/avatar_xxx.jpg` | `UserIdentity.loadAvatar()` → `avatarImage` |
| isSignedIn | UserDefaults `habit_signed_in` | `UserIdentity.init()` |

### 2.6 登录流程

```
点击 Sign in with Apple
  ├─ 模拟器 → 生成 apple_sim_xxx + 显示名 "Simulator"
  └─ 真机 → ASAuthorizationController
       ├─ 首次: fullName 有值 → 持久化
       └─ 再次: fullName 为 nil → 读取持久化名称
  ├─ 保存到 UserDefaults
  ├─ SharingManager.configure(userID:, displayName:)
  └─ 日志: [UserIdentity] ✅ Apple sign-in SUCCESS
```
