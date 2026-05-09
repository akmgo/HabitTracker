# HabitTracker 设计方案

---

## 一、应用概览

### 架构

```
TabView (3 tabs)
├── 今天 (TodayView)      — 每日打卡主界面
├── 习惯 (HabitsView)     — 习惯管理、共享
└── 回顾 (HistoryView)    — 历史数据、统计
```

### 技术栈

| 层 | 方案 |
|---|---|
| UI | SwiftUI (iOS 18.6+) |
| 数据 | SwiftData + CloudKit |
| 状态 | @Observable (MVVM) |
| 通知 | UserNotifications |
| 登录 | Sign in with Apple |
| 共享 | CloudKit Public DB |

---

## 二、全局设计系统

### 色彩

**主题色 (Morandi)**

| 名称 | Hex | 用途 |
|---|---|---|
| mutedBlue | `#5C7CFA` | 主色调、选中态、按钮 |
| mutedGreen | `#40C057` | 完成态、打卡成功 |
| mutedOrange | `#F783AC` | 强调、跑步等 |
| mutedPurple | `#7950F2` | 分享、冥想等 |

**页面背景**

```
浅色: #F5F6FF (极浅蓝紫)
深色: #0D0D12 (近黑)
```

**卡片背景**

`.regularMaterial` — 系统毛玻璃材质，适配深浅色自动切换

**文字**

- 主文字: `Color(uiColor: .label)` — 自动适配深浅色
- 次要文字: `Color(uiColor: .secondaryLabel)`
- 辅助文字: `Color(uiColor: .tertiaryLabel)`

### 字体

统一使用 SF Pro (`.default`)，不使用 Rounded。

| 样式 | 大小 | 粗细 | 用途 |
|---|---|---|---|
| heroTitle | 36pt | bold | 大数字、统计 |
| header | 22pt | semibold | 页面标题 |
| bodyLarge | 18pt | medium | 习惯名称 |
| callout | 16pt | regular | 正文、说明 |
| caption | 13pt | medium | 区块标题 |

### 间距 (8pt 网格)

| 常量 | 值 | 用途 |
|---|---|---|
| screenMargin | 20pt | 页面左右边距 |
| cardPadding | 16pt | 卡片内边距 |
| cardGap | 12pt | 卡片间距 |
| sectionGap | 24pt | 区块间距 |
| rowHeight | 64pt | 习惯行高度 |

### 习惯卡片 (HabitRowLayout)

```
高度:         64pt
上下内边距:    16pt
左右内边距:    20pt
圆角:         16pt
图标背景:     30×30pt, 圆角 9pt
图标字号:     16pt
Checkbox:     28pt 直径
滑动手势阈值:  60pt
滑动最大偏移:  120pt
```

卡片使用 `.regularMaterial` 背景，无阴影、无边框。归档卡片 50% 透明度 + 30% 饱和度。

### 按钮动效

`SpringBounceButtonStyle`: 按下时缩放至 0.96，透明度 0.8，spring 回弹 (response: 0.2, damping: 0.7)。

---

## 三、页面详情

### 1. 今天 (TodayView)

**路由**: Tab 0 — `sun.max.fill` 图标

**布局结构**:

```
NavigationStack
├── 导航栏
│   └── 右上角: 头像按钮 (32pt Circle) → 弹出 ProfileSheet
├── 日期导航条
│   ├── ← 昨天 → 按钮
│   └── 居中日期文字 ("今天" / "昨天" / "明天" / "M月d日 EEEE")
├── 活跃习惯区域
│   └── ForEach → HabitRow (mode: .today)
│       ├── 左滑: 显示绿色 checkmark 背景 → 触发打卡
│       └── 右侧: CheckboxToggle (空心圆/实心勾/灰色横线)
├── 共享习惯区域 (Today)
│   └── ForEach → SharedHabitRow (compact: true)
│       └── 左滑: 同样触发打卡
├── 完成区域 (可折叠)
│   ├── Section header: "已完成 · N"
│   └── ForEach → HabitRow (checked, 半透明)
└── FloatingActionButton → 新增习惯 (HabitEditSheet)
```

**交互**:
- **左滑卡片**: 打卡 (HabitRow today 模式)，阻尼公式: 线性至 60pt，超出部分 ×0.2，最大 120pt
- **点击 Checkbox**: 同上，带触觉反馈 (medium impact) + 弹跳动画
- **共享习惯打卡**: 调用 `SharingManager.checkIn()` → 写入 SharedEntry + 本地 Entry
- **点击头像**: 弹出 ProfileSheet
- **下拉/切换日期**: 查看历史某天的完成情况

**空态**: 全部完成时显示 "🎉 今日全部完成"

---

### 2. 习惯 (HabitsView)

**路由**: Tab 1 — `list.bullet` 图标

**布局结构**:

```
NavigationStack
├── 搜索栏 (.searchable)
├── 共享习惯区块
│   ├── Section header: "共享习惯 · N"
│   └── ForEach → SharedHabitRow (compact: false, 全尺寸)
│       ├── 习惯标题 + 图标
│       ├── 今日打卡人头像横条 (SharedEntry 头像)
│       ├── 点击展开 → 显示今日详细打卡列表
│       └── 长按/更多 → 停止分享
├── 个人习惯区块
│   ├── Section header: "个人习惯 · N"
│   └── ForEach → HabitRow (mode: .habits)
│       ├── 左滑: 切换选择态 (蓝色背景 "选择" / 灰色背景 "取消")
│       ├── 右滑: 分享 (紫色背景 "↑")
│       └── 右侧: 目标文字 ("至少 N次/天")
├── 归档区块 (可折叠)
│   ├── "归档 · N" 按钮 → 展开/折叠
│   └── ForEach → HabitRow (isArchived: true, 半透明)
└── 底部工具栏 (选择态出现)
    └── "分享 (N)" Capsule 按钮 → 创建共享习惯
```

**交互**:
- **左滑**: 选择/取消选择习惯
- **右滑**: 分享习惯 (需登录)
- **点击习惯**: 编辑 (HabitEditSheet)
- **搜索**: 实时过滤习惯名称
- **底部工具栏**: 出现条件 `hasSelection`，带 safeAreaInset

**选择态底部工具栏**:

```
Capsule (regularMaterial)
├── "分享 (N)" — 批量转为共享习惯
├── 背景: .regularMaterial
├── 描边: white.opacity(0.2), 0.5pt
└── 阴影: black.opacity(0.1), radius: 8, y: 2
```

---

### 3. 回顾 (HistoryView)

**路由**: Tab 2 — `calendar` 图标

#### 3a. 历史列表 (HistoryListView)

```
ScrollView
├── 15周点阵图 (pastWeeksStrip)
│   ├── 7行 × 15列 圆点矩阵
│   ├── 列对应周 (左=15周前, 右=本周)
│   ├── 行对应星期 (上=周一, 下=周日)
│   ├── 今天: 右下角蓝色实心圆
│   ├── 完成: 实心圆 (习惯颜色)
│   ├── 跳过: 灰色横线圆
│   ├── 未完成: 空心圆 (浅灰)
│   └── 点间距: 6pt, 直径: 8pt
└── 习惯卡片列表 (NavigationLink → HistoryDetailView)
    ├── 左侧: 图标 + 名称 + 类型标识
    ├── 右侧: 总数 "12" (个人) 或 成员头像横条 (共享)
    └── 卡片: habitCardStyle (regularMaterial, 圆角 16)
```

#### 3b. 习惯详情 (HistoryDetailView)

```
ScrollView
├── Header
│   ├── 图标 (40pt)
│   ├── 名称 (heroTitle 36pt bold)
│   ├── 类型标签 ("个人习惯" / "共享习惯")
│   └── 备注文字 (callout)
├── 年度日历网格
│   ├── 20列 × 约19行
│   ├── 每格 14×14pt
│   └── 圆角 2pt
├── 统计卡片 (ultraThinMaterial, 圆角 14)
│   ├── 当前连续: "N 天"
│   ├── 最长连续: "N 天"
│   └── 总完成: "N 天"
├── 星期节奏
│   ├── 7根柱状条 (周一到周日)
│   ├── 高度 = 完成率 × 80pt
│   ├── 标签: "一"~"日"
│   └── 颜色: 习惯颜色
└── 共享成员 (仅共享习惯)
    └── ForEach → 头像 + 昵称
```

**年度日历点状态**:
- 完成: 习惯颜色实心
- 跳过: 灰色横线
- 未完成: 浅灰空心 (opacity 0.15)
- 未来: 透明

---

### 4. 个人资料 (ProfileSheetView)

**路由**: Today 页右上角头像 → sheet 弹出

```
NavigationStack
├── 账户区块
│   ├── 已登录: 头像(44pt) + 昵称 + 编辑按钮
│   └── 未登录: Sign in with Apple 按钮
├── 偏好区块
│   ├── 通知开关 Toggle (蓝色 tint)
│   ├── 通知时间 Picker (6:00 ~ 22:00)
│   ├── 通知范围 Segmented Picker (全部/个人/共享)
│   └── 重新查看引导
└── 关于区块
    └── 版本 1.0.0
```

#### 编辑资料 (EditProfileSheet)

```
NavigationStack
├── 头像区块
│   └── 大头像 (80pt) → 点击弹出 UIImagePickerController
│       ├── allowsEditing: true
│       └── 选择后 → 压缩 200×200 JPEG quality 0.7
├── 名称区块
│   └── TextField "输入名称"
└── 导航栏
    ├── 取消 → dismiss
    └── 保存 → saveAvatar + updateDisplayName + updateMyAvatar
```

**头像同步**: 保存后调用 `SharingManager.updateMyAvatar()` → 更新所有 HabitMembership 和近 7 天 SharedEntry 的 avatarData → CloudKit 同步到其他成员。

---

### 5. 习惯编辑 (HabitEditSheet)

**路由**: Habits 页 "+" 按钮 / 点击习惯 / Today 页 FAB

```
NavigationStack
├── 图标选择
│   └── LazyVGrid 4列 SF Symbol 图标
├── 名称
│   └── TextField "习惯名称"
├── 颜色选择
│   └── HStack 4色圆点 (蓝/绿/橙/紫)
├── 目标类型
│   └── Picker "至少" / "最多" / "恰好"
├── 目标次数
│   └── Stepper "N 次"
├── 目标周期
│   └── Picker "每天" / "每周" / "每月"
├── 指定日期
│   └── Toggle 7个按钮 (一~日)
├── 提醒时间
│   └── ForEach + DatePicker
│   └── 添加提醒按钮
├── 备注
│   └── TextField "备注（可选）"
├── 加入共享习惯
│   └── TextField "输入6位邀请码" → 自动搜索加入
└── 导航栏
    ├── 取消 → dismiss
    └── 保存 → createHabit / updateHabit
```

---

### 6. 分享页 (HabitShareSheet)

**路由**: Habits 页右滑 → sheet 弹出

```
VStack
├── 图标 (48pt)
├── 标题 "邀请好友一起打卡"
├── 邀请码 (6位大写字母数字)
│   ├── 大号 monospace 字体
│   └── 复制按钮 → UIPasteboard
├── AirDrop 分享按钮
│   └── UIActivityViewController (通过 topmost VC 呈现)
└── 说明文字
```

---

### 7. 引导页 (OnboardingView)

**路由**: 首次启动 (`hasCompletedOnboarding == false`)

```
TabView (page style)
├── Page 1: 欢迎 + 功能介绍
├── Page 2: 打卡方式说明
├── Page 3: 共享习惯介绍
└── Page 4: 开始使用按钮
    └── "开始使用" → hasCompletedOnboarding = true
```

---

## 四、组件库

### HabitRow

| 属性 | 说明 |
|---|---|
| mode: .today | 左滑打卡，右侧 Checkbox |
| mode: .habits | 左滑选择，右滑分享，右侧目标文字 |
| checkboxState | unchecked/checked/skipped |
| isArchived | 半透明 + 低饱和 |

### CheckboxToggle

| 状态 | 表现 |
|---|---|
| unchecked | 空心圆 `tertiaryLabel` 描边 2pt |
| checked | 实心圆 (习惯颜色) + 白色 ✓ |
| skipped | 灰色实心圆 + 白色 − |

点击动画: scale 1.2 → spring 回弹 1.0

### SharedHabitRow

| 模式 | 说明 |
|---|---|
| compact (Today) | 64pt 卡片，右侧分享图标标记 |
| full (Habits) | 动态高度，展开显示打卡详情 |

### HabitCardModifier

```
.regularMaterial 背景
clipShape RoundedRectangle 16pt continuous
归档: opacity 0.5, saturation 0.3
```

### SpringBounceButtonStyle

```
按下: scale 0.96, opacity 0.8
释放: spring(0.2, 0.7) 回弹
```

---

## 五、数据模型

```
Habit ──< Entry           (1:N, cascade delete)
Habit ── UserProfile?     (N:1, owner)
UserProfile ──< Habit     (1:N, habits)

SharedHabitMeta ──< HabitMembership  (1:N, cascade)
SharedHabitMeta ──< SharedEntry      (1:N, cascade)
HabitMembership >── SharedHabitMeta  (N:1)
SharedEntry     >── SharedHabitMeta  (N:1)
```

**存储机制**:
- `Habit`, `Entry`, `UserProfile`: 本地 + CloudKit Private DB
- `SharedHabitMeta`, `HabitMembership`, `SharedEntry`: CloudKit Public DB
- 共享习惯在本地有 Habit 副本 (`sharingStatus = .shared`, `sharedHabitMetaID` 关联)

---

## 六、交互规范

### 手势

| 手势 | 场景 | 行为 |
|---|---|---|
| 左滑 | Today HabitRow | 打卡 (绿色 checkmark) |
| 左滑 | Habits HabitRow | 选择 (蓝色) |
| 右滑 | Habits HabitRow | 分享 (紫色) |
| 点击 Checkbox | Today HabitRow | 打卡 (同左滑) |
| 点击卡片 | Habits HabitRow | 编辑 |
| 点击展开 | SharedHabitRow | 显示打卡详情 |

### 触觉反馈

- 打卡成功: `medium` impact
- 选择习惯: `light` impact
- 触发分享: `medium` impact

### 动画

- 打卡动画: Checkbox scale 1.2 → spring 回弹
- 滑动回弹: `spring(0.35, 0.6~0.7)`
- 列表出现: `.opacity` + `.move(edge: .bottom)` 交错
- 共享详情展开: `.move(edge: .top)`
- 按钮按下: `SpringBounceButtonStyle`

---

## 七、输入输出

### 输入

| 入口 | 类型 | 说明 |
|---|---|---|
| 打卡 | 手势/点击 | 左滑或点击 Checkbox |
| 创建习惯 | 表单 | HabitEditSheet |
| 编辑习惯 | 表单 | 同上，预填数据 |
| 编辑资料 | 表单 | 头像 (照片选择器) + 名称 |
| 搜索 | 文字 | 实时过滤习惯名称 |
| 加入共享 | 6位码 | 自动搜索匹配 |
| 登录 | Apple ID | ASAuthorizationController |

### 输出

| 出口 | 类型 | 说明 |
|---|---|---|
| 通知 | 本地推送 | 每日提醒 (可配置时间/范围) |
| AirDrop | 分享表单 | 邀请码分享 |
| 复制 | 剪贴板 | 邀请码复制 |
| CloudKit | 自动同步 | Public DB 共享数据 |

---

## 八、深浅色适配

所有颜色使用语义化系统色 (`.label`, `.secondaryLabel` 等) 或自定义色 (`.pageBackground`)。

卡片使用 `.regularMaterial` 自动适配。

```
浅色模式:
  页面: #F5F6FF
  卡片: 浅色毛玻璃 (regularMaterial light)

深色模式:
  页面: #0D0D12
  卡片: 深色毛玻璃 (regularMaterial dark)
```
