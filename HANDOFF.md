# ChatGPT 网页版封装 App（iOS 16）交接文档（2026-12-05）

## 目标
做一个 iOS 16 能装的原生壳 App，内嵌 chatgpt.com 网页版（WKWebView），补上网页在 App 里缺的原生能力，体验尽量接近官方 App。
与「官方 App 兼容层」路线（`D:\AI\chatgpt\compat16`，见其 HANDOFF.md）**并行**，互不依赖。

## 为什么值得做
- 兼容层路线要逐个回填 iOS 17/18 API，进度慢、后续功能页还会继续碰新 API。
- 网页版由 OpenAI 服务器更新，功能基本全（对话、GPTs、项目、Canvas、图片、语音、文件、搜索、记忆等），只需要 iOS 16 WebKit 能跑。
- 壳 App 代码量小，云端构建一次几分钟。

## 第 0 步：零成本可行性验证（先做）
在用户的 iOS 16 真机 **Safari** 里直接打开 https://chatgpt.com ：
1. 能否登录（建议用邮箱密码或 Apple 登录先试）；
2. 能否正常对话、上传图片/文件、语音输入（麦克风按钮）、高级语音（实时语音，WebRTC）；
3. 有无「浏览器不受支持」提示、白屏、某功能报错。
记录 iOS 小版本号（16.x）。Safari 能跑的，WKWebView 基本也能跑；Safari 都不行的，要靠注入 polyfill（见下）或放弃该功能。

## 技术方案
- **语言/框架**：Swift + UIKit（或 SwiftUI 但只用 iOS 16 API），部署目标 iOS 16.0。
- **核心**：一个全屏 WKWebView，`WKWebsiteDataStore.default()`（持久化 cookie/登录态），User-Agent 用 iOS Safari 的 UA（避免被识别成内嵌 WebView）。
- **需要原生补的能力**（按优先级）：
  1. 登录：Google 登录会拒绝内嵌 WebView（disallowed_useragent）→ 拦截 accounts.google.com 等 OAuth 跳转，改用 `ASWebAuthenticationSession`，回调后把 cookie 同步回 WKWebView；Apple/Microsoft/邮箱登录先测能否直接在 WebView 内完成。
  2. 麦克风/摄像头权限：Info.plist 加 NSMicrophoneUsageDescription / NSCameraUsageDescription；实现 `WKUIDelegate` 的 `requestMediaCapturePermissionFor`（iOS 15+）直接放行。
  3. 文件/照片上传：`<input type=file>` WKWebView 原生支持，确认相册、相机、文件 App 三个来源都可用。
  4. 下载/导出：`WKDownloadDelegate`（iOS 14.5+）→ 存到文件 App 或弹分享面板。
  5. 新窗口/外链：`createWebViewWith` 处理 target=_blank；非 chatgpt.com 链接用 SFSafariViewController 打开。
  6. 体验：键盘弹出不遮输入框、安全区适配、下拉刷新、左右滑返回（`allowsBackForwardNavigationGestures`）、深色模式跟随、启动页。
  7. 可选：分享扩展（把文字/图片发给 ChatGPT）、主屏快捷操作、通用链接打开 App。网页推送通知在 WKWebView 里不可用，先不做。
- **兼容补丁**：若 chatgpt.com 用到 iOS 16 WebKit 没有的 JS/CSS 特性，用 `WKUserScript` 在 documentStart 注入 polyfill（先查控制台报错再补，用 Safari 远程调试：Mac Safari → 开发 → 设备）。

## 构建与安装
- 沿用兼容层路线的做法：GitHub Actions macOS runner 云端构建（公开仓库免费额度），产出未签名 ipa → 用户按以往方式安装（与 compat16 相同，安装方式见其 HANDOFF.md）。
- 建议新开公开仓库（例如 `blingicey/chatgpt-web16`）；**建仓、推送前先征得用户同意**。
- 本地工作目录：`D:\AI\chatgpt\web16\`（按习惯工作文件都放 D 盘）。

## 约定（与用户的习惯）
- 聊天回复用中文、简洁；本机命令用 PowerShell 7；工作目录放 D 盘。
- 方向明确就连续做，只有硬阻塞才停下汇报；停止烧钱的长任务（云端构建等）前先问。
- 提交信息末尾带 Co-Authored-By 行，不写模型 ID。

## 建议顺序
1. 第 0 步真机 Safari 验证 → 把结果写回本文档。
2. 最小壳：WKWebView + Safari UA + 持久化登录 + 麦克风/文件权限 → 云端出 ipa → 真机装上验证登录和对话。
3. 补 Google 登录（ASWebAuthenticationSession）、下载、外链、键盘/安全区。
4. 有余力再做分享扩展、快捷操作、polyfill。

## 进度记录
- 2026-12-05：建立本文档，尚未开工。
- 2026-12-05：第 0 步交给用户真机 Safari 验证（待回填结果）。最小壳代码已写好（本地 git，未建远程仓库）：
  `Sources/App.swift`（全屏 WKWebView、Safari UA 按系统版本生成、default 数据存储、麦克风/相机自动放行、target=_blank、外链 SFSafariViewController、左右滑返回、16.4+ isInspectable 方便远程调试）、
  `Resources/Info.plist`（bundle id com.blingicey.chatgptweb16、min 16.0、权限文案）、`tools/build.sh`（swiftc 直接编，无 xcodeproj，ad-hoc 签名打 ipa）、`.github/workflows/build.yml`（push 即构建，artifact ChatGPTWeb-ipa）。
  下一步：用户同意后建公开仓库 blingicey/chatgpt-web16 → 推送 → 云端出 ipa → TrollStore 装。
- 2026-12-05：用户反馈 iOS 16 Safari 打开 chatgpt.com 不流畅 → 要求做**两种引擎**对比：
  - A = WebKit 壳（本仓库现有代码，引擎同 Safari，流畅度不会比 Safari 好）。
  - B = Gecko 壳：基于 minh-ton/reynard-browser（GPL-3.0，Gecko 不依赖 BrowserEngineKit，支持 iOS 13+；TrollStore 版 iOS 14–16.6.1 自动开 JIT）。最新 release 0.23.3（2026-11-29），有 Reynard-TrollStore.tipa（约 115 MB）。
    其 CI 在 macos-26 + Xcode 26.6 上从源码编 Gecko（sccache 缓存），之后 xcodebuild 编 browser/Reynard.xcodeproj，再用 tools/release/create-ipa.sh --trollstore 打包。
    做法：fork → 改 app 层成「单站模式」（启动即 chatgpt.com、隐藏地址栏/标签栏、非 chatgpt 域外链交给 Safari），引擎和 JIT/Helper 扩展不动。fork 必须保持 GPL-3.0。首次编 Gecko 预计数小时（GitHub 单个 job 上限 6 小时）。
  - B 的零成本验证：先装官方 Reynard-TrollStore.tipa，打开 chatgpt.com 和 Safari 比较流畅度，确认值得做再 fork。
- 2026-12-05：用户同意建仓库。
  - A：公开仓库 blingicey/chatgpt-web16 已推送，build-ipa 首次构建成功（29 秒），ipa 已下载到 `out\ChatGPTWeb.ipa`（29 KB）并发给用户，待真机验证。
  - B：fork 为 blingicey/chatgpt-gecko16，本地 `D:\AI\chatgpt\gecko16`（upstream = minh-ton/reynard-browser）。改动：
    删除上游 4 个 workflow；新增 `engine.yml`（手动触发，编 Gecko + idevice，打包 dist/bin+dist/include(-h 解引用)+default-theme+libidevice_ffi.a 为 engine.tar.zst，发 prerelease `engine-<firefox tag>-<sha>`）；
    新增 `app.yml`（push browser/** 触发，下载最新 engine-* 资产 → build-app.sh --no-signing → create-ipa.sh --trollstore → artifact ChatGPTGecko-TrollStore）。
    app 层：`browser/Reynard/Client/AppMode.swift`（homeURL）、TabManager.createInitialTab 启动直接开 chatgpt.com；bundle id 全改 com.blingicey.ChatGPTGecko（.Helper/.OpenIn），显示名 ChatGPT Gecko。地址栏/标签栏暂未隐藏（v0.2 再做）。
    engine 首跑 run 47487720883（macos-26，上限 6 小时）。Gecko 补丁或 release.txt 变了才需要重跑 engine。
- 2026-12-05：用户要 Claude 也做两种引擎（参考 mgefimov/claude-legacy-ios：WKWebView + PoomSmart/Polyfills 注入 + 运行时 JS 转译器，主要为 iOS 15；16.4+ 的 claude.ai 原生可跑）。
  - Claude WebKit：公开仓库 blingicey/claude-web16，本地 `D:\AI\claude\web16`（复制本仓库代码，home=claude.ai，bundle id com.blingicey.claudeweb16，名称 Claude Web），首次构建成功，ipa 已发用户。
  - Claude Gecko：同一个 chatgpt-gecko16 仓库一次构建出两个包。AppMode 从 Info.plist `AppModeHomeURL` 读首页；create-ipa.sh 读环境变量 APP_ID/APP_NAME/HOME_URL/OUTPUT_PREFIX，改 bundle id/名称/首页并按 APP_ID 生成临时 entitlements 再 ldid 签。
    产物：ChatGPTGecko-TrollStore.tipa（com.blingicey.ChatGPTGecko）、ClaudeGecko-TrollStore.tipa（com.blingicey.ClaudeGecko）。
  - 两个 WebKit 壳暂不加 Polyfills/转译器，等真机报错再加。
- 2026-12-05：用户明确：不要 iOS 15 兼容，目标是「像 App 一样流畅」。WebKit 壳 v0.2（两个仓库同一份 App.swift，站点差异放 Info.plist：AppHomeURL / AppInternalSuffixes / WKAppBoundDomains）：
  WKContentRuleList 拦第三方统计监控（Datadog/Sentry/Segment/GA/Amplitude/Mixpanel/Hotjar/Intercom 等，**不拦 Statsig 等功能开关**）；注入 CSS 去 backdrop-filter、去点按高亮/链接长按菜单、overscroll none；viewport 禁缩放；
  WKAppBoundDomains 开 Service Worker；启动遮罩到首帧；关回弹/链接预览/Safe Browsing；三指长按 0.8 秒菜单（刷新/回首页/开关加速优化/清缓存保留登录）。
  构建成功，ChatGPTWeb-v0.2.ipa / ClaudeWeb-v0.2.ipa 已发用户，待真机反馈。去掉了全局 transition 改写（会让 transitionend 不触发、弹窗卡住）。

## 2026-12-05 v0.3
- 用户反馈 v0.2 两个 App 真机打开都黑屏。云端模拟器（iOS 18.5）测试正常加载 chatgpt.com（simtest workflow 截图），所以是真机才有的问题。
- v0.3：屏幕上显示加载诊断（启动/规则/连接/收到页面/完成/出错码/网页进程崩溃次数），网页进程崩溃最多重开 3 次；加 app.entitlements（application-identifier、team-identifier、get-task-allow）。等用户截图诊断信息。
- 安装包同时放 G:\내 드라이브\ChatGPT_Claude_iOS16封装_20261205

## v0.4
- v0.3 真机 ChatGPT 能加载并登录（黑屏已解决，推测是签名缺 application-identifier 或深色+未加载）。问题：页面压到状态栏；Claude 谷歌登录失败。
- v0.4：webView 限定在安全区，状态栏/底部条颜色跟随网页 themeColor；window.open 改为真正弹出子窗口（PopupController），谷歌登录可回传。待真机验证。

## v0.5 图标
- 用户要求：官方图标 + 角标，WebKit 版标 Safari，Gecko 版标火狐。脚本 D:\AI\chatgpt\icons\make_icons.py（源图 src\：ChatGPT/Claude/Firefox 取自 App Store iTunes lookup 1024 图，Safari 取自 en.wikipedia Safari_Liquid_Glass_icon.png 200px）。
- WebKit：Resources\icons\ 散装 PNG + CFBundleIconFiles（不写 CFBundleIconName）。Gecko：tools\release\icons\<变体>\，create-ipa.sh 用 ICON_DIR 覆盖并改 Info.plist。

## v0.6 / v0.7 禁缩放
- v0.6：JS viewport 锁 + gesture* preventDefault + 原生关 pinch、min/max zoom=1。用户反馈真机仍能双指缩放。
- v0.7：`NoZoomWebView` 子类，`viewForZoomingInScrollView:` 返回 nil（WebKit 每次换页会把缩放重新打开，只有这层挡得住）。待真机确认。

## 2026-12-07 v0.8（多代理审查 + 实现 + 复查，6 个代理）
- **关键发现**：Info.plist 里有 `WKAppBoundDomains`、但没设 `limitsNavigationsToAppBoundDomains` 时，WebKit 拒绝所有注入脚本 / evaluateJavaScript / 消息处理器（WKErrorDomain 14）。所以 v0.2–v0.7 的 speedCSS、viewport 锁在真机上其实都没跑（日志里 viewport=无 就是这个原因）。v0.8 两个仓库都删了这个 key，**不要再加回来**。
- 其他改动（都在 App.swift）：
  - 启动遮罩等页面 first-contentful-paint 再撤（脚本在 `.defaultClient` 隔离世界，页面里看不到 window.webkit）；兜底 didCommit+1.5 s。
  - 拦截规则先 lookUp 缓存（id = 规则内容校验和），不用每次启动重编；blockedHosts 去掉 intercom。
  - speedCSS：只对 a 关长按菜单，img 保留（长按存图）；按钮类不可选中文字；touch-action:manipulation。
  - noZoomScript 去掉 document 级非 passive touchmove（会拖慢滚动起手）；原生三层缩放锁不变。
  - 下载：attachment / 不可显示类型 → WKDownload → 临时目录 → 分享面板（仅主窗口）。
  - JS alert / confirm / prompt 面板补全，弹不出来时直接回调默认值。
  - 网页进程在后台被回收：回到前台再重载；崩溃计数只算 60 秒内连续的；诊断框每次加载完成都收起。
- 没做（需真机才能定）：键盘上方工具条、带尺寸 window.open 判定、PopupController 内下载、entitlements 加 com.apple.developer.web-browser。
- Google 登录（claude.ai）本轮没有新的针对性修改：UA 已是 Safari UA，弹窗流程不变，仍待用户真机反馈。

## Gecko 版
- v0.1（12/05）：首次出包。引擎 run 第一次撞 6 小时上限被取消，第二次靠 sccache 缓存跑完；engine release `engine-FIREFOX_161_0_1_RELEASE-016fd872`。app workflow 约 5 分钟。
- v0.2（12/07）：`AppMode.isEnabled` 总开关。隐藏工具栏/地址栏/标签栏（复用已有 .hidden 状态）、页面限在安全区、Gecko prefs 关缩放（apz.allow_zooming 等，走 GeckoRuntime.setDefaultPrefs）、弹窗标签右上角加关闭按钮、app 模式不显示浏览器主页。
- Gecko 版没有模拟器测试（引擎只编了真机 arm64），全部待真机验证。若页面缩放/布局异常，先删 RuntimePreferences.swift 里 apz.allow_zooming 那一行。

## 2026-12-07 v0.9 + 第二轮只读找茬（2 个代理）
- WebKit：找到 1 处并已修。网页进程在后台被回收后 `webView.url` 为 nil，v0.8 的 reloadPage() 会走 startLoad() 回首页，丢掉当前对话。v0.9 改为「url 为 nil 且 backForwardList.currentItem 也为 nil 才回首页，否则 reload()」。登录各跳转、拦截名单、下载判定、注入脚本在登录页里运行等路径静态追过，没发现问题（均未真机验证）。
- Gecko v0.2：没找到能定位到行的确凿问题。启动→首个标签、约束不累加/不冲突、布局不死循环、底部安全区、键盘上移、弹窗关闭按钮都追过。
  **没追完、真机要先测的 4 条**：
  1. 点会开新窗口的链接，新标签是否真的出现（AddressBarGestures.animateAutomaticTabTransition 在工具栏隐藏时的行为）。
  2. 键盘上方会有浏览器自带的「完成」条（ActionBar .keyboardDismissal），位置是否正常。
  3. `formhelper.autozoom`、`browser.ui.zoom.force-user-scalable` 是 Android 前端的 pref，iOS 引擎是否认。
  4. 横屏时页面左右会伸到刘海侧（上游原有行为）。
