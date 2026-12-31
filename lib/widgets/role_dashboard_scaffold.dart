/// Kerangka tampilan bersama Dashboard Staff, Kepala Divisi, dan Kepala RS.
/// Berisi header sambutan, banner RSUD blur + logo Harmoni, shortcut 6 divisi,
/// carousel chart 5 bulan, dan bar tombol bawah sesuai role.

import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../ganti_password_page.dart';
import '../constants/app_colors.dart';
import '../constants/division_charts.dart';
import '../data/report_store.dart';
import '../data_summary_page.dart';
import '../division_report_page.dart';
import '../login_page.dart';
import '../models/user_profile.dart';
import 'chart_card.dart';
import 'pager_dots.dart';
import 'profile_menu_overlay.dart';

class RoleDashboardScaffold extends StatefulWidget {
  final String name;
  final String? headerSubtitle;
  final Widget bottomBar;
  final bool isReviewer;
  final bool isKepalaRs;
  final UserProfile? profile;

  const RoleDashboardScaffold({
    super.key,
    required this.name,
    required this.headerSubtitle,
    required this.bottomBar,
    this.isReviewer = false,
    this.isKepalaRs = false,
    this.profile,
  });

  @override
  State<RoleDashboardScaffold> createState() => _RoleDashboardScaffoldState();
}

class _RoleDashboardScaffoldState extends State<RoleDashboardScaffold> {
  int _chartIndex = 0;
  bool _profileMenuOpen = false;
  final _profileLink = LayerLink();
  String? _lastFirebaseError;

  List<String> get _visibleDivisions {
    return DivisionCharts.divisionOrder;
  }

  List<String> get _shortcutDivisions => DivisionCharts.divisionOrder;

  static const _shortcutItems = [
    (
      division: 'Apotek',
      asset: 'assets/images/icon_apotek.png',
      fallback: Icons.medication_outlined,
    ),
    (
      division: 'Kebidanan',
      asset: 'assets/images/icon_kebidanan.png',
      fallback: Icons.pregnant_woman_rounded,
    ),
    (
      division: 'Pendaftaran',
      asset: 'assets/images/icon_pendaftaran.png',
      fallback: Icons.assignment_ind_outlined,
    ),
    (
      division: 'Rawat Inap',
      asset: 'assets/images/icon_rawat_inap.png',
      fallback: Icons.bed_outlined,
    ),
    (
      division: 'Rawat Jalan',
      asset: 'assets/images/icon_rawat_jalan.png',
      fallback: Icons.medical_services_outlined,
    ),
    (
      division: 'UGD',
      asset: 'assets/images/icon_ugd.png',
      fallback: Icons.local_hospital_outlined,
    ),
  ];

  @override
  void initState() {
    super.initState();
    ReportStore.instance.addListener(_onReportStoreChanged);
    _syncReports();
  }

  @override
  void dispose() {
    ReportStore.instance.removeListener(_onReportStoreChanged);
    super.dispose();
  }

  void _onReportStoreChanged() {
    final error = ReportStore.instance.firebaseError;
    if (error == null) {
      _lastFirebaseError = null;
      return;
    }
    if (!mounted || error == _lastFirebaseError) return;
    _lastFirebaseError = error;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error)));
  }

  Future<void> _syncReports() async {
    try {
      final profile = widget.profile;
      if (profile == null) return;
      await ReportStore.instance.syncFromFirebase();
    } catch (_) {
      // ReportStore exposes the error to its listeners for a visible message.
    }
  }

  @override
  Widget build(BuildContext context) {
    final divisions = _visibleDivisions;
    final activeDiv = divisions[_chartIndex.clamp(0, divisions.length - 1)];
    final primaryChart = DivisionCharts.primaryForDivision(activeDiv);

    return Scaffold(
      backgroundColor: AppColors.white,
      body: Stack(
        children: [
          Column(
            children: [
              _buildHeader(),
              Expanded(
                child: AnimatedBuilder(
                  animation: ReportStore.instance,
                  builder: (context, _) {
                    final chartData = ReportStore.instance.getChartData(
                      primaryChart.id,
                    );
                    return SingleChildScrollView(
                      physics: const BouncingScrollPhysics(),
                      child: Column(
                        children: [
                          // Banner + iOS Glass Shortcut + Linear Gradient (#BBC0BC -> #FFFFFF)
                          Stack(
                            children: [
                              Positioned.fill(
                                child: Container(
                                  decoration: const BoxDecoration(
                                    gradient: LinearGradient(
                                      begin: Alignment.topCenter,
                                      end: Alignment.bottomCenter,
                                      colors: [
                                        AppColors.bannerGradientTop,
                                        AppColors.bannerGradientBottom,
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                              Column(
                                children: [
                                  _buildBanner(),
                                  const SizedBox(height: 16),
                                ],
                              ),
                              Padding(
                                padding: const EdgeInsets.only(
                                  top: 122,
                                  left: 24,
                                  right: 24,
                                  bottom: 8,
                                ),
                                child: _buildGlassShortcuts(context),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          const Text(
                            'Ringkasan Data',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w800,
                              color: AppColors.black,
                            ),
                          ),
                          const SizedBox(height: 10),
                          _buildChartCarousel(
                            title:
                                'Chart ${primaryChart.title} ($activeDiv) 5 Bulan Terakhir',
                            chartData: chartData,
                            onTap: () => _push(
                              DataSummaryPage(
                                isReviewer: widget.isReviewer,
                                isKepalaRs: widget.isKepalaRs,
                                initialDivision: 'Divisi $activeDiv',
                                profile: widget.profile,
                              ),
                            ),
                          ),
                          const SizedBox(height: 90),
                        ],
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: SafeArea(top: false, child: widget.bottomBar),
          ),
          if (_profileMenuOpen)
            Positioned.fill(
              child: ProfileMenuOverlay(
                profileLink: _profileLink,
                onClose: () => setState(() => _profileMenuOpen = false),
                onChangePassword: () {
                  setState(() => _profileMenuOpen = false);
                  _push(const GantiPasswordPage());
                },
                onLogout: () {
                  setState(() => _profileMenuOpen = false);
                  FirebaseAuth.instance.signOut();
                  ReportStore.instance.reset();
                  Navigator.pushAndRemoveUntil(
                    context,
                    MaterialPageRoute(builder: (_) => const LoginPage()),
                    (_) => false,
                  );
                },
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildHeader() {
    return Container(
      width: double.infinity,
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [AppColors.tealDark, AppColors.teal],
        ),
      ),
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
          child: Row(
            children: [
              const SizedBox(width: 42),
              const Expanded(
                child: Text(
                  'Selamat Datang Kembali',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 19,
                    fontWeight: FontWeight.w800,
                    color: AppColors.white,
                  ),
                ),
              ),
              CompositedTransformTarget(
                link: _profileLink,
                child: GestureDetector(
                  key: const ValueKey('profile-button'),
                  onTap: () =>
                      setState(() => _profileMenuOpen = !_profileMenuOpen),
                  child: Container(
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(
                      color: AppColors.white.withValues(alpha: 0.25),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.person_rounded,
                      color: AppColors.white,
                      size: 26,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildBanner() {
    return SizedBox(
      height: 175,
      width: double.infinity,
      child: Stack(
        fit: StackFit.expand,
        children: [
          ImageFiltered(
            imageFilter: ImageFilter.blur(sigmaX: 2.8, sigmaY: 2.8),
            child: Image.asset(
              'assets/images/banner_rsud.png',
              fit: BoxFit.cover,
              errorBuilder: (_, _, _) =>
                  Container(color: AppColors.bannerGradientTop),
            ),
          ),
          Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Colors.transparent,
                  AppColors.bannerGradientTop.withValues(alpha: 0.85),
                ],
                stops: const [0.55, 1.0],
              ),
            ),
          ),
          Align(
            alignment: const Alignment(0, -0.42),
            child: Opacity(
              opacity: 0.85,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 28),
                child: Image.asset(
                  'assets/images/harmoni_logo_banner.png',
                  height: 92,
                  fit: BoxFit.contain,
                  errorBuilder: (_, _, _) => const SizedBox.shrink(),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildGlassShortcuts(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(26),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 14, sigmaY: 14),
        child: Container(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 18),
          decoration: BoxDecoration(
            color: AppColors.white.withValues(alpha: 0.65),
            borderRadius: BorderRadius.circular(26),
            border: Border.all(
              color: AppColors.white.withValues(alpha: 0.85),
              width: 1.4,
            ),
            boxShadow: const [
              BoxShadow(
                color: Color(0x24000000),
                blurRadius: 16,
                offset: Offset(0, 6),
              ),
            ],
          ),
          child: Column(
            children: [
              const Text(
                'Laporan Terbaru Per Divisi',
                style: TextStyle(
                  fontSize: 14.5,
                  fontWeight: FontWeight.w800,
                  color: AppColors.black,
                ),
              ),
              const SizedBox(height: 12),
              GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: _shortcutDivisions.length,
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 3,
                  mainAxisSpacing: 12,
                  crossAxisSpacing: 12,
                  childAspectRatio: 0.95,
                ),
                itemBuilder: (_, idx) {
                  final division = _shortcutDivisions[idx];
                  final item = _shortcutItems.firstWhere(
                    (entry) => entry.division == division,
                  );
                  return Material(
                    color: AppColors.white.withValues(alpha: 0.92),
                    borderRadius: BorderRadius.circular(18),
                    elevation: 2,
                    shadowColor: const Color(0x18000000),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(18),
                      onTap: () => _push(
                        DivisionReportPage(
                          isReviewer: widget.isReviewer,
                          isKepalaRs: widget.isKepalaRs,
                          initialDivision: 'Divisi ${item.division}',
                          profile: widget.profile,
                        ),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 8,
                        ),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Image.asset(
                              item.asset,
                              width: 40,
                              height: 40,
                              fit: BoxFit.contain,
                              errorBuilder: (_, _, _) => Icon(
                                item.fallback,
                                size: 34,
                                color: AppColors.teal,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              item.division,
                              textAlign: TextAlign.center,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 10.5,
                                fontWeight: FontWeight.w700,
                                color: AppColors.tealDark,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildChartCarousel({
    required String title,
    required FiveMonthChartData chartData,
    required VoidCallback onTap,
  }) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 6),
          child: Row(
            children: [
              _circleArrow(
                Icons.chevron_left_rounded,
                () =>
                    setState(() => _chartIndex = math.max(0, _chartIndex - 1)),
              ),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: ChartCard(title: title, data: chartData, onTap: onTap),
                ),
              ),
              _circleArrow(
                Icons.chevron_right_rounded,
                () => setState(
                  () => _chartIndex = math.min(
                    _visibleDivisions.length - 1,
                    _chartIndex + 1,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        if (_visibleDivisions.length > 1)
          PagerDots(count: _visibleDivisions.length, active: _chartIndex),
      ],
    );
  }

  Widget _circleArrow(IconData icon, VoidCallback onTap) {
    return Material(
      color: const Color(0xFFE0E0E0),
      shape: const CircleBorder(),
      elevation: 2,
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onTap,
        child: SizedBox(
          width: 30,
          height: 30,
          child: Icon(icon, size: 22, color: AppColors.black),
        ),
      ),
    );
  }

  void _push(Widget page) =>
      Navigator.push(context, MaterialPageRoute(builder: (_) => page));
}
