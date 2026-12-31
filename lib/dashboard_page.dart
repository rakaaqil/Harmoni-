/// Pengarah (router) dashboard utama berdasarkan role pengguna.
/// Mengarahkan ke SuperAdmin, Kepala RS, Kepala Divisi, atau Staff.

import 'package:flutter/material.dart';

import 'super_admin_dashboard_page.dart';
import 'kepala_divisi_dashboard_page.dart';
import 'kepala_rs_dashboard_page.dart';
import 'models/user_profile.dart';
import 'staff_dashboard_page.dart';

class DashboardPage extends StatelessWidget {
  final UserProfile profile;
  const DashboardPage({super.key, required this.profile});

  @override
  Widget build(BuildContext context) {
    if (profile.isSuperAdmin) return const SuperAdminDashboardPage();
    if (profile.role == 'kepala_rs') {
      return KepalaRsDashboardPage(profile: profile);
    }
    if (profile.role == 'kepala_divisi') {
      return KepalaDivisiDashboardPage(profile: profile);
    }
    return StaffDashboardPage(profile: profile);
  }
}
