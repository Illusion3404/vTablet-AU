import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

/// Counts Android-delivered MOVE sample times, including historical samples.
class AndroidInputStats extends StatefulWidget {
  const AndroidInputStats({super.key});

  @override
  State<AndroidInputStats> createState() => _AndroidInputStatsState();
}

class _AndroidInputStatsState extends State<AndroidInputStats> {
  static const channel = MethodChannel('vtablet/input_stats');
  final clock = Stopwatch()..start();
  Timer? timer;
  int? previousCount;
  int previousTime = 0;
  int? rate;

  @override
  void initState() {
    super.initState();
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) sample();
  }

  Future<void> sample() async {
    final count = await channel.invokeMethod<int>('motionSamples');
    if (!mounted || count == null) return;
    final now = clock.elapsedMilliseconds;
    final previous = previousCount;
    if (previous != null && now > previousTime) {
      final next = ((count - previous) * 1000 / (now - previousTime)).round();
      if (next != rate) setState(() => rate = next);
    }
    previousCount = count;
    previousTime = now;
    timer = Timer(const Duration(seconds: 1), sample);
  }

  @override
  void dispose() {
    timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return rate == null
        ? const SizedBox.shrink()
        : Text('$rate Android move samples/s');
  }
}
