import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:vtablet/services/connect.dart';

void main() {
  test('phone reconnects after transport loss without replaying old reports',
      () async {
    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    final firstReport = Completer<List<int>>();
    final secondPing = Completer<void>();
    final sockets = <WebSocket>[];
    final reports = <int>[];
    server.listen((request) async {
      final socket = await WebSocketTransformer.upgrade(request);
      sockets.add(socket);
      final session = sockets.length;
      socket.listen((dynamic packet) {
        final bytes = packet as List<int>;
        if (bytes.length == 8) {
          // Echo the signed ping value, just like the receiver.
          var value = bytes.skip(4).fold<int>(0, (n, byte) => (n << 8) | byte);
          socket.add(value.toSigned(32).toString());
          if (session == 2 && !secondPing.isCompleted) secondPing.complete();
        } else {
          reports.add(session);
          if (!firstReport.isCompleted) firstReport.complete(bytes);
        }
      });
    });
    try {
      await VTabletWS.connect('127.0.0.1:${server.port}', '/digi/desktop');
      final deadline = Stopwatch()..start();
      while (VTabletWS.state.value != WsConnectionState.connected) {
        if (deadline.elapsed > const Duration(seconds: 4)) {
          fail('handshake timed out');
        }
        await Future<void>.delayed(const Duration(milliseconds: 10));
      }
      VTabletWS.sendDigi(123, 234, 0, 0, 0);
      expect(
          (await firstReport.future.timeout(const Duration(seconds: 2))).length,
          48);
      await sockets.first.close();
      await secondPing.future.timeout(const Duration(seconds: 5));
      expect(reports, [1]);
    } finally {
      await VTabletWS.disconnect();
      for (final socket in sockets) {
        await socket.close();
      }
      await server.close(force: true);
    }
  });
}
