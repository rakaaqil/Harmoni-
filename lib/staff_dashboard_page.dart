import 'package:flutter/material.dart';

import 'upload_report_page.dart';
import 'my_report_page.dart';
import 'models/user_profile.dart';
import 'widgets/floating_action_bar.dart';
import 'widgets/role_dashboard_scaffold.dart';

/// Dashboard khusus role Staff Divisi.
/// Menampilkan shortcut laporan divisi, ringkasan chart 5 bulan,
/// serta tombol bawah menuju Upload Report Page dan My Report Page.
class StaffDashboardPage extends StatelessWidget {
  final UserProfile profile;
  const StaffDashboardPage({super.key, required this.profile});

  @override
  Widget build(BuildContext context) {
    // Membentuk label subjudul divisi staf (fallback ke Divisi Apotek jika kosong).
    final div = profile.division?.trim();
    final subtitle = (div == null || div.isEmpty)
        ? 'Divisi Apotek'
        : (div.toLowerCase().startsWith('divisi') ? div : 'Divisi $div');

    return RoleDashboardScaffold(
      name: profile.name,
      headerSubtitle: subtitle,
      profile: profile,
      // Bar aksi bawah khusus staf: Input Laporan & Laporan Saya.
      bottomBar: FloatingActionBar(
        onInputLaporan: () => Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => UploadReportPage(profile: profile)),
        ),
        onLaporanSaya: () => Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => MyReportPage(profile: profile)),
        ),
      ),
    );
  }
}
