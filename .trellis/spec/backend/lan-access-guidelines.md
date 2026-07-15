# LAN Access Address Guidelines

> LAN access must remain usable when the router changes the Mac's DHCP-assigned IPv4 address.

---

## Scenario: Stable LAN Web Address

### 1. Scope / Trigger

- Trigger: changing LAN URL discovery, LAN status text, the settings-page URL fields or QR code, the listener port, or local-network diagnostics.
- Owners: `LANAccessSettingsStore` resolves and publishes access URLs; `LANWebServer` owns the listener; `SettingsView` presents the URLs and QR code.
- Goal: keep the recommended browser origin stable across ordinary DHCP lease and Wi-Fi reconnect changes without claiming that a numeric IPv4 address is permanent.

### 2. Signatures

- `LANAccessSettingsStore.currentAccessURL: URL?`
- `LANAccessSettingsStore.currentIPv4AccessURL: URL?`
- `LANAccessSettingsStore.makeAccessURL() -> URL?`
- `LANAccessSettingsStore.updateCurrentAccessURL()`
- `LANAccessSettingsStore.refreshStatus(serverPort: Int? = nil)`
- `SCDynamicStoreCopyLocalHostName(nil)` supplies the macOS Bonjour LocalHostName.

### 3. Contracts

- The recommended URL uses `http://<LocalHostName>.local:<effectivePort>` when macOS provides a Bonjour LocalHostName.
- Obtain the LocalHostName from SystemConfiguration, not `Host.current().localizedName`; the localized computer display name can contain spaces or punctuation and is not the Bonjour host label.
- Preserve an IPv4 URL as a secondary compatibility route. It may change whenever DHCP assigns a new address and must never be described as fixed.
- If no valid Bonjour host is available, `currentAccessURL` may fall back to the current IPv4 URL; the UI must label it as a current IP rather than a stable address.
- The QR code uses `currentAccessURL`; the settings page labels the IPv4 URL as a backup.
- The listener continues binding the configured port on available interfaces. Resolving a different presentation URL must not create a second listener or a second port setting.
- Direct use of the Mac's existing `.local` hostname does not require advertising a custom `NWListener.Service`. Add Bonjour service declarations only if service discovery is implemented separately.
- Browser session cookies are host-only. Moving from an IP origin to the `.local` origin requires the user to enter the LAN password once on the new origin.

### 4. Validation & Error Matrix

- LAN disabled -> clear both published URLs and show the disabled status.
- Valid LocalHostName and IPv4 -> publish `.local` as recommended and IPv4 as backup.
- Valid LocalHostName but no IPv4 -> publish `.local`; omit the backup.
- Missing LocalHostName with valid IPv4 -> use IPv4 as `currentAccessURL` and as the backup.
- IPv4 is serving as `currentAccessURL` -> show the DHCP warning instead of the stable-address guidance.
- Process hostname is an unrelated FQDN -> do not append `.local`; fall back to IPv4.
- DHCP address changes -> `.local` URL remains the same; refreshing address state updates only the IPv4 backup.
- Router blocks multicast DNS or isolates Wi-Fi clients -> advise the IPv4 backup and router DHCP address reservation; do not silently replace the stable URL contract.
- LocalHostName changes or a Bonjour naming conflict occurs -> the recommended URL may change; describe it as stable, not guaranteed permanent.

### 5. Good/Base/Bad Cases

- Good: the Mac changes from `192.168.31.113` to `192.168.31.114`; an iPhone bookmark to `http://mac-name.local:38765` still reaches the same listener.
- Base: `.local` resolves on the same Wi-Fi, the first visit requests the password, and later visits reuse the host-specific session cookie.
- Bad: the QR code contains `http://192.168.31.113:38765` as the only route and becomes stale after DHCP renewal.
- Bad: code turns a process hostname such as `mac.corp.example` into `mac.corp.example.local`.

### 6. Tests Required

- Run `swift build` after LAN store, server, or settings UI changes.
- Manually verify on a same-LAN phone that the `.local` URL and QR code open the service and that the IPv4 backup also works.
- When a Swift Package test target is introduced, inject hostname and IPv4 providers and assert: `.local` preference, IPv4 fallback, disabled-state clearing, effective-port propagation, trailing-dot normalization, and an IPv4 change that leaves the recommended URL unchanged.
- Verify the first `.local` visit after using the old IP origin requests the password once and then retains its own session.

### 7. Wrong vs Correct

#### Wrong

```swift
let host = primaryIPv4Address() ?? Host.current().localizedName
currentAccessURL = makeURL(host: host, port: port)
```

This makes a temporary DHCP lease the primary browser identity and may use a display name that is not a valid Bonjour label.

#### Correct

```swift
let ipv4Address = primaryIPv4Address()
currentIPv4AccessURL = ipv4Address.flatMap { makeURL(host: $0, port: port) }
let bonjourURL = localHostName().flatMap { makeURL(host: $0, port: port) }
currentAccessURL = bonjourURL ?? currentIPv4AccessURL
```

The recommended origin survives normal IPv4 changes while retaining a visible compatibility route.
