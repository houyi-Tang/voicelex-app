# VoiceLex

**A voice dictionary for people reading English on paper.**
When you hit an unfamiliar word, keep the book open and say it, spell it letter by letter, or photograph the page. VoiceLex shows the Chinese and English meaning in large type you can read at arm's length.

**为读英文纸书的人准备的语音词典。** 遇到生词，书不用放下：直接说出来、逐个字母拼出来，或拍下书页，VoiceLex 用大字号显示中英文释义。

[中文说明](#中文说明) · [Install](#install) · [Privacy](https://houyi-tang.github.io/voicelex-site/privacy/) · [Dictionary data](https://houyi-tang.github.io/voicelex-site/dictionary/)

> **Status: beta.** This is a free hobby project and it is not on the App Store. It is installed by sideloading (see below). It works day to day on the author's iPhone, but expect rough edges.

---

## Features

- **Say it.** Speak a word naturally. Recognition runs on the device.
- **Spell it.** Say `spell b l u e`. Letter homophones like "bee", "see" and "double L" are understood.
- **Use the page.** Photograph the page you're reading. VoiceLex uses the words on it to pick the right match when a spoken word is unclear.
- **Hands-free choices.** When a word could be several things, tap one or say "first", "second one" or "cancel".
- **Offline dictionary.** About 24,800 English headwords with Chinese glosses ([FreeDict](https://freedict.org/) / Wiktionary, CC BY-SA 3.0).
- **Optional AI, your own key.** With an API key from OpenAI, DeepSeek, Qwen, Kimi or another compatible service, VoiceLex can ask that service to choose between close candidates. AI is off by default, asks before sending, and sends only the candidate words (plus one page sentence if you allow it). The key is stored in the iOS Keychain. Everything works without a key.

### Privacy

No account, no ads, no analytics, no server. Recordings and page photos are never saved and never sent to an AI service. Full policy: <https://houyi-tang.github.io/voicelex-site/privacy/>

## Requirements

- iPhone with **iOS 26.5 or later**. The app uses Apple's on-device `SpeechAnalyzer`. The first launch may download Apple's English speech model, so keep Wi-Fi on until **Start** becomes available.
- A free Apple ID. A paid developer account is **not** needed.

## Install

There is no App Store build. Pick one of these two ways. Both use your own free Apple ID, which comes with two limits set by Apple:

- The app stops opening after **7 days** until you refresh or reinstall it.
- A free Apple ID can have **at most 3** sideloaded apps on a device at once.

### Option A — SideStore or AltStore (no Mac needed after setup)

1. Set up [SideStore](https://sidestore.io/) (or [AltStore](https://altstore.io/)) on your iPhone by following its official guide. The one-time setup needs a computer.
2. On the iPhone, download `VoiceLex.ipa` from the [latest release](../../releases/latest).
3. Open SideStore/AltStore → **My Apps** → **+** → choose `VoiceLex.ipa`. Sign in with your Apple ID when it asks.
4. On iOS 16 or later, turn on **Settings → Privacy & Security → Developer Mode** and restart if iOS asks.
5. Refresh VoiceLex in SideStore/AltStore at least once every 7 days.

The release `.ipa` is **unsigned**; SideStore/AltStore signs it with your Apple ID during installation.

### Option B — Build it yourself with Xcode (Mac)

1. Install **Xcode 27 or later** (built and tested with Xcode 27.2).
2. Clone and open the project:
   ```bash
   git clone https://github.com/houyi-Tang/voicelex-app.git
   open voicelex-app/VoiceLex.xcodeproj
   ```
3. Click the **VoiceLex** project → **VoiceLex** target → **Signing & Capabilities**:
   - **Team**: choose your own Apple ID. Add it under Xcode → Settings → Accounts if needed.
   - **Bundle Identifier**: change it to something unique, e.g. `com.yourname.VoiceLex`.
4. Connect your iPhone, select it as the run destination, and press **Run** (⌘R).
5. On the iPhone:
   - Turn on **Settings → Privacy & Security → Developer Mode**.
   - Trust your Apple ID under **Settings → General → VPN & Device Management**.
6. Re-run from Xcode every 7 days.

## Using it

1. Tap **Start** and allow the microphone and speech recognition.
2. Say a word, for example "corridor".
3. Spell a word by saying `spell` followed by its letters.
4. Tap the camera, photograph a printed page, then tap **Use Page**. Words on that page are now preferred.
5. Optional: open **Settings** to add an AI provider key.

---

## 中文说明

VoiceLex 是一个免费的个人兴趣项目，**没有上架 App Store**，需要自己安装（侧载）。目前是测试版，作者日常在用，但可能有些小问题。

**功能**
- **说出单词**：在本机识别。
- **逐字母拼**：说 `spell b l u e`；"bee"、"see"、"double L" 这类读法都能识别。
- **拍书页**：拍下正在读的这一页，VoiceLex 会优先匹配这一页上出现的词。
- **候选词**：一个发音可能对应几个词时，点一下，或者说 "first"、"second one"、"cancel"。
- **离线词典**：约 2.48 万个英文词条，带中文释义，来自 FreeDict / Wiktionary，CC BY-SA 3.0 许可。
- **可选 AI**：使用你自己的 API 密钥，支持 OpenAI、DeepSeek、通义千问、Kimi 等兼容服务。默认关闭，发送前会征得你同意，只发送候选词，密钥保存在 iOS 钥匙串里。不填密钥，所有功能照常可用。

**隐私**：无需账号，没有广告、统计和服务器。不保存录音和书页照片，也不会把它们发给 AI。[隐私政策](https://houyi-tang.github.io/voicelex-site/privacy/)

**要求**
- iPhone，系统 **iOS 26.5 或更新**。
- 免费 Apple ID 即可，不需要付费开发者账号。
- 首次打开时系统可能要下载 Apple 的英语语音模型，请连着 Wi-Fi，等「开始」按钮可以点。

### 安装方法

两种方法都用你自己的免费 Apple ID。苹果对免费 Apple ID 有两个限制：
- 每 **7 天**需要刷新或重装一次，否则打不开。
- 同一台设备上最多同时装 **3 个**这样的 App。

**方法一：SideStore / AltStore（设置好之后不需要 Mac）**
1. 按 [SideStore](https://sidestore.io/)（或 [AltStore](https://altstore.io/)）官方教程在 iPhone 上装好它。第一次设置需要一台电脑。
2. 在 iPhone 上从 [Releases 最新版本](../../releases/latest) 下载 `VoiceLex.ipa`。
3. 打开 SideStore/AltStore → **My Apps** → **+** → 选择 `VoiceLex.ipa`，按提示登录 Apple ID。
4. 打开 **设置 → 隐私与安全性 → 开发者模式**，按提示重启。
5. 每 7 天内在 SideStore/AltStore 里点一次刷新。

Releases 里的 `.ipa` **没有签名**，安装时由 SideStore/AltStore 用你的 Apple ID 签名。

**方法二：用 Mac 上的 Xcode 自己编译**
1. 安装 **Xcode 27 或更新**（作者用 27.2 测试）。
2. 下载源码，用 Xcode 打开 `VoiceLex.xcodeproj`。
3. 点项目 **VoiceLex** → target **VoiceLex** → **Signing & Capabilities**：
   - **Team**：选你自己的 Apple ID。
   - **Bundle Identifier**：改成独一无二的名字，例如 `com.你的名字.VoiceLex`。
4. 连上 iPhone，选它作为运行目标，点 **运行**（⌘R）。
5. 在 iPhone 上：
   - 打开 **设置 → 隐私与安全性 → 开发者模式**。
   - 在 **设置 → 通用 → VPN 与设备管理** 里信任你的 Apple ID。
6. 每 7 天重新运行一次。

**使用方法**
1. 点「开始」，允许麦克风和语音识别权限。
2. 直接说一个单词，比如 "corridor"。
3. 想拼写时，先说 `spell`，再读字母。
4. 点相机拍一页书，再点 **Use Page**。之后会优先匹配这一页上的词。
5. 想用 AI 的话，在设置里填入 API 密钥（可选）。

---

## Development

- `VoiceLex/`: the iOS app (SwiftUI). System frameworks are wrapped behind protocols under `Infrastructure/`.
- `VoiceLexCore/`: a framework-free Swift package for parsing, candidate scoring and domain models. Run its tests with `cd VoiceLexCore && swift test`.
- App tests: `xcodebuild test -scheme VoiceLex -destination 'platform=iOS Simulator,name=iPhone 17' -only-testing:VoiceLexTests`
- `Tools/DictionaryImporter/`: rebuilds the bundled SQLite dictionary from the pinned FreeDict source.
- `docs/VoiceLex_PRD.md`: the product spec (Chinese). `CLAUDE.md`, `AGENTS.md` and `TASKS.md` are the working notes of the AI coding agents used to build the app.

The microphone, camera and speech recognition do not work in the iOS Simulator, so use a real iPhone for those.

## License

- **Code**: [MIT](LICENSE).
- **Dictionary data** (`VoiceLex/Resources/VoiceLexDictionary.sqlite3`, `DictionaryLicense.txt`): derived from the FreeDict English–Chinese dictionary (Wiktionary contributors, via DBnary and WikDict), licensed under [CC BY-SA 3.0](https://creativecommons.org/licenses/by-sa/3.0/). Details and changes: <https://houyi-tang.github.io/voicelex-site/dictionary/>

## Contact

Open an [issue](https://github.com/houyi-Tang/voicelex-app/issues). Issues are public: never post API keys, recordings or private reading passages there.

有问题请在 [Issues](https://github.com/houyi-Tang/voicelex-app/issues) 提出。Issues 是公开的，请不要贴 API 密钥、录音或私人阅读内容。
