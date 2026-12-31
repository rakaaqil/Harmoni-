/// Halaman Data Summary Page (IMP-15 / IMP-22).
/// Menampilkan seluruh chart ringkasan 5 bulan terakhir sesuai divisi terpilih,
/// dengan kontrol sidebar divisi dan dropdown periode tahun/bulan.

import 'package:flutter/material.dart';

import 'chart_source_reports_page.dart';
import 'constants/app_colors.dart';
import 'constants/division_charts.dart';
import 'data/report_store.dart';
import 'models/user_profile.dart';
import 'widgets/chart_card.dart';
import 'widgets/division_sidebar.dart';
import 'widgets/filter_popups.dart';

/// Halaman Ringkasan Data yang menampilkan seluruh chart sesuai divisi terpilih.
class DataSummaryPage extends StatefulWidget {
  final bool isReviewer;
  final bool isKepalaRs;
  final String initialDivision;
  final UserProfile? profile;

  const DataSummaryPage({
    super.key,
    this.isReviewer = false,
    this.isKepalaRs = false,
    this.initialDivision = 'Divisi Apotek',
    this.profile,
  });

  @override
  State<DataSummaryPage> createState() => _DataSummaryPageState();
}

class _DataSummaryPageState extends State<DataSummaryPage> {
  late int _selectedYear;
  late int _selectedMonth;
  late String _selectedDivision;
  bool _showDivisionSidebar = false;
  final GlobalKey _dateAnchorKey = GlobalKey();

  bool get _canChangeDivision => true;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _selectedYear = now.year;
    _selectedMonth = now.month;
    _selectedDivision = widget.initialDivision.startsWith('Divisi ')
        ? widget.initialDivision
        : 'Divisi ${widget.initialDivision}';
  }

  String get _cleanDivision =>
      _selectedDivision.replaceFirst(RegExp(r'^Divisi\s+'), '').trim();

  String get _formattedDate =>
      '$_selectedYear,${_selectedMonth.toString().padLeft(2, '0')}';

  Future<void> _openYearMonthPopup() async {
    final result = await showYearMonthDropdownPopup(
      context,
      initialYear: _selectedYear,
      initialMonth: _selectedMonth,
      anchorKey: _dateAnchorKey,
    );
    if (result != null && mounted) {
      setState(() {
        _selectedYear = result.year;
        _selectedMonth = result.month;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final charts = DivisionCharts.byDivision(_cleanDivision);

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
                    return ListView(
                      physics: const BouncingScrollPhysics(),
                      padding: const EdgeInsets.fromLTRB(16, 74, 16, 32),
                      children: [
                        ...charts.map((chart) {
                          final data = ReportStore.instance.getChartData(
                            chart.id,
                            endYear: _selectedYear,
                            endMonth: _selectedMonth,
                          );
                          return Padding(
                            padding: const EdgeInsets.only(bottom: 18),
                            child: Column(
                              children: [
                                Text(
                                  chart.title,
                                  textAlign: TextAlign.center,
                                  style: const TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w800,
                                    color: AppColors.black,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                ChartCard(
                                  title: '${chart.title} (5 Bulan Terakhir)',
                                  data: data,
                                  onTap: () => Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (_) => ChartSourceReportsPage(
                                        chartDef: chart,
                                        year: _selectedYear,
                                        month: _selectedMonth,
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          );
                        }),
                      ],
                    );
                  },
                ),
                // Floating control bar (fixed below header)
                Positioned(
                  top: 12,
                  left: 16,
                  right: 16,
                  child: _buildFloatingControlBar(),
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
                      keyPrefix: 'summary-div',
                      onSelect: (div) {
                        setState(() {
                          _selectedDivision = div;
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
                  'Ringkasan Data',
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

  Widget _buildFloatingControlBar() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(28),
        boxShadow: const [
          BoxShadow(
            color: Color(0x26000000),
            blurRadius: 10,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        children: [
          if (_canChangeDivision) ...[
            Material(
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
            child: Text(
              'Ringkasan Data $_selectedDivision',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w800,
                color: AppColors.black,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Material(
            key: _dateAnchorKey,
            color: AppColors.white,
            borderRadius: BorderRadius.circular(20),
            elevation: 2,
            child: InkWell(
              borderRadius: BorderRadius.circular(20),
              onTap: _openYearMonthPopup,
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 6,
                ),
                child: Text(
                  _formattedDate,
                  style: const TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w800,
                    color: AppColors.black,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
