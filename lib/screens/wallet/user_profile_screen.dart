import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:smartfujairah/core/theme/app_theme.dart';
import 'package:smartfujairah/models/user_model.dart';
import 'package:smartfujairah/providers/language_provider.dart';
import 'package:smartfujairah/screens/home_screen.dart';

import 'package:smartfujairah/core/store/shared_preferences.dart';

class UserProfileScreen extends ConsumerWidget {
  const UserProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final double avatarSize = 100;
    final languageNotifier = ref.watch(languageProvider.notifier);
    return Scaffold(
      backgroundColor: Colors.grey.shade100,
      appBar: AppBar(
        backgroundColor: primaryColorNotifier.value,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.pushReplacement(
            context,
            MaterialPageRoute(builder: (_) => const HomeScreen()),
          ),
        ),
        title: const Text("Profile"),
        centerTitle: true,
        actions: [
          IconButton(
            icon: const Icon(Icons.logout),
            tooltip: 'Logout',
            onPressed: () async {
              final prefs = await SharedPreferences.getInstance();
              await prefs.clear();
              Navigator.pushReplacement(
                context,
                MaterialPageRoute(builder: (_) => const HomeScreen()),
              );
            },
          ),
        ],
      ),
      body: FutureBuilder<User?>(
        future: UserPreferences.getUser(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (!snapshot.hasData || snapshot.data == null) {
            return const Center(child: Text("No user found"));
          }
          final user = snapshot.data!;

          return SingleChildScrollView(
            child: Column(
              children: [
                // Profile Header
                Container(
                  width: double.infinity,
                  height: 220,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        primaryColorNotifier.value,
                        secondaryColorNotifier.value,
                      ],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: const BorderRadius.only(
                      bottomLeft: Radius.circular(30),
                      bottomRight: Radius.circular(30),
                    ),
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      CircleAvatar(
                        radius: avatarSize / 2,
                        backgroundColor: Colors.white24,
                        backgroundImage: user.picture.isNotEmpty
                            ? MemoryImage(
                                base64Decode(user.picture.split(',').last),
                              )
                            : null,
                        child: user.picture.isEmpty
                            ? Icon(
                                Icons.person_rounded,
                                size: avatarSize * 0.5,
                                color: Colors.white,
                              )
                            : null,
                      ),
                      const SizedBox(height: 12),
                      Text(
                        user.fullNameEn,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 22,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      if (user.fullNameAr.isNotEmpty)
                        Text(
                          user.fullNameAr,
                          style: const TextStyle(
                            color: Colors.white70,
                            fontSize: 16,
                          ),
                        ),
                      if (user.email.isNotEmpty)
                        Text(
                          user.email,
                          style: const TextStyle(
                            color: Colors.white70,
                            fontSize: 16,
                          ),
                        ),
                    ],
                  ),
                ),

                const SizedBox(height: 20),

                // Info Cards - Responsive 2-columns
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      bool twoInRow = constraints.maxWidth > 400;
                      final cards = [
                        _infoCard(
                          Icons.person,
                          languageNotifier.t("lblUserName"),
                          user.username,
                        ),
                        //  _infoCard(Icons.email, "Email", user.email),
                        _infoCard(
                          Icons.phone,
                          languageNotifier.t("lblMobile"),
                          user.mobile,
                        ),
                        _infoCard(
                          Icons.group,
                          languageNotifier.t("lblCustomerType"),
                          user.customerType,
                        ),
                        _infoCard(
                          Icons.badge,
                          languageNotifier.t("lblNationalID"),
                          user.nationalityId,
                        ),
                        _infoCard(
                          Icons.book,
                          languageNotifier.t("lblFamilyBookNo"),
                          user.familyBookNo,
                        ),
                        _infoCard(
                          Icons.family_restroom,
                          languageNotifier.t("lblFamilyName"),
                          user.familyNameEn,
                        ),
                      ];

                      if (twoInRow) {
                        List<Widget> rows = [];
                        for (int i = 0; i < cards.length; i += 2) {
                          rows.add(
                            Row(
                              children: [
                                Expanded(child: cards[i]),
                                const SizedBox(width: 16),
                                if (i + 1 < cards.length)
                                  Expanded(child: cards[i + 1])
                                else
                                  const Spacer(),
                              ],
                            ),
                          );
                        }
                        return Column(children: rows);
                      } else {
                        return Column(
                          children: cards
                              .map(
                                (card) => Padding(
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 8,
                                  ),
                                  child: card,
                                ),
                              )
                              .toList(),
                        );
                      }
                    },
                  ),
                ),

                const SizedBox(height: 30),

                // Change Password Button
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: ElevatedButton.icon(
                    onPressed: () {
                      // TODO: Navigate to Change Password Screen
                    },
                    icon: const Icon(Icons.lock_outline),
                    label: const Text(
                      "Change Password",
                      style: TextStyle(fontSize: 16),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: secondaryColorNotifier.value,
                      minimumSize: const Size(double.infinity, 50),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                  ),
                ),

                const SizedBox(height: 30),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _infoCard(IconData icon, String title, String value) {
    return Container(
      padding: const EdgeInsets.all(16),
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black12.withValues(alpha: 0.05),
            blurRadius: 10,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 22,
            backgroundColor: secondaryColorNotifier.value.withValues(
              alpha: 0.15,
            ),
            child: Icon(icon, color: secondaryColorNotifier.value, size: 22),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    color: Colors.grey.shade700,
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  value.isNotEmpty ? value : "-",
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
