这是一份为你精心整理合并的完整版 `DESIGN-UI.md` 文档。它融合了你最初的架构骨架以及我们探讨的极简、高级感优化方案，去除了冗余元素，全面对标 Things 3 的质感。你可以直接复制并在你的项目中使用。

Markdown

```
# HabitTracker — UI/UX 设计规范 (Premium Edition)

## 一、设计哲学：留白与呼吸感

HabitTracker 的视觉语言以 **Things 3** 为绝对标杆，核心在于“克制与纯粹”。每个页面只回答一个问题。我们反其道而行之，采用**大字号、大间距、无边框**的设计，让每一个字、每一个色块都像艺术展品一样被陈列。

| 原则 | 含义 | 具体体现 |
|---|---|---|
| **专注当下** | 去除日历等时间轴的压迫感 | Today 页仅显示今天的任务，摒弃冗杂的 7 天横条。 |
| **空间定义层级** | 拒绝使用视觉分割线 | 利用 24pt/16pt/8pt 的严格网格间距区分信息区块。 |
| **物理触感** | UI 元素应具备真实反馈 | 按钮按下时微缩，选中时伴随清脆的阻尼弹簧动画。 |
| **排版即 UI** | 字体本身就是最美的装饰 | 摒弃花哨字体，全量使用系统原生 SF Pro 家族，拉大字号。 |

---

## 二、全局导航架构 (3 Tab 极简结构)

底部 TabBar 削减至最核心的 3 个模块，个人设置收纳至首页右上角，确保底部的极致安静。

```text
TabView
├── 1. Today (首页)
│   ├── NavigationBar: 顶部左侧大标题，右侧头像 (入口: 个人中心/设置)
│   └── 页面内容: 今日习惯列表 (极简纯白底色)
│
├── 2. Habits (管理后台)
│   ├── NavigationBar: "习惯管理"
│   └── 页面内容: InsetGrouped 列表风格，用于添加、编辑、排序习惯。
│
└── 3. History (数据回顾)
    ├── NavigationBar: "回顾"
    └── 页面内容: 极简热力图 + 趋势统计卡片。
```

------

## 三、排版与字体系统 (Typography)

由于页面信息密度低，全局字号上调，配合 `SF Pro Display` 的几何美感，营造杂志般的阅读体验。**全面弃用 SF Rounded**，以确保视觉的硬朗与高级。

| **语义层级**   | **字体与字重**           | **字号** | **颜色**         | **用途**                            |
| -------------- | ------------------------ | -------- | ---------------- | ----------------------------------- |
| **Hero Title** | SF Pro Display, Bold     | **36pt** | `label`          | Today 顶部日期 (如 "5月17日")       |
| **Header**     | SF Pro Display, Semibold | **22pt** | `label`          | 弹窗标题、模块大标题                |
| **Body (大)**  | SF Pro Text, Medium      | **18pt** | `label`          | 习惯列表中的习惯名称 (核心视觉焦点) |
| **Callout**    | SF Pro Text, Regular     | **16pt** | `secondaryLabel` | 列表描述、设置项文本                |
| **Caption**    | SF Pro Text, Medium      | **13pt** | `tertiaryLabel`  | 分组标题 (全大写字母更具高级感)     |
| **Number**     | SF Pro Display, Bold     | **32pt** | `label`          | 统计卡片中的核心数字                |

> **开发提示**：在系统中开启 `Designates as UI font`，可开启略微的字间距缩紧(Tracking)，提升大字号的精致感。

------

## 四、色彩与材质系统 (Color & Material)

一个页面内**绝对不允许**出现超过两种高饱和度色彩。

### 4.1 背景语义色（自动跟随 Dark Mode）

- **主背景 (`systemBackground`)**: Today 页面的底色，纯粹的白/黑。
- **次背景 (`secondarySystemBackground`)**: History 统计卡片、Habits 管理列表的底色。
- **材质 (`.ultraThinMaterial`)**: 顶部导航栏滚动模糊背景、底部弹窗背景。

### 4.2 莫兰迪品牌色 (Muted Accent Colors)

习惯的分类颜色放弃高饱和霓虹色，改用低饱和度莫兰迪色系（Pastel），更显宁静。建议作为习惯 Icon 背景或 Checkbox 选中色：

- `Muted Blue`: #5C7CFA
- `Muted Green`: #40C057
- `Muted Orange`: #F783AC
- `Muted Purple`: #7950F2

------

## 五、精细化组件规范

### 5.1 顶部导航栏 (Apple Music 风格)

- **大标题展示**：左对齐显示 "5月17日，星期四"，字号 36pt。
- **右侧头像**：36x36pt 圆形头像。
  - **交互**：点击时整体 `scaleEffect(0.92)`，触发轻量触觉反馈 (`.light`)。
  - **跳转**：点击后通过 `.sheet` 弹出 Profile / Settings 面板。

### 5.2 核心打卡行 (HabitRow)

- **高度**: 64pt (给足呼吸空间)。
- **内边距**: 上下 16pt，左右 0pt（与屏幕边缘保持整体 20pt 间距即可，无边框卡片）。
- **左侧 Checkbox**: 视觉 28x28pt（触控热区强制扩大至 44x44pt）。
- **中间内容**: Icon + 习惯名称 (18pt Medium)。
- **右侧边缘**: **彻底清空**，拒绝“已跳过”等文字标签。
  - 若完成：显示连击火苗（小图标+数字，淡橙色）。
  - 若跳过：Checkbox 变灰并显示斜杠，右侧保持留白。

### 5.3 极致打卡控件 (CheckboxToggle)

- **未完成状态**: 2pt 粗细的 `tertiaryLabel` 灰色圆环，内部透明。
- **完成状态**: 品牌色实心填充，中心带有 14pt `checkmark` (白色, Bold)。
- **跳过状态**: `quaternarySystemFill` (极浅灰) 填充，中心带有 14pt `minus` (次级灰色, Heavy)。

------

## 六、动效与触觉反馈系统 (Animation & Haptics)

统一使用 SwiftUI 的 `.spring` 参数来控制物理反馈，拒绝生硬的线性动画。

### 6.1 物理按压反馈 (Press Animation)

任何可点击的卡片、行、头像，在手指按下的瞬间必须有微缩效果。

- **动画**: `.spring(response: 0.2, dampingFraction: 0.7)`
- **形变**: `scaleEffect(0.96)`
- **透明度**: `opacity(0.8)`

### 6.2 核心打卡动画 (Checkbox Spring)

这是整个应用最关键的灵魂交互。

1. **触觉**: 手指接触瞬间触发 `UIImpactFeedbackGenerator(style: .medium)`。
2. **形变动画**:
   - 点击瞬间，Checkbox 放大: `scaleEffect(1.2)`
   - 填充颜色渐变: `.easeInOut(duration: 0.15)`
   - 回弹复原: `.spring(response: 0.35, dampingFraction: 0.5)` -> 恢复至 `1.0`。
   - *表现为：按下 -> 膨胀并填色 -> 像果冻一样轻微回弹锁死。*

### 6.3 页面切换与列表入场 (Staggered Entrance)

Today 页面首次渲染，或切换日期时，习惯列表逐行滑入。

- 起始状态: `offset(y: 20)`, `opacity(0)`
- 动画参数: `.spring(response: 0.5, dampingFraction: 0.8)`
- 延迟错开: 每行加上 `delay(0.05 * index)`。

### 6.4 全屏庆祝动画 (Celebration)

当 Today 所有习惯打卡完成时：

- 列表最下方平滑展开一个绿色的 "All Done" 模块。
- 背景抛出轻量级的彩色粒子（Confetti）。
- 触觉反馈: `UINotificationFeedbackGenerator().notificationOccurred(.success)`

------

## 七、交互逻辑规范

遵循 iOS 肌肉记忆，不创造生僻手势。

- **右滑 (Swipe Right)**: 在 HabitRow 上向右滑动，直接触发“一键打卡”（同点击 Checkbox 效果）。
- **左滑 (Swipe Left)**: 呼出破坏性/管理操作。
  - 浅灰色区块 -> `跳过 (Skip)`
  - 红色区块 -> `删除 (Delete)` *(仅在 Habits 页支持，Today 页禁止删除)*
- **长按 (Context Menu)**: 触发触觉反馈并浮起菜单，包含：编辑目标、查看近期趋势。

------

## 八、空白与错误状态 (Empty States)

- **Today 无习惯 (Empty State)**:
  - 页面中央：48pt 的 SF Symbol (`sparkles` 或 `leaf.fill`)，颜色 `.quaternaryLabel`。
  - 文本：18pt Semibold "新的一天" -> 16pt Regular "今天想培养什么习惯？"
  - 底部按钮：极简胶囊形 `+ 添加习惯`，置于屏幕底部安全区上方。
- **数据加载 (Loading)**:
  - 拒绝全屏 loading 菊花。
  - 使用与内容模块等宽的骨架屏（Skeleton View），带微弱的呼吸闪烁动画 (`.opacity(0.3)` <=> `.opacity(0.7)`循环)。

------

## 九、SwiftUI 实现指北

### 按钮物理反弹复用

不要在每个 View 里写 `.onTapGesture`，提取通用的 `ButtonStyle` 以保持全局按压质感统一：

Swift

```
struct SpringBounceButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.96 : 1.0)
            .opacity(configuration.isPressed ? 0.8 : 1.0)
            .animation(.spring(response: 0.2, dampingFraction: 0.7), value: configuration.isPressed)
    }
}
```

|      |      |      |      |
|---|---|---|---|
|      |      |      |      |
|      |      |      |      |
|      |      |      |      |
|      |      |      |      |
|      |      |      |      |
|      |      |      |      |
