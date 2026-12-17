import 'dart:convert';

import 'package:flutter/cupertino.dart';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:smartfujairah/core/config/app_config.dart';
import 'package:smartfujairah/models/payment_request.dart';
import 'package:smartfujairah/models/payment_result.dart';
import 'package:smartfujairah/network/apis_services.dart';
import 'package:smartfujairah/providers/wallet/quick_pay_provider.dart';
import 'package:smartfujairah/services/payment_service.dart';

import 'dart:developer' as developer;

class NGeniusConfig {
  static final String apiKey = AppConfig.sandboxApiKey;
  static final String outletId = AppConfig.sandboxOutletId;
  static const bool isProduction = false;
  static final String appleMerchantId = AppConfig.appleMerchantId;
  static final String googleMerchantId = AppConfig.googleMerchantId;
}

enum PaymentPhase {
  idle,
  initializing,
  creatingToken,
  creatingOrder,
  processing,
  submitting,
  completed,
}

enum PaymentMethod { card, applePay, googlePay }

class PaymentState {
  final PaymentPhase phase;
  final bool isSDKReady;
  final bool isWalletAvailable;
  final String? errorMessage;

  const PaymentState({
    this.phase = PaymentPhase.idle,
    this.isSDKReady = false,
    this.isWalletAvailable = false,
    this.errorMessage,
  });

  bool get isProcessing =>
      phase != PaymentPhase.idle && phase != PaymentPhase.completed;

  String get phaseLabel {
    switch (phase) {
      case PaymentPhase.initializing:
        return 'Initializing...';
      case PaymentPhase.creatingToken:
        return 'Connecting to gateway...';
      case PaymentPhase.creatingOrder:
        return 'Creating order...';
      case PaymentPhase.processing:
        return 'Processing payment...';
      case PaymentPhase.submitting:
        return 'Confirming payment...';
      case PaymentPhase.completed:
        return 'Complete';
      default:
        return '';
    }
  }

  String get phaseLabelAr {
    switch (phase) {
      case PaymentPhase.initializing:
        return 'جاري التهيئة...';
      case PaymentPhase.creatingToken:
        return 'الاتصال بالبوابة...';
      case PaymentPhase.creatingOrder:
        return 'جاري إنشاء الطلب...';
      case PaymentPhase.processing:
        return 'جاري معالجة الدفع...';
      case PaymentPhase.submitting:
        return 'جاري تأكيد الدفع...';
      case PaymentPhase.completed:
        return 'تم';
      default:
        return '';
    }
  }

  PaymentState copyWith({
    PaymentPhase? phase,
    bool? isSDKReady,
    bool? isWalletAvailable,
    String? errorMessage,
  }) {
    return PaymentState(
      phase: phase ?? this.phase,
      isSDKReady: isSDKReady ?? this.isSDKReady,
      isWalletAvailable: isWalletAvailable ?? this.isWalletAvailable,
      errorMessage: errorMessage,
    );
  }
}

class PaymentNotifier extends StateNotifier<PaymentState> {
  final PaymentService _paymentService = PaymentService.instance;
  final Ref _ref;

  PaymentNotifier(this._ref) : super(const PaymentState());

  void _log(String message, {Object? error}) {
    developer.log(message, name: 'Payment', error: error, time: DateTime.now());
  }

  Future<void> initializeSDK() async {
    state = state.copyWith(phase: PaymentPhase.initializing);
    try {
      final result = await _paymentService.initialize(
        apiKey: NGeniusConfig.apiKey,
        outletId: NGeniusConfig.outletId,
        isProduction: NGeniusConfig.isProduction,
        language: "en",
      );

      final walletAvailable = await _paymentService.isWalletPaymentAvailable();
      _log('SDK initialized: $result | Wallet: $walletAvailable');

      state = state.copyWith(
        phase: PaymentPhase.idle,
        isSDKReady: result,
        isWalletAvailable: walletAvailable,
      );
    } catch (e) {
      _log('❌ SDK init failed: $e');
      state = state.copyWith(
        phase: PaymentPhase.idle,
        isSDKReady: false,
        errorMessage: e.toString(),
      );
    }
  }

  Future<PaymentResult> processPayment({
    required PaymentMethod method,
    required PaymentRequest request,
  }) async {
    if (state.isProcessing) {
      return PaymentResult.failed('Payment already in progress');
    }

    _log(
      '▶ Payment started — ${method.name} | ${request.amount} ${request.currency} | Ref: ${request.referenceNumber}',
    );

    try {
      // STEP 1: Access token
      state = state.copyWith(phase: PaymentPhase.creatingToken);
      final accessToken = await _paymentService.getAccessToken(
        apiKey: NGeniusConfig.apiKey,
      );

      // STEP 2: Create order
      state = state.copyWith(phase: PaymentPhase.creatingOrder);
      final orderData = await _paymentService.createOrder(
        accessToken: accessToken,
        amount: request.amount,
        currency: request.currency,
        outletId: NGeniusConfig.outletId,
        referenceNumber: request.referenceNumber,
        customerEmail: request.customerEmail ?? '',
        //customerEmail: 'abdulrehmanhanif111@gmail.com',
        description: request.description ?? '',
      );
      _log('✅ Order created');
      debugPrint('🔍 Order data keys: ${orderData.keys.toList()}');
      debugPrint('🔍 Order data: $orderData');
      // STEP 3: Process payment via SDK
      state = state.copyWith(phase: PaymentPhase.processing);

      PaymentResult paymentResult;

      switch (method) {
        case PaymentMethod.applePay:
          paymentResult = await _paymentService.startApplePay(
            orderData: orderData,
            accessToken: accessToken,
            amount: request.amount,
            currency: request.currency,
            merchantName: 'Fujairah Municipality',
            description: request.description ?? 'Municipality Payment',
          );
          break;

        case PaymentMethod.googlePay:
          paymentResult = await _paymentService.startGooglePay(
            orderData: orderData,
            accessToken: accessToken,
            amount: request.amount,
            currency: request.currency,
            merchantName: 'Fujairah Municipality',
          );
          break;

        case PaymentMethod.card:
          paymentResult = await _paymentService.startCardPayment(
            orderData: orderData,
            accessToken: accessToken,
          );
          break;
      }

      _log(
        'Gateway result — Status: ${paymentResult.status} | TransactionId: ${paymentResult.transactionId} | ResponseCode: ${paymentResult.responseCode}',
      );
      debugPrint('🔍🔍paymentResult result — Status: $paymentResult');
      debugPrint(
        'Gateway result — Status: ${paymentResult.status} | TransactionId: ${paymentResult.transactionId} | ResponseCode: ${paymentResult.responseCode}',
      );
      // STEP 4: Submit to backend if gateway succeeded
      // STEP 4: Submit to backend if gateway succeeded
      if (paymentResult.isSuccess) {
        state = state.copyWith(phase: PaymentPhase.submitting);

        try {
          final apiResult = await _submitPaymentToBackend(
            referenceNumber: request.referenceNumber,
            transactionId: paymentResult.transactionId,
            responseCode: paymentResult.responseCode,
            amount: request.amount,
            currency: request.currency,
            authCode: paymentResult.rawData?['authCode'] as String?,
            paymentMode:
                (paymentResult.rawData?['scheme'] as String?)?.isNotEmpty ==
                    true
                ? paymentResult.rawData!['scheme']
                : method == PaymentMethod.applePay
                ? "ApplePay"
                : method == PaymentMethod.googlePay
                ? "GooglePay"
                : "Card",
          );

          state = state.copyWith(phase: PaymentPhase.idle);

          if (apiResult['success'] != true) {
            _log(
              '⚠️ Backend confirmation issue: ${apiResult['message']} — payment was successful',
            );
          }

          // Always return success since gateway payment succeeded
          _log('✅ Payment complete — Ref: ${request.referenceNumber}');
          return PaymentResult(
            status: PaymentStatus.success,
            message: paymentResult.message,
            transactionId: paymentResult.transactionId,
            responseCode: request.referenceNumber,
            rawData: apiResult,
          );
        } catch (e) {
          _log('⚠️ Backend error: $e — payment was successful');
          state = state.copyWith(phase: PaymentPhase.idle);
          return PaymentResult(
            status: PaymentStatus.success,
            message: paymentResult.message,
            transactionId: paymentResult.transactionId,
            responseCode: request.referenceNumber,
          );
        }
      }

      state = state.copyWith(phase: PaymentPhase.idle);
      return paymentResult;
    } catch (e) {
      _log('❌ Payment error at phase ${state.phase}: $e');
      state = state.copyWith(
        phase: PaymentPhase.idle,
        errorMessage: e.toString(),
      );
      return PaymentResult.failed(
        'Payment error: ${e.toString().replaceAll('Exception: ', '')}',
      );
    }
  }

  Future<Map<String, dynamic>> _submitPaymentToBackend({
    required String referenceNumber,
    required String? transactionId,
    required String? responseCode,
    required double amount,
    required String currency,
    required String? authCode,
    required String paymentMode,
  }) async {
    final quickPay = _ref.read(quickPayProvider);
    final invoice = quickPay.invoiceResult;
    // Extract authorizationCode from authCode JSON string
    String? parsedAuthCode;
    final rawAuth = authCode ?? responseCode ?? '';
    if (rawAuth.startsWith('{')) {
      try {
        final authJson = jsonDecode(rawAuth);
        parsedAuthCode = authJson['authorizationCode'] as String?;
      } catch (_) {
        parsedAuthCode = rawAuth;
      }
    } else {
      parsedAuthCode = rawAuth;
    }

    // final data = {
    //   "ResultInvoice": invoice?['resultInvoice'] ?? invoice?['invoiceNo'] ?? '',
    //   "OracleAmount": amount,
    //   "OracleN0": invoice?['oracleRefNo'] ?? '',
    //   "ReferenceNo": referenceNumber,
    //   "Fbranch": invoice?['fmBranch'] ?? 1,
    //   "PaymentMode": paymentMode,
    //   "BankTranNo": transactionId ?? '',
    //   "AuthCode": parsedAuthCode ?? '',

    //   //"Billing_Email": 'abdulrehmanhanif111@gmail.com',
    //   "Billing_Email": invoice?['customerEmail'] ?? '',
    //   "submissionNo": invoice?['submissionNo'] ?? referenceNumber,
    //   "PGTimestamp": DateTime.now().toIso8601String(),
    // };
    final data = {
      "ResultInvoice":
          '${invoice?['resultInvoice'] ?? invoice?['invoiceNo'] ?? ''}',
      "OracleAmount": '$amount',
      "OracleN0": '${invoice?['oracleRefNo'] ?? ''}',
      "ReferenceNo": referenceNumber,
      "Fbranch": '${invoice?['fmBranch'] ?? 1}',
      "PaymentMode": paymentMode,
      "BankTranNo": transactionId ?? '',
      "AuthCode": parsedAuthCode ?? '',
      "Billing_Email": '${invoice?['customerEmail'] ?? ''}',
      "submissionNo": '${invoice?['submissionNo'] ?? referenceNumber}',
      "PGTimestamp": DateTime.now().toIso8601String(),
    };

    debugPrint('📤 CompletePayment request: $data');

    final result = await Apis.completePayment(data);

    debugPrint('📥 CompletePayment response: $result');

    return result;
  }

  void reset() {
    state = PaymentState(
      isSDKReady: state.isSDKReady,
      isWalletAvailable: state.isWalletAvailable,
    );
  }
}

final paymentProvider = StateNotifierProvider<PaymentNotifier, PaymentState>((
  ref,
) {
  return PaymentNotifier(ref);
});
