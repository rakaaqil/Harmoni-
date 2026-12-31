import 'package:flutter/material.dart';

import 'models/user_profile.dart';
import 'confirm_mark_report_page.dart';
import 'widgets/review_bar.dart';
import 'widgets/role_dashboard_scaffold.dart';

/// Dashboard khusus role Kepala Divisi.
/// Menampilkan tombol bawah berwarna lime untuk meninjau laporan masuk divisi.
class KepalaDivisiDashboardPage extends StatelessWidget {
  final UserProfile profile;
  const KepalaDivisiDashboardPage({super.key, required this.profile});

  @override
  Widget build(BuildContext context) {
    // Membentuk label jabatan kepala divisi dari profil pengguna.
    final div = profile.division?.trim();
    final subtitle = (div == null || div.isEmpty)
        ? 'Kepala Divisi Apotek'
        : (div.toLowerCase().startsWith('kepala divisi')
              ? div
              : 'Kepala Divisi $div');

    return RoleDashboardScaffold(
      name: profile.name,
      headerSubtitle: subtitle,
      isReviewer: true,
      profile: profile,
      // Tombol bawah untuk membuka Confirm Report Page.
      bottomBar: ReviewBar(
        buttonKey: const ValueKey('tinjau-laporan-masuk'),
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => ConfirmMarkReportPage(profile: profile),
          ),
        ),
      ),
    );
  }
}
