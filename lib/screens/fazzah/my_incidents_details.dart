import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:smartfujairah/core/constants/colors.dart';
import 'package:smartfujairah/models/complaint.dart';
import 'package:smartfujairah/providers/language_provider.dart';
import 'package:smartfujairah/widgets/fazzah/attachment_preview.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:smartfujairah/widgets/common/language_picker.dart';

class ComplaintDetailsScreen extends ConsumerWidget {
  final Complaint complaint;
  const ComplaintDetailsScreen({super.key, required this.complaint});

  Map<String, Color> getStatusColors(String status) {
    switch (status.toLowerCase()) {
      case "resolved":
        return {'bg': Colors.green.shade100, 'text': Colors.green.shade800};
      case "in progress":
        return {'bg': Colors.orange.shade100, 'text': Colors.orange.shade800};
      case "pending":
        return {'bg': Colors.red.shade100, 'text': Colors.red.shade800};
      case "cancelled":
        return {'bg': Colors.red.shade100, 'text': Colors.red.shade800};
      case "completed":
        return {'bg': Colors.blue.shade100, 'text': Colors.blue.shade800};
      default:
        return {'bg': Colors.grey.shade200, 'text': Colors.grey.shade800};
    }
  }

  Widget buildInfoRow(
    BuildContext context,
    IconData icon,
    String label,
    String value,
  ) {
    final colorScheme = Theme.of(context).colorScheme;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 18, color: colorScheme.primary),
          const SizedBox(width: 10),
          Expanded(
            child: RichText(
              text: TextSpan(
                text: "$label: ",
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  color: colorScheme.onSurface,
                ),
                children: [
                  TextSpan(
                    text: value,
                    style: TextStyle(
                      fontWeight: FontWeight.normal,
                      color: colorScheme.onSurfaceVariant,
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

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final languageState = ref.watch(languageProvider);
    final languageNotifier = ref.read(languageProvider.notifier);

    final isArabic = languageState.isRTL;
    final colors = getStatusColors(complaint.status);

    final colorScheme = Theme.of(context).colorScheme;

    String t(String en, String ar) => isArabic ? ar : en;

    return Scaffold(
      backgroundColor: colorScheme.surface,
      body: Directionality(
        textDirection: isArabic ? TextDirection.rtl : TextDirection.ltr,
        child: SingleChildScrollView(
          child: Column(
            children: [
              // ================= HEADER =================
              Container(
                width: double.infinity,
                padding: const EdgeInsets.fromLTRB(16, 50, 16, 24),
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    colors: [headerDark, headerPrimary, headerSecondary],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                ),
                child: Column(
                  children: [
                    Row(
                      children: [
                        InkWell(
                          onTap: () => Navigator.pop(context),
                          child: Container(
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.15),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Icon(
                              isArabic
                                  ? Icons.arrow_forward_rounded
                                  : Icons.arrow_back_rounded,
                              color: Colors.white,
                            ),
                          ),
                        ),
                        const Spacer(),
                        InkWell(
                          onTap: () => showLanguagePicker(context, ref),
                          child: Container(
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.15),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: const Icon(
                              Icons.language,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 20),

                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.15),
                            borderRadius: BorderRadius.circular(15),
                          ),
                          child: const Icon(
                            Icons.description_rounded,
                            color: Colors.white,
                            size: 28,
                          ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                "${t("Complaint Ref:", "رقم الشكوى")} ${complaint.refNo}",
                                style: const TextStyle(
                                  fontSize: 20,
                                  fontWeight: FontWeight.w900,
                                  color: Colors.white,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 5,
                                ),
                                decoration: BoxDecoration(
                                  color: colors['bg'],
                                  borderRadius: BorderRadius.circular(7),
                                ),
                                child: Text(
                                  complaint.status,
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    color: colors['text'],
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 16),

              // ================= DETAILS =================
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Column(
                  children: [
                    Card(
                      color: colorScheme.surfaceContainerHighest,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          children: [
                            buildInfoRow(
                              context,
                              Icons.person,
                              t("Name", "الاسم"),
                              complaint.name ?? "N/A",
                            ),

                            buildInfoRow(
                              context,
                              Icons.subject,
                              t("Subject", "الموضوع"),
                              complaint.subject ?? "N/A",
                            ),

                            buildInfoRow(
                              context,
                              Icons.phone,
                              t("Phone#", "رقم الهاتف"),
                              complaint.phone ?? "N/A",
                            ),

                            buildInfoRow(
                              context,
                              Icons.category,
                              t("Category", "الفئة"),
                              complaint.categoryName ?? "N/A",
                            ),

                            // ✅ RESTORED FIELD
                            buildInfoRow(
                              context,
                              Icons.account_tree,
                              t("Branch", "الفرع"),
                              complaint.branch ?? "N/A",
                            ),

                            // ✅ RESTORED FIELD
                            buildInfoRow(
                              context,
                              Icons.label,
                              t("Main Category", "الفئة الرئيسية"),
                              complaint.mainCategory ?? "N/A",
                            ),

                            // ✅ RESTORED FIELD
                            buildInfoRow(
                              context,
                              Icons.label_outline,
                              t("Sub Category", "الفئة الفرعية"),
                              complaint.subCategory ?? "N/A",
                            ),

                            buildInfoRow(
                              context,
                              Icons.description,
                              t("Details", "التفاصيل"),
                              complaint.details ?? "N/A",
                            ),

                            if (complaint.location != null)
                              InkWell(
                                onTap: () async {
                                  final url = Uri.parse(complaint.location!);
                                  if (await canLaunchUrl(url)) {
                                    await launchUrl(url);
                                  }
                                },
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 10,
                                  ),
                                  child: Row(
                                    children: [
                                      Icon(
                                        Icons.location_on,
                                        size: 18,
                                        color: colorScheme.primary,
                                      ),
                                      const SizedBox(width: 8),
                                      Text(
                                        languageNotifier.t(
                                          "common.viewLocation",
                                        ),
                                        style: TextStyle(
                                          color: colorScheme.primary,
                                          decoration: TextDecoration.underline,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Dates
                    Card(
                      color: colorScheme.surfaceContainerHighest,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          children: [
                            buildInfoRow(
                              context,
                              Icons.calendar_today,
                              t("Submitted", "تاريخ الإرسال"),
                              complaint.submittedDate ?? "N/A",
                            ),
                            buildInfoRow(
                              context,
                              Icons.check_circle,
                              t("Completed", "تاريخ الإكمال"),
                              complaint.completionDate ?? "N/A",
                            ),
                          ],
                        ),
                      ),
                    ),

                    const SizedBox(height: 16),

                    Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        t("Attachments", "المرفقات"),
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 18,
                          color: colorScheme.onSurface,
                        ),
                      ),
                    ),

                    const SizedBox(height: 10),

                    complaint.attachments.isNotEmpty
                        ? SizedBox(
                            height: 100,
                            child: ListView.builder(
                              scrollDirection: Axis.horizontal,
                              itemCount: complaint.attachments.length,
                              itemBuilder: (context, index) =>
                                  AttachmentPreview(
                                    fileUrl: complaint.attachments[index],
                                  ),
                            ),
                          )
                        : Text(
                            t("No attachments", "لا توجد مرفقات"),
                            style: TextStyle(
                              color: colorScheme.onSurfaceVariant,
                            ),
                          ),

                    const SizedBox(height: 30),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
