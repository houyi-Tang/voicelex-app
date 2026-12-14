# VoiceLex iOS 应用：产品需求与技术架构说明书

> 文档性质：产品需求文档（PRD）+ 技术设计文档（TDD）  
> 目标读者：iOS 开发者、AI 编程助手、产品设计人员、测试人员  
> 当前版本：v1.0  
> 目标平台：iPhone，iOS 26 或更高版本  
> 开发语言与框架：Swift 6、SwiftUI、Speech、AVFoundation、Vision、SwiftData、Security/Keychain  
> 部署策略：第一阶段个人真机安装；架构上保留未来发布 App Store 的能力

---

## 1. 项目概述

### 1.1 产品暂定名称

**VoiceLex**

可替代名称：

- ReadAssist
- Speak2Define
- Voice Dictionary
- Reading Companion
- LexiListen

本文统一使用 **VoiceLex**。

### 1.2 产品定位

VoiceLex 是一款面向英文原著阅读者的 iPhone 阅读辅助应用。

用户在阅读纸质英文书、电子书或电脑上的英文内容时，不需要中断阅读、切换字典、手动输入单词。应用在前台持续监听用户主动读出的英文单词或逐字母拼写，并立即在屏幕上显示候选词和释义。

应用的核心目标不是完整听写，也不是连续翻译用户的朗读，而是：

> 在用户遇到生词时，通过模糊发音、完整发音、逐字母拼写或当前书页图像，快速确定目标英文单词，并以最低打断程度显示释义。

### 1.3 核心价值

传统查词流程通常为：

1. 停止阅读；
2. 拿起手机或切换窗口；
3. 打开词典；
4. 点击搜索框；
5. 输入单词；
6. 查看结果；
7. 返回书本；
8. 重新进入阅读状态。

VoiceLex 将流程压缩为：

1. 用户读出或拼出单词；
2. 屏幕自动显示释义；
3. 用户继续阅读。

### 1.4 核心设计原则

1. **低打断**：尽量不要求点击、输入或切换页面。
2. **本地优先**：语音识别、候选匹配、OCR、历史记录和基础查词优先在设备本地执行。
3. **AI 可选**：没有 API Key 时应用仍可完整运行；有 API Key 时只在本地识别不确定或用户主动请求时调用 AI。
4. **隐私优先**：默认不保存原始录音，不自动上传完整阅读内容。
5. **可解释**：识别不确定时展示候选词与置信度，而不是静默给出错误答案。
6. **前台专用**：第一版不追求后台或锁屏监听。
7. **可发布演进**：个人版可以使用用户自备 API Key；未来商业版可替换为官方后端代理，不重写核心业务逻辑。

---

## 2. 项目边界

### 2.1 第一版必须完成

- 原生 iOS 应用；
- 前台持续监听；
- 阅读会话期间保持屏幕常亮；
- 只识别英语；
- 自动检测用户开始和停止说话；
- 支持直接读出单词；
- 支持逐字母拼写；
- 支持 `word` 和 `spell` 语音指令；
- 支持手动选择 Auto、Word、Spell 模式；
- 本地生成和排序候选词；
- 显示英文单词、词性、中文释义、简明英文释义；
- 显示多个候选词；
- 摄像头拍摄当前页面；
- 使用本地 OCR 提取英文；
- 使用当前页面词汇辅助语音匹配；
- 保存查询历史；
- 设置页可输入、测试、删除 AI API Key；
- 没有 API Key 时纯本地运行；
- 有 API Key 时允许 AI 处理疑难识别或语境解释；
- API Key 保存于 iOS Keychain；
- 默认不保存原始音频；
- 麦克风、语音识别和摄像头权限说明明确。

### 2.2 第一版明确不做

- 后台持续监听；
- 锁屏监听；
- Apple Watch 版本；
- iPad 专用布局；
- 用户账户；
- 云端历史同步；
- 自建服务器；
- Docker 部署；
- 自动上传所有语音；
- 连续翻译用户整段朗读；
- 全书 EPUB/PDF 解析；
- 摄像头长时间实时扫描；
- 社交功能；
- 单词社区；
- 订阅和付费系统；
- App Store 商业化后端；
- 跨设备同步；
- 自动生成完整 Anki 卡片包。

### 2.3 后续可能加入

- EPUB/PDF 导入；
- 整本书词汇索引；
- 当前章节上下文；
- Anki 导出；
- iCloud 同步；
- 生词复习；
- 阅读统计；
- 多语言释义；
- 自定义字典；
- 其他 AI 服务提供商；
- App Store 订阅；
- 服务端代理和用量控制；
- iPad 分屏模式；
- Live Activity；
- Siri/App Intent 快捷启动；
- Mac 版本。

---

## 3. 用户场景

### 3.1 场景 A：直接读词

用户阅读到 `melancholy`，将其大致读出。

应用应：

1. 检测到用户说话；
2. 获取短音频；
3. 生成语音转写；
4. 识别为单词输入；
5. 本地生成候选：
   - melancholy
   - melancholic
   - melody
6. 选择最可能结果；
7. 显示释义；
8. 自动恢复监听。

### 3.2 场景 B：逐字母拼写

用户无法确定读音，说：

> spell M E L A N C H O L Y

应用应：

1. 识别 `spell`；
2. 进入本次查询的拼写解析分支；
3. 提取字母序列；
4. 合并为 `melancholy`；
5. 检查是否为合法词；
6. 显示释义；
7. 查询完成后恢复之前的模式。

### 3.3 场景 C：Word 指令

用户说：

> word inexorable

应用应忽略 `word`，将其后的内容强制作为整词发音处理。

### 3.4 场景 D：自动判断输入类型

用户处于 Auto 模式，直接说：

> M E T I C U L O U S

系统根据以下信号判断为拼写：

- 单个 token 大多为字母名；
- token 间有明显停顿；
- 识别结果由短片段组成；
- 合并后形成合法英文词。

### 3.5 场景 E：页面上下文辅助

用户拍摄当前书页。OCR 提取出：

- inconspicuous
- relentless
- bewilderment
- corridor

用户将 `inconspicuous` 读得不准确。

应用应优先在页面词表内做发音近似匹配。如果页面候选与全局语音转写高度一致，应提升该候选排名。

### 3.6 场景 F：本地无法确定

本地识别返回：

- inconsequential：0.34
- inconspicuous：0.31
- inconceivable：0.29

处理方式：

- 没有 API Key：展示候选列表，让用户点击；
- 有 API Key 且已启用自动 AI 救援：上传最小必要数据，请 AI 排序；
- 有 API Key 但关闭自动上传：展示“询问 AI”按钮。

### 3.7 场景 G：语境解释

用户已经找到目标词，但需要了解它在当前句子中的含义。

处理方式：

- 页面 OCR 中存在对应句子：将单词和局部句子发送给 AI；
- 无页面上下文：提示用户拍摄页面或手动粘贴句子；
- 只上传包含目标词的局部句子，避免上传整页。

---

## 4. 交互模式

应用存在三个主要识别模式和一个上下文工具。

### 4.1 Auto 模式

**目的**：最低操作成本。

允许输入：

- 直接读单词；
- 模糊发音；
- 逐字母拼写；
- `word ...`；
- `spell ...`。

系统自动判断意图。

适合：

- 安静环境；
- 用户希望完全免手操作；
- 用户发音相对稳定。

风险：

- 自动分类可能出错；
- 环境中的英文音频可能触发；
- 整句朗读可能被误认为查词请求。

缓解方式：

- 只处理短语音段；
- 超过限定长度时不自动查词；
- 使用词典合法性检查；
- 设置最短静音结束时间；
- 提供一键撤销；
- 提供“严格触发词模式”。

### 4.2 Word 模式

**目的**：强制将下一段语音作为完整单词或短词组处理。

进入方式：

- 点击顶部 `Word`；
- 在 Auto 模式说 `word`；
- 可选设置：单次模式或保持模式。

建议默认行为：

- 点击 Word：保持在 Word 模式，直到用户切换；
- 说 `word`：仅影响当前一次查询。

### 4.3 Spell 模式

**目的**：强制将语音解析为字母序列。

进入方式：

- 点击顶部 `Spell`；
- 说 `spell`；
- 识别到明显字母序列时自动进入本次拼写分支。

需要支持：

- 英文字母名称；
- 用户在字母间停顿；
- 连读字母；
- 重复字母表达，例如：
  - double L
  - two Ls
- 删除和纠正命令，后续可加入：
  - delete last
  - start over
  - correction

第一版至少支持：

- 单个字母序列；
- `double + 字母`；
- 自动去除空格、连字符和标点；
- 拼写结果确认。

### 4.4 Camera Context 模式

Camera 不是独立的语音模式，而是上下文增强工具。

功能：

1. 拍摄一页英文文本；
2. 图像校正；
3. 本地 OCR；
4. 生成页面词表；
5. 保存页面文本和单词位置；
6. 后续查词时优先匹配页面词汇；
7. 找到目标词时显示其所在句子。

第一版采用静态拍照，不采用持续视频 OCR。

---

## 5. 主界面设计

### 5.1 布局

```text
┌──────────────────────────────────┐
│ Auto       Word       Spell   📷 │
│                                  │
│          Listening…              │
│               ●                  │
│                                  │
│          melancholy              │
│     noun / adjective             │
│                                  │
│     忧郁；悲伤；忧郁的            │
│                                  │
│  a deep and lasting sadness      │
│                                  │
│  Page context:                   │
│  “a strange melancholy settled…”│
│                                  │
│  Alternatives                    │
│  melancholic · melody            │
│                                  │
│ [Explain] [Wrong word] [Save]    │
│                                  │
│ History                     Pause│
└──────────────────────────────────┘
```

### 5.2 视觉优先级

最高优先级：

- 目标词；
- 中文释义；
- 当前监听状态。

次级：

- 英文释义；
- 当前句子；
- 候选词。

低优先级：

- 词源；
- 例句；
- 音标；
- 收藏状态。

### 5.3 字号

考虑手机放置在书旁、用户不一定手持：

- 单词：32–44 pt；
- 中文释义：24–30 pt；
- 英文释义：18–22 pt；
- 状态和按钮：16–18 pt。

支持 Dynamic Type，但应设置合理上限，避免布局崩溃。

### 5.4 状态机

界面应只展示少量明确状态：

```swift
enum ReadingSessionState {
    case idle
    case requestingPermission
    case listening
    case hearing
    case processing
    case resolved(DictionaryEntry)
    case ambiguous([WordCandidate])
    case recoverableError(AppError)
    case paused
}
```

状态文案：

- Idle
- Listening…
- Hearing…
- Finding the word…
- Found
- Not sure — choose one
- Microphone unavailable
- Paused

---

## 6. 功能需求

## 6.1 阅读会话

开始阅读会话后：

- 禁止系统自动锁屏；
- 初始化音频会话；
- 检查麦克风和语音识别权限；
- 加载英语语音识别模型；
- 开始监听；
- 空闲时不持续保存音频；
- 每次查询完成后恢复监听；
- 来电、Siri、音频路由变化后尝试恢复；
- 用户退出阅读页时恢复系统自动锁屏行为。

建议使用：

```swift
UIApplication.shared.isIdleTimerDisabled = true
```

必须确保页面离开或应用进入非活跃状态时恢复：

```swift
UIApplication.shared.isIdleTimerDisabled = false
```

## 6.2 音频采集

使用 AVFoundation：

- `AVAudioSession`
- `AVAudioEngine`
- 麦克风输入节点
- PCM buffer 流
- 统一采样率转换
- 音频中断处理

设计要求：

- 不将长时间原始音频写入磁盘；
- 只保留当前短语音段的内存 buffer；
- 查询结束后释放；
- AI 调用时只编码当前语音段；
- AI 调用结束后立即删除临时文件；
- 崩溃恢复时不应留下语音缓存。

## 6.3 人声检测

目标：

- 检测用户何时开始说话；
- 检测用户何时结束；
- 避免持续发送静音；
- 限制单次请求长度。

推荐参数初值：

- 前置缓冲：200–300 ms；
- 开始阈值：连续人声 120–200 ms；
- 结束静音：600–900 ms；
- 最短语音：250 ms；
- 最大语音段：
  - Word/Spell：5 秒；
  - Auto：7 秒；
- 超时后强制结束当前段。

参数必须集中配置，不要散落在代码中。

```swift
struct VoiceActivityConfiguration {
    var preRollMilliseconds: Int
    var speechStartMilliseconds: Int
    var endSilenceMilliseconds: Int
    var minimumUtteranceMilliseconds: Int
    var maximumUtteranceMilliseconds: Int
}
```

## 6.4 本地语音识别

优先采用 iOS 26 的 Speech framework 新接口：

- `SpeechAnalyzer`
- 对应的转写模块；
- 英语 locale；
- 支持实时音频；
- 获取候选解释或可用置信信息。

必须提供兼容抽象：

```swift
protocol SpeechRecognizing {
    func prepare(locale: Locale) async throws
    func start() async throws
    func append(_ buffer: AVAudioPCMBuffer) async throws
    func finish() async throws -> SpeechRecognitionResult
    func cancel() async
}
```

这样未来可以替换：

- Apple SpeechAnalyzer；
- 旧版 SFSpeechRecognizer；
- 本地 Whisper；
- 云端语音服务；
- 测试 Mock。

固定英语：

- 默认 `en-US`；
- 设置中允许 `en-GB`；
- 第一版不自动语言检测；
- 中文解释不代表语音识别语言为中文。

## 6.5 指令解析

语音转写后先进行规范化：

- 转为小写；
- 去除多余标点；
- 统一 apostrophe；
- 合并连续空格；
- 识别 `word`；
- 识别 `spell`；
- 识别常见误转写。

```swift
enum InputIntent {
    case spokenWord(String)
    case spelledLetters([Character])
    case unknown(String)
}
```

解析优先级：

1. 明确 `spell` 指令；
2. 明确 `word` 指令；
3. 当前 UI 为 Spell；
4. 当前 UI 为 Word；
5. Auto 模式自动分类；
6. 无法分类则返回 unknown。

### 6.5.1 Spell 解析规则

需要识别：

- `a` 到 `z`；
- `double a` 到 `double z`；
- 可能被识别为单词的字母名称：
  - bee → B
  - see / sea → C
  - dee → D
  - gee → G
  - jay → J
  - kay → K
  - cue / queue → Q
  - are → R
  - tea / tee → T
  - why → Y
  - you → U
- 语音识别直接输出的独立大写字母；
- 连字符和停顿。

必须通过上下文消歧，不能在普通 Word 模式中把所有 `see` 都转换为 C。

## 6.6 候选词解析

这是应用的核心业务模块。

输入：

- Apple 转写文本；
- Apple 备选转写；
- 转写置信信息；
- 当前模式；
- 页面词表；
- 最近查询；
- 本地词典；
- 用户选择历史；
- 可选音素结果；
- 可选 AI 结果。

输出：

```swift
struct WordCandidate: Identifiable, Codable {
    let id: UUID
    let word: String
    let normalizedWord: String
    let source: CandidateSource
    let componentScores: CandidateScoreBreakdown
    let finalScore: Double
}
```

### 6.6.1 候选来源

```swift
enum CandidateSource: String, Codable {
    case exactTranscript
    case alternateTranscript
    case spellingParser
    case pageContext
    case editDistance
    case phoneticMatch
    case recentHistory
    case ai
}
```

### 6.6.2 评分维度

建议：

```text
finalScore =
    0.30 × speechConfidence
  + 0.20 × dictionaryValidity
  + 0.20 × phoneticSimilarity
  + 0.10 × spellingSimilarity
  + 0.15 × pageContextScore
  + 0.03 × commonWordFrequency
  + 0.02 × userHistoryScore
```

权重只是初值，必须通过真实样本调优。

规则：

- 拼写模式下显著提高 spellingSimilarity 权重；
- 页面模式下提高 pageContextScore；
- 完全匹配页面词时给予额外奖励；
- 专有名词不能因为不在普通词典中直接淘汰；
- 低频文学词不能因词频低被过度降权；
- 最近用户纠正过的词可以获得轻微加权；
- 不应只返回一个没有解释的答案。

### 6.6.3 自动确认阈值

建议初值：

- Top 1 ≥ 0.82，且与 Top 2 差值 ≥ 0.15：自动显示；
- Top 1 ≥ 0.70，且存在页面精确匹配：自动显示，但标记“来自当前页面”；
- Top 1 介于 0.50–0.82：展示前三候选；
- Top 1 < 0.50：
  - 有 API Key：进入 AI 决策条件判断；
  - 无 API Key：展示候选或提示重试。

所有阈值放入配置：

```swift
struct CandidateDecisionConfiguration {
    var autoAcceptThreshold: Double
    var minimumMargin: Double
    var pageContextAcceptThreshold: Double
    var aiEscalationThreshold: Double
}
```

## 6.7 本地字典

本地字典应满足：

- 英文单词合法性；
- 词形；
- 词性；
- 简短英文释义；
- 中文释义；
- 可选音标；
- 数据离线可用；
- 许可允许随应用分发。

注意：

> 在确定字典数据源前，必须检查版权与再分发许可。不能直接抓取商业词典内容并打包进 App。

建议将字典访问抽象为：

```swift
protocol DictionaryProviding {
    func contains(_ word: String) async -> Bool
    func lookup(_ word: String) async throws -> DictionaryEntry?
    func search(prefix: String, limit: Int) async -> [DictionaryEntry]
}
```

数据结构：

```swift
struct DictionaryEntry: Identifiable, Codable {
    let id: String
    let headword: String
    let pronunciations: [Pronunciation]
    let senses: [DictionarySense]
    let forms: [String]
    let frequencyRank: Int?
}
```

### 6.7.1 推荐存储

第一版：

- SQLite/GRDB 或只读 SQLite；
- 词典资源作为 app bundle 文件；
- 查询历史使用 SwiftData；
- 不建议把大型词典全部塞入 JSON 后每次加载内存。

## 6.8 页面 OCR

流程：

1. 使用系统相机拍照；
2. 自动裁切或允许手动调整；
3. 使用 Vision 文本识别；
4. locale 指定英语；
5. 采用准确识别模式；
6. 保存文字、置信度和 bounding box；
7. 清洗连字符换行；
8. 进行 tokenization；
9. 生成唯一页面词表；
10. 建立单词到句子的映射。

数据模型：

```swift
struct PageContext: Identifiable, Codable {
    let id: UUID
    let createdAt: Date
    let imageReference: String?
    let rawText: String
    let normalizedText: String
    let lines: [OCRLine]
    let tokens: [PageToken]
    let sentences: [PageSentence]
}
```

隐私默认：

- OCR 在本地进行；
- 默认不保存原始照片；
- 用户可以选择保存本次页面直到阅读会话结束；
- 会话结束后自动清除；
- 如果启用“保存页面历史”，必须明确说明。

### 6.8.1 OCR 文本规范化

需要处理：

- 行尾断词：
  - `melan-` + 下一行 `choly` → `melancholy`
- 页眉页脚；
- 页码；
- 引号和排版符号；
- 连字符词；
- apostrophe；
- OCR 常见混淆：
  - `l` / `I`
  - `rn` / `m`
  - `0` / `O`
  - `1` / `l`

## 6.9 历史记录

记录：

- 查询时间；
- 识别词；
- 用户最终选择；
- 输入模式；
- 是否使用页面上下文；
- 是否使用 AI；
- 本地候选；
- 是否收藏；
- 可选原句。

不记录：

- 原始音频；
- API Key；
- 完整 AI 请求中的敏感凭证；
- 未经同意的完整页面照片。

历史功能：

- 最近查询；
- 收藏；
- 搜索；
- 删除单条；
- 清空全部；
- 导出 CSV/JSON，后续版本。

---

## 7. AI 集成设计

## 7.1 总体原则

AI 是可插拔增强层，不是应用运行前提。

系统必须满足：

```text
没有 API Key
    ↓
完整本地工作
    ↓
不显示阻断性错误

有 API Key
    ↓
仅在满足条件时调用 AI
    ↓
调用失败自动回退本地结果
```

## 7.2 API Key 管理

设置页包含：

- AI Provider；
- API Key 安全输入框；
- 保存；
- 测试连接；
- 删除；
- 自动 AI 救援开关；
- 允许发送短音频开关；
- 允许发送 OCR 句子开关；
- 每日调用上限；
- 使用统计；
- 隐私说明。

API Key：

- 不写入源代码；
- 不写入 plist；
- 不存 UserDefaults；
- 不进入日志；
- 不进入崩溃报告；
- 使用 Keychain 保存；
- 删除时从 Keychain 清除；
- 在内存中使用后尽快释放引用；
- 网络请求 Header 不打印。

协议：

```swift
protocol APIKeyStoring {
    func save(_ key: String, for provider: AIProvider) throws
    func load(for provider: AIProvider) throws -> String?
    func delete(for provider: AIProvider) throws
}
```

## 7.3 Provider 抽象

```swift
enum AIProvider: String, Codable, CaseIterable {
    case openAI
    case anthropic
    case customOpenAICompatible
}
```

第一版可以只实现一个 provider，但接口不要与具体厂商耦合。

```swift
protocol AIResolving {
    func validateCredential() async throws
    func resolveWord(_ request: AIWordResolutionRequest) async throws -> AIWordResolutionResponse
    func explainInContext(_ request: AIContextExplanationRequest) async throws -> AIContextExplanation
}
```

## 7.4 AI 的两类任务

### 7.4.1 疑难单词判定

输入最小化：

- 本地转写；
- 本地候选及分数；
- 当前模式；
- 页面候选词；
- 可选短音频；
- 用户目标语言。

不需要发送：

- 查询历史全集；
- 整页照片；
- 整本书；
- 用户身份；
- 无关文本。

建议结构化请求：

```json
{
  "task": "resolve_english_word",
  "mode": "auto",
  "transcript": "mel and collie",
  "candidates": [
    {"word": "melancholy", "score": 0.62},
    {"word": "melancholic", "score": 0.51},
    {"word": "melody", "score": 0.37}
  ],
  "page_words": ["melancholy", "corridor", "silence"],
  "return_format": {
    "selected_word": "string",
    "confidence": "number",
    "reason_code": "string"
  }
}
```

期望返回：

```json
{
  "selected_word": "melancholy",
  "confidence": 0.93,
  "reason_code": "phonetic_and_page_context_match"
}
```

不要依赖自然语言段落解析，应要求 JSON Schema 或严格结构化输出。

### 7.4.2 语境解释

输入：

- 目标词；
- 包含目标词的局部句子；
- 可选前后各一句；
- 用户期望输出语言；
- 输出长度限制。

输出：

- 当前语境中的中文解释；
- 词性；
- 可选简短说明；
- 不生成长篇教学内容。

## 7.5 AI 触发策略

### 7.5.1 默认手动策略

更适合第一版和 App Store 初期：

- 本地不确定时显示候选；
- 同时显示“Ask AI”；
- 用户点击后调用；
- 用户明确知道数据可能上传。

### 7.5.2 可选自动救援

用户在设置中主动开启。

触发条件可以是：

```swift
let shouldEscalateToAI =
    apiKeyAvailable &&
    automaticAIRescueEnabled &&
    localTopScore < aiEscalationThreshold &&
    networkAvailable &&
    dailyRequestLimitNotExceeded
```

即使开启自动救援，也必须限制：

- 单次会话调用间隔；
- 每日最大次数；
- 重复请求去重；
- 失败不自动无限重试；
- 音频上传需单独授权。

### 7.5.3 分级调用

推荐顺序：

1. 仅发送文本候选；
2. 如果仍无法判断且用户允许，再发送短音频；
3. 语境解释只发送局部句子；
4. 不上传整页图片，除非未来增加明确功能并单独征得同意。

这可以显著降低：

- 成本；
- token 用量；
- 音频流量；
- 隐私风险；
- 响应时间。

## 7.6 无服务器 BYOK 的限制

用户自带 API Key（BYOK）适合：

- 个人使用；
- TestFlight；
- 技术用户；
- 早期测试。

但如果未来公开上架，需要注意：

1. 普通用户不一定知道如何获取 API Key；
2. 第三方 API 服务条款可能变化；
3. 将用户 Key 直接用于移动端请求仍存在设备被攻破后的泄露风险；
4. 应用无法统一实施内容审核、滥用控制和成本控制；
5. 某些服务商可能不鼓励或不允许特定客户端密钥用法；
6. App Store 审核和隐私披露需要准确描述数据流；
7. 商业化后更合理的方式通常是应用自有后端代理。

因此架构应支持两种凭证模式：

```swift
enum CredentialMode {
    case userProvidedKey
    case appManagedBackend
}
```

未来切换到后端时，UI 和核心业务层不需要重写。

## 7.7 网络层

```swift
protocol HTTPClient {
    func send<Request: Encodable, Response: Decodable>(
        _ request: Request,
        endpoint: Endpoint
    ) async throws -> Response
}
```

要求：

- `URLSession`；
- TLS；
- 请求超时；
- 指数退避，但最多有限次数；
- 可取消；
- 不记录 Authorization Header；
- 错误分类；
- 结构化响应校验；
- 响应大小上限；
- 音频文件大小上限；
- 请求去重；
- 网络断开立即回退本地。

错误类型：

```swift
enum AIServiceError: Error {
    case noCredential
    case invalidCredential
    case rateLimited
    case quotaExceeded
    case networkUnavailable
    case timeout
    case malformedResponse
    case providerRejected
    case audioUploadDisabled
    case privacyPermissionRequired
}
```

---

## 8. 隐私与安全

## 8.1 权限

应用需要：

- 麦克风；
- 语音识别；
- 摄像头。

每个 purpose string 必须具体说明用途。

示例含义：

- 麦克风：用于听取用户主动读出或拼出的英文单词，以便查找释义；
- 语音识别：用于把用户读出的英文单词转换为文字；
- 摄像头：用于识别当前书页中的英文文本，以提高查词准确率。

不要使用笼统文案，例如“为了提供更好体验”。

## 8.2 数据分类

### 本地数据

- 查询历史；
- 收藏；
- 设置；
- OCR 文本；
- 可选页面上下文；
- API Key（Keychain）；
- 候选评分。

### 默认不持久化

- 原始音频；
- 麦克风连续流；
- 临时 AI 音频文件；
- 未保存的页面照片。

### 可能上传

仅在启用 AI 时：

- 短转写文本；
- 候选词；
- 局部 OCR 句子；
- 用户允许时的短音频片段。

## 8.3 隐私控制

设置页必须提供：

- “Use AI rescue”；
- “Allow text context upload”；
- “Allow short audio upload”；
- “Delete API key”；
- “Clear lookup history”；
- “Clear page context”；
- “Do not save page images”；
- 隐私政策入口。

## 8.4 日志

日志禁止包含：

- API Key；
- Authorization Header；
- 原始音频；
- 完整 OCR 页面；
- AI 请求原文；
- 用户私密句子。

调试版可以记录：

- 事件名；
- 延迟；
- 候选数量；
- 匿名错误码；
- 是否走 AI；
- 音频时长；
- 结果是否被用户纠正。

发布版使用隐私安全的 OSLog 分类。

---

## 9. 软件架构

## 9.1 架构风格

推荐：

- SwiftUI；
- MVVM 或轻量 Clean Architecture；
- Protocol-oriented dependency injection；
- Swift Concurrency；
- Observation；
- Actor 隔离音频、数据库和网络状态；
- Feature-first 目录。

不建议第一版引入复杂第三方 DI 框架。

## 9.2 分层

```text
Presentation
    ↓
Application / Use Cases
    ↓
Domain
    ↓
Infrastructure
```

### Presentation

- SwiftUI Views；
- ViewModels；
- 导航；
- UI 状态；
- Accessibility。

### Application

- StartReadingSession；
- ProcessUtterance；
- ResolveCandidate；
- LookupDefinition；
- ScanPage；
- EscalateToAI；
- SaveHistory。

### Domain

- WordCandidate；
- DictionaryEntry；
- InputIntent；
- PageContext；
- ResolutionDecision；
- AI policy；
- 评分规则。

### Infrastructure

- AVFoundation；
- Speech；
- Vision；
- SQLite；
- SwiftData；
- Keychain；
- URLSession；
- 文件缓存。

## 9.3 推荐目录结构

```text
VoiceLex/
├── App/
│   ├── VoiceLexApp.swift
│   ├── AppEnvironment.swift
│   ├── AppRouter.swift
│   └── DependencyContainer.swift
│
├── Features/
│   ├── ReadingSession/
│   │   ├── ReadingSessionView.swift
│   │   ├── ReadingSessionViewModel.swift
│   │   ├── ReadingSessionState.swift
│   │   └── ReadingSessionCoordinator.swift
│   │
│   ├── CameraContext/
│   │   ├── CameraContextView.swift
│   │   ├── CameraContextViewModel.swift
│   │   ├── DocumentCameraView.swift
│   │   └── PageContextPreview.swift
│   │
│   ├── History/
│   │   ├── HistoryView.swift
│   │   ├── HistoryViewModel.swift
│   │   └── LookupDetailView.swift
│   │
│   └── Settings/
│       ├── SettingsView.swift
│       ├── AISettingsView.swift
│       ├── PrivacySettingsView.swift
│       └── PermissionStatusView.swift
│
├── Domain/
│   ├── Models/
│   │   ├── DictionaryEntry.swift
│   │   ├── WordCandidate.swift
│   │   ├── PageContext.swift
│   │   ├── LookupRecord.swift
│   │   ├── SpeechRecognitionResult.swift
│   │   └── AIModels.swift
│   │
│   ├── Enums/
│   │   ├── InputMode.swift
│   │   ├── InputIntent.swift
│   │   ├── CandidateSource.swift
│   │   └── ResolutionDecision.swift
│   │
│   └── Services/
│       ├── CandidateScoring.swift
│       ├── CommandParsing.swift
│       └── SpellingParsing.swift
│
├── UseCases/
│   ├── StartReadingSessionUseCase.swift
│   ├── ProcessUtteranceUseCase.swift
│   ├── ResolveWordUseCase.swift
│   ├── LookupDictionaryUseCase.swift
│   ├── ScanPageUseCase.swift
│   ├── ExplainContextUseCase.swift
│   └── SaveLookupUseCase.swift
│
├── Infrastructure/
│   ├── Audio/
│   │   ├── AudioSessionController.swift
│   │   ├── AudioCaptureService.swift
│   │   ├── VoiceActivityDetector.swift
│   │   └── AudioInterruptionHandler.swift
│   │
│   ├── Speech/
│   │   ├── AppleSpeechAnalyzerService.swift
│   │   ├── SpeechRecognizerFactory.swift
│   │   └── SpeechModelManager.swift
│   │
│   ├── Dictionary/
│   │   ├── SQLiteDictionaryService.swift
│   │   ├── DictionaryDatabase.swift
│   │   └── DictionaryLicense.md
│   │
│   ├── OCR/
│   │   ├── VisionOCRService.swift
│   │   ├── OCRTextNormalizer.swift
│   │   └── PageTokenizer.swift
│   │
│   ├── Matching/
│   │   ├── CandidateResolver.swift
│   │   ├── EditDistanceMatcher.swift
│   │   ├── PhoneticMatcher.swift
│   │   ├── PageContextMatcher.swift
│   │   └── CandidateRanker.swift
│   │
│   ├── AI/
│   │   ├── AIResolverService.swift
│   │   ├── OpenAIResolver.swift
│   │   ├── AnthropicResolver.swift
│   │   ├── AIRequestPolicy.swift
│   │   └── AIResponseValidator.swift
│   │
│   ├── Security/
│   │   ├── KeychainAPIKeyStore.swift
│   │   └── SensitiveLogRedactor.swift
│   │
│   ├── Persistence/
│   │   ├── SwiftDataLookupRepository.swift
│   │   └── SettingsRepository.swift
│   │
│   └── Networking/
│       ├── URLSessionHTTPClient.swift
│       ├── Endpoint.swift
│       └── NetworkMonitor.swift
│
├── Shared/
│   ├── Configuration/
│   ├── Extensions/
│   ├── Logging/
│   ├── Errors/
│   └── UIComponents/
│
├── Resources/
│   ├── Dictionary.sqlite
│   ├── FrequencyList.dat
│   ├── Localizable.xcstrings
│   └── Assets.xcassets
│
├── VoiceLexTests/
│   ├── CommandParserTests.swift
│   ├── SpellingParserTests.swift
│   ├── CandidateResolverTests.swift
│   ├── OCRNormalizerTests.swift
│   ├── AIPolicyTests.swift
│   └── Fixtures/
│
└── VoiceLexUITests/
    ├── ReadingFlowUITests.swift
    └── SettingsUITests.swift
```

---

## 10. 关键数据流

## 10.1 普通语音查词

```text
Microphone
    ↓
AudioCaptureService
    ↓
VoiceActivityDetector
    ↓
Utterance Buffer
    ↓
Apple Speech Recognition
    ↓
CommandParser
    ↓
CandidateResolver
    ├── Dictionary
    ├── Phonetic Matcher
    ├── Page Context
    └── Recent Corrections
    ↓
Resolution Policy
    ├── Auto accept
    ├── Show candidates
    └── AI escalation
    ↓
Dictionary Lookup
    ↓
Display
    ↓
History
    ↓
Resume Listening
```

## 10.2 拼写查词

```text
Speech Transcript
    ↓
Spell Command / Spell Mode
    ↓
Letter Tokenizer
    ↓
Letter Normalizer
    ↓
Word Assembly
    ↓
Dictionary Validation
    ↓
Candidate Correction
    ↓
Display
```

## 10.3 页面上下文

```text
Camera
    ↓
Captured Image
    ↓
Vision OCR
    ↓
OCR Normalization
    ↓
Sentence Segmentation
    ↓
Page Word Index
    ↓
Candidate Resolver Context
```

## 10.4 AI 救援

```text
Low-confidence Local Result
    ↓
AI Request Policy
    ├── API Key exists?
    ├── User enabled AI?
    ├── Network available?
    ├── Daily limit available?
    ├── Text upload allowed?
    └── Audio upload needed and allowed?
    ↓
Minimal Request Payload
    ↓
AI Provider
    ↓
Structured Response Validation
    ↓
Merge with Local Candidates
    ↓
Display Result
```

---

## 11. 异常与恢复

### 11.1 权限拒绝

麦克风拒绝：

- 禁止开始监听；
- 显示解释；
- 提供打开系统设置按钮；
- 仍允许查看历史和设置。

语音识别拒绝：

- 如果没有其他本地识别引擎，无法进行语音查词；
- 相机 OCR 和历史仍可用。

摄像头拒绝：

- 语音查词继续可用；
- 页面上下文功能不可用；
- 提供系统设置入口。

### 11.2 音频中断

可能来源：

- 电话；
- Siri；
- AirPods 切换；
- 其他 App 占用音频；
- 蓝牙断开；
- 系统媒体播放。

处理：

1. 进入暂停状态；
2. 丢弃不完整 utterance；
3. 中断结束后重新配置 AudioSession；
4. 自动恢复监听，或在失败时要求用户点击恢复；
5. 不应发生重复 AudioEngine tap。

### 11.3 语音模型不可用

- 显示明确状态；
- 尝试下载或准备模型；
- 不无限重试；
- 支持回退到兼容识别实现；
- 记录匿名错误码。

### 11.4 AI 失败

任何 AI 错误都不应阻断本地结果。

处理：

- 保留本地候选；
- 显示轻量提示；
- 允许手动重试；
- 认证失败提示检查 Key；
- quota/rate limit 提示；
- 不自动反复收费重试。

### 11.5 OCR 失败

- 允许重新拍摄；
- 提示增加光线、保持页面平整；
- 保留上一个有效 PageContext；
- 不因 OCR 失败停止语音功能。

---

## 12. 性能目标

第一版目标：

- 开始会话到可监听：≤ 2 秒；
- 说完单词到显示初步结果：
  - 本地：目标 ≤ 1.2 秒；
  - AI 文本救援：目标 ≤ 3 秒；
  - AI 音频救援：目标 ≤ 5 秒；
- OCR 单页：目标 ≤ 2 秒；
- UI 主线程无明显卡顿；
- 连续运行 60 分钟不崩溃；
- 连续运行时内存稳定，不持续增长；
- 不保存长音频；
- 电量消耗可接受；
- 发热不应明显影响阅读。

需要测量：

- time to first transcript；
- utterance completion latency；
- candidate resolution latency；
- dictionary lookup latency；
- OCR latency；
- AI latency；
- memory high-water mark；
- battery impact；
- audio restart count；
- correction rate。

---

## 13. 测试计划

## 13.1 单元测试

重点：

- `word` 指令解析；
- `spell` 指令解析；
- 字母 homophone 转换；
- double letter；
- 编辑距离；
- 页面上下文加权；
- 候选阈值；
- AI 触发策略；
- AI 响应 JSON 校验；
- OCR 断词合并；
- Keychain 操作；
- 隐私开关；
- 历史删除。

### 示例测试

```swift
func testSpellCommandParsesLetterNames() {
    let transcript = "spell em ee el ay en see aitch oh el why"
    let result = parser.parse(transcript, mode: .auto)
    XCTAssertEqual(result, .spelledLetters(Array("melancholy")))
}
```

## 13.2 集成测试

- 麦克风 → 识别 → 候选 → 字典；
- 相机 → OCR → 页面词表 → 候选；
- Keychain → AI Provider；
- 网络断开 → 本地回退；
- App 前后台切换；
- 来电或音频中断；
- 多次开始停止会话。

## 13.3 真机语音测试集

必须建立真实测试集，而不是只靠开发者标准发音。

每个目标词录制：

- 标准发音；
- 中国口音；
- 不完整发音；
- 错误重音；
- 慢速拼写；
- 快速拼写；
- 有环境噪声；
- 有页面上下文；
- 无页面上下文。

词汇类别：

- 常见词；
- 文学低频词；
- 长单词；
- 易混词；
- 专有名词；
- 形近词；
- 音近词；
- 多音节词；
- 连字符词；
- 带 apostrophe 的词。

核心指标：

- Top-1 accuracy；
- Top-3 accuracy；
- 自动错误确认率；
- 用户纠正率；
- 平均查词时间；
- AI 调用率；
- 页面上下文提升幅度。

最重要的安全指标：

> 自动确认错误率应尽量低于候选展示率。宁可让用户从三个候选中点一次，也不要高置信度显示错误单词。

## 13.4 UI 测试

- 权限首次启动；
- 阅读会话；
- 模式切换；
- 拍照；
- 候选选择；
- AI Key 保存；
- AI Key 删除；
- 历史清空；
- 大字体；
- 深色模式；
- VoiceOver；
- 横竖屏策略。

---

## 14. 开发阶段

## Phase 0：技术验证

目标：

- 真机麦克风实时转写；
- iOS 26 SpeechAnalyzer 可用性；
- 连续启动和停止；
- 英文 locale；
- 语音段切分；
- 基础 OCR；
- Keychain 存取。

交付物：

- 非正式 Xcode prototype；
- 20–50 个单词测试结果；
- 延迟和准确率记录；
- 设备兼容结论。

通过标准：

- 连续运行 20 分钟不崩溃；
- 能稳定识别短单词输入；
- OCR 能提取普通英文书页；
- 能安全保存并删除测试 API Key。

## Phase 1：本地 MVP

功能：

- ReadingSession；
- Auto/Word/Spell；
- 本地语音识别；
- 指令解析；
- 拼写解析；
- 基础本地字典；
- 候选展示；
- 查询历史；
- 屏幕常亮；
- 权限流程。

暂不加入：

- AI；
- 页面上下文评分；
- 高级音素算法。

通过标准：

- 用户可以完成完整查词流程；
- 无服务器；
- 无 API Key；
- 无音频持久化；
- 30 分钟稳定运行。

## Phase 2：Camera Context

功能：

- 拍照；
- Vision OCR；
- 页面词表；
- 断词合并；
- 句子提取；
- 页面候选加权；
- 页面原句显示。

通过标准：

- 页面中存在目标词时，Top-3 命中率明显高于无页面上下文；
- 原始照片默认不持久化。

## Phase 3：AI BYOK

功能：

- Provider 抽象；
- Keychain；
- 设置页；
- 测试连接；
- 文本候选 AI 救援；
- 可选短音频上传；
- 语境解释；
- 每日调用限制；
- 本地回退。

通过标准：

- 无 Key 时所有本地功能正常；
- 错误 Key 不导致崩溃；
- 网络断开不阻断本地结果；
- 日志中无 Key；
- AI 响应必须结构化校验。

## Phase 4：产品化与 TestFlight

功能：

- UI 细化；
- onboarding；
- 隐私说明；
- 崩溃修复；
- 性能测试；
- 字典许可确认；
- Accessibility；
- App icon；
- App Store 元数据草案；
- TestFlight 内测。

## Phase 5：App Store 准备

需要决定：

- 是否继续 BYOK；
- 是否建立后端；
- 隐私政策；
- 服务条款；
- 第三方 AI 服务披露；
- App Privacy 标签；
- 数据保留策略；
- 订阅或买断；
- 审核演示账号是否需要；
- API 服务商商业使用条款；
- 字典数据许可；
- 地区可用性。

---

## 15. App Store 演进策略

### 15.1 个人版

- 个人 Apple ID 签名；
- 真机运行；
- 用户自己输入 Key；
- 无服务器；
- 功能快速迭代。

### 15.2 TestFlight 版

- BYOK；
- 明确实验性质；
- 收集匿名性能数据前必须征得同意；
- 不上传原始音频，除非用户主动触发；
- 建立隐私政策页面。

### 15.3 正式商店版

可选模式：

#### A. 继续 BYOK

优点：

- 无模型成本；
- 无后端；
- 高级用户可自由选择服务商。

缺点：

- 普通用户门槛高；
- 支持成本高；
- 第三方条款风险；
- 用户 Key 安全问题；
- 商业体验不完整。

#### B. App 自有后端

优点：

- 用户无需 Key；
- 可做免费额度和订阅；
- 统一供应商；
- 可控制限流和成本；
- 可更换模型；
- 可保护服务端凭证。

缺点：

- 服务器成本；
- 运维；
- 隐私和合规责任增加；
- 需要账户或匿名设备令牌；
- 需要防滥用。

推荐：

> 代码从第一天支持 A 和 B，但第一版只实现 A。

---

## 16. 开发决策记录

### 决策 1：不做网页

原因：

- 用户不希望部署服务器和 Docker；
- iPhone 是实际阅读场景中最自然的设备；
- 原生框架可以处理语音、OCR、Keychain 和相机；
- 网页后台和长时间麦克风行为不稳定。

### 决策 2：不做后台监听

原因：

- 用户必须看屏幕上的词义；
- 前台常亮符合实际场景；
- 降低系统限制和审核风险；
- 简化音频生命周期。

### 决策 3：本地优先

原因：

- 降低成本；
- 降低延迟；
- 减少网络依赖；
- 减少隐私风险；
- 无 Key 也能使用。

### 决策 4：AI 是救援层

原因：

- 大多数查词不需要大模型；
- 避免无意义 token 消耗；
- AI 只处理低置信度和语境解释；
- AI 失败时仍有本地结果。

### 决策 5：API Key 由用户提供

原因：

- 第一版无需服务器；
- 适合个人和内测；
- 未来可以无缝替换为后端凭证模式。

### 决策 6：相机提供上下文，不默认翻译整页

原因：

- 核心目标是快速确定目标词；
- 页面词表显著缩小搜索空间；
- 只提取局部语境更节省成本和保护隐私；
- 避免产品演变成普通 OCR 翻译器。

---

## 17. 开发验收标准

第一版可以被认定为成功，需要满足：

1. 用户打开阅读会话后无需持续点击；
2. 应用可以在前台持续监听至少 60 分钟；
3. 用户直接读词后能看到候选和释义；
4. 用户说 `word` 后能按整词处理；
5. 用户说 `spell` 后能合并字母；
6. 用户可以通过按钮固定 Auto/Word/Spell 模式；
7. 页面拍照后，OCR 词汇会参与候选排序；
8. 无 API Key 时应用没有缺失核心功能；
9. 有 API Key 时仅在低置信度或主动请求时调用；
10. AI 失败时自动回退；
11. API Key 只保存在 Keychain；
12. 默认不保存原始音频；
13. 默认不保存页面照片；
14. 用户可以清空全部本地历史；
15. 所有敏感权限都有明确用途说明；
16. 主界面在不手持手机时仍可阅读；
17. 错误识别时能够选择其他候选；
18. 应用不因音频中断、网络断开或 OCR 失败崩溃。

---

## 18. 给 AI 编程助手的执行要求

将本文交给 Claude、ChatGPT 或其他编程助手时，应附加以下要求：

1. 先创建可编译的 Xcode 工程骨架；
2. 每个阶段必须保持工程可运行；
3. 不一次性生成全部代码后再调试；
4. 先实现协议和 Mock，再接系统框架；
5. 所有硬编码阈值放入 Configuration；
6. 所有系统框架封装在 Infrastructure；
7. View 不直接调用 Speech、Vision、Keychain 或 URLSession；
8. API Key 绝不出现在源码、Preview、测试 fixture 或日志中；
9. 不将原始音频持久化；
10. AI 功能必须可完全关闭；
11. 无 API Key 的测试必须覆盖；
12. 网络失败测试必须覆盖；
13. 使用 async/await，不使用层层 completion handler；
14. 音频状态使用 actor 或明确串行隔离；
15. 每完成一个模块，提供：
    - 文件清单；
    - 关键代码；
    - Xcode 配置；
    - 真机测试步骤；
    - 已知限制；
16. 不擅自加入 Firebase、账户、分析 SDK 或广告 SDK；
17. 不擅自建立服务器；
18. 引入任何第三方依赖前必须说明：
    - 用途；
    - 许可证；
    - 体积；
    - 是否可被系统框架替代；
19. 字典数据必须确认再分发许可；
20. iOS 26 API 的实际名称和可用性必须以当前 Xcode SDK 为准。

---

## 19. 建议的首个开发任务

首个任务不应是完整 UI，而是建立最小技术验证工程：

### Task 1：Speech Prototype

完成：

- SwiftUI 单页；
- 请求麦克风和语音识别权限；
- 开始/停止按钮；
- iOS 26 英语实时语音转写；
- 显示 partial transcript；
- 结束短语音段；
- 显示最终 transcript；
- 连续重启识别；
- 记录延迟；
- 处理音频中断；
- 真机运行。

### Task 2：Spell Parser

输入模拟 transcript：

- spell m e l a n c h o l y
- spell em ee el ay en see aitch oh el why
- double l
- word melancholy

输出结构化意图。

### Task 3：Dictionary Stub

先使用小型测试词典：

- 100–500 个词；
- 验证查词接口；
- 验证候选列表；
- 不立即导入大型词典。

### Task 4：Candidate Resolver

构建本地评分框架，先不追求完美音素算法。

### Task 5：Camera OCR

拍一页并建立 PageContext。

### Task 6：AI BYOK

最后接入，避免 AI 掩盖本地逻辑缺陷。

---

## 20. 技术依据与注意事项

本方案基于以下 Apple 平台能力：

- Speech framework 可对实时或预录音频进行语音识别，并提供转写、替代解释及置信相关结果；
- iOS 26 提供新的 SpeechAnalyzer 相关语音转写能力；
- Vision 可对相机捕获图像进行本地文字识别，并返回文本、置信度和位置；
- Keychain 适合保存 API Key、密码和其他小型敏感数据；
- 麦克风、语音识别与摄像头属于受保护资源，必须提供清晰用途说明并获得用户授权；
- App Store 上架前必须重新核对当时最新的审核规则、隐私要求和所用第三方服务条款。

实现时不得只根据本文假设 API 签名。开发者必须使用目标 Xcode 与 iOS SDK 编译验证，尤其是 iOS 26 Speech API 的类型、模型下载、设备支持和错误处理。

---

## 21. 最终产品定义

VoiceLex 第一版应当是一款：

- 运行在 iPhone 前台；
- 屏幕常亮；
- 持续等待用户主动说话；
- 能理解直接读词和逐字母拼写；
- 能通过当前书页提高识别准确率；
- 能离线完成大多数查词；
- 能在用户提供 API Key 后调用 AI 解决疑难情况；
- 不依赖服务器；
- 不默认保存音频；
- 可以逐步演进为 App Store 正式产品的英文阅读辅助应用。

一句话定义：

> VoiceLex 是一个本地优先、AI 可选的语音查词工具，让英文阅读者通过“读出来、拼出来或拍下来”完成查词，而不必离开阅读状态。
