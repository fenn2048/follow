# macOS 阅读器 — 技术方案

## Context

构建一款类微信视觉风格的 macOS 本地阅读器，支持 EPUB/PDF/TXT 格式，含书库管理、阅读器、笔记批注、iCloud 同步等功能。上架 Mac App Store，最低支持 macOS 12 Monterey。

---

## 一、技术栈

| 层 | 选型 | 理由 |
|---|------|------|
| UI 框架 | SwiftUI + AppKit 桥接 | macOS 12 起支持，部分组件（PDF 渲染、文本选择）需 AppKit |
| 架构模式 | MVVM | SwiftUI 原生适配 |
| 数据持久化 | Core Data | macOS 12 兼容（SwiftData 需 macOS 14） |
| iCloud 同步 | CloudKit（CKDatabase） | 原生支持，无需自建后端 |
| EPUB 解析 | Readium Swift Toolkit | 成熟开源，支持 EPUB 2/3，渲染基于 WKWebView |
| PDF 渲染 | PDFKit | Apple 原生框架，macOS 12 完整支持 |
| TXT 渲染 | TextKit（NSTextView） | 原生文本引擎，支持搜索/高亮 |
| 依赖管理 | Swift Package Manager | App Store 分发友好 |

---

## 二、项目结构

```
FollowReader/
├── App/                          # App 入口
│   ├── FollowReaderApp.swift     # @main App
│   └── AppState.swift            # 全局状态（当前主题、同步状态）
│
├── Core/                         # 核心层
│   ├── Models/                   # 数据模型
│   │   ├── Book.swift            # 书籍实体（Core Data）
│   │   ├── ReadingProgress.swift # 阅读进度
│   │   ├── Highlight.swift       # 高亮批注
│   │   └── Note.swift            # 笔记
│   ├── Persistence/              # Core Data
│   │   ├── PersistenceController.swift
│   │   ├── FollowReader.xcdatamodeld
│   │   └── CloudKitSyncManager.swift
│   └── FileFormat/               # 格式解析
│       ├── BookParser.swift      # 协议
│       ├── EPUBParser.swift      # Readium 封装
│       ├── PDFParser.swift       # PDFKit 封装
│       └── TXTParser.swift       # TextKit 封装
│
├── Features/                     # 功能模块
│   ├── Library/                  # 书库
│   │   ├── LibraryView.swift     # 网格主界面
│   │   ├── LibraryViewModel.swift
│   │   ├── BookCellView.swift    # 书籍封面卡片
│   │   └── ImportManager.swift   # 拖入导入处理
│   │
│   ├── Reader/                   # 阅读器
│   │   ├── ReaderView.swift      # 阅读器容器
│   │   ├── ReaderViewModel.swift
│   │   ├── EPUBReaderView.swift  # WKWebView 渲染
│   │   ├── PDFReaderView.swift   # PDFView 渲染
│   │   ├── TXTReaderView.swift   # NSTextView 渲染
│   │   ├── ReaderToolbar.swift   # 顶部/底部工具栏
│   │   ├── TOCView.swift         # 目录侧边栏
│   │   ├── SearchView.swift      # 搜索面板
│   │   └── PageIndicator.swift   # 进度条 + 页码
│   │
│   ├── Notes/                    # 笔记管理
│   │   ├── NotesListView.swift   # 笔记列表（按书分组）
│   │   ├── NotesViewModel.swift
│   │   ├── NoteDetailView.swift  # 笔记详情
│   │   └── NoteExportManager.swift  # 导出 MD/PDF
│   │
│   └── Settings/                 # 设置
│       ├── SettingsView.swift
│       ├── ReadingSettingsView.swift   # 阅读器设置
│       ├── SyncSettingsView.swift      # iCloud 同步设置
│       └── AboutView.swift             # 关于
│
├── Shared/                       # 共享组件
│   ├── Theme/                    # 主题系统
│   │   ├── ThemeManager.swift    # 日/夜模式切换
│   │   ├── ColorPalette.swift    # 微信风格配色
│   │   └── FontManager.swift     # 字体管理
│   ├── Components/               # 通用 UI 组件
│   │   ├── RoundedCard.swift     # 圆角卡片（微信风格）
│   │   ├── EmptyStateView.swift  # 空状态提示
│   │   └── SyncStatusBadge.swift # 同步状态标识
│   └── Extensions/               # Swift 扩展
│       ├── View+Extensions.swift
│       └── Color+Extensions.swift
│
└── Resources/
    ├── Assets.xcassets           # 图标、颜色资源
    ├── Fonts/                    # 内置字体
    └── Localizable.strings       # 国际化（zh/en）
```

---

## 三、核心数据模型（Core Data）

```
Book (书籍)
├── id: UUID
├── title: String
├── author: String?
├── coverData: Data?           # 封面缩略图
├── fileURL: URL               # 本地文件路径
├── format: String             # "epub" / "pdf" / "txt"
├── fileSize: Int64
├── addedAt: Date
├── lastReadAt: Date?
└── relationships:
    ├── progress → ReadingProgress (1:1)
    └── highlights → [Highlight] (1:N)

ReadingProgress (阅读进度)
├── id: UUID
├── bookID: UUID
├── chapterIndex: Int?         # EPUB 章节
├── pageNumber: Int?           # PDF 页码
├── characterOffset: Int64?    # TXT 字符偏移
├── percentage: Double         # 0.0 ~ 1.0
└── updatedAt: Date

Highlight (高亮批注)
├── id: UUID
├── bookID: UUID
├── selectedText: String       # 选中的文字
├── note: String?              # 用户笔记
├── colorIndex: Int            # 颜色索引 (0-4)
├── rangeStart: Int64          # 在书中的起始位置
├── rangeEnd: Int64
├── createdAt: Date
└── updatedAt: Date
```

---

## 四、关键技术方案

### 4.1 EPUB 渲染

使用 **Readium Swift Toolkit** 的 `Streamer` 解析 EPUB，渲染层用 `WKWebView`：
- Readium 负责解析 OPF/NCX 目录、XHTML 内容
- WKWebView 加载渲染后的 HTML，注入 JS 处理翻页点击事件
- 高亮通过 JS 注入 `<mark>` 标签 + CSS 实现
- 目录从 Readium 的 `TableOfContents` 提取

### 4.2 PDF 渲染

使用 Apple 原生 **PDFKit**：
- `PDFView` 直接渲染，支持单页/双页、缩放
- 目录从 `PDFDocument.outlineRoot` 提取
- 搜索用 `PDFDocument.findString()`
- 批注存储在 app 内（不写入 PDF），通过 `PDFAnnotation` 的坐标记录位置

### 4.3 TXT 渲染

使用 **NSTextView**（AppKit 桥接到 SwiftUI）：
- 文本加载后按固定字数分页（根据字号和窗口尺寸动态计算）
- 目录：不做显示
- 搜索用 `NSString.range(of:)` 正向匹配

### 4.4 iCloud 同步架构

```
CloudKit Container: iCloud.com.yourname.FollowReader

┌─────────────────────────────────────────┐
│              CloudKit DB                │
│  ┌─────────┐ ┌──────────┐ ┌─────────┐  │
│  │  Book   │ │ Progress │ │Highlight│  │
│  └────┬────┘ └────┬─────┘ └────┬────┘  │
│       │           │            │        │
└───────┼───────────┼────────────┼────────┘
        │           │            │
   ┌────▼───────────▼────────────▼────┐
   │     Core Data + CloudKit         │
   │  (NSPersistentCloudKitContainer) │
   └──────────────────────────────────┘
```

- 使用 `NSPersistentCloudKitContainer` 自动同步 Core Data 到 CloudKit
- 同步开关通过 `NSUbiquitousKeyValueStore` 存储用户偏好
- 书籍文件同步：开启时将文件复制到 iCloud Documents 目录
- 冲突策略：`NSMergeByPropertyObjectTrumpMergePolicy`（最新时间戳优先）
- 文件大小限制：导入时检查，超过 100MB 提示用户

### 4.5 主题系统

```swift
// 微信风格配色方案
struct ThemeColors {
    // 日间模式
    static let light = Theme(
        background: "#F7F7F7",    // 浅灰背景
        card: "#FFFFFF",          // 白色卡片
        primaryText: "#191919",   // 深灰文字
        secondaryText: "#999999", // 次要文字
        accent: "#07C160",        // 微信绿
        separator: "#E5E5E5"
    )
    // 夜间模式
    static let dark = Theme(
        background: "#111111",
        card: "#1E1E1E",
        primaryText: "#E5E5E5",
        secondaryText: "#888888",
        accent: "#07C160",
        separator: "#2A2A2A"
    )
}
```

---

## 五、页面流程

```
App 启动
  │
  ▼
书库网格 (LibraryView) ←── 主界面，始终作为根
  │
  ├── 拖入文件 → 导入 → 更新网格
  ├── 点击书籍 → 打开阅读器窗口 (ReaderView)
  │                 ├── 顶部：返回 / 标题 / 搜索 / 全屏
  │                 ├── 中间：内容区（单页/双页）
  │                 ├── 底部：进度条 / 页码
  │                 ├── 左侧：目录侧边栏（滑出）
  │                 └── 选中文字 → 高亮弹窗
  │
  ├── 笔记按钮 → 笔记管理窗口 (NotesListView)
  │                 ├── 按书分组列表
  │                 ├── 搜索
  │                 └── 导出（Markdown / PDF）
  │
  └── 设置按钮 → 设置窗口 (SettingsView)
                    ├── 阅读器设置
                    ├── iCloud 同步
                    ├── 语言
                    └── 关于
```

---

## 六、开发分期建议

### Phase 1 — 基础骨架（2-3 周）
- 项目搭建（SwiftUI + Core Data）
- 书库网格界面 + 拖入导入
- 三种格式的基础阅读（能打开、能翻页）
- 日/夜模式切换

### Phase 2 — 阅读器完善（2-3 周）
- 单页/双页切换
- 进度条 + 目录 + 页码
- 全屏模式
- 文字搜索
- 阅读进度记录与恢复

### Phase 3 — 笔记系统（1-2 周）
- 高亮 + 批注
- 笔记列表（按书分组、搜索）
- 导出 Markdown / PDF

### Phase 4 — 设置 + 同步（2 周）
- 阅读器设置（字体、间距、背景、亮度）
- iCloud 同步（Core Data + CloudKit）
- 同步开关 + 文件大小限制
- 冲突处理

### Phase 5 — 收尾（1 周）
- 国际化（中/英）
- 空状态、错误处理、边界情况
- App Store 上架准备

---

## 七、风险与注意事项

| 风险 | 应对 |
|------|------|
| macOS 12 的 SwiftUI 组件有限 | 部分 UI 用 AppKit 桥接（PDFView、NSTextView） |
| Readium Swift 集成复杂度 | 先跑通 Demo，再封装 |
| CloudKit 同步调试困难 | 用 Development Container，真机测试 |
| EPUB 格式兼容性 | Readium 覆盖 EPUB 2/3，但需多本测试 |
| App Store 审核 | 提前阅读 Review Guidelines，特别是 iCloud 相关 |
