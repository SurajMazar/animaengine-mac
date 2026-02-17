# Anima Engine

A professional-grade desktop customization app for macOS that displays animated pets and transparent stickers. Features two modes: **Floating Pet** (draggable window above all apps) and **Desktop Mode** (full-screen behind icons). Built with SwiftUI, AVFoundation, and Metal.

![macOS](https://img.shields.io/badge/macOS-15.0+-blue)
![Swift](https://img.shields.io/badge/Swift-6.1-orange)
![License](https://img.shields.io/badge/license-MIT-green)

## Dual Window Modes

### Floating Pet Mode (Default)
- **Draggable**: Click and drag the pet anywhere on screen
- **Resizable**: Drag corners/edges or use Settings sliders (100-1200px)
- **Always on Top**: Floats above all applications at `.floating` level
- **Persistent**: Remembers position and size across launches
- **Single Window**: One pet window that follows you

### Desktop Mode
- **Full-Screen Background**: Fills entire screen behind desktop icons
- **Multi-Display**: One window per connected display
- **Below Icons**: Windows at `kCGDesktopWindowLevel + 1`
- **Click-Through**: Optional mouse event pass-through to Finder

Toggle between modes from the menu bar or Settings.

## Features

### Core Functionality
- **High-Performance Video Playback**: 
  - HEVC with Alpha: 0-2% CPU (hardware decoded)
  - ProRes 4444: 3-8% CPU
  - Metal Shaders: 5-15% GPU
- **Battery Optimization**: Auto-pause when fullscreen apps are active or Low Power Mode is enabled
- **Click-Through Mode**: Toggle between interactive and pass-through mouse events
- **Menu Bar Interface**: Clean SwiftUI menu bar app with no Dock icon

### Rendering Engines
1. **AVFoundation Renderer** - Hardware-accelerated video playback with alpha channel support
2. **Metal Renderer** - GPU-based procedural animations with custom shaders

### Built-in Default Animation
On first launch, automatically generates a "Cosmic Particles" animation - animated glowing orbs with connecting lines, rendered to ProRes 4444.

## Supported Video Formats

### File Extensions
- `.mov` (QuickTime Movie)
- `.mp4` (MPEG-4 Video)
- `.m4v` (iTunes Video)

### Recommended Codecs
- **HEVC with Alpha**: Best performance, smallest file size with transparency
- **ProRes 4444**: Professional quality with full alpha channel support
- **Standard Video**: Any codec (no transparency)

## Installation

### Requirements
- macOS 15.0 (Sequoia) or later
- Swift 6.1+
- Command Line Tools for Xcode

### Building from Source

```bash
cd AnimaEngine

# Build release binary
swift build -c release

# Build .app bundle
bash build-app.sh release

# Launch the app
open .build/AnimaEngine.app
```

### Running Tests

```bash
# Run all tests (101 tests)
swift test

# Run with verbose output
swift test --verbose
```

## Usage

### Using Pet Mode

1. **Launch the app** - defaults to Floating Pet mode
2. **Find the sparkles icon** in your menu bar (top right)
3. **Drag the pet** - click and drag the animation window anywhere
4. **Resize the pet**:
   - Drag window corners/edges (like normal windows)
   - Or use **Preferences > Pet Mode** sliders for precise control
5. **Center pet**: Click "Center" button in menu or Preferences
6. **Toggle modes**: Use menu bar button to switch between Floating Pet and Desktop modes

### Adding Custom Animations

1. **Place video files in:**
   ```
   ~/Library/Application Support/AnimaEngine/Animations/
   ```

2. **Optional metadata** (create `<filename>.json`):
   ```json
   {
     "name": "My Animation",
     "author": "Your Name",
     "format": "hevc_alpha",
     "duration": 5.0,
     "thumbnail": "thumb.png"
   }
   ```

3. **Refresh library** from the menu bar

### Creating Transparent Videos with FFmpeg

```bash
# HEVC with alpha (recommended)
ffmpeg -i input.mov \
  -c:v hevc_videotoolbox \
  -alpha_quality 0.75 \
  -tag:v hvc1 \
  output_alpha.mov

# ProRes 4444 with alpha
ffmpeg -i input.mov \
  -c:v prores_ks \
  -profile:v 4444 \
  -pix_fmt yuva444p10le \
  output_prores.mov
```

### Menu Bar Controls

- **Change Animation**: Select from your animation library
- **Click-Through**: Toggle mouse event pass-through
- **Battery Optimization**: Auto-pause rendering to save power
- **Preferences**: Configure quality, launch at login, etc.
- **Use Metal Shader Demo**: Switch to GPU-rendered procedural animation

## Architecture

### Project Structure
```
AnimaEngine/
├── Sources/AnimaEngine/
│   ├── App/
│   │   └── AnimaEngineApp.swift          # Main app entry
│   ├── Core/
│   │   ├── WindowManagement/
│   │   │   ├── DesktopWindow.swift       # Custom borderless window
│   │   │   ├── DesktopWindowManager.swift # Multi-display manager
│   │   │   └── WindowConfiguration.swift  # Window level constants
│   │   ├── Rendering/
│   │   │   ├── RenderEngine.swift        # Protocol
│   │   │   ├── AVFoundationRenderer.swift # Video playback
│   │   │   ├── MetalRenderer.swift       # GPU shaders
│   │   │   └── VideoPlayerView.swift     # SwiftUI bridge
│   │   └── System/
│   │       ├── SystemMonitor.swift       # Power/fullscreen detection
│   │       └── PermissionsManager.swift  # Screen recording access
│   ├── Features/
│   │   ├── MenuBar/
│   │   │   ├── MenuBarView.swift         # Menu UI
│   │   │   └── SettingsView.swift        # Preferences
│   │   └── Animations/
│   │       ├── AnimationLibrary.swift    # Asset manager
│   │       ├── AnimationMetadata.swift   # Models
│   │       └── DefaultAnimationGenerator.swift # Built-in animation
│   └── Resources/
│       └── Info.plist
└── Tests/AnimaEngineTests/
    ├── UnitTests/
    ├── IntegrationTests/
    └── PerformanceTests/
```

### Key Technical Details

**Window Configuration:**
- Level: `kCGDesktopWindowLevel + 1`
- Style: Borderless, transparent, no shadow
- Behavior: `.canJoinAllSpaces`, `.stationary`, `.ignoresCycle`

**Battery Optimization:**
- Monitors: Fullscreen apps, Low Power Mode, display sleep
- Actions: Auto-pause/resume rendering
- Detection: Uses `NSWorkspace` and `CGWindowList` APIs

**Rendering Pipeline:**
- AVFoundation: Hardware-decoded HEVC/ProRes with alpha
- Metal: Custom shaders with `MTKView` and `CAMetalLayer`
- Looping: Seamless via `AVPlayerItemDidPlayToEndTime` notifications

## Testing

Comprehensive test suite with 101 tests:

- **Unit Tests** (60+): Core components, renderers, animation library
- **Integration Tests** (15+): Window lifecycle, battery optimization
- **UI Tests** (10+): Menu bar interactions, settings
- **Performance Tests** (5): CPU/GPU usage, memory consumption

All tests pass on macOS 15.0+ with Swift Testing framework.

## Performance Benchmarks

| Metric | HEVC Alpha | ProRes 4444 | Metal Shader |
|--------|------------|-------------|--------------|
| CPU Usage | 0-2% | 3-8% | 5-15% |
| GPU Usage | < 5% | < 10% | 10-30% |
| Memory | < 100MB | < 150MB | < 120MB |
| Battery Impact | Minimal | Low | Moderate |

## Known Limitations

- Requires Screen Recording permission for fullscreen app detection
- Cannot use App Sandbox due to window level manipulation
- LSUIElement apps don't appear in Cmd+Tab switcher (by design)
- Window appears above wallpaper but below icons (intended behavior)

## Deployment

### Code Signing
```bash
codesign --sign "Developer ID Application: Your Name" AnimaEngine.app
```

### Notarization
```bash
xcrun notarytool submit AnimaEngine.zip \
  --apple-id your@email.com \
  --team-id TEAMID \
  --password app-specific-password
```

### Distribution
- No sandbox required (uses public APIs)
- No entitlements needed
- Notarization recommended for public distribution

## Future Enhancements

- Physics engine integration for reactive stickers
- Custom shader marketplace
- Network sync across devices
- Accessibility improvements
- Support for animated GIFs and WebP

## License

MIT License - See LICENSE file for details

## Credits

Built with:
- Swift 6.1
- SwiftUI
- AVFoundation
- Metal / MetalKit
- ServiceManagement (Launch at Login)

## Contributing

Contributions welcome! Please ensure:
- All tests pass: `swift test`
- Code follows Swift conventions
- Performance benchmarks are maintained

---

**Anima Engine** - Desktop animations that blend seamlessly with macOS.
