import 'dart:convert';
import 'package:http/http.dart' as http;
import '../config/stripe_config.dart';

class StripeService {
  static const Map<String, String> _testTokens = {
    '2312421542521': 'tok_visa',
    '4152621612612': 'tok_visa_debit',
    '1267612761252': 'tok_mastercard',
    '6216216216126': 'tok_mastercard_debit',
    '2621621621612': 'tok_chargeDeclined',
    '2177172777272': 'tok_chargeDeclinedInsufficientFunds',
  };

  static Future<Map<String, dynamic>> processPayment({
    required double amount,
    required String cardNumber,
    required String expMonth,
    required String expYear,
    required String cvc,
  }) async {

    final amountInCents = (amount * 100).toInt().toString();
    final cleanCard = cardNumber.replaceAll(RegExp(r'\s+\b|\b\s'), '');
    final token = _testTokens[cleanCard];

    if (token == null) {
      return <String, dynamic>{
        'success': false,
        'error': 'Unknown test card number.',
      };
    }

    try {
      final response = await http.post(
        Uri.parse('${StripeConfig.apiUrl}/payment_intents'),
        headers: {
          'Authorization': 'Bearer ${StripeConfig.secretKey}',
          'Content-Type': 'application/x-www-form-urlencoded',
        },
        body: {
          'amount': amountInCents,
          'currency': 'php',
          'payment_method_data[type]': 'card',
          'payment_method_data[card][token]': token,
          'confirm': 'true',
          'return_url': 'https://your-website.com/payment-complete',
        },
      );

      final data = jsonDecode(response.body) as Map<String, dynamic>;

      if (response.statusCode == 200 && data['status'] == 'succeeded') {
        return <String, dynamic>{
          'success': true,
          'id': data['id'],
          'amount': (data['amount'] as num) / 100,
          'status': data['status'],
        };
      } else {
        final String errorMsg = data['error'] != null
            ? data['error']['message']
            : 'Payment failed';

        return {
          'success': false,
          'error': errorMsg
        };
      }
    } catch (e) {
      return {
        'success': false,
        'error': 'Connection error: ${e.toString()}'
      };
    }
  }
}