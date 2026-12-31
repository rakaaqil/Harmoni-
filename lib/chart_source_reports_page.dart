import 'package:flutter/material.dart';

import 'constants/app_colors.dart';
import 'constants/division_charts.dart';
import 'data/report_store.dart';
import 'preview_review_report_page.dart';
import 'models/report_model.dart';
import 'widgets/report_status_popups.dart';

/// Halaman daftar laporan sumber untuk chart yang diklik pada Data Summary Page.
/// Bentukannya serupa My Report Page, terfilter sesuai chart dan periode tanggal aktif.
class ChartSourceReportsPage extends StatefulWidget {
  final ChartDefinition chartDef;
  final int year;
  final int month;

  const ChartSourceReportsPage({
    super.key,
    required this.chartDef,
    required this.year,
    required this.month,
  });

  @override
  State<ChartSourceReportsPage> createState() => _ChartSourceReportsPageState();
}

class _ChartSourceReportsPageState extends State<ChartSourceReportsPage> {
  final TextEditingController _searchCtrl = TextEditingController();
  final Set<String> _expandedNotes = {};
  bool _filterBySelectedPeriod = true;

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final periodLabel =
        '${widget.year},${widget.month.toString().padLeft(2, '0')}';

    return Scaffold(
      backgroundColor: AppColors.bgGray,
      body: Column(
        children: [
          _buildHeader(),
          Expanded(
            child: AnimatedBuilder(
              animation: ReportStore.instance,
              builder: (context, _) {
                final raw = ReportStore.instance.getSourceReportsForChart(
                  widget.chartDef.id,
                  year: _filterBySelectedPeriod ? widget.year : null,
                  month: _filterBySelectedPeriod ? widget.month : null,
                );
                final q = _searchCtrl.text.trim().toLowerCase();
                final filtered = q.isEmpty
                    ? raw
                    : raw
                          .where(
                            (r) =>
                                r.title.toLowerCase().contains(q) ||
                                r.authorName.toLowerCase().contains(q),
                          )
                          .toList();

                return ListView(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
                  children: [
                    _buildSearchAndPeriodBar(periodLabel),
                    const SizedBox(height: 14),
                    if (filtered.isEmpty)
                      Container(
                        padding: const EdgeInsets.all(24),
                        decoration: BoxDecoration(
                          color: AppColors.white,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          'Belum ada laporan berstatus Diterima untuk "${widget.chartDef.title}" pada periode $periodLabel.',
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontSize: 13,
                            color: Color(0xFF666666),
                          ),
                        ),
                      )
                    else
                      ...filtered.map(_buildReportCard),
                  ],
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
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    const Text(
                      'Sumber Data Chart',
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                        color: AppColors.white,
                      ),
                    ),
                    Text(
                      widget.chartDef.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 12,
                        color: Color(0xFFE6FFFC),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 38),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSearchAndPeriodBar(String periodLabel) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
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
                color: const Color(0xFFE6E6E6),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Row(
                children: [
                  const Icon(Icons.search, size: 18, color: Color(0xFF555555)),
                  const SizedBox(width: 6),
                  Expanded(
                    child: TextField(
                      controller: _searchCtrl,
                      onChanged: (_) => setState(() {}),
                      decoration: const InputDecoration(
                        hintText: 'Cari laporan sumber...',
                        border: InputBorder.none,
                        isDense: true,
                      ),
                      style: const TextStyle(fontSize: 13),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(width: 8),
          InkWell(
            onTap: () => setState(
              () => _filterBySelectedPeriod = !_filterBySelectedPeriod,
            ),
            borderRadius: BorderRadius.circular(18),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: _filterBySelectedPeriod
                    ? AppColors.teal.withValues(alpha: 0.16)
                    : const Color(0xFFE6E6E6),
                borderRadius: BorderRadius.circular(18),
              ),
              child: Text(
                _filterBySelectedPeriod ? periodLabel : 'Semua',
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: AppColors.black,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildReportCard(ReportModel report) {
    final isExpanded = _expandedNotes.contains(report.id);
    final note = (report.latestNote?.trim().isNotEmpty ?? false)
        ? report.latestNote!.trim()
        : 'Laporan telah disetujui dan digunakan untuk kalkulasi chart.';

    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            decoration: BoxDecoration(
              color: AppColors.white,
              borderRadius: BorderRadius.circular(18),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x1F000000),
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
                          reportNo: report.id,
                          title: report.title,
                          author: report.authorName,
                          date: report.formattedDate,
                        ),
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          report.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 14.5,
                            fontWeight: FontWeight.w700,
                            color: AppColors.black,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '${report.authorName} • ${report.formattedDate}',
                          style: const TextStyle(
                            fontSize: 11,
                            color: Color(0xFF666666),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                GestureDetector(
                  onTap: () => showReportStatusPopup(context, report),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 18,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: statusBadgeColor(report.status),
                      borderRadius: BorderRadius.circular(18),
                    ),
                    child: Text(
                      report.status,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: statusBadgeTextColor(report.status),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          GestureDetector(
            onTap: () => setState(() {
              if (isExpanded) {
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
                  color: Color(0xFF333333),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
