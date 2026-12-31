import 'package:flutter/material.dart';

import 'constants/app_colors.dart';
import 'models/user_profile.dart';
import 'confirm_mark_report_page.dart';
import 'widgets/review_bar.dart';
import 'widgets/role_dashboard_scaffold.dart';

/// Dashboard khusus role Kepala Rumah Sakit.
/// Menampilkan tombol bawah berwarna teal untuk menandai terima laporan terkonfirmasi.
class KepalaRsDashboardPage extends StatelessWidget {
  final UserProfile profile;
  const KepalaRsDashboardPage({super.key, required this.profile});

  @override
  Widget build(BuildContext context) {
    return RoleDashboardScaffold(
      name: profile.name,
      headerSubtitle: 'Kepala Rumah Sakit',
      isReviewer: true,
      isKepalaRs: true,
      profile: profile,
      // Tombol bawah untuk membuka Mark Report Page.
      bottomBar: ReviewBar(
        buttonKey: const ValueKey('tinjau-laporan-masuk'),
        buttonColor: AppColors.teal,
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => ConfirmMarkReportPage(
              isKepalaRs: true,
              profile: profile,
            ),
          ),
        ),
      ),
    );
  }
}
