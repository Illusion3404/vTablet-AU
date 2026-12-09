# Revival milestones

## Recovery audit

Starting point: a46e1fc on revival, 71 commits. Earlier commit 8d5b4ef removed platform support. d30be86 introduced the binary protocol. 72162d5 fixed pen release. The latest upstream work updated Flutter dependencies and CI.

| Component | Finding | Recovery |
| --- | --- | --- |
| Client | Android FlutterActivity and a web build share Dart pointer events, fullscreen, wake lock and active-area settings. The manifest supports network use. Touch was disabled by default. | Preserve both entry points. Enable touch for new installs. Align the Dart constraint with the lockfile and pin Flutter for baseline tests. |
| Transport | Discovery over HTTP, ordered absolute reports over WebSocket. Temporary lists per axis, periodic timer leak, optimistic connected state, overlapping screen selection and per-axis server logging. | One owned 48-byte frame per event, client timer cleanup, signed RTT echo, single controller and bounded message decoding. |
| Linux | Windows-only go-vdigi, cmd.exe, ADB embedding, tray and COFF resource precluded a normal Linux receiver build. | Isolate Windows files. Add a headless Linux receiver using the kernel uinput ABI. Pen and absolute pointer are exclusive selectable modes. |
| Distribution | Windows cross-build and Android/web manual workflows, obsolete artifact actions and no tests. Windows bundles upstream ADB binaries. | Introduce PR baseline tests and artifacts. Preserve license and upstream name in Go imports. Review Windows dependency provenance before release. |

## Verification ledger

- Linux Go race tests pass. On the host AMD A10-5750M, Go 1.25.5 decoded the test report in 120.3 ns/op, 0 B/op, 0 allocations/op. The benchmark excludes sockets, kernel writes, rendering and the phone.
- The user's osu.AppImage identifies itself as 2026.1117.0-lazer and contains OpenTabletDriver assemblies. Startup from the extracted image with an isolated profile initialized SDL3 Wayland and OpenGL on AMD ARUBA. No input was verified by the startup test.
- The owner installed the Android APK and confirmed cursor movement and osu! gameplay on Arch Linux with KDE Wayland. They reported both modes in use. The active receiver mode was not independently identified. A finger outside the configured active area holds the cursor at a display edge. The owner confirms that this edge hold matches the desired drawing tablet behavior.

## Upcoming milestones and release gates

1. Preserve edge clamping and verify cursor recovery when input returns to the active area. Record monitor dimensions and scale, mapping expectations and pen versus pointer behavior. Record Android version, lazer version and input-rate readings. Check wake lock, rotation, cancellation, cable disconnection and recovery. Compare native MotionEvent history to Flutter callbacks before introducing another Android implementation.
2. Verify uinput pen and pointer modes in KDE Wayland, XWayland and X11. Measure full window and monitor mapping at fractional scales. Test native lazer, Flatpak and Wine stable separately. Document whether the focused game consumes compositor tablet or pointer events. Check GNOME and Hyprland, then other distributions and OpenRC.
3. Measure age, tails of jitter, RSS, CPU and loss on the host. Investigate timestamped UDP and rate caps at 125/250/500/1000 Hz. Preserve contact transitions and single-controller ownership. Default to immediate input without smoothing.
4. Add authenticated pairing, QR/discovery and measured reconnect behavior. Validate iOS Safari on a supported secure origin and build Android install/update coverage.
5. Replace the receiver CLI workflow with a lightweight Linux desktop window for connection status, active area, screen mapping, live input and diagnostics. The Flutter Linux scaffold currently exists but still presents the generic mobile app. Add profile import/export and a tray where supported.
6. Verify reproducible builds, AppImage and PKGBUILD on clean systems, Windows smoke tests, signed release artifacts and AUR packaging. Require documented gameplay results before a stable tag.

### Transport and client checkpoint

Added a receive-only measurement mode for physical-phone testing before granting uinput access. Loopback WebSocket integration exercises exclusivity, binary reporting, ping echo, malformed messages and reconnection. A Linux pipe test checks the production evdev event writer. Flutter's encoder fixture passes. The Windows amd64 receiver cross-compiles. Android's activity now counts delivered motion sample times independently of WebSocket submission. The client retries a dropped socket with bounded backoff and owns one contact at a time. Actual phone results remain pending.

### Local packaging and timing evidence

- The receiver checkpoint 34efd5e builds on Arch with Go 1.25.5, and cross-compiles for Windows amd64 and 386. The local Arch package passed makepkg's check phase with the project-local toolchain and dependency database checks skipped. The x86-64 receiver AppImage ran its help entry point via extraction. Cross-distro execution, byte-for-byte reproducibility and Windows runtime checks remain open.
- The same lazer build initialized the SDL x11 renderer in the host Wayland session (XWayland). A native X11 login and input tests remain open.
- A synthetic Dart-to-Go loopback run on the A10 during other builds generated 123.0, 240.9, 421.5 and 768.0 reports/s at target rates of 125, 250, 500 and 1000. Receiver RSS immediately afterward was 11,668 KiB. Each target ran for two seconds. These numbers include host scheduling and Dart timers. They give no phone sampling or end-to-end gameplay measurement.
- Flutter 3.27.1 built the web client and compiled an ARM64 Android AOT payload. Gradle produced the Android test APK. apksigner verified v1 and v2 signatures with the local Android debug certificate. aapt identified xyz.teages.vtablet 3.0.0 (24), minimum API 21 and target API 35.

The final Flutter static analysis pass reported no issues. Two builds of the native Linux receiver on this host with identical sources, compiler and flags produced SHA-256 `d10e58f85b4c4adb0f9c3a1df9af6f714431cd5701dc9d473c23798aa7057c31`. Independent clean-environment reproduction remains to be tested.

Headless Firefox opened the final self-hosted web release and established a WebSocket session with the Go measurement receiver on loopback. Final Flutter tests passed (2/2). Safari/iOS testing and quantitative gameplay measurements remain open.


### Linux receiver window

Added an optional GTK 3 desktop window with receiver start/stop, exclusive mode selection, listen address, logical dimensions, connection state, received reports/s and a sampled position preview. The GUI smoke test ran on the development desktop with a separate measurement receiver and the Dart input probe. It verified connect, live coordinates, disconnect and stop. The physical gameplay result above predates the GUI. Desktop editing of the phone active area, profile exchange, tray integration and Windows runtime testing remain open.
