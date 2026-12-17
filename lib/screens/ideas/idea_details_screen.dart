import 'package:flutter/material.dart';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart' show DateFormat;
import 'package:smartfujairah/core/constants/colors.dart';
import 'package:smartfujairah/core/utils/dialogs.dart';
import 'package:smartfujairah/providers/ideas/idea_details_provider.dart';
import 'package:smartfujairah/providers/language_provider.dart';
import 'package:smartfujairah/widgets/executive_header.dart';

class IdeaDetailsScreen extends ConsumerStatefulWidget {
  final String ideaId;
  final int dislikes;
  final int likes;
  final Map<String, dynamic> basicIdea;

  const IdeaDetailsScreen({
    super.key,
    required this.ideaId,
    required this.basicIdea,
    required this.dislikes,
    required this.likes,
  });

  @override
  ConsumerState<IdeaDetailsScreen> createState() => _IdeaDetailsScreenState();
}

class _IdeaDetailsScreenState extends ConsumerState<IdeaDetailsScreen> {
  bool _showCommentForm = false;
  bool _hasChanged = false;
  final _commentCtr = TextEditingController();
  final _nameCtr = TextEditingController();

  @override
  void initState() {
    super.initState();
    Future.microtask(() {
      ref
          .read(ideaDetailsProvider(widget.ideaId).notifier)
          .loadData(widget.ideaId);
    });
  }

  @override
  void dispose() {
    _commentCtr.dispose();
    _nameCtr.dispose();
    super.dispose();
  }

  Future<void> _handleVote(bool isLike) async {
    final notifier = ref.read(ideaDetailsProvider(widget.ideaId).notifier);
    final t = ref.read(languageProvider.notifier);

    final state = ref.read(ideaDetailsProvider(widget.ideaId));
    if (state.ideaDetails == null) return;

    final confirmed = await DialogUtils.showConfirmation(
      context,
      isLike
          ? t.t('ideaDetails.likeConfirm')
          : t.t('ideaDetails.dislikeConfirm'),
      title: t.t('ideaDetails.confirm'),
    );

    if (confirmed == true) {
      final success = await notifier.handleLike(widget.ideaId, isLike);
      if (success) {
        _hasChanged = true;
        if (!mounted) return;
        _showSnack(t.t('ideaDetails.voteRecorded'));
      }
    }
  }

  Future<void> _submitComment() async {
    final notifier = ref.read(ideaDetailsProvider(widget.ideaId).notifier);
    final t = ref.read(languageProvider.notifier);

    if (_nameCtr.text.trim().isEmpty || _commentCtr.text.trim().isEmpty) {
      _showSnack(t.t('ideaDetails.enterNameAndComment'), isError: true);
      return;
    }

    final confirmed = await DialogUtils.showConfirmation(
      context,
      _commentCtr.text.trim(),
      title: t.t('ideaDetails.confirm'),
    );

    if (confirmed != true) return;

    final success = await notifier.submitComment(
      ideaId: widget.ideaId,
      name: _nameCtr.text.trim(),
      comment: _commentCtr.text.trim(),
    );

    if (success) {
      _nameCtr.clear();
      _commentCtr.clear();
      _showSnack(t.t('ideaDetails.commentAdded'));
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
    final state = ref.watch(ideaDetailsProvider(widget.ideaId));
    final isArabic = ref.watch(languageProvider.select((s) => s.isRTL));
    final t = ref.watch(languageProvider.notifier);
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final idea = state.ideaDetails ?? {};
    final likes = idea['likes'] ?? widget.likes;
    final dislikes = idea['dislikes'] ?? widget.dislikes;
    final comments = state.comments;

    if (state.isLoading) {
      return Scaffold(
        backgroundColor: scheme.surface,
        body: Center(
          child: CircularProgressIndicator(
            color: kGradMiddle.withValues(alpha: .6),
          ),
        ),
      );
    }

    return Directionality(
      textDirection: isArabic ? TextDirection.rtl : TextDirection.ltr,
      child: Scaffold(
        backgroundColor: scheme.surface,
        floatingActionButton: FloatingActionButton.extended(
          onPressed: () => setState(() => _showCommentForm = !_showCommentForm),
          backgroundColor: kGradMiddle,
          icon: const Icon(
            Icons.comment_rounded,
            color: Colors.white,
            size: 20,
          ),
          label: Text(
            t.t('ideaDetails.comment'),
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        body: Column(
          children: [
            ExecutiveHeader(
              title: t.t('ideaDetails.title'),
              subtitle: t.t('notifications.municipality'),
              category: t.t('ideaDetails.category'),
              icon: Icons.lightbulb_rounded,
              isArabic: isArabic,
              bottomWaveColor: scheme.surface,
              onBack: () {
                if (Navigator.canPop(context)) {
                  Navigator.of(context).pop(_hasChanged);
                }
              },
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 100),
                physics: const AlwaysScrollableScrollPhysics(
                  parent: BouncingScrollPhysics(),
                ),
                children: [
                  // ── IDEA INFO CARD ──
                  _buildIdeaCard(idea, t, scheme, isDark),
                  const SizedBox(height: 14),

                  // ── DESCRIPTION ──
                  _buildDescriptionCard(
                    idea['projectDescription'] ?? '',
                    t,
                    scheme,
                    isDark,
                  ),
                  const SizedBox(height: 14),

                  // ── VOTE SECTION ──
                  _buildVoteSection(
                    likes,
                    dislikes,
                    state.isLiking,
                    t,
                    scheme,
                    isDark,
                  ),
                  const SizedBox(height: 14),

                  // ── COMMENT FORM ──
                  if (_showCommentForm)
                    _buildCommentForm(state, t, scheme, isDark),

                  // ── COMMENTS LIST ──
                  _buildCommentsSection(comments, t, scheme, isDark),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ─── IDEA CARD ────────────────────────────────────────────
  Widget _buildIdeaCard(
    Map idea,
    LanguageNotifier t,
    ColorScheme scheme,
    bool isDark,
  ) {
    final title = idea['projectName'] ?? '';
    final user = idea['userFullName'] ?? '';
    final phone = idea['phoneNumber'] ?? '';
    final date = _formatDate(idea['submissionDate']);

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
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Title with gradient accent
          Row(
            children: [
              Container(
                width: 3,
                height: 20,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [kGradStart, kGradMiddle],
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                  ),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  title,
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    color: scheme.onSurface,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),

          // Info rows
          _infoRow(Icons.person_outline_rounded, user, scheme, isDark),
          _infoRow(Icons.phone_outlined, phone, scheme, isDark),
          _infoRow(Icons.calendar_today_outlined, date, scheme, isDark),
        ],
      ),
    );
  }

  Widget _infoRow(IconData icon, String text, ColorScheme scheme, bool isDark) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(
              color: kGradMiddle.withValues(alpha: isDark ? .12 : .06),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(icon, size: 14, color: kGradMiddle),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              text,
              style: TextStyle(fontSize: 13, color: scheme.onSurfaceVariant),
            ),
          ),
        ],
      ),
    );
  }

  // ─── DESCRIPTION CARD ─────────────────────────────────────
  Widget _buildDescriptionCard(
    String description,
    LanguageNotifier t,
    ColorScheme scheme,
    bool isDark,
  ) {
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
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.description_outlined, size: 16, color: kGradMiddle),
              const SizedBox(width: 8),
              Text(
                t.t('ideaDetails.description'),
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: scheme.onSurface,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            description,
            style: TextStyle(
              fontSize: 14,
              height: 1.6,
              color: scheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }

  // ─── VOTE SECTION ─────────────────────────────────────────
  Widget _buildVoteSection(
    int likes,
    int dislikes,
    bool isLiking,
    LanguageNotifier t,
    ColorScheme scheme,
    bool isDark,
  ) {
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
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.how_to_vote_rounded, color: kGradMiddle, size: 16),
              const SizedBox(width: 8),
              Text(
                t.t('ideaDetails.voteOnIdea'),
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: scheme.onSurface,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _voteBtn(
                  Icons.thumb_up_rounded,
                  '$likes',
                  const Color(0xFF16A34A),
                  isLiking ? null : () => _handleVote(true),
                  scheme,
                  isDark,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _voteBtn(
                  Icons.thumb_down_rounded,
                  '$dislikes',
                  const Color(0xFFEF4444),
                  isLiking ? null : () => _handleVote(false),
                  scheme,
                  isDark,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _voteBtn(
    IconData icon,
    String label,
    Color color,
    VoidCallback? onTap,
    ColorScheme scheme,
    bool isDark,
  ) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 14),
        decoration: BoxDecoration(
          color: color.withValues(alpha: isDark ? .12 : .06),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: color.withValues(alpha: .25)),
        ),
        child: Column(
          children: [
            Icon(icon, color: color, size: 22),
            const SizedBox(height: 4),
            Text(
              label,
              style: TextStyle(
                fontWeight: FontWeight.w700,
                color: scheme.onSurface,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ─── COMMENT FORM ─────────────────────────────────────────
  Widget _buildCommentForm(
    dynamic state,
    LanguageNotifier t,
    ColorScheme scheme,
    bool isDark,
  ) {
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: isDark
            ? scheme.surfaceContainerHigh
            : scheme.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: kGradMiddle.withValues(alpha: isDark ? .2 : .15),
        ),
        boxShadow: isDark
            ? null
            : [
                BoxShadow(
                  color: kGradMiddle.withValues(alpha: .06),
                  blurRadius: 10,
                  offset: const Offset(0, 3),
                ),
              ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Header
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [kGradStart, kGradMiddle],
                  ),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Icon(
                  Icons.edit_rounded,
                  color: Colors.white,
                  size: 14,
                ),
              ),
              const SizedBox(width: 8),
              Text(
                t.t('ideaDetails.writeComment'),
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: scheme.onSurface,
                ),
              ),
              const Spacer(),
              GestureDetector(
                onTap: () => setState(() => _showCommentForm = false),
                child: Icon(
                  Icons.close_rounded,
                  size: 18,
                  color: scheme.onSurfaceVariant.withValues(alpha: .6),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),

          // Name field
          TextField(
            controller: _nameCtr,
            style: TextStyle(fontSize: 13, color: scheme.onSurface),
            decoration: _fieldDecor(
              hint: t.t('ideaDetails.name'),
              icon: Icons.person_outline_rounded,
              scheme: scheme,
              isDark: isDark,
            ),
          ),
          const SizedBox(height: 10),

          // Comment field
          TextField(
            controller: _commentCtr,
            maxLines: 3,
            style: TextStyle(fontSize: 13, color: scheme.onSurface),
            decoration: _fieldDecor(
              hint: t.t('ideaDetails.yourComment'),
              scheme: scheme,
              isDark: isDark,
            ),
          ),
          const SizedBox(height: 12),

          // Submit
          GestureDetector(
            onTap: state.isSubmittingComment ? null : _submitComment,
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 13),
              decoration: BoxDecoration(
                gradient: state.isSubmittingComment
                    ? null
                    : const LinearGradient(
                        colors: [kGradStart, kGradMiddle, kGradEnd],
                      ),
                color: state.isSubmittingComment
                    ? kGradMiddle.withValues(alpha: .4)
                    : null,
                borderRadius: BorderRadius.circular(10),
                boxShadow: state.isSubmittingComment
                    ? null
                    : [
                        BoxShadow(
                          color: kGradMiddle.withValues(alpha: .3),
                          blurRadius: 8,
                          offset: const Offset(0, 3),
                        ),
                      ],
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.send_rounded, size: 14, color: Colors.white),
                  const SizedBox(width: 6),
                  Text(
                    t.t('ideaDetails.post'),
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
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

  InputDecoration _fieldDecor({
    required String hint,
    IconData? icon,
    required ColorScheme scheme,
    required bool isDark,
  }) {
    return InputDecoration(
      hintText: hint,
      hintStyle: TextStyle(
        fontSize: 12.5,
        color: scheme.onSurfaceVariant.withValues(alpha: .4),
      ),
      prefixIcon: icon != null
          ? Icon(icon, color: kGradMiddle, size: 16)
          : null,
      filled: true,
      fillColor: scheme.surfaceContainerHighest.withValues(
        alpha: isDark ? .3 : .5,
      ),
      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: BorderSide(
          color: scheme.outlineVariant.withValues(alpha: isDark ? .15 : .3),
        ),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: BorderSide(
          color: scheme.outlineVariant.withValues(alpha: isDark ? .15 : .3),
        ),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: kGradMiddle, width: 1.5),
      ),
    );
  }

  // ─── COMMENTS SECTION ─────────────────────────────────────
  Widget _buildCommentsSection(
    List comments,
    LanguageNotifier t,
    ColorScheme scheme,
    bool isDark,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Container(
              width: 3,
              height: 16,
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [kGradStart, kGradMiddle],
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                ),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(width: 8),
            Text(
              t.t('ideaDetails.comments'),
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w800,
                color: scheme.onSurface,
              ),
            ),
            const SizedBox(width: 8),
            if (comments.isNotEmpty)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: kGradMiddle.withValues(alpha: isDark ? .15 : .08),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  '${comments.length}',
                  style: const TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    color: kGradMiddle,
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 12),

        if (comments.isEmpty)
          Center(
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 20),
              child: Column(
                children: [
                  Icon(
                    Icons.chat_bubble_outline_rounded,
                    size: 36,
                    color: scheme.onSurfaceVariant.withValues(alpha: .3),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    t.t('ideaDetails.noComments'),
                    style: TextStyle(
                      fontSize: 13,
                      color: scheme.onSurfaceVariant.withValues(alpha: .6),
                    ),
                  ),
                ],
              ),
            ),
          )
        else
          ...comments.map((c) => _buildCommentCard(c, scheme, isDark)),
      ],
    );
  }

  Widget _buildCommentCard(Map c, ColorScheme scheme, bool isDark) {
    final name = c['userFullName'] ?? '';
    final avatar = name.isNotEmpty ? name[0].toUpperCase() : 'U';

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: isDark
            ? scheme.surfaceContainerHigh
            : scheme.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: scheme.outlineVariant.withValues(alpha: isDark ? .15 : .3),
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  kGradStart.withValues(alpha: .15),
                  kGradMiddle.withValues(alpha: .15),
                ],
              ),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Center(
              child: Text(
                avatar,
                style: const TextStyle(
                  fontWeight: FontWeight.w800,
                  color: kGradMiddle,
                  fontSize: 14,
                ),
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name,
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 13,
                    color: scheme.onSurface,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  c['comment'] ?? '',
                  style: TextStyle(
                    fontSize: 13,
                    height: 1.5,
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

  String _formatDate(String? dateStr) {
    if (dateStr == null || dateStr.isEmpty) return '';
    try {
      final date = DateTime.parse(dateStr);
      return DateFormat('dd MMM yyyy').format(date);
    } catch (e) {
      return dateStr;
    }
  }
}
