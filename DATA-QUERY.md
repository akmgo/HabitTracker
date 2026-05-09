# HabitTracker — 数据查询与显示规范

## 核心原则

**一个习惯只有一个状态**：`sharingStatus` 为 `.private` 或 `.shared`，互斥不可兼得。
状态切换在发起/加入/解散共享的瞬间立即生效，无需额外同步。

---

## 1. 今日页面 (Today)

### 查询逻辑

```
个人习惯 = HabitService.fetchActiveHabits()
  .filter { $0.isScheduledForToday && $0.sharingStatus != .shared }

共享习惯 = SharingManager.fetchActiveMetas()
  .filter { $0.isActive }

今日打卡状态 = SharingManager.fetchSharedEntries(for: metaID, on: .today)
  .contains { $0.appleUserID == currentUserID }
```

### 显示规则

| 卡片类型 | 组件 | 交互 |
|---|---|---|
| 个人习惯 | `HabitRow(mode: .today)` | Checkbox + 左滑打卡 |
| 共享习惯 | `SharedHabitRow(compact: true)` | Checkbox + 左滑打卡 + 居中共享图标 |
| 已完成(个人) | `HabitRow(checkboxState: .checked/.skipped)` | 点击撤销 |
| 已完成(共享) | `SharedHabitRow(isCheckedToday: true)` | 点击撤销 |

---

## 2. 习惯页面 (Habits)

### 查询逻辑

```
// 第一区块: 共享习惯
共享元数据 = SharingManager.fetchActiveMetas()
  每条 meta → SharedHabitRow(meta:meta, todayEntries:..., compact:false)

// 第二区块: 个人习惯
个人习惯 = HabitService.fetchActiveHabits()
  .filter { $0.sharingStatus != .shared }
  .sorted { $0.sortOrder < $1.sortOrder }

// 第三区块: 归档
归档 = HabitService.fetchArchivedHabits()
```

### 显示规则

| 区块 | 分隔标签 | 卡片样式 | 右侧显示 | 交互 |
|---|---|---|---|---|
| 共享习惯 | `👥 共享习惯` 剧中 | `SharedHabitRow` 双高度 | 目标+频率 / 打卡人数 | 展开头像详情 |
| 个人习惯 | `👤 我的习惯` 剧中 | `HabitRow` 64pt | 目标+频率(如:至少1次/每天) | 左滑选择, 右滑分享 |
| 归档 | `归档 · N` 折叠 | `HabitRow` 64pt | — | 左滑恢复/删除 |

---

## 3. 回顾页面 (History)

### 查询逻辑

```
个人习惯 = HabitService.fetchActiveHabits()

共享习惯 = SharingManager.fetchActiveMetas()
  .map { meta → 创建临时 Habit 对象(带 sharingStatus=.shared) }

全部习惯 = 个人习惯 + 共享习惯 (去重: 共享习惯的本地副本已通过 sharingStatus 过滤)

月度统计 = 遍历本月所有日期:
  for 每天 in (月首...今天):
    排期的习惯数 = 当天需要打卡的(个人+共享)总数
    完成数 = Entry(当天, done) + SharedEntry(当天, done)
    isDone = 完成数 / 排期数 >= 0.5
```

### 显示规则

| 组件 | 数据来源 |
|---|---|
| 月度卡片 (完成率+点阵) | 聚合本月的 Entry + SharedEntry |
| 习惯列表 (名称+火花+连击) | 个人: StreakCalculator + Entry; 共享: SharedEntry 计数 |
| 详情页 (单习惯) | 个人: Entry历史; 共享: SharedEntry 历史 |

---

## 状态流转

```
个人习惯 (.private)
  │
  ├─ 用户点击"开始共享" → sharingStatus = .shared
  │   同时创建 SharedHabitMeta + HabitMembership(owner)
  │
  └─ 用户输入邀请码加入 → 创建新 Habit(sharingStatus=.shared)
      同时创建 HabitMembership(member) 指向已有 SharedHabitMeta

共享习惯 (.shared)
  │
  ├─ owner 解散共享 → SharedHabitMeta.isActive = false
  │   所有成员的 Habit.sharingStatus → .private
  │
  └─ member 退出 → 删除 HabitMembership
      Habit.sharingStatus → .private (本地保留历史)
```

---

## 打卡流程

```
用户点击 Checkbox / 左滑
  │
  ├─ 个人习惯
  │   └─ HabitService.checkIn(habit, date, status: .done)
  │       写入 Entry (Private DB)
  │
  └─ 共享习惯
      ├─ SharingManager.checkIn(metaID, userID)
      │   写入 SharedEntry (Public DB)
      │
      └─ HabitService.checkIn(localHabit, date, status: .done)
          写入 Entry (Private DB, 关联 sharedEntryID)
```
