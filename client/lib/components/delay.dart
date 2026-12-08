import 'package:flutter/material.dart';
import 'input_stats.dart';
import 'package:vtablet/services/connect.dart';

class DelayDialog extends Container {
  DelayDialog({
    super.key,
    Function()? onClick,
    bool measureAndroid = false,
  }) : super(
            child: ValueListenableBuilder(
              valueListenable: VTabletWS.delay,
              builder: (context, value, child) => ElevatedButton(
                onPressed: onClick ?? () {},
                style: ElevatedButton.styleFrom(
                  backgroundColor: getSignalColor(VTabletWS.delay.value),
                  foregroundColor: Colors.black,
                ),
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  ValueListenableBuilder<int>(
                    valueListenable: VTabletWS.reportHz,
                    builder: (_, hz, __) =>
                        Text('$value ms RTT · $hz reports/s'),
                  ),
                  if (measureAndroid) const AndroidInputStats(),
                ]),
              ),
            ));
  static Color getSignalColor(delay) {
    if (delay > 40 || delay < 0) {
      return const Color.fromARGB(255, 249, 142, 142);
    }
    if (delay > 15) {
      return Colors.yellowAccent;
    }
    return Colors.greenAccent;
  }
}
