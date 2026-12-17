import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:smartfujairah/core/constants/colors.dart';
import 'package:smartfujairah/providers/language_provider.dart';
import 'package:smartfujairah/widgets/common/language_picker.dart';

class GuestScreen extends ConsumerWidget {
  final VoidCallback onLogin;
  final VoidCallback onGuest;

  const GuestScreen({super.key, required this.onLogin, required this.onGuest});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final languageState = ref.watch(languageProvider);
    final languageNotifier = ref.read(languageProvider.notifier);

    final isRTL = languageState.isRTL;

    return Directionality(
      textDirection: isRTL ? TextDirection.rtl : TextDirection.ltr,
      child: Scaffold(
        body: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [kBrandLight, Colors.white],
            ),
          ),
          child: SafeArea(
            child: Column(
              children: [
                /// 🔴 HEADER
                Container(
                  decoration: const BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.centerLeft,
                      end: Alignment.centerRight,
                      colors: [headerDark, headerSecondary],
                    ),
                  ),
                  padding: const EdgeInsets.only(
                    top: 24,
                    bottom: 80,
                    left: 24,
                    right: 24,
                  ),
                  child: Column(
                    children: [
                      /// 🌐 Language Toggle
                      Align(
                        alignment: isRTL
                            ? Alignment.centerLeft
                            : Alignment.centerRight,
                        child: TextButton.icon(
                          onPressed: () => showLanguagePicker(context, ref),
                          icon: const Icon(Icons.language, color: Colors.white),
                          label: Text(
                            languageState.language.nativeName,
                            style: const TextStyle(color: Colors.white),
                          ),
                          style: TextButton.styleFrom(
                            backgroundColor: Colors.white.withValues(
                              alpha: 0.2,
                            ),
                          ),
                        ),
                      ),

                      const SizedBox(height: 24),

                      /// 🏙️ Logo
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: const Icon(
                          Icons.location_city,
                          size: 80,
                          color: kBrand,
                        ),
                      ),

                      const SizedBox(height: 24),

                      /// 📝 Title
                      Text(
                        languageNotifier.t('guest.title'),
                        style: const TextStyle(
                          fontSize: 28,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                        textAlign: TextAlign.center,
                      ),

                      const SizedBox(height: 8),

                      /// 📝 Subtitle
                      Text(
                        languageNotifier.t('guest.subtitle'),
                        style: const TextStyle(
                          fontSize: 14,
                          color: Color(0xFFFECDD3),
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ),
                ),

                /// 🟢 CONTENT
                Expanded(
                  child: Transform.translate(
                    offset: const Offset(0, -48),
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.symmetric(horizontal: 24),
                      child: Column(
                        children: [
                          /// 🔲 Main Card
                          Card(
                            elevation: 8,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16),
                            ),
                            child: Padding(
                              padding: const EdgeInsets.all(24),
                              child: Column(
                                children: [
                                  Text(
                                    languageNotifier.t('guest.welcome'),
                                    style: const TextStyle(
                                      fontSize: 20,
                                      fontWeight: FontWeight.w600,
                                      color: Color(0xFF1F2937),
                                    ),
                                    textAlign: TextAlign.center,
                                  ),

                                  const SizedBox(height: 16),

                                  Text(
                                    languageNotifier.t('guest.description'),
                                    style: TextStyle(
                                      fontSize: 14,
                                      color: Colors.grey.shade600,
                                    ),
                                    textAlign: TextAlign.center,
                                  ),

                                  const SizedBox(height: 24),

                                  /// 🔐 UAE PASS
                                  SizedBox(
                                    width: double.infinity,
                                    height: 48,
                                    child: ElevatedButton.icon(
                                      onPressed: onLogin,
                                      icon: const Icon(Icons.shield),
                                      label: Text(
                                        languageNotifier.t(
                                          'guest.loginUAEPass',
                                        ),
                                      ),
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor: const Color(
                                          0xFF991B1B,
                                        ),
                                      ),
                                    ),
                                  ),

                                  const SizedBox(height: 12),

                                  /// 🏢 Company Login
                                  SizedBox(
                                    width: double.infinity,
                                    height: 48,
                                    child: OutlinedButton.icon(
                                      onPressed: onLogin,
                                      icon: const Icon(Icons.business),
                                      label: Text(
                                        languageNotifier.t(
                                          'guest.loginCompany',
                                        ),
                                      ),
                                      style: OutlinedButton.styleFrom(
                                        foregroundColor: const Color(
                                          0xFF991B1B,
                                        ),
                                        side: const BorderSide(
                                          color: Color(0xFF991B1B),
                                          width: 2,
                                        ),
                                      ),
                                    ),
                                  ),

                                  const SizedBox(height: 12),

                                  /// 👤 Continue as Guest
                                  TextButton(
                                    onPressed: onGuest,
                                    child: Text(
                                      languageNotifier.t('guest.continueGuest'),
                                      style: TextStyle(
                                        fontSize: 16,
                                        color: Colors.grey.shade600,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),

                          const SizedBox(height: 24),

                          /// 🧩 Features
                          GridView.count(
                            crossAxisCount: 2,
                            shrinkWrap: true,
                            physics: const NeverScrollableScrollPhysics(),
                            mainAxisSpacing: 16,
                            crossAxisSpacing: 16,
                            childAspectRatio: 1.1,
                            children: [
                              _buildFeatureCard(
                                Icons.check_circle,
                                languageNotifier.t('guest.quickPay'),
                                languageNotifier.t('guest.quickPayDesc'),
                              ),
                              _buildFeatureCard(
                                Icons.business,
                                languageNotifier.t('guest.services'),
                                languageNotifier.t('guest.servicesDesc'),
                              ),
                              _buildFeatureCard(
                                Icons.shield,
                                languageNotifier.t('guest.secure'),
                                languageNotifier.t('guest.secureDesc'),
                              ),
                              _buildFeatureCard(
                                Icons.support_agent,
                                languageNotifier.t('guest.support'),
                                languageNotifier.t('guest.supportDesc'),
                              ),
                            ],
                          ),

                          const SizedBox(height: 24),

                          /// 📄 Footer
                          Column(
                            children: [
                              Text(
                                languageNotifier.t('guest.poweredBy'),
                                style: TextStyle(
                                  fontSize: 12,
                                  color: Colors.grey.shade500,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                languageNotifier.t('guest.copyright'),
                                style: TextStyle(
                                  fontSize: 12,
                                  color: Colors.grey.shade500,
                                ),
                              ),
                            ],
                          ),

                          const SizedBox(height: 24),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildFeatureCard(IconData icon, String title, String description) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: Colors.grey.shade200),
        borderRadius: BorderRadius.circular(12),
      ),
      padding: const EdgeInsets.all(16),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, size: 32, color: const Color(0xFF991B1B)),
          const SizedBox(height: 8),
          Text(title, textAlign: TextAlign.center),
          const SizedBox(height: 4),
          Text(description, textAlign: TextAlign.center),
        ],
      ),
    );
  }
}
