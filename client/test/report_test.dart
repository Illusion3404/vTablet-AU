import 'package:flutter_test/flutter_test.dart';
import 'package:vtablet/services/report.dart';

void main() {
  test('one clamped absolute pen report matches receiver fixture', () {
    final report = encodeReport(40000, -10, 9000, -90, 100);
    final hex =
        report.map((byte) => byte.toRadixString(16).padLeft(2, '0')).join();
    expect(hex,
        '0003000000007fff000300010000000000030018000020000003001affff80010003001b00007fff0000000000000000');
  });
}
