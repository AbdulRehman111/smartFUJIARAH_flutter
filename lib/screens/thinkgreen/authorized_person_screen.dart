import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:smartfujairah/core/constants/colors.dart';
import 'package:smartfujairah/models/user_model.dart';
import 'package:smartfujairah/models/authorized_person_model.dart';
import 'package:smartfujairah/network/apis_services.dart';
import 'package:smartfujairah/providers/language_provider.dart';
import 'package:smartfujairah/widgets/executive_header.dart';

class AuthorizedPersonScreen extends ConsumerStatefulWidget {
  final VoidCallback? onBack;
  final String userId;
  final String customerType;

  const AuthorizedPersonScreen({
    super.key,
    this.onBack,
    required this.userId,
    required this.customerType,
  });

  @override
  ConsumerState<AuthorizedPersonScreen> createState() =>
      _AuthorizedPersonScreenState();
}

class _AuthorizedPersonScreenState
    extends ConsumerState<AuthorizedPersonScreen> {
  final _eidController = TextEditingController();
  final _searchFormKey = GlobalKey<FormState>();

  bool _isLoadingList = false;
  bool _isSearching = false;
  bool _isSubmitting = false;
  User? user;
  List<AuthorizedPersonModel> _authorizedPersons = [];
  PersonSearchResult? _searchResult;
  String? _searchError;

  bool _hasInternet = true;
  late StreamSubscription<List<ConnectivityResult>> _connectivitySubscription;
  final Connectivity _connectivity = Connectivity();

  @override
  void initState() {
    super.initState();
    _initializeConnectivity();
    _loadAuthorizedPersons();
  }

  @override
  void dispose() {
    _connectivitySubscription.cancel();
    _eidController.dispose();
    super.dispose();
  }

  Future<void> _initializeConnectivity() async {
    await _checkConnectivity();
    _connectivitySubscription = _connectivity.onConnectivityChanged.listen(
      _handleConnectivityChange,
    );
  }

  Future<void> _checkConnectivity() async {
    try {
      final results = await _connectivity.checkConnectivity();
      _handleConnectivityChange(results);
    } catch (e) {
      if (mounted) setState(() => _hasInternet = false);
    }
  }

  void _handleConnectivityChange(List<ConnectivityResult> results) {
    final wasConnected = _hasInternet;
    final isConnected =
        results.isNotEmpty &&
        (results.contains(ConnectivityResult.mobile) ||
            results.contains(ConnectivityResult.wifi) ||
            results.contains(ConnectivityResult.ethernet));
    if (mounted) setState(() => _hasInternet = isConnected);
    if (!wasConnected && isConnected && _authorizedPersons.isEmpty) {
      _loadAuthorizedPersons();
    }
  }

  Future<void> _loadAuthorizedPersons() async {
    final t = ref.read(languageProvider.notifier);
    if (!_hasInternet) {
      _showSnack(t.t('authorized.noInternet'), isError: true);
      return;
    }

    setState(() => _isLoadingList = true);
    try {
      final result = await Apis.getmyAuthorizedPersons(
        custID: widget.userId,
        customerType: user?.customerType ?? '',
      );
      if (result == null) throw Exception('API returned null');

      final bool isSuccess = result['IsSucsess'] == true;
      if (!isSuccess) throw Exception('API returned error');

      final typeList = result['TypeList'];
      if (typeList == null || typeList is! List) {
        throw Exception('Invalid data format');
      }

      final List<AuthorizedPersonModel> persons = [];
      for (int i = 0; i < typeList.length; i++) {
        try {
          persons.add(AuthorizedPersonModel.fromJson(typeList[i], i + 1));
        } catch (e) {
          debugPrint('Error parsing person at index $i: $e');
        }
      }

      if (mounted) {
        setState(() {
          _authorizedPersons = persons;
          _isLoadingList = false;
        });
      }
    } catch (e) {
      debugPrint('Load Error: $e');
      if (mounted) {
        setState(() => _isLoadingList = false);
        _showSnack(t.t('authorized.loadError'), isError: true);
      }
    }
  }

  void _showSnack(String msg, {bool isError = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            Icon(
              isError
                  ? Icons.error_outline_rounded
                  : Icons.check_circle_outline_rounded,
              color: Colors.white,
              size: 18,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                msg,
                style: const TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: 13,
                ),
              ),
            ),
          ],
        ),
        backgroundColor: isError
            ? const Color(0xFFDC2626)
            : const Color(0xFF16A34A),
        behavior: SnackBarBehavior.floating,
        margin: const EdgeInsets.all(16),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }

  // ── Add Person Dialog ─────────────────────────────────
  void _showAddPersonDialog() {
    final t = ref.read(languageProvider.notifier);
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    _eidController.clear();
    _searchResult = null;
    _searchError = null;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      isDismissible: false,
      builder: (context) => StatefulBuilder(
        builder: (context, setModalState) {
          return Padding(
            padding: EdgeInsets.only(
              bottom: MediaQuery.of(context).viewInsets.bottom,
            ),
            child: Container(
              decoration: BoxDecoration(
                color: isDark
                    ? scheme.surfaceContainerHigh
                    : scheme.surfaceContainerLowest,
                borderRadius: const BorderRadius.only(
                  topLeft: Radius.circular(24),
                  topRight: Radius.circular(24),
                ),
              ),
              padding: const EdgeInsets.all(20),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(
                        color: scheme.outlineVariant.withValues(alpha: .4),
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                    const SizedBox(height: 16),
                    _buildDialogHeader(t, scheme),
                    const SizedBox(height: 20),
                    if (_searchResult == null)
                      _buildEIDSearchSection(t, scheme, isDark, setModalState)
                    else
                      _buildPersonDetailsSection(
                        t,
                        scheme,
                        isDark,
                        setModalState,
                      ),
                    const SizedBox(height: 10),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildDialogHeader(LanguageNotifier t, ColorScheme scheme) {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [kGradStart, kGradMiddle, kGradEnd],
            ),
            borderRadius: BorderRadius.circular(12),
          ),
          child: const Icon(
            Icons.person_add_rounded,
            color: Colors.white,
            size: 22,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                t.t('authorized.addPerson'),
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w900,
                  color: scheme.onSurface,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                t.t('authorized.searchByEid'),
                style: TextStyle(
                  fontSize: 11,
                  color: scheme.onSurfaceVariant,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
        IconButton(
          onPressed: () {
            Navigator.pop(context);
            setState(() {
              _searchResult = null;
              _eidController.clear();
            });
          },
          icon: Icon(
            Icons.close_rounded,
            color: scheme.onSurfaceVariant,
            size: 24,
          ),
          padding: EdgeInsets.zero,
          constraints: const BoxConstraints(),
        ),
      ],
    );
  }

  Widget _buildEIDSearchSection(
    LanguageNotifier t,
    ColorScheme scheme,
    bool isDark,
    StateSetter setModalState,
  ) {
    return Form(
      key: _searchFormKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: const Color(0xFF3B82F6).withValues(alpha: .1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Icon(
                  Icons.credit_card_rounded,
                  color: Color(0xFF3B82F6),
                  size: 16,
                ),
              ),
              const SizedBox(width: 8),
              Text(
                t.t('authorized.emiratesId'),
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: scheme.onSurface,
                ),
              ),
              const Text(
                ' *',
                style: TextStyle(
                  color: Color(0xFFEF4444),
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          TextFormField(
            controller: _eidController,
            keyboardType: TextInputType.number,
            inputFormatters: [
              FilteringTextInputFormatter.digitsOnly,
              LengthLimitingTextInputFormatter(15),
              _EIDFormatter(),
            ],
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              letterSpacing: 1,
              color: scheme.onSurface,
            ),
            decoration: InputDecoration(
              hintText: '784-0000-0000000-0',
              hintStyle: TextStyle(
                color: scheme.onSurfaceVariant.withValues(alpha: .4),
                fontSize: 13,
                letterSpacing: 1,
              ),
              prefixIcon: Icon(
                Icons.badge_rounded,
                color: scheme.onSurfaceVariant.withValues(alpha: .4),
                size: 20,
              ),
              filled: true,
              fillColor: isDark
                  ? scheme.surfaceContainerHighest.withValues(alpha: .3)
                  : scheme.surfaceContainerHighest.withValues(alpha: .4),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide.none,
              ),
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 14,
                vertical: 16,
              ),
            ),
            validator: (value) {
              if (value == null || value.isEmpty) return t.t('common.required');
              final digitsOnly = value.replaceAll('-', '');
              if (digitsOnly.length != 15) return t.t('authorized.invalidEid');
              return null;
            },
            onChanged: (value) {
              if (_searchError != null) {
                setModalState(() => _searchError = null);
              }
            },
          ),
          const SizedBox(height: 16),

          if (_searchError != null) ...[
            _FadeInItem(
              delay: 0,
              child: Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: const Color(0xFFEF4444)
                      .withValues(alpha: isDark ? .15 : .08),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: const Color(0xFFEF4444).withValues(alpha: .3),
                    width: 1.5,
                  ),
                ),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(6),
                      decoration: const BoxDecoration(
                        color: Color(0xFFEF4444),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.error_rounded,
                        color: Colors.white,
                        size: 16,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            t.t('authorized.searchFailed'),
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w800,
                              color: Color(0xFFEF4444),
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            _searchError!.contains('not found') ||
                                    _searchError!.contains('لم يتم')
                                ? t.t('authorized.personNotFound')
                                : t.t('authorized.searchErrorRetry'),
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color: scheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
          ],

          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: const Color(0xFF3B82F6)
                  .withValues(alpha: isDark ? .1 : .05),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(
                color: const Color(0xFF3B82F6).withValues(alpha: .2),
              ),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.info_outline_rounded,
                  color: Color(0xFF3B82F6),
                  size: 18,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    t.t('authorized.eidHint'),
                    style: TextStyle(
                      fontSize: 11,
                      color: scheme.onSurfaceVariant,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),

          // Search button
          SizedBox(
            width: double.infinity,
            height: 50,
            child: GestureDetector(
              onTap: _isSearching ? null : () => _searchByEID(setModalState),
              child: Container(
                decoration: BoxDecoration(
                  gradient: _isSearching
                      ? null
                      : const LinearGradient(
                          colors: [kGradStart, kGradMiddle, kGradEnd],
                        ),
                  color: _isSearching ? scheme.surfaceContainerHighest : null,
                  borderRadius: BorderRadius.circular(12),
                  boxShadow: _isSearching
                      ? null
                      : [
                          BoxShadow(
                            color: kGradMiddle.withValues(alpha: .3),
                            blurRadius: 12,
                            offset: const Offset(0, 4),
                          ),
                        ],
                ),
                child: Center(
                  child: _isSearching
                      ? const SizedBox(
                          height: 22,
                          width: 22,
                          child: CircularProgressIndicator(
                            color: Colors.white,
                            strokeWidth: 2,
                          ),
                        )
                      : Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Icon(
                              Icons.search_rounded,
                              color: Colors.white,
                              size: 20,
                            ),
                            const SizedBox(width: 10),
                            Text(
                              t.t('common.search'),
                              style: const TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w900,
                                color: Colors.white,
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
    );
  }

  Widget _buildPersonDetailsSection(
    LanguageNotifier t,
    ColorScheme scheme,
    bool isDark,
    StateSetter setModalState,
  ) {
    final result = _searchResult!;
    return Column(
      children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: const Color(0xFF16A34A)
                .withValues(alpha: isDark ? .15 : .08),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: const Color(0xFF16A34A).withValues(alpha: .3),
              width: 1.5,
            ),
          ),
          child: Column(
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: const BoxDecoration(
                  color: Color(0xFF16A34A),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.check_circle_rounded,
                  color: Colors.white,
                  size: 32,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                t.t('authorized.personFound'),
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w900,
                  color: scheme.onSurface,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                t.t('authorized.reviewDetails'),
                style: TextStyle(
                  fontSize: 12,
                  color: scheme.onSurfaceVariant,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        _buildDetailCard(
          icon: Icons.person_rounded,
          label: t.t('authorized.nameEn'),
          value: result.nameEn,
          color: headerPrimary,
          scheme: scheme,
          isDark: isDark,
        ),
        const SizedBox(height: 10),
        _buildDetailCard(
          icon: Icons.person_rounded,
          label: t.t('authorized.nameAr'),
          value: result.nameAr,
          color: headerPrimary,
          scheme: scheme,
          isDark: isDark,
        ),
        const SizedBox(height: 10),
        _buildDetailCard(
          icon: Icons.credit_card_rounded,
          label: t.t('authorized.emiratesId'),
          value: result.idn,
          color: const Color(0xFF3B82F6),
          scheme: scheme,
          isDark: isDark,
        ),
        const SizedBox(height: 10),
        _buildDetailCard(
          icon: Icons.phone_rounded,
          label: t.t('authorized.phone'),
          value: result.mobileNum,
          color: const Color(0xFF16A34A),
          scheme: scheme,
          isDark: isDark,
        ),
        const SizedBox(height: 10),
        _buildDetailCard(
          icon: Icons.badge_rounded,
          label: t.t('authorized.loginName'),
          value: result.loginName,
          color: const Color(0xFF8B5CF6),
          scheme: scheme,
          isDark: isDark,
        ),
        const SizedBox(height: 20),
        Row(
          children: [
            Expanded(
              child: GestureDetector(
                onTap: () => setModalState(() {
                  _searchResult = null;
                  _eidController.clear();
                }),
                child: Container(
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: scheme.outlineVariant.withValues(
                        alpha: isDark ? .3 : .5,
                      ),
                      width: 1.5,
                    ),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.arrow_back_rounded,
                        size: 18,
                        color: scheme.onSurfaceVariant,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        t.t('common.back'),
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              flex: 2,
              child: SizedBox(
                height: 50,
                child: GestureDetector(
                  onTap: _isSubmitting ? null : _submitAuthorizedPerson,
                  child: Container(
                    decoration: BoxDecoration(
                      gradient: _isSubmitting
                          ? null
                          : const LinearGradient(
                              colors: [Color(0xFF16A34A), Color(0xFF15803D)],
                            ),
                      color: _isSubmitting
                          ? scheme.surfaceContainerHighest
                          : null,
                      borderRadius: BorderRadius.circular(12),
                      boxShadow: _isSubmitting
                          ? null
                          : [
                              BoxShadow(
                                color: const Color(0xFF16A34A)
                                    .withValues(alpha: .3),
                                blurRadius: 12,
                                offset: const Offset(0, 4),
                              ),
                            ],
                    ),
                    child: Center(
                      child: _isSubmitting
                          ? const SizedBox(
                              height: 22,
                              width: 22,
                              child: CircularProgressIndicator(
                                color: Colors.white,
                                strokeWidth: 2,
                              ),
                            )
                          : Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                const Icon(
                                  Icons.check_circle_rounded,
                                  color: Colors.white,
                                  size: 20,
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  t.t('authorized.confirmAdd'),
                                  style: const TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w900,
                                    color: Colors.white,
                                  ),
                                ),
                              ],
                            ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildDetailCard({
    required IconData icon,
    required String label,
    required String value,
    required Color color,
    required ColorScheme scheme,
    required bool isDark,
  }) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color.withValues(alpha: isDark ? .1 : .05),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withValues(alpha: .2)),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: color.withValues(alpha: isDark ? .2 : .1),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, size: 18, color: color),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w600,
                    color: scheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  value,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                    color: scheme.onSurface,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ── Search & Submit ───────────────────────────────────
  Future<void> _searchByEID(StateSetter setModalState) async {
    final t = ref.read(languageProvider.notifier);
    if (!_hasInternet) {
      _showSnack(t.t('authorized.noInternet'), isError: true);
      return;
    }
    if (!_searchFormKey.currentState!.validate()) return;

    setModalState(() => _isSearching = true);

    try {
      final eidNumber = _eidController.text.replaceAll('-', '');
      final data = await Apis.getCustomerByEID(eidNumber);

      if (data['IsSucsess'] != true) {
        throw Exception(data['ErrorMessage'] ?? 'Search failed');
      }

      final results = data['Results'];
      if (results == null || results is! List || results.isEmpty) {
        throw Exception('Person not found');
      }

      final searchResult = PersonSearchResult.fromJson(results[0]);
      setModalState(() {
        _isSearching = false;
        _searchResult = searchResult;
      });
    } catch (e) {
      debugPrint('Search Error: $e');
      setModalState(() {
        _isSearching = false;
        _searchError = e.toString();
      });
    }
  }

  Future<void> _submitAuthorizedPerson() async {
    final t = ref.read(languageProvider.notifier);
    if (!_hasInternet) {
      _showSnack(t.t('authorized.noInternet'), isError: true);
      return;
    }
    if (_searchResult == null) return;

    setState(() => _isSubmitting = true);

    try {
      final selectedPerson = _searchResult!;
      final apiResponse = await Apis.addAuthorizedPersons(
        customerid: widget.userId.toString(),
        authPersonType: 'Customer',
        authPersonid: selectedPerson.id.toString(),
        customertype: widget.customerType,
      );

      final refNo = apiResponse?['Result']?.toString() ?? '';

      if (apiResponse != null && apiResponse['IsSucsess'] == true) {
        if (mounted) {
          setState(() => _isSubmitting = false);
          Navigator.pop(context);
          _showSnack(
            '${t.t('authorized.addSuccess')}\n${t.t('authorized.requestId')} $refNo',
          );
          _loadAuthorizedPersons();
        }
      } else {
        throw Exception(apiResponse?['message'] ?? 'Unknown error');
      }
    } catch (e) {
      debugPrint('Submit Error: $e');
      if (mounted) {
        setState(() => _isSubmitting = false);
        _showSnack(t.t('authorized.submitError'), isError: true);
      }
    }
  }

  // ── Build ─────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    final isArabic = ref.watch(languageProvider.select((s) => s.isRTL));
    final t = ref.watch(languageProvider.notifier);
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Directionality(
      textDirection: isArabic ? TextDirection.rtl : TextDirection.ltr,
      child: Scaffold(
        backgroundColor: scheme.surface,
        body: Column(
          children: [
            ExecutiveHeader(
              title: t.t('authorized.title'),
              subtitle: t.t('notifications.municipality'),
              category: t.t('authorized.authorizedPersons'),
              icon: Icons.people_alt_rounded,
              isArabic: isArabic,
              bottomWaveColor: scheme.surface,
              onBack: () {
                if (widget.onBack != null) {
                  widget.onBack!();
                } else if (Navigator.canPop(context))
                  Navigator.pop(context);
              },
              onLanguageTap: () =>
                  ref.read(languageProvider.notifier).toggleLanguage(),
            ),
            // Connection + count strip
            _buildStatusStrip(scheme, isDark, t),
            Expanded(child: _buildContent(scheme, isDark, t)),
          ],
        ),
        floatingActionButton: _buildFAB(t, scheme),
      ),
    );
  }

  Widget _buildStatusStrip(
    ColorScheme scheme,
    bool isDark,
    LanguageNotifier t,
  ) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
        decoration: BoxDecoration(
          color: isDark
              ? scheme.surfaceContainerHigh
              : scheme.surfaceContainerLowest,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: scheme.outlineVariant.withValues(alpha: isDark ? .15 : .3),
          ),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [kGradStart, kGradMiddle, kGradEnd],
                ),
                borderRadius: BorderRadius.circular(9),
              ),
              child: const Icon(
                Icons.people_alt_rounded,
                color: Colors.white,
                size: 15,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    t.t('authorized.myPersons'),
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
                      color: scheme.onSurface,
                    ),
                  ),
                  Text(
                    '${_authorizedPersons.length} ${t.t('authorized.persons')}',
                    style: TextStyle(
                      fontSize: 11,
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
            // Connection badge
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color:
                    (_hasInternet
                            ? const Color(0xFF16A34A)
                            : const Color(0xFFEF4444))
                        .withValues(alpha: isDark ? .15 : .1),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(
                  color:
                      (_hasInternet
                              ? const Color(0xFF16A34A)
                              : const Color(0xFFEF4444))
                          .withValues(alpha: .3),
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    _hasInternet ? Icons.wifi_rounded : Icons.wifi_off_rounded,
                    color: _hasInternet
                        ? const Color(0xFF16A34A)
                        : const Color(0xFFEF4444),
                    size: 12,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    _hasInternet
                        ? t.t('authorized.online')
                        : t.t('authorized.offline'),
                    style: TextStyle(
                      color: _hasInternet
                          ? const Color(0xFF16A34A)
                          : const Color(0xFFEF4444),
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 6),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: kGradMiddle.withValues(alpha: isDark ? .15 : .10),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: kGradMiddle.withValues(alpha: .25)),
              ),
              child: Text(
                '${_authorizedPersons.length}',
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w900,
                  color: kGradMiddle,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildContent(ColorScheme scheme, bool isDark, LanguageNotifier t) {
    if (_isLoadingList) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const CircularProgressIndicator(
              color: headerPrimary,
              strokeWidth: 3,
            ),
            const SizedBox(height: 16),
            Text(
              t.t('common.loading'),
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: scheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      );
    }

    if (_authorizedPersons.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 100,
              height: 100,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: kGradMiddle.withValues(alpha: isDark ? .12 : .08),
                border: Border.all(
                  color: kGradMiddle.withValues(alpha: isDark ? .2 : .15),
                ),
              ),
              child: Icon(
                Icons.person_off_rounded,
                size: 44,
                color: isDark ? kGradMiddle : headerPrimary,
              ),
            ),
            const SizedBox(height: 20),
            Text(
              t.t('authorized.noRecords'),
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w800,
                color: scheme.onSurface,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              t.t('authorized.noRecordsDesc'),
              style: TextStyle(fontSize: 13, color: scheme.onSurfaceVariant),
            ),
            const SizedBox(height: 24),
            GestureDetector(
              onTap: _showAddPersonDialog,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 24,
                  vertical: 12,
                ),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [kGradStart, kGradMiddle, kGradEnd],
                  ),
                  borderRadius: BorderRadius.circular(12),
                  boxShadow: [
                    BoxShadow(
                      color: kGradMiddle.withValues(alpha: .35),
                      blurRadius: 10,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.person_add_rounded,
                      color: Colors.white,
                      size: 17,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      t.t('authorized.addFirst'),
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 36),
      physics: const BouncingScrollPhysics(),
      itemCount: _authorizedPersons.length,
      itemBuilder: (context, index) {
        final person = _authorizedPersons[index];
        return _FadeInItem(
          delay: index * 50,
          child: _buildPersonCard(person, scheme, isDark, t),
        );
      },
    );
  }

  Widget _buildPersonCard(
    AuthorizedPersonModel person,
    ColorScheme scheme,
    bool isDark,
    LanguageNotifier t,
  ) {
    final isArabic = ref.read(languageProvider).isRTL;
    final isAccepted = person.statusEn.toLowerCase() == 'accepted';
    final isSubmitted = person.statusEn.toLowerCase() == 'submitted';
    final statusColor = isAccepted
        ? const Color(0xFF16A34A)
        : (isSubmitted ? const Color(0xFFF59E0B) : scheme.onSurfaceVariant);

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: isDark
            ? scheme.surfaceContainerHigh
            : scheme.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: statusColor.withValues(alpha: .3),
          width: 1.5,
        ),
      ),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: statusColor.withValues(alpha: isDark ? .12 : .08),
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(13),
                topRight: Radius.circular(13),
              ),
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: statusColor,
                    shape: BoxShape.circle,
                  ),
                  child: Text(
                    '${person.sn}',
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w900,
                      color: Colors.white,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        isArabic
                            ? person.authPersonNameAr
                            : person.authPersonNameEn,
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w900,
                          color: scheme.onSurface,
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 2),
                      Row(
                        children: [
                          Icon(
                            Icons.badge_rounded,
                            size: 12,
                            color: scheme.onSurfaceVariant,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            'ID: ${person.authorizedPersonID}',
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w600,
                              color: scheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: statusColor,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    isArabic ? person.statusAr : person.statusEn,
                    style: const TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                    ),
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              children: [
                _buildInfoRow(
                  icon: Icons.person_outline_rounded,
                  label: t.t('authorized.personType'),
                  value: person.authorizedPersonType,
                  color: headerPrimary,
                  scheme: scheme,
                  isDark: isDark,
                ),
                const SizedBox(height: 8),
                _buildInfoRow(
                  icon: Icons.link_rounded,
                  label: t.t('authorized.linkType'),
                  value: person.linkType,
                  color: const Color(0xFF3B82F6),
                  scheme: scheme,
                  isDark: isDark,
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: _buildSmallInfoCard(
                        icon: Icons.confirmation_number_rounded,
                        label: t.t('authorized.refNo'),
                        value: person.refNo,
                        color: const Color(0xFF16A34A),
                        scheme: scheme,
                        isDark: isDark,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _buildSmallInfoCard(
                        icon: Icons.calendar_today_rounded,
                        label: t.t('authorized.date'),
                        value: person.submitDate,
                        color: const Color(0xFFEC4899),
                        scheme: scheme,
                        isDark: isDark,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInfoRow({
    required IconData icon,
    required String label,
    required String value,
    required Color color,
    required ColorScheme scheme,
    required bool isDark,
  }) {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: color.withValues(alpha: isDark ? .1 : .05),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: color.withValues(alpha: .2)),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(
              color: color.withValues(alpha: isDark ? .2 : .1),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(icon, size: 16, color: color),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w600,
                    color: scheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  value,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                    color: scheme.onSurface,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSmallInfoCard({
    required IconData icon,
    required String label,
    required String value,
    required Color color,
    required ColorScheme scheme,
    required bool isDark,
  }) {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: color.withValues(alpha: isDark ? .1 : .05),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: color.withValues(alpha: .2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 14, color: color),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  label,
                  style: TextStyle(
                    fontSize: 9,
                    fontWeight: FontWeight.w600,
                    color: scheme.onSurfaceVariant,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w800,
              color: scheme.onSurface,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }

  Widget _buildFAB(LanguageNotifier t, ColorScheme scheme) {
    return FloatingActionButton.extended(
      onPressed: _showAddPersonDialog,
      backgroundColor: headerPrimary,
      icon: const Icon(Icons.person_add_rounded, color: Colors.white, size: 20),
      label: Text(
        t.t('authorized.addNew'),
        style: const TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w900,
          color: Colors.white,
        ),
      ),
      elevation: 4,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
    );
  }
}

// ── EID Formatter ───────────────────────────────────────
class _EIDFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final text = newValue.text.replaceAll('-', '');
    final buffer = StringBuffer();
    for (int i = 0; i < text.length; i++) {
      buffer.write(text[i]);
      if (i == 2 || i == 6 || i == 13) buffer.write('-');
    }
    final formatted = buffer.toString();
    return TextEditingValue(
      text: formatted,
      selection: TextSelection.collapsed(offset: formatted.length),
    );
  }
}

// ── Staggered Fade-In ───────────────────────────────────
class _FadeInItem extends StatefulWidget {
  final int delay;
  final Widget child;
  const _FadeInItem({required this.delay, required this.child});
  @override
  State<_FadeInItem> createState() => _FadeInItemState();
}

class _FadeInItemState extends State<_FadeInItem> {
  bool _visible = false;
  @override
  void initState() {
    super.initState();
    Future.delayed(Duration(milliseconds: widget.delay), () {
      if (mounted) setState(() => _visible = true);
    });
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedOpacity(
      duration: const Duration(milliseconds: 350),
      curve: Curves.easeOut,
      opacity: _visible ? 1.0 : 0.0,
      child: AnimatedSlide(
        duration: const Duration(milliseconds: 350),
        curve: Curves.easeOut,
        offset: _visible ? Offset.zero : const Offset(0, 0.04),
        child: widget.child,
      ),
    );
  }
}
