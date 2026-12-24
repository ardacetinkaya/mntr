# mntr

A small menu bar monitor for Apple silicon Macs running macOS 14 Sonoma or later. Click the waveform to see how your Mac is doing.

<p align="center">
  <img src="docs/images/mntr-dashboard.png" width="340" alt="mntr menu bar panel showing CPU, memory and network graphs, storage, GPU usage, CPU temperature, uptime and the top apps by CPU usage">
</p>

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

## Make a disk image

On an Apple silicon Mac with Xcode selected, run `./scripts/build-dmg.sh` from the project folder. It builds the Release app and writes a DMG and SHA-256 checksum to `dist/`. To set a version for the package and app, run `./scripts/build-dmg.sh 1.0.0`.

Open the DMG, drag **mntr** onto **Applications**, eject the image and launch mntr from Applications. These builds use ad hoc signing. Gatekeeper may block downloaded copies. For wider distribution, use [Developer ID signing and Apple notarization](https://developer.apple.com/macos/distribution/).

### GitHub releases

In **Actions → Build and release DMG → Run workflow**, select a branch and choose one of these options.

- **Test a build.** Leave the release tag blank. Download the artifact from the completed run.
- **Publish an existing tag.** Enter a tag such as `v1.0.1` that has no release yet. The [workflow](.github/workflows/release.yml) checks out the tagged code, runs tests and publishes the DMG and checksum. Running directly on a tag also publishes it.

Pushing a new version tag publishes automatically. Tag a commit that includes the workflow and packaging script. Choose a new version for each release.

```sh
git tag v1.0.0
git push origin v1.0.0
```

A tag like `v1.0.0` runs the tests, builds the image and attaches `mntr-1.0.0-arm64.dmg` and its checksum to a GitHub Release. Ordinary branch pushes do not publish anything.

## Reading the numbers

CPU usage covers the whole Mac. For individual apps, 100% means one core. Top apps compares the main processes of visible applications. Uptime includes sleep.

Network totals start at launch and count observed transfers on active Wi-Fi and Ethernet interfaces. The first rate needs two samples. Storage uses the space macOS reports available for important files, which can include reclaimable space.

**Unavailable** means mntr could not get a reliable sample. CPU temperature currently supports the M4 Mac mini (`Mac16,10`) and shows the highest available performance-core reading. GPU usage depends on the driver.

## Contributing

Start with [the sampler](mntr/Monitoring/Sampler.swift) to follow a reading into [the dashboard](mntr/Views/Dashboard.swift). The [measurement notes](Measurements.md) explain the calculations, sensor limits and checks. Tests live in [Tests](Tests).

If a reading looks off, please include your Mac model, macOS version and what you compared it with.

## License

mntr is available under the [MIT License](LICENSE).
