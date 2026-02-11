# ShadowClient

A Shadowrocket-like iOS proxy client built with SwiftUI + sing-box.

## Features

- **Multi-protocol support**: Shadowsocks, VMess, VLESS, Trojan, Hysteria2
- **Server management**: Manual input, share link import, QR code scanning
- **Subscription management**: Import and auto-update subscription URLs
- **Routing rules**: Global proxy, rule-based, and direct connection modes
- **DNS settings**: Custom remote/local DNS with DoH/DoT support
- **On-demand connection**: Auto-connect on Wi-Fi / Cellular
- **Latency testing**: TCP Ping speed test
- **Traffic statistics**: Real-time speed and cumulative traffic
- **Dark mode**: Full support

## Tech Stack

| Technology | Description |
|------------|-------------|
| SwiftUI | User interface (iOS 17+) |
| SwiftData | Data persistence |
| NetworkExtension | VPN tunnel (NEPacketTunnelProvider) |
| sing-box (libbox) | Proxy core engine |
| App Groups | Data sharing between App and Extension |

## Project Structure

```
├── ShadowClient/           # Main App Target
│   ├── Models/             # SwiftData models
│   ├── Views/              # SwiftUI views
│   ├── ViewModels/         # Business logic layer
│   └── Services/           # Config generation, link parsing, etc.
├── PacketTunnel/           # Network Extension Target
│   ├── PacketTunnelProvider.swift   # NEPacketTunnelProvider
│   ├── TunnelManager.swift         # sing-box service management
│   └── SingBoxPlatform.swift       # Platform interface implementation
├── Shared/                 # Shared code between App and Extension
├── Frameworks/             # Libbox.xcframework
└── Scripts/                # Build scripts
```

## Prerequisites

1. **Apple Developer Account** (paid) with Network Extension capability enabled
2. **Xcode 16+** (with iOS 17+ SDK)
3. **Go 1.23+** (for building sing-box)
4. **gomobile** (for building xcframework)
5. **xcodegen** (`brew install xcodegen`)

## Build Instructions

### 1. Build Libbox.xcframework

```bash
# Install Go (if not installed)
brew install go

# Install gomobile
go install golang.org/x/mobile/cmd/gomobile@latest
go install golang.org/x/mobile/cmd/gobind@latest

# Run the build script
./Scripts/build-libbox.sh
```

### 2. Generate Xcode Project

```bash
# Install xcodegen
brew install xcodegen

# Generate the project
xcodegen generate
```

### 3. Configure Signing

1. Open `ShadowClient.xcodeproj`
2. Set `DEVELOPMENT_TEAM` in `project.yml`
3. Configure Bundle ID and signing for both targets
4. Ensure App Groups and Network Extension capabilities are enabled in the Apple Developer Portal

### 4. Build and Run

- Select a physical device in Xcode (Simulator does not support NetworkExtension)
- Build and Run

## Supported Link Formats

| Protocol | Format |
|----------|--------|
| Shadowsocks | `ss://method:password@host:port#name` |
| VMess | `vmess://base64(json)` |
| VLESS | `vless://uuid@host:port?params#name` |
| Trojan | `trojan://password@host:port?params#name` |
| Hysteria2 | `hy2://password@host:port?params#name` |

## Routing Rules

Default rule-based mode:
- China domains/IPs go direct (GeoSite/GeoIP: cn)
- LAN addresses go direct (GeoIP: private)
- Ad domains are blocked (GeoSite: category-ads-all)
- All other traffic goes through the proxy

## Notes

- VPN configuration permission is required on first launch
- A physical device is required for testing (iOS Simulator does not support Network Extension)
- Network Extension capability must be requested in the Apple Developer Portal
- GeoIP/GeoSite databases must be downloaded separately and placed in `Resources/GeoData/`

## License

MIT
