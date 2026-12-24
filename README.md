# mntr

A small menu bar monitor for Apple silicon Macs running macOS 14 Sonoma or later. Click the waveform to see how your Mac is doing.

- **Click** to see CPU, memory, network, storage, GPU, temperature and uptime. The graphs cover the last minute.
- **Expand** Memory, Network or Storage for more detail. Switch Top apps between CPU and memory.
- **Right-click** for Settings or Quit. Settings lets you choose what appears, change the refresh interval and units, and turn on Launch at Login or notifications.

By default, mntr samples every two seconds. History stays in memory. Launch at Login and alerts start off.

## Run locally

Open `mntr.xcodeproj` in Xcode 16 or newer. Choose **mntr → My Mac** and press **⌘R**. Look for the waveform in the menu bar. There’s no Dock icon.

To keep the app, use **Product → Show Build Folder in Finder** and copy the built app to Applications before enabling Launch at Login. If macOS requests approval, check Login Items in System Settings.

To build and test from Terminal with Xcode selected, run these commands from the project folder.

```sh
xcodebuild -project mntr.xcodeproj -scheme mntr -configuration Debug -destination 'platform=macOS,arch=arm64' test
xcodebuild -project mntr.xcodeproj -scheme mntr -configuration Release -derivedDataPath .build build
open .build/Build/Products/Release/mntr.app
```

## Reading the numbers

CPU usage covers the whole Mac. For individual apps, 100% means one core. Top apps compares the main processes of visible applications. Uptime includes sleep.

Network totals start at launch and count observed transfers on active Wi-Fi and Ethernet interfaces. The first rate needs two samples. Storage uses the space macOS reports available for important files, which can include reclaimable space.

**Unavailable** means mntr could not get a reliable sample. CPU temperature currently supports the M4 Mac mini (`Mac16,10`) and shows the highest available performance-core reading. GPU usage depends on the driver.

## Contributing

Start with [the sampler](mntr/Monitoring/Sampler.swift) to follow a reading into [the dashboard](mntr/Views/Dashboard.swift). The [measurement notes](Measurements.md) explain the calculations, sensor limits and checks. Tests live in [Tests](Tests).

If a reading looks off, please include your Mac model, macOS version and what you compared it with.

## License

mntr is available under the [MIT License](LICENSE).
