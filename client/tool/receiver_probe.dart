// Run against a local receiver started with -mode measure.
import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:vtablet/services/report.dart';

Future<void> main(List<String> args) async {
  final host = args.isEmpty ? '127.0.0.1:23052' : args.single;
  final http = HttpClient();
  final response =
      await (await http.getUrl(Uri.parse('http://$host/connect'))).close();
  final screens =
      jsonDecode(await response.transform(utf8.decoder).join()) as List;
  http.close();
  final channel = await WebSocket.connect('ws://$host${screens.first['path']}',
      headers: {'Origin': 'https://vtablet.teages.xyz'});
  final messages = StreamIterator<dynamic>(channel);
  final clock = Stopwatch()..start();
  try {
    for (final hz in [125, 250, 500, 1000]) {
      final begin = clock.elapsedMicroseconds;
      var sent = 0;
      var next = begin;
      // Skip missed deadlines instead of queuing a burst of stale positions.
      while (clock.elapsedMicroseconds - begin < 2000000) {
        final now = clock.elapsedMicroseconds;
        if (now < next) {
          await Future<void>.delayed(Duration(microseconds: next - now));
          continue;
        }
        channel.add(encodeReport(sent & 32767, 123, 0, 0, 0));
        sent++;
        final period = 1000000 ~/ hz;
        next = begin + ((now - begin) ~/ period + 1) * period;
      }
      final duration = clock.elapsedMicroseconds - begin;
      final timer = Stopwatch()..start();
      channel.add(encodePing(-hz));
      if (!await messages.moveNext().timeout(const Duration(seconds: 5)) ||
          messages.current != (-hz).toString()) {
        throw StateError('unexpected response to report barrier');
      }
      stdout.writeln(
          'target $hz/s, generated ${(sent * 1000000 / duration).toStringAsFixed(1)}/s, '
          'ping after batch ${timer.elapsedMicroseconds} us');
    }
  } finally {
    await channel.close();
    await messages.cancel();
  }
}
