/// Halaman My Report Page khusus Staff (IMP-08 / IMP-29).
/// Menampilkan daftar seluruh laporan yang diunggah staf beserta status,
/// catatan (note) yang dapat diperluas, dan tombol Perbarui untuk laporan ditolak.

import 'package:flutter/material.dart';

import 'constants/app_colors.dart';
import 'data/report_store.dart';
import 'upload_report_page.dart';
import 'preview_review_report_page.dart';
import 'models/report_model.dart';
import 'models/user_profile.dart';
import 'widgets/filter_popups.dart';
import 'widgets/report_status_popups.dart';

class MyReportPage extends StatefulWidget {
  final UserProfile? profile;

  const MyReportPage({super.key, this.profile});

  @override
  State<MyReportPage> createState() => _MyReportPageState();
}

class _MyReportPageState extends State<MyReportPage> {
  final TextEditingController _searchCtrl = TextEditingController();
  final FocusNode _searchFocus = FocusNode();
  final GlobalKey _searchFieldKey = GlobalKey();
  final GlobalKey _filterAnchorKey = GlobalKey();
  bool _searchExpanded = false;
  ReportFilterSelection _filter = const ReportFilterSelection();
  final Set<String> _expandedNotes = {};

  @override
  void initState() {
    super.initState();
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

  List<ReportModel> _myReports() {
    final email = widget.profile?.email ?? 'staff@harmoni.com';
    final name = widget.profile?.name;
    final raw = ReportStore.instance.reportsByAuthor(email, fallbackName: name);
    final q = _searchCtrl.text.trim().toLowerCase();

    return raw.where((r) {
      if (_filter.status != null && r.status != _filter.status) return false;
      if (_filter.year != null && r.reportYear != _filter.year) return false;
      if (_filter.month != null && r.reportMonth != _filter.month) return false;
      if (q.isNotEmpty) {
        final hit = r.title.toLowerCase().contains(q) ||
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
      setState(() => _filter = res);
    }
  }

  void _openResubmit(ReportModel report) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => UploadReportPage(
          profile: widget.profile,
          resubmitReport: report,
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
                    final items = _myReports();
                    return ListView(
                      padding: const EdgeInsets.fromLTRB(16, 74, 16, 92),
                      children: [
                        if (items.isEmpty)
                          Container(
                            padding: const EdgeInsets.all(24),
                            decoration: BoxDecoration(
                              color: AppColors.white,
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: const Text(
                              'Belum ada laporan yang Anda kirim.',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 13.5,
                                color: Color(0xFF666666),
                              ),
                            ),
                          )
                        else
                          ...items.map(_buildReportCard),
                      ],
                    );
                  },
                ),
                // Fixed floating search & filter bar
                Positioned(
                  top: 12,
                  left: 16,
                  right: 16,
                  child: _buildFloatingSearchBar(),
                ),
                Positioned(
                  left: 16,
                  bottom: 18,
                  child: SafeArea(
                    top: false,
                    child: _buildFloatingInputButton(),
                  ),
                ),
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
                  'Laporan Saya',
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
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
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
                      onChanged: (_) => setState(() {}),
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
                        setState(() => _searchExpanded = false);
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

  Widget _buildReportCard(ReportModel report) {
    final isRejected = report.status == 'Ditolak';
    final isExpanded = _expandedNotes.contains(report.id) || isRejected;
    final note = (report.latestNote?.trim().isNotEmpty ?? false)
        ? report.latestNote!.trim()
        : 'Tidak ada catatan tambahan.';

    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            decoration: BoxDecoration(
              color: isRejected ? AppColors.statusRed : AppColors.white,
              borderRadius: BorderRadius.circular(18),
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
                Expanded(
                  child: GestureDetector(
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => PreviewReviewReportPage(
                          report: report,
                          reportNo: report.id,
                          title: report.title,
                          author: report.authorName,
                          date: report.formattedDate,
                        ),
                      ),
                    ),
                    child: Text(
                      report.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w700,
                        color: isRejected ? AppColors.white : AppColors.black,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                GestureDetector(
                  onTap: () => showReportStatusPopup(
                    context,
                    report,
                    canUpdate: true,
                    onPerbarui: () => _openResubmit(report),
                  ),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 18,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: isRejected
                          ? AppColors.white
                          : statusBadgeColor(report.status),
                      borderRadius: BorderRadius.circular(18),
                    ),
                    child: Text(
                      isRejected ? 'Perbarui' : report.status,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: isRejected
                            ? AppColors.black
                            : statusBadgeTextColor(report.status),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          GestureDetector(
            onTap: () => setState(() {
              if (_expandedNotes.contains(report.id)) {
                _expandedNotes.remove(report.id);
              } else {
                _expandedNotes.add(report.id);
              }
            }),
            child: Container(
              width: double.infinity,
              margin: const EdgeInsets.symmetric(horizontal: 10),
              padding: EdgeInsets.symmetric(
                horizontal: 14,
                vertical: isExpanded ? 12 : 5,
              ),
              decoration: const BoxDecoration(
                color: Color(0xFFE0E0E0),
                borderRadius: BorderRadius.vertical(
                  bottom: Radius.circular(14),
                ),
              ),
              child: Text(
                isExpanded ? note : 'Note...',
                maxLines: isExpanded ? null : 1,
                overflow: isExpanded ? null : TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 11.5,
                  height: 1.35,
                  color: Color(0xFF333333),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFloatingInputButton() {
    return Material(
      color: AppColors.white,
      borderRadius: BorderRadius.circular(28),
      elevation: 6,
      child: InkWell(
        borderRadius: BorderRadius.circular(28),
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => UploadReportPage(profile: widget.profile),
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.all(5),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const CircleAvatar(
                radius: 16,
                backgroundColor: Color(0xFFEAEAEA),
                child: Icon(
                  Icons.chevron_left_rounded,
                  color: AppColors.black,
                  size: 22,
                ),
              ),
              const SizedBox(width: 6),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: AppColors.teal,
                  borderRadius: BorderRadius.circular(22),
                ),
                child: const Text(
                  'Input Laporan',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                    color: AppColors.black,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
