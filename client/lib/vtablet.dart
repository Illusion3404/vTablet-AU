import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:vtablet/configs.dart';
import 'package:flutter_gen/gen_l10n/localizations.dart';

import 'dart:math' as math;

import 'package:wakelock_plus/wakelock_plus.dart';
import 'package:fullscreen_window/fullscreen_window.dart';

import 'package:vtablet/services/states.dart';
import 'package:vtablet/services/connect.dart';
import 'package:vtablet/components/delay.dart';

class VTabletPage extends StatefulWidget {
  const VTabletPage({super.key});

  @override
  State<VTabletPage> createState() => _VTabletPageState();
}

class _VTabletPageState extends State<VTabletPage> {
  final GlobalKey boxKey = GlobalKey();
  final GlobalKey ariaKey = GlobalKey();

  // Aria settings
  double scale = Configs.ariaScale.get();
  double ratio = Configs.ariaRatio.get();
  double offsetX = Configs.ariaOffsetX.get();
  double offsetY = Configs.ariaOffsetY.get();

  // Input settings
  bool enableMouse = Configs.inputEnableMouse.get();
  bool enableTouch = Configs.inputEnableTouch.get();
  bool enablePen = Configs.inputEnablePen.get();

  // UI settings
  bool pureBackground = false;
  bool showDelay = ConfigManager.getConfig("ui.showDelay", true);

  @override
  void initState() {
    super.initState();
    VTabletWS.state.addListener(connectionChanged);
  }

  void connectionChanged() {
    if (VTabletWS.state.value == WsConnectionState.connected) return;
    activePointer = null;
    if (mounted && ModalRoute.of(context)?.isCurrent == true) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(AppLocalizations.of(context)!.lostConnect)),
      );
      Navigator.pop(context);
    }
  }

  int? activePointer;

  pointerEventHandler(PointerEvent event) {
    final enabled = switch (event.kind) {
      PointerDeviceKind.touch => enableTouch,
      PointerDeviceKind.stylus => enablePen,
      PointerDeviceKind.mouse => enableMouse,
      _ => false,
    };
    if (!enabled) return;
    if (event is PointerDownEvent && activePointer == null) {
      activePointer = event.pointer;
    }
    if (activePointer != event.pointer &&
        !(activePointer == null && event is PointerHoverEvent)) {
      return;
    }
    if (event is PointerUpEvent || event is PointerCancelEvent) {
      activePointer = null;
    }
    // developer.log(
    //     "${event.pressure} : (${event.localPosition.dx}, ${event.localPosition.dy}) ");
    var rawX = event.localPosition.dx;
    var rawY = event.localPosition.dy;
    var rawPressure = event.pressure;
    var rawTilt = event.tilt;
    var rawOrientation = event.orientation;

    var boxWidth = boxKey.currentContext!.size!.width;
    var boxHeight = boxKey.currentContext!.size!.height;
    var ariaWidth = ariaKey.currentContext!.size!.width;
    var ariaHeight = ariaKey.currentContext!.size!.height;

    int screenToDigi(double position, double airaOffsetProporte,
        double ariaSize, double boxSize) {
      double airaOffset = (airaOffsetProporte + 1) * (boxSize - ariaSize) * 0.5;

      return 32767 * (position - airaOffset) ~/ ariaSize;
    }

    int pointerX = screenToDigi(rawX, offsetX, ariaWidth, boxWidth);
    int pointerY = screenToDigi(rawY, offsetY, ariaHeight, boxHeight);
    int pressure = event.down && event is! PointerCancelEvent
        ? (8192 * rawPressure).toInt()
        : 0;

    double tiltX = rawTilt * math.cos(rawOrientation) * 180 / math.pi;
    double tiltY = rawTilt * math.sin(rawOrientation) * 180 / math.pi;

    lastX = pointerX;
    lastY = pointerY;
    VTabletWS.sendDigi(pointerX, pointerY, pressure, tiltX, tiltY);
  }

  int lastX = 0;
  int lastY = 0;
  int lastClickExit = 0;
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: null,
      floatingActionButton: showDelay
          ? Opacity(
              opacity: 0.25,
              child: DelayDialog(
                measureAndroid: true,
                onClick: () {
                  if (DateTime.now().millisecondsSinceEpoch - lastClickExit <
                      1500) {
                    Navigator.pop(context);
                  } else {
                    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                      content:
                          Text(AppLocalizations.of(context)!.clickAgainToExit),
                      duration: const Duration(seconds: 1),
                    ));
                  }
                  lastClickExit = DateTime.now().millisecondsSinceEpoch;
                },
              ),
            )
          : null,
      floatingActionButtonLocation: FloatingActionButtonLocation.miniStartFloat,
      body: Center(
        child: Listener(
          onPointerMove: (event) => pointerEventHandler(event),
          onPointerHover: (event) => pointerEventHandler(event),
          onPointerDown: (event) => pointerEventHandler(event),
          onPointerUp: (event) => pointerEventHandler(event),
          onPointerCancel: (event) => pointerEventHandler(event),
          child: Container(
            key: boxKey,
            color: Colors.black,
            height: double.infinity,
            width: double.infinity,
            child: FractionallySizedBox(
              alignment: Alignment(offsetX, offsetY),
              widthFactor: scale,
              heightFactor: scale,
              child: Container(
                // color: Color.fromARGB(40, 244, 67, 54), // Debug
                alignment: Alignment(offsetX, offsetY),
                child: AspectRatio(
                  aspectRatio: ratio,
                  child: Container(
                    key: ariaKey,
                    color:
                        Color.fromARGB(pureBackground ? 0 : 30, 255, 255, 255),
                    // child: Text(log),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  void dispose() {
    if (activePointer != null) VTabletWS.sendDigi(lastX, lastY, 0, 0, 0);
    WakelockPlus.disable();
    VTabletWS.state.removeListener(connectionChanged);

    FullScreenWindow.setFullScreen(false);
    super.dispose();
  }
}
