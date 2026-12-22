import 'package:flutter_test/flutter_test.dart';
import 'package:dnevnik_plus/security/pin_security.dart';

void main() {
  final start = DateTime.utc(2026, 12, 22, 12);
  test('timeout threshold is inclusive', () {
    expect(PinSecurity.shouldRelock(
      lastInteraction: start,
      now: start.add(const Duration(seconds: 299)),
      timeoutSeconds: 300,
      returningFromBackground: true,
    ), isFalse);
    expect(PinSecurity.shouldRelock(
      lastInteraction: start,
      now: start.add(const Duration(seconds: 300)),
      timeoutSeconds: 300,
      returningFromBackground: true,
    ), isTrue);
  });

  test('zero locks on background return but not continuously on screen', () {
    expect(PinSecurity.shouldRelock(
      lastInteraction: start, now: start,
      timeoutSeconds: 0, returningFromBackground: true,
    ), isTrue);
    expect(PinSecurity.shouldRelock(
      lastInteraction: start, now: start,
      timeoutSeconds: 0, returningFromBackground: false,
    ), isFalse);
  });

  test('backward clock change fails closed', () {
    expect(PinSecurity.shouldRelock(
      lastInteraction: start, now: start.subtract(const Duration(minutes: 2)),
      timeoutSeconds: 300, returningFromBackground: true,
    ), isTrue);
  });
}
