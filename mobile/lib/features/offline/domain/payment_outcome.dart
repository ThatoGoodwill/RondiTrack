enum PaymentOutcome { paid, pending, refused, waiting, expired }

final class PaymentResult {
  const PaymentResult(this.outcome, {this.message});
  final PaymentOutcome outcome;
  final String? message;
}
