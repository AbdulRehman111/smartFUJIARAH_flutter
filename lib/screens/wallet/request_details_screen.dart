import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:smartfujairah/core/store/shared_preferences.dart';

import 'package:smartfujairah/core/utils/secure_logger.dart';
import 'package:smartfujairah/models/my_request_model.dart';
import 'package:smartfujairah/models/user_model.dart';
import 'package:smartfujairah/network/api_client.dart';
import 'package:smartfujairah/network/apis_services.dart';
import 'package:smartfujairah/providers/language_provider.dart';
import 'package:smartfujairah/providers/wallet/my_requests_provider.dart';
import 'package:smartfujairah/providers/wallet/request_details_provider.dart';
import 'package:smartfujairah/providers/wallet/quick_pay_provider.dart';
import 'package:smartfujairah/providers/wallet/quickpay_prefill_provider.dart';
import 'package:smartfujairah/screens/common/document_preview_screen.dart';
import 'package:smartfujairah/widgets/executive_header.dart';
import 'package:smartfujairah/widgets/loading_overlay.dart';
import 'package:smartfujairah/widgets/request_file_uploader.dart';
import 'package:smartfujairah/widgets/wallet/request_details_widgets.dart';
import 'package:smartfujairah/widgets/common/language_picker.dart';

import '../../core/translations/translations.dart';

class RequestDetailsScreen extends ConsumerStatefulWidget {
  final String reqId;

  const RequestDetailsScreen({super.key, required this.reqId});

  @override
  ConsumerState<RequestDetailsScreen> createState() =>
      _RequestDetailsScreenState();
}

class _RequestDetailsScreenState extends ConsumerState<RequestDetailsScreen> {
  late final Future<User?> _userFuture;

  bool _isRefreshing = false;

  @override
  void initState() {
    super.initState();

    _userFuture = UserPreferences.getUser();

    Future.microtask(() {
      if (mounted) {
        _refresh();
      }
    });
  }

  static Future<void> openProtectedFile({
    required BuildContext context,
    required String url,
  }) async {
    try {
      if (!context.mounted) return;

      secureLog('FILE_DEBUG: Requesting protected document');

      final result = await LoadingOverlay.wrap<Map<String, dynamic>>(
        context,
        () async {
          // Step 1: Parse original attachment URL.
          final attachmentUri = Uri.parse(url.trim());

          if (!attachmentUri.hasScheme || !attachmentUri.hasAuthority) {
            throw Exception('Invalid attachment URL');
          }

          // Step 2: Extract original file path.
          final originalFilePath = attachmentUri.queryParameters['filePath'];

          if (originalFilePath == null || originalFilePath.trim().isEmpty) {
            throw Exception('Original file path is missing');
          }

          secureLog('FILE_DEBUG: Original attachment path extracted');

          // Step 3: Encrypt original file path.
          final encryptedPath = await Apis.encryptCustomerId(originalFilePath);

          if (encryptedPath == null || encryptedPath.trim().isEmpty) {
            throw Exception('File path encryption failed');
          }

          // Step 4: Normalize encryption response.
          var cleanEncryptedPath = encryptedPath.trim();

          // Remove JSON serialization quotes only when both exist.
          if (cleanEncryptedPath.startsWith('"') &&
              cleanEncryptedPath.endsWith('"')) {
            final decoded = jsonDecode(cleanEncryptedPath);

            if (decoded is! String) {
              throw Exception('Invalid encrypted path response');
            }

            cleanEncryptedPath = decoded.trim();
          }

          if (cleanEncryptedPath.isEmpty) {
            throw Exception('Encrypted file path is empty');
          }

          secureLog(
            'FILE_DEBUG: Encrypted parameter length: '
            '${cleanEncryptedPath.length}',
          );

          // Step 5: Construct protected file URL.
          final endpoint = attachmentUri.replace(
            queryParameters: {'filePath': cleanEncryptedPath},
            fragment: '',
          );

          secureLog('FILE_DEBUG: Protected endpoint constructed');

          // Step 6: Download with existing authentication.
          final response = await ApiClient.downloadFile(
            url: endpoint.toString(),
            type: ApiType.main,
          );

          if (response.statusCode != 200 || response.data == null) {
            throw Exception('File API failed: HTTP ${response.statusCode}');
          }

          // Step 7: Parse JSON response.
          final dynamic responseData = response.data;

          late final Map<String, dynamic> json;

          if (responseData is Map) {
            json = Map<String, dynamic>.from(responseData);
          } else if (responseData is List<int>) {
            json = jsonDecode(
              utf8.decode(responseData, allowMalformed: true),
            ) as Map<String, dynamic>;
          } else if (responseData is String) {
            json = jsonDecode(responseData) as Map<String, dynamic>;
          } else {
            throw Exception('Invalid file API response');
          }

          // Step 8: Validate response.
          if (json['success'] != true) {
            throw Exception(
              json['message']?.toString() ?? 'Unable to retrieve file content',
            );
          }

          final base64String = json['base64']?.toString().trim() ?? '';

          if (base64String.isEmpty) {
            throw Exception('File Base64 content is empty');
          }

          return json;
        },
        title: Translations.get('home.municipality', 'en'),
        subtitle: 'Downloading protected document...',
      );

      if (!context.mounted || result == null) return;

      // Step 9: Decode Base64.
      final base64String = result['base64']?.toString() ?? '';

      final bytes = base64Decode(base64String.replaceAll(RegExp(r'\s+'), ''));

      if (bytes.isEmpty) {
        throw Exception('Decoded document is empty');
      }

      // Step 10: Document metadata.
      final fileName = result['fileName']?.toString() ?? 'document';

      final mimeType =
          result['contentType']?.toString() ?? 'application/octet-stream';

      secureLog(
        'FILE_DEBUG: Document downloaded successfully '
        '(${bytes.length} bytes)',
      );

      // Step 11: Open document preview.
      await Navigator.of(context, rootNavigator: true).push<void>(
        MaterialPageRoute(
          fullscreenDialog: true,
          builder: (_) => DocumentPreviewScreen(
            bytes: bytes,
            fileName: fileName,
            mimeType: mimeType,
          ),
        ),
      );

      secureLog('FILE_DEBUG: Document preview closed');
    } catch (e, stackTrace) {
      secureLog('FILE_DEBUG: Document preview failed: ${e.runtimeType}');

      secureLog('FILE_DEBUG: $stackTrace');

      rethrow;
    }
  }

  Future<void> _refresh() async {
    if (_isRefreshing) return;

    setState(() {
      _isRefreshing = true;
    });

    try {
      await ref
          .read(requestDetailsProvider(widget.reqId).notifier)
          .fetchRequestDetails();
    } catch (_) {
      if (!mounted) return;

      _showSnack(
        ref.read(languageProvider.notifier).t('requests.refreshFailed'),
        isError: true,
      );
    } finally {
      if (mounted) {
        setState(() {
          _isRefreshing = false;
        });
      }
    }
  }

  void _goBack() {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go('/');
    }
  }

  void _copyReference(String reference, bool isArabic) {
    final value = reference.trim();

    if (value.isEmpty) return;

    Clipboard.setData(ClipboardData(text: value));

    HapticFeedback.selectionClick();

    _showSnack(ref.read(languageProvider.notifier).t('requests.refCopied'));
  }

  void _goToQuickPay(String reference) {
    final isArabic = ref.read(languageProvider).isRTL;

    final value = reference.trim();

    if (value.isEmpty) {
      _showSnack(
        ref.read(languageProvider.notifier).t('payments.refUnavailable'),
        isError: true,
      );
      return;
    }

    HapticFeedback.lightImpact();

    ref.read(quickPayProvider.notifier).reset();

    ref.read(quickPayPrefillProvider.notifier).state = value;

    context.push('/quickpay');
  }

  Future<void> _openUploader({
    required String reference,
    required bool isArabic,
  }) async {
    final uploaded = await showAddRequestFilesSheet(
      context: context,
      requestRefNo: reference,
      isArabic: isArabic,
    );

    if (!uploaded || !mounted) return;

    _showSnack(ref.read(languageProvider.notifier).t('requests.filesUploaded'));

    await _refresh();
  }

  void _showSnack(String message, {bool isError = false}) {
    if (!mounted) return;

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Row(
            children: [
              Container(
                width: 29,
                height: 29,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: .14),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(
                  isError
                      ? Icons.error_outline_rounded
                      : Icons.check_circle_outline_rounded,
                  color: Colors.white,
                  size: 17,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  message,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          backgroundColor: isError ? requestDanger : requestPurple,
          behavior: SnackBarBehavior.floating,
          margin: const EdgeInsets.all(16),
          elevation: 8,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final language = ref.watch(languageProvider);

    final languageNotifier = ref.read(languageProvider.notifier);

    final state = ref.watch(requestDetailsProvider(widget.reqId));

    // Pull payment info from the list provider (which has PaymentDetails)
    final listState = ref.watch(myRequestsProvider);
    final matchedRequest = listState.allRequests
        .cast<MyRequestModel?>()
        .firstWhere((r) => r?.referenceNo == widget.reqId, orElse: () => null);
    final isPaymentPending =
        matchedRequest?.paymentPending ?? state.paymentPending;

    final isArabic = language.isRTL;

    final isDark = Theme.of(context).brightness == Brightness.dark;

    final background = isDark ? requestCanvasDark : requestCanvas;

    if (state.loading && state.requestDetails == null) {
      return _buildLoading(
        isArabic: isArabic,
        isDark: isDark,
        background: background,
      );
    }

    final details = state.requestDetails;

    if (details == null) {
      return _buildError(
        isArabic: isArabic,
        isDark: isDark,
        background: background,
      );
    }

    final status =
        (details['Status'] ?? details['RequestStatus'])?.toString().trim() ??
        '';

    final rawReference =
        (details['RefNo'] ?? details['ReferenceNo'])?.toString().trim() ?? '';

    final reference = rawReference.isNotEmpty ? rawReference : widget.reqId;

    final serviceName = isArabic
        ? (details['ServiceNameAr'] ?? details['ServiceName'] ?? '')
              .toString()
              .trim()
        : (details['ServiceNameEn'] ?? details['ServiceName'] ?? '')
              .toString()
              .trim();

    final submissionDate =
        (details['SubmissionDate'] ?? details['Date'])?.toString().trim() ??
        '—';

    final lastUpdated =
        details['LastUpdated']?.toString().trim() ??
        details['LastUpdateDate']?.toString().trim() ??
        submissionDate;

    final duration = details['Duration']?.toString().trim() ?? '—';

    final paymentReference = state.paymentRefNo.toString().trim();

    final canUpload = reference.isNotEmpty && requestAllowsFileUpload(status);

    final hasActions = canUpload || isPaymentPending;

    return Directionality(
      textDirection: isArabic ? TextDirection.rtl : TextDirection.ltr,
      child: Scaffold(
        backgroundColor: background,

        bottomNavigationBar: hasActions
            ? RequestBottomActions(
                canUpload: canUpload,
                paymentPending: isPaymentPending,
                isArabic: isArabic,
                isDark: isDark,
                onUpload: () {
                  _openUploader(reference: reference, isArabic: isArabic);
                },
                onPayment: () {
                  _goToQuickPay(
                    paymentReference.isNotEmpty ? paymentReference : reference,
                  );
                },
              )
            : null,

        body: Column(
          children: [
            ExecutiveHeader(
              title: serviceName.isNotEmpty
                  ? serviceName
                  : languageNotifier.t('common.requestDetails'),
              subtitle:
                  '${languageNotifier.t('common.referenceNo')}: '
                  '$reference',
              category: status.isNotEmpty
                  ? status
                  : languageNotifier.t('service.requestTitle'),
              icon: Icons.assignment_rounded,
              isArabic: isArabic,
              bottomWaveColor: background,
              onBack: _goBack,
              onLanguageTap: () async {
                await showLanguagePicker(context, ref);
                await _refresh();
              },
            ),

            Expanded(
              child: Stack(
                children: [
                  Positioned(
                    top: -55,
                    right: isArabic ? null : -65,
                    left: isArabic ? -65 : null,
                    child: IgnorePointer(
                      child: Container(
                        width: 175,
                        height: 175,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: requestPurple.withValues(
                            alpha: isDark ? .055 : .035,
                          ),
                        ),
                      ),
                    ),
                  ),

                  RefreshIndicator(
                    color: requestPurple,
                    backgroundColor: requestSurface(isDark),
                    onRefresh: _refresh,
                    child: SingleChildScrollView(
                      physics: const AlwaysScrollableScrollPhysics(
                        parent: BouncingScrollPhysics(),
                      ),
                      padding: EdgeInsets.fromLTRB(
                        14,
                        9,
                        14,
                        hasActions ? 28 : 42,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          RequestReferenceCard(
                            reference: reference,
                            status: status,
                            paymentPending: isPaymentPending,
                            isArabic: isArabic,
                            isDark: isDark,
                            isRefreshing: _isRefreshing,
                            onCopy: () => _copyReference(reference, isArabic),
                            onRefresh: _refresh,
                          ),

                          RequestProgressCard(
                            status: status,
                            isArabic: isArabic,
                            isDark: isDark,
                          ),

                          FutureBuilder<User?>(
                            future: _userFuture,
                            builder: (_, snapshot) {
                              return RequestApplicantCard(
                                user: snapshot.data,
                                isArabic: isArabic,
                                isDark: isDark,
                              );
                            },
                          ),

                          RequestCaseSummary(
                            status: status,
                            submissionDate: submissionDate,
                            lastUpdated: lastUpdated,
                            duration: duration,
                            paymentPending: isPaymentPending,
                            isArabic: isArabic,
                            isDark: isDark,
                          ),

                          // RequestActivityTimeline(
                          //   comments: state.comments,
                          //   isArabic: isArabic,
                          //   isDark: isDark,
                          //   onOpenFile: openFile,
                          // ),
                          RequestActivityTimeline(
                            comments: state.comments,
                            isArabic: isArabic,
                            isDark: isDark,

                            onOpenFile: (url) async {
                              try {
                                if (url.trim().isEmpty) {
                                  throw Exception('Attachment path is empty');
                                }

                                await openProtectedFile(
                                  context: context,
                                  url: url.trim(),
                                );
                              } catch (e, stackTrace) {
                                secureLog(
                                  'FILE_DEBUG: File opening failed: ${e.runtimeType}',
                                );

                                secureLog('FILE_DEBUG: $stackTrace');

                                if (!context.mounted) return;

                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text(
                                      isArabic
                                          ? 'تعذر فتح الملف'
                                          : 'Unable to open file',
                                    ),
                                  ),
                                );
                              }
                            },
                          ),
                          const SizedBox(height: 18),

                          RequestSecurityFooter(
                            isArabic: isArabic,
                            isDark: isDark,
                          ),
                        ],
                      ),
                    ),
                  ),

                  if (_isRefreshing)
                    PositionedDirectional(
                      top: 8,
                      end: 14,
                      child: Container(
                        width: 30,
                        height: 30,
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: requestSurface(isDark),
                          shape: BoxShape.circle,
                          border: Border.all(color: requestBorder(isDark)),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: .10),
                              blurRadius: 8,
                            ),
                          ],
                        ),
                        child: const CircularProgressIndicator(
                          color: requestPurple,
                          strokeWidth: 2,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLoading({
    required bool isArabic,
    required bool isDark,
    required Color background,
  }) {
    return Directionality(
      textDirection: isArabic ? TextDirection.rtl : TextDirection.ltr,
      child: Scaffold(
        backgroundColor: background,
        body: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 66,
                height: 66,
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  gradient: requestGradient,
                  borderRadius: BorderRadius.circular(21),
                  boxShadow: [
                    BoxShadow(
                      color: requestPurple.withValues(alpha: .26),
                      blurRadius: 21,
                      offset: const Offset(0, 8),
                    ),
                  ],
                ),
                child: const CircularProgressIndicator(
                  color: Colors.white,
                  strokeWidth: 2.5,
                  strokeCap: StrokeCap.round,
                ),
              ),
              const SizedBox(height: 18),
              Text(
                ref
                    .read(languageProvider.notifier)
                    .t('requests.loadingDetails'),
                style: TextStyle(
                  color: requestPrimaryText(isDark),
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 5),
              Text(
                ref.read(languageProvider.notifier).t('common.pleaseWait'),
                style: TextStyle(
                  color: requestSecondaryText(isDark),
                  fontSize: 11,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildError({
    required bool isArabic,
    required bool isDark,
    required Color background,
  }) {
    return Directionality(
      textDirection: isArabic ? TextDirection.rtl : TextDirection.ltr,
      child: Scaffold(
        backgroundColor: background,
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(28),
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.all(24),
              decoration: requestCardDecoration(isDark, accent: requestDanger),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 70,
                    height: 70,
                    decoration: BoxDecoration(
                      color: requestDanger.withValues(alpha: .08),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.cloud_off_rounded,
                      color: requestDanger,
                      size: 34,
                    ),
                  ),
                  const SizedBox(height: 17),
                  Text(
                    ref
                        .read(languageProvider.notifier)
                        .t('requests.detailsLoadFailed'),
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: requestPrimaryText(isDark),
                      fontSize: 16,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  const SizedBox(height: 7),
                  Text(
                    ref
                        .read(languageProvider.notifier)
                        .t('requests.checkConnection'),
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: requestSecondaryText(isDark),
                      fontSize: 11,
                      height: 1.4,
                    ),
                  ),
                  const SizedBox(height: 20),
                  SizedBox(
                    width: double.infinity,
                    height: 48,
                    child: Material(
                      color: Colors.transparent,
                      child: InkWell(
                        onTap: _refresh,
                        borderRadius: BorderRadius.circular(12),
                        child: Ink(
                          decoration: BoxDecoration(
                            gradient: requestGradient,
                            borderRadius: BorderRadius.circular(12),
                            boxShadow: [
                              BoxShadow(
                                color: requestPurple.withValues(alpha: .25),
                                blurRadius: 13,
                                offset: const Offset(0, 5),
                              ),
                            ],
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              const Icon(
                                Icons.refresh_rounded,
                                color: Colors.white,
                                size: 18,
                              ),
                              const SizedBox(width: 8),
                              Text(
                                ref
                                    .read(languageProvider.notifier)
                                    .t('common.tryAgain'),
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
