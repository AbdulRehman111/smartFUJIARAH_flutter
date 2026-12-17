import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:smartfujairah/core/translations/translations.dart';
import 'package:smartfujairah/network/apis_services.dart';

// ─── State ───
class QuickPayState {
  final bool isSearching;
  final bool hasSearched;
  final Map<String, dynamic>? invoiceResult;
  final String? errorMessage;
  final List<dynamic>? allInvoices;

  const QuickPayState({
    this.isSearching = false,
    this.hasSearched = false,
    this.invoiceResult,
    this.errorMessage,
    this.allInvoices,
  });

  QuickPayState copyWith({
    bool? isSearching,
    bool? hasSearched,
    Map<String, dynamic>? invoiceResult,
    String? errorMessage,
    List<dynamic>? allInvoices,
    bool clearInvoice = false,
    bool clearError = false,
    bool clearAll = false,
  }) {
    return QuickPayState(
      isSearching: isSearching ?? this.isSearching,
      hasSearched: hasSearched ?? this.hasSearched,
      invoiceResult: clearInvoice || clearAll
          ? null
          : (invoiceResult ?? this.invoiceResult),
      errorMessage: clearError || clearAll
          ? null
          : (errorMessage ?? this.errorMessage),
      allInvoices: clearAll ? null : (allInvoices ?? this.allInvoices),
    );
  }
}

// ─── Notifier ───
class QuickPayNotifier extends StateNotifier<QuickPayState> {
  QuickPayNotifier() : super(const QuickPayState());

  Future<void> searchInvoice(String refNo, {required bool isArabic}) async {
    final lang = isArabic ? 'ar' : 'en';

    if (refNo.trim().isEmpty) {
      state = state.copyWith(
        errorMessage: Translations.get('quickpay.enterRef', lang),
        clearInvoice: true,
      );
      return;
    }

    state = state.copyWith(
      isSearching: true,
      hasSearched: false,
      clearError: true,
      clearInvoice: true,
    );

    try {
      final result = await Apis.getInvoiceByRefNo(refNo.trim(), lang);

      if (result['success'] == true && result['data'] != null) {
        final List invoices = result['data'];

        // Calculate total fee from all invoice items
        double totalFee = 0;
        for (var inv in invoices) {
          totalFee += (inv['Fee'] is num)
              ? (inv['Fee'] as num).toDouble()
              : (double.tryParse('${inv['Fee']}') ?? 0);
        }

        // Build ResultInvoice string: "InvoiceNo1,InvoiceNo2,..."
        final resultInvoice = invoices
            .map((inv) => '${inv['InvoiceNo'] ?? ''}')
            .where((s) => s.isNotEmpty)
            .join(',');

        final first = invoices.first;

        state = QuickPayState(
          isSearching: false,
          hasSearched: true,
          allInvoices: invoices,
          invoiceResult: {
            'refNo': '${first['MainRefNo'] ?? first['SubmissionNo'] ?? refNo}',
            'serviceType': first['ServiceName'] ?? '',
            'amount': 'AED ${totalFee.toStringAsFixed(2)}',
            'amountValue': totalFee,
            'status': 'unpaid',
            'customerName': first['CustomerType'] ?? '',
            'customerEmail': '${first['Email'] ?? ''}',
            'description':
                '${first['ServiceName'] ?? 'Municipality Fee'} - ${first['MainRefNo'] ?? refNo}',
            'invoiceNo': '${first['InvoiceNo'] ?? ''}',
            'resultInvoice': resultInvoice,
            'oracleRefNo': '${first['OracleNumber'] ?? ''}',
            'submissionNo': '${first['SubmissionNo'] ?? ''}',
            'reqId': first['ReqId'],
            'serviceId': first['ServiceId'],
            'complaineeId': first['ComplaineeId'],
            'fmBranch': first['FMBranch'] ?? 1,
            'manual': first['Manual'] ?? false,
          },
        );
      } else {
        state = QuickPayState(
          isSearching: false,
          hasSearched: true,
          errorMessage:
              result['message'] ??
              Translations.get('quickpay.invoiceNotFound', lang),
        );
      }
    } catch (e) {
      debugPrint('❌ Search error: $e');
      state = QuickPayState(
        isSearching: false,
        hasSearched: true,
        errorMessage: Translations.get('quickpay.searchError', lang),
      );
    }
  }

  void clearError() {
    if (state.errorMessage != null) {
      state = state.copyWith(clearError: true);
    }
  }

  void reset() {
    state = const QuickPayState();
  }
}

// ─── Provider ───
final quickPayProvider = StateNotifierProvider<QuickPayNotifier, QuickPayState>(
  (ref) {
    return QuickPayNotifier();
  },
);
