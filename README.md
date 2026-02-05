# DNSFlip 🔄

A lightweight macOS menu bar app for instantly switching DNS servers.

![macOS 13+](https://img.shields.io/badge/macOS-13%2B-blue)
![Swift 5.9](https://img.shields.io/badge/Swift-5.9-orange)
![License MIT](https://img.shields.io/badge/license-MIT-green)

## Features

- **Menu Bar Display** — Shows your current DNS right in the menu bar
- **One-Click Switching** — Change DNS servers instantly
- **Preset Profiles:**
  - Cloudflare (1.1.1.1, 1.0.0.1)
  - Google (8.8.8.8, 8.8.4.4)
  - Quad9 (9.9.9.9, 149.112.112.112)
  - OpenDNS (208.67.222.222, 208.67.220.220)
  - System Default (DHCP)
- **Custom Profiles** — Add your own DNS servers
- **Speed Test** — Measure latency to each DNS provider
- **Persistence** — Remembers your last selection

## Screenshots

*Coming soon*

## Installation

### Download
1. Go to [Releases](https://github.com/isIbra/DNSFlip/releases)
2. Download `DNSFlip-macos.zip`
3. Extract and move `DNSFlip.app` to `/Applications`
4. Launch DNSFlip

### Build from Source
```bash
git clone https://github.com/isIbra/DNSFlip.git
cd DNSFlip
swift build -c release
```

## Usage

1. Click the DNSFlip icon in your menu bar
2. Select a DNS profile to switch instantly
3. Use "Speed Test" to find the fastest DNS for your location
4. Add custom DNS servers via "Add Custom DNS"

## Requirements

- macOS 13.0 (Ventura) or later
- Network access to change DNS settings

## How It Works

DNSFlip uses macOS system utilities:
- `networksetup` to change DNS servers
- `scutil --dns` to read current DNS configuration
- `dig` for latency testing

Changing DNS may require administrator privileges depending on your system configuration.

## Privacy

DNSFlip:
- Does NOT collect any data
- Does NOT phone home
- Settings stored locally in UserDefaults
- Open source — audit the code yourself

## License

MIT License — see [LICENSE](LICENSE)

## Contributing

Contributions welcome! Please open an issue or PR.

## Credits

Built with ❤️ using SwiftUI
