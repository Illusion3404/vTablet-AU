# vTablet-AU

Use a phone or tablet as an absolute input device. This fork preserves the Flutter Android app, Flutter web client and Windows receiver from [Teages/vTablet](https://github.com/Teages/vTablet). The experimental Linux receiver creates a virtual evdev pen through uinput. See [ROADMAP.md](ROADMAP.md) for actual test coverage.

## Linux receiver window

From the checkout, run `./desktop/vtablet-control`. It uses GTK 3 and PyGObject (Arch packages `gtk3` and `python-gobject`). It launches the receiver at `dist/vtablet-au` or an installed `vtablet-au` on PATH. Build the current receiver from source with `(cd server && GOAMD64=v1 go build -trimpath -o ../dist/vtablet-au .)` after creating the dist directory.

Stop any terminal receiver that already uses port 23052. Select **Tablet pen**, **Absolute pointer** or **Measure only**, then click **Start receiver**. Use the existing USB forwarding and connect from the Android app. The dot shows the latest received position and the counter shows received reports per second. Width and height set the aspect ratio advertised to the phone at connection time. Set the active rectangle on the phone and choose the physical output in KDE tablet settings. Holding at the display edge when a finger leaves the rectangle is expected.

## Linux and Android test setup

Build with Go 1.24 or newer, GCC and Linux userspace kernel headers. The receiver has no display, GPU or service-manager dependency.

```sh
cd server
go test -race ./...
GOAMD64=v1 go build -trimpath -buildvcs=false -o ../vtablet-au .
cd ..
./vtablet-au -diagnose
```

If the last command reports permission denied, an administrator can temporarily grant the chosen user access with `sudo setfacl -m "u:$(id -un):rw" /dev/uinput`. Undo the temporary grant with `sudo setfacl -x "u:$(id -un)" /dev/uinput`. If the node is absent, check whether the host kernel provides uinput. For persistent access, an administrator can create a dedicated `vtablet` group, add trusted users and install the [udev rule](packaging/linux/70-vtablet-uinput.rules) before reloading udev and logging in again. Membership can create other input devices, including keyboards. Run the receiver as your ordinary user.

1. Start `./vtablet-au -width 1920 -height 1080` with your target monitor's logical dimensions. These values set the phone's aspect ratio. Select the output in your desktop tablet settings when available.
2. Connect your Android phone by USB, enable USB debugging and accept the computer on the phone. Run `adb reverse tcp:23052 tcp:23052`. The receiver listens on loopback by default.
3. Install the test APK using `adb install -r dist/vTablet-AU-test.apk`. A signing mismatch requires a matching key or a separate install. Removing an existing installation erases its local settings.
4. Open vTablet, connect to `127.0.0.1:23052` and tap **Start**. Touch is enabled for new profiles. Enable touch manually in existing pen-only profiles. Enable **Ignore click** when using keyboard keys for osu! taps.
5. For Wi-Fi or USB tethering, explicitly bind to the PC's address on that interface with `-addr 192.168.1.10:23052`, substituting its actual address. Enter the same address on the phone. This preview has no authentication or encryption. Anyone on a reachable network can send input. Prefer the loopback USB setup.

### Physical gameplay check

With the phone connected, use `libinput list-devices` to identify **vTablet-AU Pen**. In a desktop session, touch the four corners and centre of the active rectangle. Verify stationary holds, lift and re-touch, diagonals, and a second finger while the first moves. Record the output, desktop scaling, and any clipped or shifted corners.

Launch the official osu! lazer AppImage. For the operating-system pointer path start with the integrated tablet driver and high precision mouse disabled. Repeat the corner test in windowed, borderless and fullscreen, then try a practice map with jumps and streams. Record duplicate taps, held buttons, offsets and pauses. Repeat on Wayland and X11, including fractional scaling and a second display. If the pen path fails, stop the receiver, restart it with `-mode pointer` and reconnect. Each session creates one device. Record that mode separately. A uinput pen exposes evdev events and does not expose a USB HID tablet to OpenTabletDriver.

During 30 seconds of continuous circles, record the displayed reports/s and ping RTT over USB and Wi-Fi. Compare these to receiver-side event timestamps from `evtest` on the virtual device. Lift while disconnecting the cable, verify that the virtual device disappears, reconnect, and check for a stuck click. Estimating physical touch-to-photon latency requires a synchronized external measurement such as high-speed video.

## Client builds

Use Flutter 3.27.1, JDK 17 and the Android SDK. From `client/`, run `flutter pub get`, `flutter test`, and `flutter build apk --release`. The local build uses a development signing key. Its output is `build/app/outputs/flutter-apk/app-release.apk`. Preserve the key to install future updates over the same package.

The same Flutter code also builds with `flutter build web`. The pre-existing browser target remains available for iOS testing. HTTPS pages can encounter mixed-content restrictions connecting to a plain HTTP/WS receiver. Safari connectivity and orientation behavior need device verification.

See the [wire protocol](server/docs/connect.md) and [MIT license](LICENSE).

For a phone-to-receiver timing test without uinput permissions, start the receiver with `-mode measure`. Move continuously for 30 seconds. Its console prints the received report rate and longest observed interval per window. Idle periods affect these readings. This mode leaves the desktop cursor alone.

To serve the browser build on a trusted private network, build with `flutter build web --release --no-web-resources-cdn`. From the repository root, run `./vtablet-au -addr 192.168.1.10:23052 -web-dir client/build/web` using the PC's actual interface address. Open that exact HTTP address on the phone. The receiver checks the browser origin against the configured listener address. Use only the generated web directory for this flag.

The optional Android fullscreen overlay also counts MOVE sample times delivered to the Activity, including Android's historical samples. Compare this value with submitted reports/s and the receiver's measurements. Android may batch or process events before the Activity receives them.

The Arch preview recipe builds the pinned Linux receiver checkpoint. From the repository root run the following with Go and base-devel installed. The package places the optional udev rule under `/usr/share/vtablet-au/`.

```sh
git archive --prefix=vtablet-au/ 34efd5e server LICENSE packaging/linux | gzip -n > packaging/arch/vtablet-au-3.0.0.r72.tar.gz
(cd packaging/arch && makepkg)
```

To reproduce the synthetic timing probe, run `./vtablet-au -mode measure` and, in a second terminal with Flutter's Dart SDK, run `cd client && dart run tool/receiver_probe.dart`. The probe reports its achieved generation rate and one ping per batch at four target rates. Run while idle for a baseline and repeat under game load.

The receiver AppImage build script is `packaging/appimage/build.sh`. It requires GCC with static libc, Go and appimagetool. The resulting CLI accepts the same flags as the receiver binary.
