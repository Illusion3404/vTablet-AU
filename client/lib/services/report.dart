import 'dart:typed_data';

/// One owned frame per pointer event. The WebSocket may retain it after send.
Uint8List encodeReport(int x, int y, int pressure, double tiltX, double tiltY) {
  final frame = ByteData(48);
  void axis(int offset, int code, int value) {
    frame.setUint16(offset, 3);
    frame.setUint16(offset + 2, code);
    frame.setInt32(offset + 4, value);
  }

  axis(0, 0, x.clamp(0, 32767));
  axis(8, 1, y.clamp(0, 32767));
  axis(16, 24, pressure.clamp(0, 8192));
  axis(24, 26, (tiltX.clamp(-90, 90) * 32767 / 90).floor());
  axis(32, 27, (tiltY.clamp(-90, 90) * 32767 / 90).floor());
  // The final eight zero bytes are SYN_REPORT.
  return frame.buffer.asUint8List();
}

Uint8List encodePing(int token) {
  final ping = ByteData(8)
    ..setUint16(2, 65535)
    ..setInt32(4, token);
  return ping.buffer.asUint8List();
}
