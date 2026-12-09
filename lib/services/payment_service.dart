import 'dart:async';
import 'package:razorpay_web/razorpay_web.dart';

/// What happened when the Razorpay checkout sheet closed.
class PaymentOutcome {
  final bool success;
  final bool cancelled;
  final String message;
  final String razorpayOrderId;
  final String paymentId;
  final String signature;

  const PaymentOutcome({
    required this.success,
    this.cancelled = false,
    this.message = '',
    this.razorpayOrderId = '',
    this.paymentId = '',
    this.signature = '',
  });
}

/// Opens the Razorpay checkout sheet for an order that the BACKEND created.
///
/// The sheet only collects the money. A payment is trusted only after the
/// backend has verified the returned signature (see ApiService.createOrder).
class PaymentService {
  static Future<PaymentOutcome> pay({
    required String keyId,
    required String razorpayOrderId,
    required int amountPaise,
    String email = '',
    String phone = '',
    String description = 'Food order',
  }) {
    final completer = Completer<PaymentOutcome>();
    final razorpay = Razorpay();

    void finish(PaymentOutcome outcome) {
      if (completer.isCompleted) return;
      completer.complete(outcome);
      razorpay.clear();
    }

    razorpay.on(Razorpay.EVENT_PAYMENT_SUCCESS, (PaymentSuccessResponse r) {
      finish(PaymentOutcome(
        success: true,
        razorpayOrderId: r.orderId ?? razorpayOrderId,
        paymentId: r.paymentId ?? '',
        signature: r.signature ?? '',
      ));
    });

    razorpay.on(Razorpay.EVENT_PAYMENT_ERROR, (PaymentFailureResponse r) {
      // Code 2 = the user closed the sheet without paying.
      finish(PaymentOutcome(
        success: false,
        cancelled: r.code == 2,
        message: r.message ?? 'Payment failed',
      ));
    });

    // Wallets such as Paytm hand control to another app; nothing to do here.
    razorpay.on(Razorpay.EVENT_EXTERNAL_WALLET, (ExternalWalletResponse r) {});

    try {
      razorpay.open({
        'key':
            keyId, // the PUBLIC key id (rzp_test_... / rzp_live_...), never the secret
        'amount': amountPaise,
        'currency': 'INR',
        'order_id': razorpayOrderId,
        'name': 'HiddenBite',
        'description': description,
        'prefill': {
          if (phone.isNotEmpty) 'contact': phone,
          if (email.isNotEmpty) 'email': email,
        },
        'theme': {'color': '#FC8019'},
      });
    } catch (e) {
      finish(PaymentOutcome(
          success: false, message: 'Could not open payment: $e'));
    }

    return completer.future;
  }
}
