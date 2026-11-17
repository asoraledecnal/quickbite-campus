import 'dart:math';

import '../domain/models.dart';

/// Payment step. Phase 1 is a mock (see .claude/skills/payment-mock).
/// A real GCash / Maya gateway (e.g. PayMongo or Xendit sandbox) can
/// implement this interface later. Keys go in .env, never in the repo.
abstract class PaymentGateway {
  /// Simulates the wallet round trip. Never receives a PIN or card number.
  Future<bool> authorize({required PaymentMethod method, required int amount});

  Payment record({
    required String orderId,
    required PaymentMethod method,
    required int amount,
    required bool succeeded,
  });
}

/// DEMO ONLY — no real money moves.
class MockPaymentGateway implements PaymentGateway {
  MockPaymentGateway({this.delay = const Duration(milliseconds: 1200)});

  final Duration delay;

  /// Demo switch: when true, the next payment fails (to show the failed screen).
  bool failNext = false;

  final _rng = Random();

  @override
  Future<bool> authorize({required PaymentMethod method, required int amount}) async {
    await Future<void>.delayed(delay);
    if (failNext) {
      failNext = false;
      return false;
    }
    return true;
  }

  @override
  Payment record({
    required String orderId,
    required PaymentMethod method,
    required int amount,
    required bool succeeded,
  }) =>
      Payment(
        id: 'p-$orderId',
        orderId: orderId,
        method: method,
        amount: amount,
        status: succeeded ? PaymentStatus.succeeded : PaymentStatus.failed,
        reference: 'DEMO-${100000 + _rng.nextInt(899999)}',
      );
}
