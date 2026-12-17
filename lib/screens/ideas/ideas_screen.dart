import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:smartfujairah/core/constants/colors.dart';
import 'package:smartfujairah/core/helper/sound_helper.dart';
import 'package:smartfujairah/core/utils/dialogs.dart';
import 'package:smartfujairah/core/utils/get_device_id.dart';
import 'package:smartfujairah/core/utils/images.dart';
import 'package:smartfujairah/network/apis_services.dart';
import 'package:smartfujairah/providers/ideas/ideas_provider.dart';
import 'package:smartfujairah/providers/language_provider.dart';
import 'package:smartfujairah/widgets/executive_header.dart';

class IdeasFeatureScreen extends ConsumerStatefulWidget {
  const IdeasFeatureScreen({super.key});

  @override
  ConsumerState<IdeasFeatureScreen> createState() => _IdeasFeatureScreenState();
}

class _IdeasFeatureScreenState extends ConsumerState<IdeasFeatureScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  int _selectedIndex = 0;

  final _formKey = GlobalKey<FormState>();
  final _titleCtr = TextEditingController();
  final _detailsCtr = TextEditingController();
  final _nameCtr = TextEditingController();
  final _contactCtr = TextEditingController();
  final _noSpecialChars = RegExp(r'^[a-zA-Z0-9\s\u0600-\u06FF]+$');

  bool _isSubmitting = false;
  PlatformFile? _selectedFile;
  String? _uploadedAttachmentPath;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _tabController.addListener(() {
      setState(() => _selectedIndex = _tabController.index);
      if (!_tabController.indexIsChanging && _tabController.index == 1) {
        ref.read(ideasProvider.notifier).loadIdeas();
      }
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(ideasProvider.notifier).loadIdeas();
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    _titleCtr.dispose();
    _detailsCtr.dispose();
    _nameCtr.dispose();
    _contactCtr.dispose();
    super.dispose();
  }

  Future<void> _pickAttachment() async {
    final t = ref.read(languageProvider.notifier);
    try {
      PermissionStatus permission;
      if (Platform.isAndroid) {
        permission = await Permission.photos.request();
      } else {
        permission = await Permission.storage.request();
      }

      if (!permission.isGranted && !permission.isLimited) {
        if (mounted) _showSnack(t.t('ideas.permissionDenied'), isError: true);
        return;
      }

      final List<PlatformFile> result = await FilePicker.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['pdf', 'doc', 'docx', 'jpg', 'jpeg', 'png'],
      );

      if (result.isEmpty) return;

      final selected = result.first;

      if (selected.path == null) return;

      final file = File(selected.path!);
      if (!mounted) return;

      final uploadedPath = await Apis.uploadIdeaFileToServer(file);
      if (!mounted) return;

      if (uploadedPath != null) {
        setState(() {
          _selectedFile = selected;
          _uploadedAttachmentPath = uploadedPath;
        });
      } else {
        _showSnack(t.t('ideas.uploadFailed'), isError: true);
      }
    } catch (e) {
      debugPrint("Attachment pick error: $e");
      if (mounted) _showSnack(t.t('ideas.processFailed'), isError: true);
    }
  }

  Future<void> _submit() async {
    if (_isSubmitting) return;
    setState(() => _isSubmitting = true);
    FocusScope.of(context).unfocus();

    final t = ref.read(languageProvider.notifier);

    try {
      final deviceID = await getAppDeviceId();

      if (!_formKey.currentState!.validate()) {
        setState(() => _isSubmitting = false);
        return;
      }

      bool isValid(String v) =>
          v.trim().isNotEmpty && _noSpecialChars.hasMatch(v);

      if (!isValid(_titleCtr.text) ||
          !isValid(_detailsCtr.text) ||
          !isValid(_nameCtr.text)) {
        _showSnack(t.t('ideas.fillAllFields'), isError: true);
        setState(() => _isSubmitting = false);
        return;
      }

      final confirmed = await DialogUtils.showConfirmation(
        context,
        t.t('ideas.confirmMessage'),
        title: t.t('ideas.confirmTitle'),
        confirmText: t.t('ideas.confirm'),
        cancelText: t.t('common.cancel'),
      );

      if (confirmed != true) {
        setState(() => _isSubmitting = false);
        return;
      }

      if (!mounted) return;
      final scheme = Theme.of(context).colorScheme;
      final isDark = Theme.of(context).brightness == Brightness.dark;

      showDialog(
        context: context,
        barrierDismissible: false,
        useRootNavigator: true,
        builder: (_) => Center(
          child: Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: isDark
                  ? scheme.surfaceContainerHigh
                  : scheme.surfaceContainerLowest,
              borderRadius: BorderRadius.circular(16),
            ),
            child: const CircularProgressIndicator(color: kGradMiddle),
          ),
        ),
      );

      final List<Map<String, dynamic>> attachments = [];
      if (_uploadedAttachmentPath != null) {
        attachments.add({
          "type": getFileType(_uploadedAttachmentPath!),
          "file": _uploadedAttachmentPath!,
        });
      }

      final success = await Apis.submitIdea(
        name: _titleCtr.text.trim(),
        description: _detailsCtr.text.trim(),
        userName: _nameCtr.text.trim(),
        phone: _contactCtr.text.trim(),
        deviceId: deviceID,
        attachments: attachments,
      );

      if (mounted && Navigator.of(context, rootNavigator: true).canPop()) {
        Navigator.of(context, rootNavigator: true).pop();
      }

      if (!mounted) return;

      if (success) {
        SoundHelper.playSuccess();
        _showSuccessDialog();
      } else {
        _showSnack(t.t('ideas.submitFailed'), isError: true);
      }
    } catch (e) {
      if (mounted && Navigator.of(context, rootNavigator: true).canPop()) {
        Navigator.of(context, rootNavigator: true).pop();
      }
      if (mounted) _showSnack(t.t('ideas.somethingWrong'), isError: true);
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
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
              title: t.t('ideas.title'),
              subtitle: t.t('notifications.municipality'),
              category: t.t('ideas.category'),
              icon: Icons.lightbulb_rounded,
              isArabic: isArabic,
              bottomWaveColor: scheme.surface,
              onBack: () {
                if (context.canPop()) {
                  context.pop();
                } else {
                  context.go('/suggestions&complaints');
                }
              },
            ),
            _buildTabBar(t, scheme, isDark),
            Expanded(
              child: TabBarView(
                controller: _tabController,
                children: [
                  _buildMyIdeaTab(t, scheme, isDark),
                  _buildExploreTab(t, scheme, isDark),
                ],
              ),
            ),
          ],
        ),
        floatingActionButton: _selectedIndex == 1
            ? FloatingActionButton.extended(
                onPressed: () => _tabController.animateTo(0),
                backgroundColor: kGradMiddle,
                icon: const Icon(Icons.add_rounded, color: Colors.white),
                label: Text(
                  t.t('ideas.addIdea'),
                  style: const TextStyle(
                    fontWeight: FontWeight.w600,
                    color: Colors.white,
                  ),
                ),
              )
            : null,
      ),
    );
  }

  // ─── TAB BAR ──────────────────────────────────────────────
  Widget _buildTabBar(LanguageNotifier t, ColorScheme scheme, bool isDark) {
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 8, 16, 12),
      height: 56,
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: isDark
            ? scheme.surfaceContainerHigh
            : scheme.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: scheme.outlineVariant.withValues(alpha: isDark ? .15 : .3),
        ),
        boxShadow: isDark
            ? null
            : [
                BoxShadow(
                  color: Colors.black.withValues(alpha: .03),
                  blurRadius: 8,
                  offset: const Offset(0, 2),
                ),
              ],
      ),
      child: Row(
        children: [
          _buildTab(
            icon: Icons.lightbulb_rounded,
            label: t.t('ideas.myIdea'),
            selected: _selectedIndex == 0,
            onTap: () => _tabController.animateTo(0),
            scheme: scheme,
            isDark: isDark,
          ),
          const SizedBox(width: 6),
          _buildTab(
            icon: Icons.explore_rounded,
            label: t.t('ideas.explore'),
            selected: _selectedIndex == 1,
            onTap: () => _tabController.animateTo(1),
            scheme: scheme,
            isDark: isDark,
          ),
        ],
      ),
    );
  }

  Widget _buildTab({
    required IconData icon,
    required String label,
    required bool selected,
    required VoidCallback onTap,
    required ColorScheme scheme,
    required bool isDark,
  }) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeInOutCubic,
          decoration: BoxDecoration(
            gradient: selected
                ? const LinearGradient(
                    colors: [kGradStart, kGradMiddle, kGradEnd],
                  )
                : null,
            borderRadius: BorderRadius.circular(12),
            boxShadow: selected
                ? [
                    BoxShadow(
                      color: kGradMiddle.withValues(alpha: .3),
                      blurRadius: 8,
                      offset: const Offset(0, 3),
                    ),
                  ]
                : null,
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                padding: const EdgeInsets.all(7),
                decoration: BoxDecoration(
                  color: selected
                      ? Colors.white.withValues(alpha: .2)
                      : kGradMiddle.withValues(alpha: isDark ? .12 : .08),
                  borderRadius: BorderRadius.circular(9),
                ),
                child: Icon(
                  icon,
                  size: 18,
                  color: selected ? Colors.white : kGradMiddle,
                ),
              ),
              const SizedBox(width: 8),
              Text(
                label,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                  color: selected ? Colors.white : scheme.onSurface,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ─── MY IDEA TAB ──────────────────────────────────────────
  Widget _buildMyIdeaTab(LanguageNotifier t, ColorScheme scheme, bool isDark) {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 40),
      physics: const AlwaysScrollableScrollPhysics(
        parent: BouncingScrollPhysics(),
      ),
      child: Column(
        children: [
          _buildInfoBanner(t, scheme, isDark),
          const SizedBox(height: 12),
          _buildFormCard(t, scheme, isDark),
        ],
      ),
    );
  }

  Widget _buildInfoBanner(LanguageNotifier t, ColorScheme scheme, bool isDark) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: isDark
            ? scheme.surfaceContainerHigh
            : kGradStart.withValues(alpha: .04),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: kGradStart.withValues(alpha: isDark ? .15 : .12),
        ),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              gradient: const LinearGradient(colors: [kGradStart, kGradMiddle]),
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(
              Icons.lightbulb_outline,
              color: Colors.white,
              size: 18,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  t.t('ideas.haveAnIdea'),
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: scheme.onSurface,
                  ),
                ),
                Text(
                  t.t('ideas.shareWithUs'),
                  style: TextStyle(
                    fontSize: 11,
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFormCard(LanguageNotifier t, ColorScheme scheme, bool isDark) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isDark
            ? scheme.surfaceContainerHigh
            : scheme.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: scheme.outlineVariant.withValues(alpha: isDark ? .15 : .3),
        ),
        boxShadow: isDark
            ? null
            : [
                BoxShadow(
                  color: Colors.black.withValues(alpha: .03),
                  blurRadius: 8,
                  offset: const Offset(0, 2),
                ),
              ],
      ),
      child: Form(
        key: _formKey,
        child: Column(
          children: [
            _buildField(
              label: t.t('ideas.ideaTitle'),
              icon: Icons.title_rounded,
              controller: _titleCtr,
              scheme: scheme,
              isDark: isDark,
            ),
            const SizedBox(height: 12),
            _buildField(
              label: t.t('ideas.ideaDetails'),
              icon: Icons.description_rounded,
              controller: _detailsCtr,
              scheme: scheme,
              isDark: isDark,
              maxLines: 5,
            ),
            const SizedBox(height: 12),
            _buildField(
              label: t.t('ideas.yourName'),
              icon: Icons.person_rounded,
              controller: _nameCtr,
              scheme: scheme,
              isDark: isDark,
            ),
            const SizedBox(height: 12),
            _buildField(
              label: t.t('ideas.phone'),
              icon: Icons.phone_rounded,
              controller: _contactCtr,
              scheme: scheme,
              isDark: isDark,
              hint: "05xxxxxxxx",
              keyboardType: TextInputType.phone,
            ),
            const SizedBox(height: 12),
            _buildAttachmentZone(t, scheme, isDark),
            const SizedBox(height: 12),
            _buildReviewNote(t, scheme, isDark),
            const SizedBox(height: 18),
            _buildSubmitBtn(t, scheme, isDark),
          ],
        ),
      ),
    );
  }

  Widget _buildField({
    required String label,
    required IconData icon,
    required TextEditingController controller,
    required ColorScheme scheme,
    required bool isDark,
    String? hint,
    int maxLines = 1,
    TextInputType? keyboardType,
  }) {
    return TextFormField(
      controller: controller,
      maxLines: maxLines,
      keyboardType: keyboardType,
      style: TextStyle(fontSize: 13, color: scheme.onSurface),
      decoration: InputDecoration(
        labelText: label,
        hintText: hint ?? label,
        hintStyle: TextStyle(
          color: scheme.onSurfaceVariant.withValues(alpha: .4),
          fontSize: 12.5,
        ),
        labelStyle: TextStyle(color: scheme.onSurfaceVariant, fontSize: 13),
        prefixIcon: Icon(icon, color: kGradMiddle, size: 18),
        filled: true,
        fillColor: scheme.surfaceContainerHighest.withValues(
          alpha: isDark ? .3 : .5,
        ),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 13,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(
            color: scheme.outlineVariant.withValues(alpha: isDark ? .15 : .3),
          ),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(
            color: scheme.outlineVariant.withValues(alpha: isDark ? .15 : .3),
          ),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: kGradMiddle, width: 1.5),
        ),
      ),
    );
  }

  Widget _buildAttachmentZone(
    LanguageNotifier t,
    ColorScheme scheme,
    bool isDark,
  ) {
    return GestureDetector(
      onTap: _pickAttachment,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
        decoration: BoxDecoration(
          color: scheme.surfaceContainerHighest.withValues(
            alpha: isDark ? .3 : .5,
          ),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: _selectedFile != null
                ? kGradMiddle.withValues(alpha: .3)
                : scheme.outlineVariant.withValues(alpha: isDark ? .15 : .3),
          ),
        ),
        child: Row(
          children: [
            Icon(Icons.upload_file_rounded, color: kGradMiddle, size: 18),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                _selectedFile?.name ?? t.t('ideas.attachFile'),
                style: TextStyle(
                  fontSize: 13,
                  color: _selectedFile != null
                      ? scheme.onSurface
                      : scheme.onSurfaceVariant.withValues(alpha: .5),
                ),
                overflow: TextOverflow.ellipsis,
              ),
            ),
            if (_selectedFile != null)
              GestureDetector(
                onTap: () => setState(() {
                  _selectedFile = null;
                  _uploadedAttachmentPath = null;
                }),
                child: Icon(
                  Icons.close_rounded,
                  size: 16,
                  color: scheme.onSurfaceVariant,
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildReviewNote(LanguageNotifier t, ColorScheme scheme, bool isDark) {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: kGradStart.withValues(alpha: isDark ? .06 : .03),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: kGradStart.withValues(alpha: isDark ? .12 : .08),
        ),
      ),
      child: Row(
        children: [
          Icon(Icons.info_outline_rounded, color: kGradMiddle, size: 16),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              t.t('ideas.reviewNote'),
              style: TextStyle(fontSize: 11, color: scheme.onSurfaceVariant),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSubmitBtn(LanguageNotifier t, ColorScheme scheme, bool isDark) {
    return GestureDetector(
      onTap: _isSubmitting ? null : _submit,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 15),
        decoration: BoxDecoration(
          gradient: _isSubmitting
              ? null
              : const LinearGradient(
                  colors: [kGradStart, kGradMiddle, kGradEnd],
                ),
          color: _isSubmitting ? kGradMiddle.withValues(alpha: .4) : null,
          borderRadius: BorderRadius.circular(14),
          boxShadow: _isSubmitting
              ? null
              : [
                  BoxShadow(
                    color: kGradMiddle.withValues(alpha: .35),
                    blurRadius: 14,
                    offset: const Offset(0, 5),
                  ),
                ],
        ),
        child: _isSubmitting
            ? Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      color: Colors.white,
                      strokeWidth: 2.5,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Text(
                    t.t('ideas.submitting'),
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                    ),
                  ),
                ],
              )
            : Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.send_rounded, color: Colors.white, size: 18),
                  const SizedBox(width: 8),
                  Text(
                    t.t('ideas.submitIdea'),
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                      color: Colors.white,
                    ),
                  ),
                ],
              ),
      ),
    );
  }

  // ─── EXPLORE TAB ──────────────────────────────────────────
  Widget _buildExploreTab(LanguageNotifier t, ColorScheme scheme, bool isDark) {
    final state = ref.watch(ideasProvider);

    if (state.isLoading) {
      return Center(
        child: CircularProgressIndicator(
          color: kGradMiddle.withValues(alpha: .6),
        ),
      );
    }

    final ideas = state.ideas;

    if (ideas.isEmpty) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.lightbulb_outline_rounded,
              size: 48,
              color: scheme.onSurfaceVariant.withValues(alpha: .3),
            ),
            const SizedBox(height: 12),
            Text(
              t.t('ideas.noIdeas'),
              style: TextStyle(
                fontSize: 14,
                color: scheme.onSurfaceVariant,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      );
    }

    final ideasToDisplay = state.ideas.take(state.itemsToShow).toList();
    final hasMore = state.itemsToShow < state.ideas.length;

    return RefreshIndicator(
      color: kGradMiddle,
      onRefresh: () async => ref.read(ideasProvider.notifier).refreshIdeas(),
      child: ListView.builder(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 40),
        itemCount: ideasToDisplay.length + (hasMore ? 1 : 0),
        itemBuilder: (context, index) {
          if (index == ideasToDisplay.length && hasMore) {
            return Center(
              child: TextButton(
                onPressed: () => ref.read(ideasProvider.notifier).showMore(),
                child: Text(
                  t.t('ideas.showMore'),
                  style: const TextStyle(
                    color: kGradMiddle,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            );
          }

          final reversedIndex = ideas.length - 1 - index;
          final idea = ideas[reversedIndex];

          final title = idea['projectName'] ?? '';
          final author = idea['userFullName'] ?? '';
          final date = idea['submissionDate1'] ?? '';
          final avatar = author.isNotEmpty ? author[0] : 'A';
          final ideaId = idea['id'].toString();
          final likes = int.tryParse(idea['likes'].toString()) ?? 0;
          final dislikes = int.tryParse(idea['dislikes'].toString()) ?? 0;

          final avatarColors = [
            const Color(0xFF3B82F6),
            const Color(0xFF9333EA),
            const Color(0xFF06B6D4),
            const Color(0xFF10B981),
            const Color(0xFF6366F1),
            const Color(0xFFEF4444),
          ];
          final avatarColor = avatarColors[index % avatarColors.length];

          return _buildIdeaCard(
            title: title,
            author: author,
            date: date,
            avatar: avatar,
            avatarColor: avatarColor,
            likes: likes,
            dislikes: dislikes,
            scheme: scheme,
            isDark: isDark,
            onTap: () async {
              final result = await context.push(
                '/suggestions&complaints/idea-details/$ideaId',
                extra: {
                  'basicIdea': idea,
                  'likes': likes,
                  'dislikes': dislikes,
                },
              );
              if (result == true) {
                ref.read(ideasProvider.notifier).refreshIdeas();
              }
            },
          );
        },
      ),
    );
  }

  Widget _buildIdeaCard({
    required String title,
    required String author,
    required String date,
    required String avatar,
    required Color avatarColor,
    required int likes,
    required int dislikes,
    required ColorScheme scheme,
    required bool isDark,
    required VoidCallback onTap,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: onTap,
          child: Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: isDark
                  ? scheme.surfaceContainerHigh
                  : scheme.surfaceContainerLowest,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: scheme.outlineVariant.withValues(
                  alpha: isDark ? .15 : .3,
                ),
              ),
              boxShadow: isDark
                  ? null
                  : [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: .03),
                        blurRadius: 8,
                        offset: const Offset(0, 2),
                      ),
                    ],
            ),
            child: Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [avatarColor, avatarColor.withValues(alpha: .7)],
                    ),
                    borderRadius: BorderRadius.circular(11),
                  ),
                  child: Center(
                    child: Text(
                      avatar,
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          color: scheme.onSurface,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        author,
                        style: TextStyle(
                          fontSize: 12,
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                      Text(
                        date,
                        style: TextStyle(
                          fontSize: 11,
                          color: scheme.onSurfaceVariant.withValues(alpha: .6),
                        ),
                      ),
                      const SizedBox(height: 6),
                      Row(
                        children: [
                          Icon(
                            Icons.thumb_up_alt_outlined,
                            size: 14,
                            color: kGradMiddle,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            '$likes',
                            style: TextStyle(
                              fontSize: 12,
                              color: scheme.onSurfaceVariant,
                            ),
                          ),
                          const SizedBox(width: 14),
                          const Icon(
                            Icons.thumb_down_alt_outlined,
                            size: 14,
                            color: Color(0xFFEF4444),
                          ),
                          const SizedBox(width: 4),
                          Text(
                            '$dislikes',
                            style: TextStyle(
                              fontSize: 12,
                              color: scheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                Icon(
                  Icons.chevron_right_rounded,
                  size: 18,
                  color: scheme.onSurfaceVariant.withValues(alpha: .4),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ─── SUCCESS DIALOG ───────────────────────────────────────
  void _showSuccessDialog() {
    final t = ref.read(languageProvider.notifier);
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => Dialog(
        backgroundColor: isDark
            ? scheme.surfaceContainerHigh
            : scheme.surfaceContainerLowest,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFF10B981), Color(0xFF059669)],
                  ),
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFF10B981).withValues(alpha: .3),
                      blurRadius: 12,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: const Icon(
                  Icons.check_rounded,
                  color: Colors.white,
                  size: 40,
                ),
              ),
              const SizedBox(height: 20),
              Text(
                t.t('ideas.submitted'),
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: scheme.onSurface,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                t.t('ideas.thankYou'),
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 14, color: scheme.onSurfaceVariant),
              ),
              const SizedBox(height: 24),
              GestureDetector(
                onTap: () {
                  _titleCtr.clear();
                  _detailsCtr.clear();
                  _nameCtr.clear();
                  _contactCtr.clear();
                  _uploadedAttachmentPath = null;
                  _selectedFile = null;
                  _formKey.currentState?.reset();
                  Navigator.pop(ctx);
                },
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [kGradStart, kGradMiddle, kGradEnd],
                    ),
                    borderRadius: BorderRadius.circular(12),
                    boxShadow: [
                      BoxShadow(
                        color: kGradMiddle.withValues(alpha: .3),
                        blurRadius: 8,
                        offset: const Offset(0, 3),
                      ),
                    ],
                  ),
                  child: Center(
                    child: Text(
                      t.t('ideas.okay'),
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
