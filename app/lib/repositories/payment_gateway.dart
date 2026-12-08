/// How a wallet recharge is paid.
///
/// The app talks only to this interface. Today it is a mock of Razorpay's
/// test checkout. To go real, write a class that opens Razorpay Checkout with
/// the test Key ID, verifies the signature on a server, and returns the
/// payment id. Nothing else in the app has to change.
class PaymentResult {
  final bool success;
  final String paymentId; // becomes part of the wallet ledger id
  final String method; // "UPI" or "Card"
  final String message;

  const PaymentResult({
    required this.success,
    required this.paymentId,
    required this.method,
    this.message = '',
  });
}

abstract class PaymentGateway {
  Future<PaymentResult> pay({required int amount, required String method, required String customerId});
}

/// Pretends to be Razorpay in test mode: waits a moment, then succeeds.
/// A card number ending in 0000 fails, like a declined test card.
class MockRazorpayGateway implements PaymentGateway {
  @override
  Future<PaymentResult> pay({required int amount, required String method, required String customerId}) async {
    await Future<void>.delayed(const Duration(milliseconds: 900));
    final id = 'pay_mock_${DateTime.now().microsecondsSinceEpoch}';
    if (method.endsWith('0000')) {
      return PaymentResult(success: false, paymentId: id, method: 'Card', message: 'Card declined (test)');
    }
    return PaymentResult(success: true, paymentId: id, method: method.contains('@') ? 'UPI' : 'Card');
  }
}
