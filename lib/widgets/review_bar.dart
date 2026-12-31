/// Bar aksi bawah mengambang khusus Kepala Divisi dan Kepala Rumah Sakit.

import 'package:flutter/material.dart';

import '../constants/app_colors.dart';
import 'tinjau_button.dart';

/// Floating pill with a single "Tinjau" button, used by reviewer roles.
class ReviewBar extends StatelessWidget {
  final VoidCallback onTap;
  final String label;
  final Key? buttonKey;
  final Color buttonColor;

  const ReviewBar({
    super.key,
    required this.onTap,
    this.label = 'Tinjau Laporan Masuk',
    this.buttonKey,
    this.buttonColor = AppColors.confirmLime,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(56, 4, 56, 16),
      child: SizedBox(
        height: 54,
        child: TinjauButton(
          key: buttonKey,
          label: label,
          onTap: onTap,
          buttonColor: buttonColor,
        ),
      ),
    );
  }
}
