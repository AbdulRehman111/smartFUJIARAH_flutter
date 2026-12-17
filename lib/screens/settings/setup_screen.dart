// import 'package:flutter/material.dart';
// import 'package:provider/provider.dart';
// import 'package:smartfujairah/locale/languages.dart';
// import 'package:smartfujairah/main.dart';
// import 'package:smartfujairah/screens/home_screen.dart';
// import 'package:smartfujairah/locale/language_en.dart';
// import 'package:smartfujairah/locale/language_ar.dart';

// class SetupScreen extends StatefulWidget {
//   final BaseLanguage language;
//   const SetupScreen({required this.language, super.key});

//   @override
//   State<SetupScreen> createState() => _SetupScreenState();
// }

// class AppLanguages {
//   static final List<LanguageModel> languages = [
//     LanguageModel(code: 'en', name: 'English', flag: '🇺🇸'),
//     LanguageModel(code: 'ar', name: 'Arabic', flag: '🇦🇪'),
//   ];
// }

// class _SetupScreenState extends State<SetupScreen> {
//   String _selectedLanguageCode = 'en';
//   bool _isDarkTheme = false;

//   @override
//   Widget build(BuildContext context) {
//     final themeNotifier = Provider.of<AppStateNotifier>(context);

//     return Scaffold(
//       backgroundColor: Theme.of(context).scaffoldBackgroundColor,
//       body: SafeArea(
//         child: Padding(
//           padding: const EdgeInsets.all(24.0),
//           child: Column(
//             crossAxisAlignment: CrossAxisAlignment.start,
//             children: [
//               Text(
//                 widget.language.getStarted,
//                 style: Theme.of(context).textTheme.headlineMedium?.copyWith(
//                   fontWeight: FontWeight.bold,
//                 ),
//               ),
//               const SizedBox(height: 16),
//               Text(
//                 'Customize your app experience',
//                 style: Theme.of(context).textTheme.bodyMedium,
//               ),
//               const SizedBox(height: 32),

//               // Language Selection
//               Text(
//                 widget.language.language,
//                 style: Theme.of(
//                   context,
//                 ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
//               ),
//               const SizedBox(height: 16),
//               Row(
//                 children: AppLanguages.languages.map((lang) {
//                   bool isSelected = _selectedLanguageCode == lang.code;
//                   return GestureDetector(
//                     onTap: () {
//                       setState(() {
//                         _selectedLanguageCode = lang.code;
//                       });
//                       // Update global locale
//                       MyApp.of(context)?.setLocale(Locale(lang.code));
//                     },
//                     child: Container(
//                       margin: const EdgeInsets.only(right: 16),
//                       padding: const EdgeInsets.symmetric(
//                         vertical: 16,
//                         horizontal: 24,
//                       ),
//                       decoration: BoxDecoration(
//                         color: isSelected
//                             ? Colors.blueAccent
//                             : Theme.of(context).cardColor,
//                         borderRadius: BorderRadius.circular(16),
//                         boxShadow: [
//                           BoxShadow(
//                             color: isSelected
//                                 ? Colors.blueAccent.withValues(alpha: 0.4)
//                                 : Colors.black12,
//                             blurRadius: isSelected ? 12 : 4,
//                             offset: const Offset(0, 6),
//                           ),
//                         ],
//                       ),
//                       child: Row(
//                         children: [
//                           Text(
//                             lang.flag ??
//                                 '', // if flag is null, use empty string
//                             style: const TextStyle(fontSize: 20),
//                           ),
//                           const SizedBox(width: 8),
//                           Text(
//                             lang.name,
//                             style: TextStyle(
//                               color: isSelected ? Colors.white : null,
//                               fontWeight: FontWeight.bold,
//                             ),
//                           ),
//                         ],
//                       ),
//                     ),
//                   );
//                 }).toList(),
//               ),
//               const SizedBox(height: 32),

//               // Theme Selection
//               SwitchListTile(
//                 title: Text(
//                   _isDarkTheme
//                       ? widget.language.appThemeDark
//                       : widget.language.appThemeLight,
//                 ),
//                 value: _isDarkTheme,
//                 onChanged: (val) {
//                   setState(() {
//                     _isDarkTheme = val;
//                   });
//                   themeNotifier.updateTheme(val);
//                   MyApp.of(context)?.setTheme(val);
//                 },
//               ),

//               const Spacer(),

//               // Start Button
//               Center(
//                 child: ElevatedButton(
//                   onPressed: () {
//                     Navigator.pushReplacement(
//                       context,
//                       MaterialPageRoute(
//                         builder: (_) => HomeScreen(
//                           language: _selectedLanguageCode == 'en'
//                               ? LanguageEn()
//                               : LanguageAr(),
//                         ),
//                       ),
//                     );
//                   },
//                   style: ElevatedButton.styleFrom(
//                     padding: const EdgeInsets.symmetric(
//                       vertical: 16,
//                       horizontal: 64,
//                     ),
//                     shape: RoundedRectangleBorder(
//                       borderRadius: BorderRadius.circular(30),
//                     ),
//                   ),
//                   child: Text(widget.language.getStarted),
//                 ),
//               ),
//               const SizedBox(height: 32),
//             ],
//           ),
//         ),
//       ),
//     );
//   }
// }
