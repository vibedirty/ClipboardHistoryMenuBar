# iPhone 快捷指令方案：图片一键复制

## 背景

当前 LAN 访问走 HTTP 明文，`navigator.clipboard.write([ClipboardItem])` 受 secure context 限制，无法一键把图片写入 iPhone 剪贴板。PWA 无法绕过此限制（secure context 判定与是否 PWA 无关）。

**目标**：在不引入 HTTPS / 证书 / mobileconfig 的前提下，通过 iOS Shortcuts URL Scheme 实现网页端一键复制图片到 iPhone 剪贴板。

## 方案概览

网页点击"复制图片" → 跳转 `shortcuts://run-shortcut?name=...&input=text&text=<图片URL>` → Shortcuts 接管 → 下载图片 → 写入剪贴板。全程无 HTTPS、无证书。

### 快捷指令本体（用户端一次性安装）

两步动作：

1. **Get Contents of URL**（输入：`Shortcut Input`）
2. **Copy to Clipboard**（输入：上一步结果）

发布到 iCloud 拿到 `https://www.icloud.com/shortcuts/<id>` 分享链接，填到 Mac 端代码里作为固定引导入口。

### 认证问题与解法

Shortcuts 的 `Get Contents of URL` 不会携带 Safari 的 Cookie，现有 `/api/images/xxx.png` 的 `lan_session` Cookie 鉴权会 401。

采用**签名 token URL**（方案 A）：

- 网页渲染时，图片 URL 改为 `/api/images/xxx.png?sig=<hmac>&exp=<unix秒>`
- 服务端鉴权顺序：先查 Cookie（浏览器走这条），Cookie 无效再校验 `sig`（Shortcut 走这条）
- HMAC 密钥复用现有 `sessionSecret`，有效期 5 分钟，防盗链

## 实施步骤

### 1. `LANAccessSettingsStore.swift`（约 20 行）

- 新增 `func makeImageToken(fileName: String, ttlSeconds: Int = 300) -> (sig: String, exp: Int)`
  - 用 `HMAC<SHA256>` 对 `"\(fileName):\(exp)"` 签名，密钥为 `sessionSecret`
  - 返回 hex 格式签名 + 过期时间戳
- 新增 `func verifyImageToken(fileName: String, sig: String, exp: Int) -> Bool`
  - 检查 `exp > now`
  - 重算 HMAC 并常量时间比较

### 2. `LANWebServer.swift`（约 10 行）

在 `GET /api/images/...` 分支中：

- 如果 Cookie 鉴权通过 → 现有流程
- 否则从 query string 解析 `sig` / `exp`，调用 `verifyImageToken`
- 都失败返回 404（不暴露 401 细节）
- 需要新增工具函数 `parseQueryString(_ target: String) -> [String: String]` 放到 `HTTPParser.swift`

### 3. `LANWebPages.swift`（约 15 行）

- 后端渲染 `WebHistoryItemPayload` 时，`imageURL` 字段改为带签名版本：`/api/images/xxx.png?sig=...&exp=...`
  - 需要在 `WebHistoryItemPayload.init` 签名中注入一个生成 token 的闭包，或者改为在 `LANWebServer.makeResponse` 里组装 payload 时生成
- 前端 `copyImage(item)` 函数改造：
  - 检测 iOS（`/iPhone|iPad|iPod/.test(navigator.userAgent)`）
  - iOS 路径：`window.location = "shortcuts://run-shortcut?name=" + encodeURIComponent(SHORTCUT_NAME) + "&input=text&text=" + encodeURIComponent(fullImageURL)`
  - 非 iOS 保持现有 `navigator.clipboard` + `legacyCopyText` 回退
- 快捷指令名称定义为常量，建议 `"ClipboardHistory-CopyImage"`（避免中文 URL 编码问题）

### 4. `SettingsView.swift`（约 40 行）

新增"iPhone 快捷指令"分区：

- 说明文案：为什么需要（HTTP 下浏览器无法直接复制图片）+ 装了之后能做什么
- iCloud 分享链接按钮（点击用 `NSWorkspace.shared.open` 打开，或展示二维码供 iPhone 扫码）
- 快捷指令名称提示（让用户知道添加时不要改名，否则 URL Scheme 匹配不到）
- 二维码复用现有 `LANAccessSettingsStore` 的二维码生成逻辑

### 5. iCloud 发布（一次性手工操作）

- 在一台 iPhone 上用 Shortcuts 手工创建这个两步快捷指令
- 命名为 `ClipboardHistory-CopyImage`（与代码常量对齐）
- 点击分享 → 拷贝 iCloud 链接
- 把链接填进 `SettingsView.swift` 作为常量

## 风险与边界

- **快捷指令名称被用户改过**：URL Scheme 按名称匹配，用户改名后失效。设置页文案要明确"请勿修改名称"。
- **Shortcuts 未安装**：极少见（iOS 13+ 预装）。点击 URL Scheme 如果 App 不存在，Safari 会提示，体验可接受。
- **切换 App 闪屏**：`shortcuts://` 会跳出 Safari 进入 Shortcuts，再跳回。可选用 `shortcuts://x-callback-url/run-shortcut?...&x-success=<原页面URL>` 显式返回，体验更顺。
- **Token 泄露**：5 分钟内有效，LAN 环境影响可控。如需更严格，可把 token 绑定到具体 session（即只对生成它的 session 有效）。

## 非目标

- 不解决 HTTP 明文传输本身的安全问题（口令、文本内容仍明文）
- 不覆盖文本复制（现有 `document.execCommand('copy')` 路径在 HTTP 下已可用）
- 不改动 Android / 其他平台的行为

## 总工作量

约 85 行 Swift + 15 行 JS + 1 次 iCloud 发布。
