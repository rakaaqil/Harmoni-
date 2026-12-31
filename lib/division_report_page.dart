/// Halaman Division Report Page (IMP-14 / IMP-22).
/// Menampilkan tabel laporan terbaru tiap divisi (15 baris/halaman), pencarian,
/// filter status/periode, sidebar divisi, preview isi .xlsx, dan popup status.

import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'constants/app_colors.dart';
import 'data/report_store.dart';
import 'upload_report_page.dart';
import 'preview_review_report_page.dart';
import 'my_report_page.dart';
import 'models/report_model.dart';
import 'models/user_profile.dart';
import 'confirm_mark_report_page.dart';
import 'widgets/division_sidebar.dart';
import 'widgets/filter_popups.dart';
import 'widgets/floating_action_bar.dart';
import 'widgets/pager_dots.dart';
import 'widgets/report_status_popups.dart';
import 'widgets/review_bar.dart';

class DivisionReportPage extends StatefulWidget {
  final bool isReviewer;
  final bool isKepalaRs;
  final String initialDivision;
  final UserProfile? profile;

  const DivisionReportPage({
    super.key,
    this.isReviewer = false,
    this.isKepalaRs = false,
    this.initialDivision = 'Divisi Apotek',
    this.profile,
  });

  @override
  State<DivisionReportPage> createState() => _DivisionReportPageState();
}

class _DivisionReportPageState extends State<DivisionReportPage> {
  static const int _pageSize = 15;

  late String _selectedDivision;
  final TextEditingController _searchCtrl = TextEditingController();
  final FocusNode _searchFocus = FocusNode();
  final GlobalKey _searchFieldKey = GlobalKey();
  final GlobalKey _filterAnchorKey = GlobalKey();
  bool _searchExpanded = false;
  bool _showDivisionSidebar = false;
  ReportFilterSelection _filter = const ReportFilterSelection();
  int _pageIndex = 0;

  @override
  void initState() {
    super.initState();
    _selectedDivision = widget.initialDivision.startsWith('Divisi ')
        ? widget.initialDivision
        : 'Divisi ${widget.initialDivision}';
    _searchFocus.addListener(() {
      if (mounted && _searchExpanded != _searchFocus.hasFocus) {
        setState(() => _searchExpanded = _searchFocus.hasFocus);
      }
    });
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    _searchFocus.dispose();
    super.dispose();
  }

  String get _cleanDivision =>
      _selectedDivision.replaceFirst(RegExp(r'^Divisi\s+'), '').trim();

  bool get _canChangeDivision => true;

  bool _canStaffUpdate(ReportModel report) {
    if (widget.isReviewer) return false;
    final email = widget.profile?.email.trim().toLowerCase();
    if (email == null || email.isEmpty) return false;
    return report.authorEmail.trim().toLowerCase() == email;
  }

  List<ReportModel> _filteredReports() {
    final base = ReportStore.instance.reportsByDivision(_cleanDivision);
    final q = _searchCtrl.text.trim().toLowerCase();
    return base.where((r) {
      if (_filter.status != null && r.status != _filter.status) return false;
      if (_filter.year != null && r.reportYear != _filter.year) return false;
      if (_filter.month != null && r.reportMonth != _filter.month) return false;
      if (q.isNotEmpty) {
        final hit =
            r.title.toLowerCase().contains(q) ||
            r.authorName.toLowerCase().contains(q) ||
            r.status.toLowerCase().contains(q);
        if (!hit) return false;
      }
      return true;
    }).toList();
  }

  Future<void> _openFilter() async {
    final res = await showReportFilterPopup(
      context,
      initial: _filter,
      anchorKey: _filterAnchorKey,
    );
    if (res != null && mounted) {
      setState(() {
        _filter = res;
        _pageIndex = 0;
      });
    }
  }

  void _openPreview(ReportModel report) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => PreviewReviewReportPage(
          report: report,
          reportNo: report.id,
          title: report.title,
          author: report.authorName,
          date: report.formattedDate,
          canReview: false,
          isKepalaRs: widget.isKepalaRs,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bgGray,
      body: Column(
        children: [
          _buildHeader(),
          Expanded(
            child: Stack(
              children: [
                AnimatedBuilder(
                  animation: ReportStore.instance,
                  builder: (context, _) {
                    final all = _filteredReports();
                    final totalPages = math.max(
                      1,
                      (all.length / _pageSize).ceil(),
                    );
                    final safePage = _pageIndex.clamp(0, totalPages - 1);
                    final start = safePage * _pageSize;
                    final pageItems = all.skip(start).take(_pageSize).toList();

                    return ListView(
                      padding: const EdgeInsets.fromLTRB(14, 70, 14, 96),
                      children: [
                        Container(
                          padding: const EdgeInsets.fromLTRB(10, 14, 10, 12),
                          decoration: BoxDecoration(
                            color: AppColors.white,
                            borderRadius: BorderRadius.circular(24),
                            boxShadow: const [
                              BoxShadow(
                                color: Color(0x22000000),
                                blurRadius: 12,
                                offset: Offset(0, 4),
                              ),
                            ],
                          ),
                          child: Column(
                            children: [
                              Text(
                                'Laporan $_selectedDivision',
                                style: const TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w800,
                                  color: AppColors.black,
                                ),
                              ),
                              const SizedBox(height: 10),
                              _buildTableHeader(),
                              if (pageItems.isEmpty)
                                const Padding(
                                  padding: EdgeInsets.symmetric(vertical: 28),
                                  child: Text(
                                    'Tidak ada laporan yang sesuai.',
                                    style: TextStyle(
                                      fontSize: 13,
                                      color: Color(0xFF666666),
                                    ),
                                  ),
                                )
                              else
                                ...List.generate(
                                  pageItems.length,
                                  (i) => _buildTableRow(
                                    start + i + 1,
                                    pageItems[i],
                                    i.isOdd,
                                  ),
                                ),
                              const SizedBox(height: 12),
                              _buildPagination(safePage, totalPages),
                            ],
                          ),
                        ),
                      ],
                    );
                  },
                ),
                // Fixed floating search & filter bar
                Positioned(
                  top: 10,
                  left: 14,
                  right: 14,
                  child: _buildFloatingSearchBar(),
                ),
                // Bottom action bar
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: 0,
                  child: SafeArea(top: false, child: _buildBottomBar()),
                ),
                // Sidebar divisi di bawah header (tidak menutupi header)
                if (_canChangeDivision && _showDivisionSidebar) ...[
                  Positioned.fill(
                    child: GestureDetector(
                      onTap: () => setState(() => _showDivisionSidebar = false),
                      child: Container(color: Colors.black26),
                    ),
                  ),
                  AnimatedPositioned(
                    duration: const Duration(milliseconds: 220),
                    curve: Curves.easeOutCubic,
                    left: 0,
                    top: 0,
                    bottom: 0,
                    child: DivisionSidebar(
                      selectedDivision: _selectedDivision,
                      keyPrefix: 'div-report',
                      onSelect: (div) {
                        setState(() {
                          _selectedDivision = div;
                          _pageIndex = 0;
                          _showDivisionSidebar = false;
                        });
                      },
                    ),
                  ),
                ],
              ],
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
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
          child: Row(
            children: [
              Material(
                color: const Color(0xFFDCDCDC),
                shape: const CircleBorder(),
                child: InkWell(
                  customBorder: const CircleBorder(),
                  onTap: () => Navigator.pop(context),
                  child: const SizedBox(
                    width: 38,
                    height: 38,
                    child: Icon(
                      Icons.chevron_left_rounded,
                      size: 26,
                      color: AppColors.black,
                    ),
                  ),
                ),
              ),
              const Expanded(
                child: Text(
                  'Laporan Divisi',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 19,
                    fontWeight: FontWeight.w800,
                    color: AppColors.white,
                  ),
                ),
              ),
              const SizedBox(width: 38),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildFloatingSearchBar() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(28),
        boxShadow: const [
          BoxShadow(
            color: Color(0x22000000),
            blurRadius: 8,
            offset: Offset(0, 3),
          ),
        ],
      ),
      child: Row(
        children: [
          if (!_searchExpanded && _canChangeDivision) ...[
            Material(
              key: const ValueKey('laporan-division-button'),
              color: const Color(0xFFE6E6E6),
              shape: const CircleBorder(),
              child: InkWell(
                customBorder: const CircleBorder(),
                onTap: () => setState(() => _showDivisionSidebar = true),
                child: const SizedBox(
                  width: 34,
                  height: 34,
                  child: Icon(
                    Icons.chevron_right_rounded,
                    size: 24,
                    color: AppColors.black,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 8),
          ],
          Expanded(
            child: Container(
              height: 36,
              padding: const EdgeInsets.symmetric(horizontal: 12),
              decoration: BoxDecoration(
                color: const Color(0xFFE0E0E0),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Row(
                children: [
                  const Icon(Icons.search, size: 18, color: Color(0xFF444444)),
                  const SizedBox(width: 6),
                  Expanded(
                    child: TextField(
                      key: _searchFieldKey,
                      controller: _searchCtrl,
                      focusNode: _searchFocus,
                      onTap: () {
                        if (!_searchExpanded) {
                          setState(() => _searchExpanded = true);
                        }
                      },
                      onChanged: (_) => setState(() => _pageIndex = 0),
                      decoration: const InputDecoration(
                        hintText: 'Cari',
                        border: InputBorder.none,
                        isDense: true,
                      ),
                      style: const TextStyle(fontSize: 13),
                    ),
                  ),
                  if (_searchExpanded || _searchCtrl.text.isNotEmpty)
                    GestureDetector(
                      onTap: () {
                        _searchCtrl.clear();
                        _searchFocus.unfocus();
                        setState(() {
                          _searchExpanded = false;
                          _pageIndex = 0;
                        });
                      },
                      child: const Icon(
                        Icons.close,
                        size: 16,
                        color: Color(0xFF555555),
                      ),
                    ),
                ],
              ),
            ),
          ),
          if (!_searchExpanded) ...[
            const SizedBox(width: 8),
            Material(
              key: _filterAnchorKey,
              color: _filter.hasAny
                  ? AppColors.teal.withValues(alpha: 0.16)
                  : AppColors.white,
              borderRadius: BorderRadius.circular(20),
              elevation: 2,
              child: InkWell(
                borderRadius: BorderRadius.circular(20),
                onTap: _openFilter,
                child: const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.filter_alt_outlined,
                        size: 17,
                        color: AppColors.black,
                      ),
                      SizedBox(width: 4),
                      Text(
                        'Filter',
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                          color: AppColors.black,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildTableHeader() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
      decoration: BoxDecoration(
        color: AppColors.teal,
        borderRadius: BorderRadius.circular(14),
      ),
      child: const Row(
        children: [
          SizedBox(
            width: 26,
            child: Text(
              'No',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: AppColors.white,
              ),
            ),
          ),
          Expanded(
            flex: 3,
            child: Text(
              'Nama Laporan',
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: AppColors.white,
              ),
            ),
          ),
          Expanded(
            flex: 2,
            child: Text(
              'Author',
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: AppColors.white,
              ),
            ),
          ),
          Expanded(
            flex: 2,
            child: Text(
              'Tanggal',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: AppColors.white,
              ),
            ),
          ),
          SizedBox(
            width: 82,
            child: Text(
              'Status',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: AppColors.white,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTableRow(int number, ReportModel report, bool shaded) {
    return Container(
      color: shaded ? AppColors.rowGray : AppColors.white,
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 7),
      child: Row(
        children: [
          Expanded(
            child: InkWell(
              onTap: () => _openPreview(report),
              child: Row(
                children: [
                  SizedBox(
                    width: 26,
                    child: Text(
                      '$number',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 10.5,
                        color: AppColors.black,
                      ),
                    ),
                  ),
                  Expanded(
                    flex: 3,
                    child: Text(
                      report.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w600,
                        color: AppColors.black,
                      ),
                    ),
                  ),
                  Expanded(
                    flex: 2,
                    child: Text(
                      report.authorName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 10,
                        color: Color(0xFF333333),
                      ),
                    ),
                  ),
                  Expanded(
                    flex: 2,
                    child: Text(
                      report.formattedDate,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 10,
                        color: Color(0xFF333333),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(width: 4),
          GestureDetector(
            onTap: () => showReportStatusPopup(
              context,
              report,
              canUpdate: _canStaffUpdate(report),
              onPerbarui: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => UploadReportPage(
                      profile: widget.profile,
                      resubmitReport: report,
                    ),
                  ),
                );
              },
            ),
            child: Container(
              width: 82,
              padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 4),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: statusBadgeColor(report.status),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                report.status,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 9.5,
                  fontWeight: FontWeight.w700,
                  color: statusBadgeTextColor(report.status),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPagination(int page, int totalPages) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        _pageArrow(
          Icons.chevron_left_rounded,
          page > 0 ? () => setState(() => _pageIndex--) : null,
        ),
        const SizedBox(width: 8),
        PagerDots(count: totalPages, active: page),
        const SizedBox(width: 8),
        _pageArrow(
          Icons.chevron_right_rounded,
          page < totalPages - 1 ? () => setState(() => _pageIndex++) : null,
        ),
      ],
    );
  }

  Widget _pageArrow(IconData icon, VoidCallback? onTap) {
    return Material(
      color: const Color(0xFFDCDCDC),
      shape: const CircleBorder(),
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onTap,
        child: SizedBox(
          width: 28,
          height: 28,
          child: Icon(
            icon,
            size: 20,
            color: onTap != null ? AppColors.black : const Color(0xFF999999),
          ),
        ),
      ),
    );
  }

  Widget _buildBottomBar() {
    if (widget.isKepalaRs) {
      return ReviewBar(
        buttonKey: const ValueKey('tinjau-laporan-masuk'),
        buttonColor: AppColors.teal,
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) =>
                ConfirmMarkReportPage(isKepalaRs: true, profile: widget.profile),
          ),
        ),
      );
    }
    if (widget.isReviewer) {
      return ReviewBar(
        buttonKey: const ValueKey('tinjau-laporan-masuk'),
        buttonColor: AppColors.confirmLime,
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) =>
                ConfirmMarkReportPage(isKepalaRs: false, profile: widget.profile),
          ),
        ),
      );
    }
    return FloatingActionBar(
      onInputLaporan: () => Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => UploadReportPage(profile: widget.profile),
        ),
      ),
      onLaporanSaya: () => Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => MyReportPage(profile: widget.profile),
        ),
      ),
    );
  }
}
