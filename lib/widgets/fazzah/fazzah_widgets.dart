import 'package:flutter/material.dart';
import 'package:smartfujairah/core/constants/colors.dart';

const Color primaryColor = kBrand;

class RadioOption extends StatelessWidget {
  final String title;
  final bool value;
  final bool groupValue;
  final Function(bool?) onChanged;

  final bool isLoggedIn;

  const RadioOption({
    super.key,
    required this.title,
    required this.value,
    required this.groupValue,
    required this.onChanged,

    required this.isLoggedIn,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Radio<bool>(
          value: value,
          groupValue: groupValue,
          activeColor: primaryColor,
          onChanged: (val) {
            if (!isLoggedIn) {
              Navigator.pushNamed(context, "/login");
              return;
            }
            onChanged(val);
          },
        ),
        Text(title),
      ],
    );
  }
}

/// Circular attachment button
class AttachButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final Function() onTap;
  final bool done;

  const AttachButton({
    super.key,
    required this.icon,
    required this.label,
    required this.onTap,
    this.done = false,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        GestureDetector(
          onTap: onTap,
          child: Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: done ? Colors.green : primaryColor,
            ),
            child: Icon(icon, color: Colors.white, size: 28),
          ),
        ),
        const SizedBox(height: 4),
        Text(label, style: const TextStyle(fontWeight: FontWeight.bold)),
      ],
    );
  }
}
