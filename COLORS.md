# HabitTracker — 色彩规范文档

## 浅色/深色双模式渲染

所有语义色通过 `Color(uiColor: .xxx)` 自动跟随系统 `@Environment(\.colorScheme)` 切换。
代码定义在 `DesignSystem.swift` → `HabitCardModifier` 和各 View 中。

---

## 一、背景色

| 名称 | 代码 | 浅色 | 深色 | 位置 |
|---|---|---|---|---|
| 页面背景 | `Color(uiColor: .systemBackground)` | `#FFFFFF` | `#000000` | TodayView, HabitsView, HistoryListView 的 `.background()` |
| 卡片背景 | `Color(uiColor: .secondarySystemBackground)` | `#F2F2F7` | `#1C1C1E` | `HabitCardModifier.body` → 所有 `habitCardStyle()` 调用处 |
| 月度卡片背景 | `Color(uiColor: .secondarySystemBackground)` | `#F2F2F7` | `#1C1C1E` | HistoryListView.monthlyCard |
| 展开详情背景 | `Color(uiColor: .systemBackground)` | `#FFFFFF` | `#000000` | SharedHabitRow.expandedDetail |
| 底部工具栏 | `.regularMaterial` | 毛玻璃白 | 毛玻璃黑 | HabitsView.bottomToolbar |
| 编辑弹窗背景 | 系统 Form 默认 | `#F2F2F1` (grouped) | `#000000` | HabitEditSheet |

---

## 二、卡片边框

| 名称 | 代码 | 浅色 | 深色 | 位置 |
|---|---|---|---|---|
| 卡片边框 | `strokeBorder(white.opacity(0.1), lineWidth: 1)` (深色) / `strokeBorder(black.opacity(0.06), lineWidth: 1)` (浅色) | `black 6%` | `white 10%` | `HabitCardModifier.cardBorder` |
| 选中边框 | `strokeBorder(mutedBlue, lineWidth: 2)` | `#5C7CFA` | `#5C7CFA` | HabitRow.selectionBorder |
| 月度卡片边框 | `strokeBorder(white.opacity(0.15), lineWidth: 0.5)` | — | `white 15%` | HistoryListView.monthlyCard |

---

## 三、卡片阴影

| 名称 | 浅色 | 深色 | 位置 |
|---|---|---|---|
| 卡片阴影 | `black 6%, blur=8, y=2` | **无阴影** (`.clear`) | `HabitCardModifier.body` |

---

## 四、文字颜色

| 用途 | 代码 | 浅色 | 深色 | 位置 |
|---|---|---|---|---|
| 标题/习惯名(活跃) | `Color(uiColor: .label)` | `#000000` | `#FFFFFF` | HabitRow, SharedHabitRow |
| 习惯名(已完成/跳过) | `Color(uiColor: .tertiaryLabel)` | `#8E8E93` | `#545458` | HabitRow |
| 分区标题 | `Color(uiColor: .secondaryLabel)` | `#3C3C43 60%` | `#EBEBF5 60%` | HabitsView, HistoryListView |
| 辅助文字 | `Color(uiColor: .tertiaryLabel)` | `#8E8E93` | `#545458` | goalBadge, timeStamp |
| 目标文字 | `Color(uiColor: .tertiaryLabel)` | `#8E8E93` | `#545458` | HabitRow habits mode 右侧 |
| 邀请码 | `mutedPurple.color` | `#7950F2` | `#7950F2` | HabitShareSheet |
| 完成率数字 | `Color(uiColor: .label)` | `#000000` | `#FFFFFF` | HistoryListView monthlyCard |

---

## 五、品牌色 (Morandi Accent)

定义在 `DesignSystem.AccentColor`，代码中通过 `.color` 取值。

| 名称 | Hex | 用途 | 位置 |
|---|---|---|---|
| mutedBlue | `#5C7CFA` | 编辑按钮、选中边框、Tab tint、FAB | HabitRow, HabitCardModifier, ContentView |
| mutedGreen | `#40C057` | 打卡滑块、Checkbox 选中 | HabitRow.rightActionBg (Today), CheckboxToggle.checked |
| mutedOrange | `#F783AC` | (备用) | — |
| mutedPurple | `#7950F2` | 共享图标、分享滑块、邀请码 | SharedHabitRow overlay, HabitShareSheet, rightActionBg (habits) |

---

## 六、滑动色块颜色

| 操作 | 颜色 | 代码 | 位置 |
|---|---|---|---|
| Today 打卡 | `mutedGreen.color` `#40C057` | `rightActionBg` / `leftActionBg` | HabitRow + SharedHabitRow (compact) |
| Habits 选择 | `mutedBlue.color` `#5C7CFA` | `leftActionBg` (mode==.habits, !isSelected) | HabitRow |
| Habits 取消选择 | `Color(uiColor: .systemGray3)` | `leftActionBg` (isSelected) | HabitRow |
| 分享 (右滑) | `mutedPurple.color` `#7950F2` | `rightActionBg` (mode==.habits) | HabitRow |
| 停止共享 (左滑) | `.red` | `fullCard` ZStack | SharedHabitRow |

---

## 七、Checkbox 颜色

| 状态 | 描边/填充 | 位置 |
|---|---|---|
| 未选中 | 描边 `tertiaryLabel` (2pt) | CheckboxToggle.unchecked |
| 已选中 | 填充 `habit.color` + 白色 checkmark | CheckboxToggle.checked |
| 已跳过 | 填充 `quaternarySystemFill` + `secondaryLabel` minus | CheckboxToggle.skipped |

---

## 八、图标颜色

| 元素 | 颜色 | 位置 |
|---|---|---|
| 图标背景填充 | `Color(hex: habit.color)` 品牌色 | HabitRow, HistoryListView |
| 图标前景 | `.white` | HabitRow, HistoryListView |
| 火焰图标 | `.orange.opacity(0.7)` | HabitRow streak |
| 拖拽手柄 | `Color(uiColor: .tertiaryLabel).opacity(0.5)` | (已移除) |
| 共享图标 overlay | `mutedPurple.color.opacity(0.5)` | SharedHabitRow, HistoryListView |

---

## 九、按钮颜色

| 按钮 | 背景色 | 文字色 | 位置 |
|---|---|---|---|
| FAB 添加按钮 | `mutedBlue.color` `#5C7CFA` | `.white` | TodayView (已移除), HabitsView |
| SpringBounceButtonStyle | — | 按下: `opacity(0.8)`, `scale(0.96)` | 全局 |
| Sign in with Apple | 系统黑色/白色 | 系统白色/黑色 | ProfileSheetView |
| 退出登录 | `.red` (destructive role) | — | ProfileSheetView |
| 工具栏按钮 | `Capsule(.regularMaterial)` | `.label` | HabitsView |

---

## 十、热力图点阵颜色

| 状态 | 浅色/深色 | 位置 |
|---|---|---|
| 已完成 | `Color(hex: habit.color)` | HistoryDetailView.yearCell |
| 已跳过 | `Color(uiColor: .quaternarySystemFill)` | HistoryDetailView.yearCell |
| 空白 | `Color(uiColor: .tertiarySystemFill)` | HistoryDetailView.yearCell |

---

## 十一、月度点阵 (HistoryListView)

| 状态 | 浅色/深色 | 位置 |
|---|---|---|
| 完成 | `Color(hex: day.color)` 品牌色实心圆 | dotView |
| 未完成 (可见环) | `Color(uiColor: .separator)` 描边 1pt | dotView |
| 空白/未来 | `.clear` | dotView |

---

## 十二、骨架屏

| 元素 | 颜色 | 位置 |
|---|---|---|
| 骨架形状 | `Color(uiColor: .quaternarySystemFill)` | SkeletonRow |
| 呼吸动画 | `opacity(0.3)` ↔ `opacity(0.7)`, 1s easeInOut | SkeletonRow |

---

## 十三、空状态

| 元素 | 颜色 | 位置 |
|---|---|---|
| 图标 | `Color(uiColor: .quaternaryLabel)` | TodayView emptyState |
| 标题 | `Color(uiColor: .label)` | — |
| 副标题 | `Color(uiColor: .tertiaryLabel)` | — |
| 按钮背景 | `Capsule().fill(mutedBlue.color)` | — |
| 按钮文字 | `.white` | — |

---

## 十四、TabBar

| 元素 | 颜色 | 位置 |
|---|---|---|
| Tint | `mutedBlue.color` `#5C7CFA` | ContentView |

---

## 颜色速查表

| 系统色名 | 浅色 Hex | 深色 Hex |
|---|---|---|
| `.systemBackground` | `#FFFFFF` | `#000000` |
| `.secondarySystemBackground` | `#F2F2F7` | `#1C1C1E` |
| `.label` | `#000000` | `#FFFFFF` |
| `.secondaryLabel` | `#3C3C43 60%` | `#EBEBF5 60%` |
| `.tertiaryLabel` | `#8E8E93` | `#545458` |
| `.quaternaryLabel` | `#C4C4C8` | `#3C3C43` |
| `.separator` | `#3C3C43 29%` | `#545458 65%` |
| `.systemGray3` | `#C7C7CC` | `#48484A` |
| `.systemGray5` | `#E5E5EA` | `#2C2C2E` |
| `.quaternarySystemFill` | `#787880 12%` | `#787880 16%` |
| `.tertiarySystemFill` | `#787880 10%` | `#787880 12%` |
