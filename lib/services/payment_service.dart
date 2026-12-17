import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:smartfujairah/models/payment_result.dart';

class PaymentException implements Exception {
  final String message;
  final String? code;
  PaymentException(this.message, {this.code});

  @override
  String toString() => 'PaymentException($code): $message';
}

class PaymentService {
  PaymentService._();
  static final PaymentService instance = PaymentService._();

  static final MethodChannel _channel = MethodChannel(
    Platform.isIOS
        ? 'gov.ae.fujmun.smartfujairah/payment'
        : 'gov.ae.fujmun.smartfujairah/ngenius',
  );

  bool _isInitialized = false;
  bool get isInitialized => _isInitialized;

  // ═══════════════════════════════════════════════
  // Initialize SDK
  // ═══════════════════════════════════════════════
  Future<bool> initialize({
    required String apiKey,
    required String outletId,
    bool isProduction = false,
    String? language,
  }) async {
    try {
      if (Platform.isIOS) {
        final result = await _channel.invokeMethod<bool>('initializeSDK', {
          'apiKey': apiKey,
          'outletId': outletId,
          'environment': isProduction ? 'production' : 'sandbox',
          'language':
              language ?? PlatformDispatcher.instance.locale.languageCode,
        });
        _isInitialized = result ?? false;
      } else {
        await _channel.invokeMethod('initializeSDK');
        _isInitialized = true;
      }
      return _isInitialized;
    } on PlatformException catch (e) {
      _isInitialized = false;
      throw PaymentException(
        e.message ?? 'Failed to initialize SDK',
        code: e.code,
      );
    } catch (e) {
      _isInitialized = false;
      return false;
    }
  }

  // ═══════════════════════════════════════════════
  // Get Access Token
  // ═══════════════════════════════════════════════
  Future<String> getAccessToken({required String apiKey}) async {
    try {
      String? token;
      if (Platform.isIOS) {
        token = await _channel.invokeMethod<String>('getAccessToken');
      } else {
        token = await _channel.invokeMethod<String>('getAccessToken', {
          'apiKey': apiKey,
        });
      }
      if (token == null || token.isEmpty) {
        throw PaymentException('Empty access token received');
      }
      return token;
    } on PlatformException catch (e) {
      throw PaymentException(
        e.message ?? 'Failed to get access token',
        code: e.code,
      );
    }
  }

  // ═══════════════════════════════════════════════
  // Create Order
  // ═══════════════════════════════════════════════
  Future<Map<String, dynamic>> createOrder({
    required String accessToken,
    required double amount,
    required String currency,
    required String outletId,
    String referenceNumber = '',
    String customerEmail = '',
    String description = '',
  }) async {
    try {
      Map<dynamic, dynamic>? result;

      if (Platform.isIOS) {
        result = await _channel.invokeMethod<Map>('createOrder', {
          'accessToken': accessToken,
          'amount': amount,
          'currency': currency,
          'referenceNumber': referenceNumber,
          'customerEmail': customerEmail,
          'description': description,
        });
      } else {
        final int amountInMinor = (amount * 100).round();
        result = await _channel.invokeMethod<Map>('createOrder', {
          'token': accessToken,
          'amount': amountInMinor,
          'currency': currency,
          'outletId': outletId,
          'referenceNumber': referenceNumber,
          'customerEmail': customerEmail,
          'description': description,
        });
      }

      if (result == null) throw PaymentException('Empty order response');
      return Map<String, dynamic>.from(result);
    } on PlatformException catch (e) {
      throw PaymentException(
        e.message ?? 'Failed to create order',
        code: e.code,
      );
    }
  }

  Future<Map<String, dynamic>?> getOrderStatus({
    required String orderUrl,
    required String accessToken,
  }) async {
    try {
      final result = await _channel.invokeMethod<Map>('getOrderStatus', {
        'orderUrl': orderUrl,
        'accessToken': accessToken,
      });
      if (result == null) return null;
      return Map<String, dynamic>.from(result);
    } catch (e) {
      debugPrint('❌ getOrderStatus error: $e');
      return null;
    }
  }

  // ═══════════════════════════════════════════════
  // Card Payment (both platforms)
  // ═══════════════════════════════════════════════
  Future<PaymentResult> startCardPayment({
    required Map<String, dynamic> orderData,
    required String accessToken,
  }) async {
    try {
      Map<dynamic, dynamic>? result;

      if (Platform.isIOS) {
        result = await _channel.invokeMethod<Map>('startCardPayment', {
          'orderUrl': orderData['orderUrl'] ?? '',
          'authorizationUrl': orderData['authorizationUrl'] ?? '',
          'accessToken': accessToken,
        });
      } else {
        result = await _channel.invokeMethod<Map>('startCardPayment', {
          'payPageUrl': orderData['payPageUrl'] ?? '',
          'authUrl': orderData['authUrl'] ?? '',
        });
      }

      if (result == null) return PaymentResult.cancelled();

      debugPrint('🔍 N-Genius SDK result: $result');

      final mapped = Map<String, dynamic>.from(result);

      // Fetch full order details from N-Genius API
      final orderStatus = await getOrderStatus(
        orderUrl: orderData['selfUrl'] ?? '',
        accessToken: accessToken,
      );

      if (orderStatus != null) {
        debugPrint('🔍 N-Genius full order status: $orderStatus');
        mapped['transactionId'] =
            orderStatus['reference'] ?? orderData['orderRef'];
        mapped['responseCode'] =
            orderStatus['authorizationCode'] ??
            orderData['merchantOrderReference'];
        mapped['scheme'] = orderStatus['scheme'];
        mapped['cardBrand'] = orderStatus['cardBrand'];
        mapped['pan'] = orderStatus['pan'];
        mapped['orderStatus'] = orderStatus;
      } else {
        mapped['transactionId'] = orderData['orderRef'];
        mapped['responseCode'] = orderData['merchantOrderReference'];
      }

      return PaymentResult.fromMap(mapped);
    } on PlatformException catch (e) {
      return PaymentResult.failed(e.message ?? 'Card payment failed');
    } catch (e) {
      return PaymentResult.failed(e.toString());
    }
  }

  // ═══════════════════════════════════════════════
  // Apple Pay (iOS only)
  // ═══════════════════════════════════════════════
  Future<PaymentResult> startApplePay({
    required Map<String, dynamic> orderData,
    required String accessToken,
    required double amount,
    required String currency,
    String merchantName = 'Fujairah Municipality',
    String description = 'Municipality Payment',
  }) async {
    if (!Platform.isIOS) {
      return PaymentResult.failed('Apple Pay is only available on iOS');
    }

    try {
      final result = await _channel.invokeMethod<Map>('startApplePay', {
        'orderUrl': orderData['orderUrl'] ?? '',
        'authorizationUrl': orderData['authorizationUrl'] ?? '',
        'accessToken': accessToken,
        'amount': amount,
        'currency': currency,
        'merchantName': merchantName,
        'description': description,
      });

      if (result == null) return PaymentResult.cancelled();

      debugPrint('🔍 N-Genius Apple Pay raw result: $result');

      final mapped = Map<String, dynamic>.from(result);

      // ── Fetch full order details from N-Genius API (same as card payment) ──
      final orderStatus = await getOrderStatus(
        orderUrl: orderData['selfUrl'] ?? '',
        accessToken: accessToken,
      );

      if (orderStatus != null) {
        debugPrint('🔍 N-Genius Apple Pay full order status: $orderStatus');
        mapped['transactionId'] =
            orderStatus['reference'] ?? orderData['orderRef'];
        mapped['responseCode'] =
            orderStatus['authorizationCode'] ??
            orderData['merchantOrderReference'];
        mapped['scheme'] = orderStatus['scheme'];
        mapped['cardBrand'] = orderStatus['cardBrand'];
        mapped['pan'] = orderStatus['pan'];
        mapped['orderStatus'] = orderStatus;
      } else {
        mapped['transactionId'] = orderData['orderRef'];
        mapped['responseCode'] = orderData['merchantOrderReference'];
      }

      return PaymentResult.fromMap(mapped);
    } on PlatformException catch (e) {
      return PaymentResult.failed(e.message ?? 'Apple Pay failed');
    } catch (e) {
      return PaymentResult.failed(e.toString());
    }
  }

  // ═══════════════════════════════════════════════
  // Google Pay (Android only)
  // ═══════════════════════════════════════════════
  // Future<PaymentResult> startGooglePay({
  //   required Map<String, dynamic> orderData,
  //   required String accessToken,
  //   required double amount,
  //   required String currency,
  //   String merchantName = 'Fujairah Municipality',
  // }) async {
  //   if (!Platform.isAndroid) {
  //     return PaymentResult.failed('Google Pay is only available on Android');
  //   }

  //   try {
  //     final result = await _channel.invokeMethod<Map>('startGooglePay', {
  //       'authUrl': orderData['authUrl'] ?? '',
  //       'selfUrl': orderData['selfUrl'] ?? '',
  //       'amount': amount.toStringAsFixed(2),
  //       'currency': currency,
  //     });

  //     if (result == null) return PaymentResult.cancelled();

  //     debugPrint('🔍 N-Genius Google Pay raw result: $result');

  //     final mapped = Map<String, dynamic>.from(result);

  //     // Enrich with order data for transaction tracking
  //     mapped['transactionId'] =
  //         mapped['transactionId'] ?? orderData['orderRef'];
  //     mapped['responseCode'] =
  //         mapped['responseCode'] ?? orderData['merchantOrderReference'];

  //     return PaymentResult.fromMap(mapped);
  //   } on PlatformException catch (e) {
  //     return PaymentResult.failed(e.message ?? 'Google Pay failed');
  //   } catch (e) {
  //     return PaymentResult.failed(e.toString());
  //   }
  // }

  Future<PaymentResult> startGooglePay({
    required Map<String, dynamic> orderData,
    required String accessToken,
    required double amount,
    required String currency,
    String merchantName = 'Fujairah Municipality',
  }) async {
    if (!Platform.isAndroid) {
      return PaymentResult.failed('Google Pay is only available on Android');
    }

    try {
      final result = await _channel.invokeMethod<Map>('startGooglePay', {
        'authUrl': orderData['authUrl'] ?? '',
        'selfUrl': orderData['selfUrl'] ?? '',
        'amount': amount.toStringAsFixed(2),
        'currency': currency,
      });

      if (result == null) return PaymentResult.cancelled();

      debugPrint('🔍 N-Genius Google Pay raw result: $result');

      final mapped = Map<String, dynamic>.from(result);

      // ── Fetch full order details from N-Genius API ──
      final orderStatus = await getOrderStatus(
        orderUrl: orderData['selfUrl'] ?? '',
        accessToken: accessToken,
      );

      if (orderStatus != null) {
        debugPrint('🔍 N-Genius Google Pay full order status: $orderStatus');
        mapped['transactionId'] =
            orderStatus['reference'] ?? orderData['orderRef'];
        mapped['responseCode'] =
            orderStatus['authorizationCode'] ??
            orderData['merchantOrderReference'];
        mapped['scheme'] = orderStatus['scheme'];
        mapped['cardBrand'] = orderStatus['cardBrand'];
        mapped['pan'] = orderStatus['pan'];
        mapped['orderStatus'] = orderStatus;
      } else {
        mapped['transactionId'] = orderData['orderRef'];
        mapped['responseCode'] = orderData['merchantOrderReference'];
      }

      return PaymentResult.fromMap(mapped);
    } on PlatformException catch (e) {
      return PaymentResult.failed(e.message ?? 'Google Pay failed');
    } catch (e) {
      return PaymentResult.failed(e.toString());
    }
  }

  // ═══════════════════════════════════════════════
  // Wallet Availability Check
  // ═══════════════════════════════════════════════
  Future<bool> isWalletPaymentAvailable() async {
    try {
      if (Platform.isIOS) {
        final result = await _channel.invokeMethod<bool>(
          'isWalletPaymentAvailable',
        );
        return result ?? false;
      } else {
        final result = await _channel.invokeMethod<bool>(
          'isGooglePayAvailable',
        );
        return result ?? false;
      }
    } on PlatformException {
      return false;
    } catch (e) {
      return false;
    }
  }
}
