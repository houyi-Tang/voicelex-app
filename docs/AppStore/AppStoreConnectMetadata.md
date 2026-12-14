# VoiceLex 1.0 — App Store Connect 填写稿

按 App Store Connect 页面顺序整理，可以直接复制。字数限制已核对过（括号里是 Apple 的上限）。
隐私政策正文、隐私标签和截图见 Task 37 的 `PrivacyPolicy.md` / `ReleaseChecklist.md` / `Screenshots/`，这里不重复。

> 标 **【你填】** 的项目需要你本人的信息或决定。本文件不含任何密钥。

## 1. 新建 App（My Apps → +）

| 字段 | 填写 |
|---|---|
| Platform | iOS |
| Name（30） | `VoiceLex`（2026-12-13 查过：美区、英区、中国区 App Store 均无同名 App；最终是否可用以 App Store Connect 提交时为准） |
| Primary Language | English (U.S.)；另加本地化 **Chinese (Simplified)** |
| Bundle ID | `com.howietang.VoiceLex` |
| SKU | `voicelex-ios-1` |
| User Access | Full Access |

## 2. App Information

| 字段 | English (U.S.) | 简体中文 |
|---|---|---|
| Subtitle（30） | `Voice Dictionary for Readers`（28） | `开口就能查的英语词典`（10） |
| Primary Category | Reference | 同左 |
| Secondary Category | Education | 同左 |
| Content Rights | 不包含、展示或访问第三方内容？选 **Yes, it contains third-party content, and I have the necessary rights**：内置词典为 CC BY-SA 3.0 数据（见 §6） | — |

**Age Rating 问卷**：所有暴力、色情、赌博、医疗等内容项选 None / No；Unrestricted Web Access：No；User-Generated Content：No；Messaging & Chat：No；Advertising：No。
预期结果 **4+**。AI 功能只在候选词中选一个或解释单个词，不是开放式聊天；若问卷里有单独的 AI/生成内容问题，如实选"有限的 AI 生成文本"，以页面结果为准。

## 3. Pricing and Availability【你填】

- 价格：建议 **Free**（无内购）。
- 地区：**建议首发先不勾选中国大陆**，见下方 §7。其他地区全选。

## 4. 版本页（1.0 Prepare for Submission）

**Promotional Text（170）**

- EN（142）：`Look up an unfamiliar word without putting your book down: say it, spell it letter by letter, or snap the page. Works offline with no account.`
- 中文（45）：`读英文书遇到生词，不用放下书：直接说出来、逐个字母拼出来，或拍下书页。离线可用，无需注册。`

**Description（4000）— English**

```
VoiceLex is a voice dictionary for people reading English on paper.

When you hit an unfamiliar word, keep the book open and just say it. VoiceLex shows the meaning in Chinese and English in large type you can read at arm's length.

THREE WAYS TO LOOK UP A WORD
• Say it — speak the word naturally.
• Spell it — say "spell", then the letters, for names and words that are hard to pronounce.
• Use the page — photograph the page you are reading. VoiceLex uses the words on that page to pick the right match when a spoken word is unclear.

WHEN IT ISN'T SURE
If a word could be several things, VoiceLex shows a short list. Tap one, or say "first", "second one" or "cancel" without touching the screen.

PRIVATE BY DESIGN
• Speech recognition, page reading and the dictionary run on your iPhone.
• Recordings and page photos are not saved and are never sent to an AI service.
• No account, no ads, no analytics.

OPTIONAL AI (BRING YOUR OWN KEY)
If you already have an API key for OpenAI, DeepSeek, Qwen, Kimi or a compatible service, VoiceLex can ask that service to choose between close candidates. It is off by default, asks before sending, sends only the candidate words (plus one page sentence if you allow it), and keeps your key in the iOS Keychain. Every feature works without a key.

Dictionary data: FreeDict English–Chinese, derived from Wiktionary, CC BY-SA 3.0. See Settings → About the Dictionary.
```

**Description — 简体中文**

```
VoiceLex 是为读英文纸书的人准备的语音词典。

遇到生词时，书不用放下，直接把单词说出来。VoiceLex 用大字号显示中文和英文释义，一臂距离也看得清。

三种查词方式
• 直接说：正常读出这个单词。
• 逐字母拼：先说 "spell"，再读字母，适合人名和难发音的词。
• 拍书页：拍下正在读的这一页，VoiceLex 会用页面上的词来判断你说的是哪一个。

不确定时
如果一个发音可能对应几个词，VoiceLex 会列出候选。点一下，或者直接说 "first"、"second one"、"cancel"，不用碰屏幕。

隐私优先
• 语音识别、书页识别和词典都在 iPhone 本机运行。
• 不保存录音和书页照片，也不会发给任何 AI 服务。
• 无需注册，没有广告，没有统计 SDK。

可选 AI（使用你自己的密钥）
如果你已有 OpenAI、DeepSeek、通义千问、Kimi 或兼容服务的 API 密钥，VoiceLex 可以请它在几个相近的候选词中做选择。该功能默认关闭，发送前会征得你的确认，只发送候选词（经你允许时附带书页上的一句话），密钥保存在 iOS 钥匙串中。不填密钥，所有功能照常可用。

词典数据：FreeDict 英汉词典（源自 Wiktionary），CC BY-SA 3.0 许可。详见 设置 → 关于词典。
```

**Keywords（100，逗号分隔，不要空格）**

- EN（97）：`dictionary,english,chinese,vocabulary,reading,book,speak,spell,lookup,word,offline,learner,camera`
- 中文（51）：`英语词典,英汉词典,查词,查单词,语音查词,拼写,读书,阅读,生词,离线词典,英语学习,拍照查词,单词`

**URLs**

| 字段 | 填写 |
|---|---|
| Support URL | `https://houyi-tang.github.io/voicelex-site/` |
| Marketing URL | 可留空 |
| Privacy Policy URL（App Information 页） | `https://houyi-tang.github.io/voicelex-site/privacy/` |

**Version / Copyright**

- Version：`1.0`（Xcode `MARKETING_VERSION` 已是 1.0，Build `1`）
- Copyright：`© 2026 Houyi Tang`【你确认署名】

**App Review Information【你填】**

- Sign-in required：**No**
- Contact：你的姓名、电话、邮箱
- Notes（英文，可直接用）：

```
VoiceLex works fully without an account or API key.
1. Open the app. On first launch iOS may download Apple's English speech model; wait until "Start" is enabled.
2. Tap Start and allow Microphone and Speech Recognition. Say "corridor" — the definition appears.
3. Say "spell b l u e" to look up a word letter by letter.
4. Tap the camera icon, photograph any printed English paragraph, tap Use Page, then say a word from that page.
The optional AI feature requires the user's own provider API key, is off by default, and asks for confirmation before sending. No key is needed to review the core features.
```

## 5. 出口合规（Export Compliance）

App 只通过系统 `URLSession` 使用 HTTPS，没有自带加密算法，属于豁免情况。

- 上传构建后被问 "Does your app use encryption?"：选 **Yes**，再选 **"standard encryption algorithms provided by Apple's operating system"**（豁免，不需要上传文件）。
- 想以后不再被问：在 Xcode → VoiceLex target → Info 里加 `App Uses Non-Exempt Encryption` = `NO`（`ITSAppUsesNonExemptEncryption`）。这一步改工程文件，需在 Xcode 界面里操作。

## 6. 词典许可（CC BY-SA 3.0）

- App 内已有署名与许可页（设置 → 关于词典）。
- 词典内容来自成千上万的 Wiktionary 编者，FreeDict/WikDict 只是转发者，**无权单独给出例外许可，所以写信请求许可解决不了问题**。
- 常见的降风险做法：在 App 外另外**公开提供可自由下载的派生词典数据库**（含许可文本、来源、改动说明和导入脚本），让 App Store 版本不成为获取这份数据的唯一渠道。**已完成（2026-12-13）**：<https://houyi-tang.github.io/voicelex-site/dictionary/>，源码仓库 `houyi-Tang/voicelex-site`（公开，只含网站、隐私政策和词典数据，不含 App 代码）。
- 是否接受剩余风险由你决定；本文件不是法律意见。

## 7. 中国大陆上架的额外要求

- 在中国大陆分发的 App 需要填写 **ICP 备案号**（工信部 App 备案），否则 App Store Connect 不允许勾选中国大陆。
- App 能连接 OpenAI 等境外大模型接口；生成式 AI 相关功能在中国大陆审核中有被拒或下架的先例。
- 建议：1.0 先发布到中国大陆以外的地区；以后要进中国大陆，先办 App 备案，并评估是否在中国区版本中只保留国内服务商。
