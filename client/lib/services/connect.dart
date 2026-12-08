import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:logger/logger.dart';
import 'package:vtablet/configs.dart';
import 'package:vtablet/services/report.dart';
import 'package:http/http.dart' as http;
import 'package:web_socket_channel/io.dart';
import 'package:web_socket_channel/web_socket_channel.dart';

class ScreenData {
  final String uid;
  final String path;
  final int width;
  final int height;

  ScreenData(this.uid, this.path, this.width, this.height);

  ScreenData.fromJson(Map<String, dynamic> json)
      : uid = json['uid'],
        path = json['path'],
        width = json['width'],
        height = json['height'];

  List<Object> get props => [uid];

  connect() {
    VTabletWS.connect(Configs.serverHostSaved.get(), path);
    Configs.screenUid.set(uid);
    Configs.screenUidSaved.set(uid);
    Configs.ariaRatio.set(width / height);
  }
}

class Services {
  // static List<ScreenData> screens = [];
  static ValueNotifierList<ScreenData> screens = ValueNotifierList([]);

  static Future<bool> fetchData() async {
    await VTabletWS.disconnect();

    var serverUrl = Configs.serverHost.get();
    screens.removeAll();
    try {
      final response = await http
          .get(Uri.parse('http://$serverUrl/connect'))
          .timeout(const Duration(seconds: 5));
      if (response.statusCode == 200) {
        List ans = jsonDecode(response.body);
        for (dynamic originalData in ans) {
          screens.add(ScreenData.fromJson(originalData));
        }
        Configs.serverHostSaved.set(serverUrl);

        if (screens.value.isEmpty) return false;
        final last = Configs.screenUidSaved.get();
        screens.value
            .firstWhere((s) => s.uid == last, orElse: () => screens.value.first)
            .connect();
        return true;
      }
    } catch (e) {
      Logger().e(e);
    }
    return false;
  }

  static reset() async {
    await VTabletWS.disconnect();
    screens.removeAll();
  }
}

class WsClient {
  late WebSocketChannel channel;
  WsConnectionState state = WsConnectionState.disconnected;
  final Function(WsConnectionState) _onStateChange;

  final Stopwatch clock = Stopwatch()..start();
  Timer? pingTimer;
  int sentReports = 0;
  int lastRateTime = 0;

  WsClient.connect(String host, String path, Function(int) onDelay,
      Function(WsConnectionState) onStateChange)
      : _onStateChange = onStateChange {
    var uri = Uri.parse("ws://$host$path");

    Map<String, dynamic> headers = {};
    headers['origin'] = 'https://vtablet.teages.xyz';
    _setState(WsConnectionState.pending);
    if (kIsWeb) {
      channel = WebSocketChannel.connect(uri);
    } else {
      channel = IOWebSocketChannel.connect(uri,
          headers: headers, connectTimeout: const Duration(seconds: 5));
    }

    channel.stream.listen(
      (message) {
        if (state == WsConnectionState.pending) {
          _setState(WsConnectionState.connected);
        }
        var value = message is String ? int.tryParse(message) : null;
        if (value != null) {
          var delay = (timeFromBase() + value) & 0x7fffffff;
          if (state == WsConnectionState.connected) {
            onDelay(delay);
          }
        }
      },
      onError: _disconnectErr,
      onDone: disconnect,
    );
    channel.ready.then((_) {
      if (state == WsConnectionState.deprecated) return;
      _ping();
      lastRateTime = clock.elapsedMilliseconds;
      pingTimer = Timer.periodic(const Duration(seconds: 1), (_) {
        final now = clock.elapsedMilliseconds;
        VTabletWS.reportHz.value =
            (1000 * sentReports / (now - lastRateTime)).round();
        lastRateTime = now;
        sentReports = 0;
        _ping();
      });
    }).catchError(_disconnectErr);
  }

  _setState(WsConnectionState newState) {
    if (state != WsConnectionState.deprecated) {
      _onStateChange(newState);
      state = newState;
    }
  }

  _ping() {
    _sendBlob(encodePing(-timeFromBase()));
  }

  sendDigi(int x, int y, int pressure, double tiltX, double tiltY) {
    var inputIgnoreClick = Configs.inputIgnoreClick.get();
    _sendBlob(
        encodeReport(x, y, inputIgnoreClick ? 0 : pressure, tiltX, tiltY));
    sentReports++;
  }

  _sendBlob(Uint8List blob) {
    try {
      channel.sink.add(blob);
    } catch (e) {
      disconnect();
    }
  }

  _disconnectErr(e) {
    Logger().d("WS err");
    Logger().d(e.toString());
    disconnect();
  }

  disconnect() async {
    if (state == WsConnectionState.deprecated) return;
    pingTimer?.cancel();
    _setState(WsConnectionState.deprecated);
    try {
      await channel.sink.close();
    } catch (e) {
      // Ignore
    }
  }

  int timeFromBase() {
    return clock.elapsedMilliseconds & 0x7fffffff;
  }
}

class VTabletWS {
  static ValueNotifier<WsConnectionState> state =
      ValueNotifier(WsConnectionState.disconnected);
  static ValueNotifier<int> delay = ValueNotifier(-1);

  static final reportHz = ValueNotifier<int>(0);
  static int generation = 0;
  static WsClient? client;
  static Timer? retry;
  static int failures = 0;

  static connect(String host, String path, {bool reconnect = false}) async {
    retry?.cancel();
    if (!reconnect) failures = 0;
    final attempt = ++generation;
    final previous = client;
    client = null;
    await previous?.disconnect();
    if (attempt != generation) return;
    client = WsClient.connect(
      host,
      path,
      (delayVal) {
        delay.value = delayVal;
        // Logger().d(delayVal, path);
      },
      (stateVal) {
        if (attempt != generation) return;
        state.value = stateVal;
        if (stateVal == WsConnectionState.connected) failures = 0;
        if (stateVal == WsConnectionState.disconnected ||
            stateVal == WsConnectionState.deprecated) {
          delay.value = -1;
          reportHz.value = 0;
          final seconds = 1 << failures.clamp(0, 4);
          failures++;
          retry = Timer(Duration(seconds: seconds), () {
            if (attempt == generation) connect(host, path, reconnect: true);
          });
        }
      },
    );
  }

  static disconnect() async {
    retry?.cancel();
    generation++;
    final previous = client;
    delay.value = -1;
    reportHz.value = 0;
    state.value = WsConnectionState.disconnected;
    client = null;
    await previous?.disconnect();
  }

  static sendDigi(int x, int y, int pressure, double tiltX, double tiltY) {
    if (state.value == WsConnectionState.connected) {
      // Logger().d("$x, $y, $pressure");
      client?.sendDigi(x, y, pressure, tiltX, tiltY);
    }
  }
}

enum WsConnectionState { pending, connected, disconnected, deprecated }

class ValueNotifierList<T> extends ValueNotifier<List<T>> {
  ValueNotifierList(super.value);

  void add(T item) {
    value.add(item);
    _copyValue();
  }

  void removeAll() {
    value.clear();
    _copyValue();
  }

  void forceUpdate() {
    _copyValue();
  }

  void _copyValue() {
    value = [...value];
  }
}
