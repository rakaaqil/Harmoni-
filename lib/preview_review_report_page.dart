/// Halaman Preview Report File & Review Report Page.
/// Menampilkan isi sheet .xlsx hasil parsing; pada mode review menyediakan aksi
/// Konfirmasi/Tandai Di Terima, Tolak (note wajib), dan Download.

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:file_picker/file_picker.dart';

import 'constants/app_colors.dart';
import 'data/report_store.dart';
import 'models/report_model.dart';
import 'services/firebase_report_service.dart';
import 'widgets/report_status_popups.dart';
import 'utils/app_error_message.dart';

Future<String?> showRejectionReasonDialog(BuildContext context) {
  return showDialog<String>(
    context: context,
    builder: (dialogContext) => const _NoteInputDialog(
      title: 'Alasan Penolakan (Wajib)',
      hint: 'Tuliskan alasan penolakan laporan...',
      confirmLabel: 'Tolak Laporan',
      confirmColor: AppColors.statusRed,
      confirmTextColor: AppColors.white,
      requiredInput: true,
    ),
  );
}

Future<String?> showOptionalNoteDialog(
  BuildContext context, {
  required String title,
  required String confirmLabel,
  required Color confirmColor,
}) {
  return showDialog<String>(
    context: context,
    builder: (dialogContext) => _NoteInputDialog(
      title: title,
      hint: 'Catatan pemeriksa (opsional)...',
      confirmLabel: confirmLabel,
      confirmColor: confirmColor,
      confirmTextColor: AppColors.black,
      requiredInput: false,
    ),
  );
}

/// Halaman Preview Report File (canReview = false) dan Review Report File (canReview = true).
class PreviewReviewReportPage extends StatefulWidget {
  final ReportModel? report;
  final String? reportNo;
  final String title;
  final String author;
  final String date;
  final bool canReview;
  final bool isKepalaRs;
  final String? reviewerName;

  const PreviewReviewReportPage({
    super.key,
    this.report,
    this.reportNo,
    required this.title,
    required this.author,
    required this.date,
    this.canReview = false,
    this.isKepalaRs = false,
    this.reviewerName,
  });

  @override
  State<PreviewReviewReportPage> createState() => _PreviewReviewReportPageState();
}

class _PreviewReviewReportPageState extends State<PreviewReviewReportPage> {
  int _selectedSheetIndex = 0;

  ReportModel? get _liveReport {
    if (widget.report != null) {
      return ReportStore.instance.findById(widget.report!.id) ?? widget.report;
    }
    if (widget.reportNo != null) {
      return ReportStore.instance.findById(widget.reportNo!);
    }
    return null;
  }

  Future<void> _downloadReport(ReportModel? report) async {
    try {
      Uint8List? bytes = report?.localFileBytes;
      if (bytes == null && report != null) {
        try {
          bytes = await FirebaseReportService.instance.downloadReportFile(
            report,
          );
        } catch (e) {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(
                  appErrorMessage(
                    e,
                    fallback: 'File gagal diunduh. Coba lagi.',
                  ),
                ),
              ),
            );
          }
          return;
        }
      }

      if (bytes == null) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('File .xlsx belum tersedia untuk diunduh'),
            backgroundColor: AppColors.statusRed,
          ),
        );
        return;
      }

      final fileName = report?.fileName ?? 'laporan.xlsx';
      final savedPath = await FilePicker.saveFile(
        dialogTitle: 'Simpan file laporan',
        fileName: fileName,
        bytes: bytes,
        mimeType:
            'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet',
      );
      if (savedPath == null) return;

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('File laporan berhasil disimpan.'),
          backgroundColor: AppColors.teal,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            appErrorMessage(e, fallback: 'File gagal disimpan. Coba lagi.'),
          ),
          backgroundColor: AppColors.statusRed,
        ),
      );
    }
  }

  Future<void> _handleApproveOrConfirm(ReportModel report) async {
    final note = await showOptionalNoteDialog(
      context,
      title: widget.isKepalaRs
          ? 'Tandai Di Terima'
          : 'Konfirmasi Laporan Divisi',
      confirmLabel: widget.isKepalaRs ? 'Tandai Di Terima' : 'Konfirmasi',
      confirmColor: widget.isKepalaRs ? AppColors.teal : AppColors.confirmLime,
    );
    if (note == null) return; // Cancelled

    final reviewer =
        widget.reviewerName ??
        (widget.isKepalaRs
            ? ReportStore.instance.kepalaRsName
            : 'Kepala Divisi ${report.division}');

    try {
      if (widget.isKepalaRs) {
        await ReportStore.instance.approveReport(
          report.id,
          reviewerName: reviewer,
          note: note,
        );
      } else {
        await ReportStore.instance.confirmReport(
          report.id,
          reviewerName: reviewer,
          note: note,
        );
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            appErrorMessage(
              e,
              fallback: 'Laporan gagal diperbarui. Coba lagi.',
            ),
          ),
          backgroundColor: AppColors.statusRed,
        ),
      );
      return;
    }

    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          widget.isKepalaRs
              ? 'Laporan ditandai Diterima & chart 5 bulan otomatis diperbarui!'
              : 'Laporan dikonfirmasi & diteruskan ke Kepala Rumah Sakit',
        ),
        backgroundColor: AppColors.teal,
      ),
    );
    Navigator.pop(context);
  }

  Future<void> _handleReject(ReportModel report) async {
    final reason = await showRejectionReasonDialog(context);
    if (reason == null || reason.trim().isEmpty) return;

    final reviewer =
        widget.reviewerName ??
        (widget.isKepalaRs
            ? ReportStore.instance.kepalaRsName
            : 'Kepala Divisi ${report.division}');

    try {
      await ReportStore.instance.rejectReport(
        report.id,
        reviewerName: reviewer,
        reason: reason,
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            appErrorMessage(
              e,
              fallback: 'Laporan gagal diperbarui. Coba lagi.',
            ),
          ),
          backgroundColor: AppColors.statusRed,
        ),
      );
      return;
    }

    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Laporan ditolak dengan alasan penolakan.'),
        backgroundColor: AppColors.statusRed,
      ),
    );
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: ReportStore.instance,
      builder: (context, _) {
        final report = _liveReport;
        final sheets = report?.parsedSheets ?? const <ParsedSheetData>[];
        final currentStatus = report?.status ?? 'Belum Ditinjau';

        return Scaffold(
          backgroundColor: AppColors.bgGray,
          body: SafeArea(
            bottom: false,
            child: Column(
              children: [
                _buildHeader(report),
                Expanded(
                  child: Stack(
                    children: [
                      SingleChildScrollView(
                        physics: const BouncingScrollPhysics(),
                        padding: const EdgeInsets.fromLTRB(14, 14, 14, 110),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            if (sheets.length > 1) ...[
                              SingleChildScrollView(
                                scrollDirection: Axis.horizontal,
                                child: Row(
                                  children: List.generate(sheets.length, (i) {
                                    final selected = i == _selectedSheetIndex;
                                    return Padding(
                                      padding: const EdgeInsets.only(right: 8),
                                      child: ChoiceChip(
                                        label: Text(sheets[i].sheetName),
                                        selected: selected,
                                        selectedColor: AppColors.teal,
                                        onSelected: (_) => setState(
                                          () => _selectedSheetIndex = i,
                                        ),
                                      ),
                                    );
                                  }),
                                ),
                              ),
                              const SizedBox(height: 10),
                            ],
                            _buildSpreadsheetCard(
                              sheets.isNotEmpty
                                  ? sheets[_selectedSheetIndex.clamp(
                                      0,
                                      sheets.length - 1,
                                    )]
                                  : null,
                              report,
                            ),
                          ],
                        ),
                      ),
                      Positioned(
                        left: 12,
                        top: 14,
                        child: _circleBtn(
                          Icons.chevron_left_rounded,
                          () => Navigator.pop(context),
                        ),
                      ),
                      if (widget.canReview && report != null)
                        Positioned(
                          left: 0,
                          right: 0,
                          bottom: 20,
                          child: Center(child: _buildReviewPill(report)),
                        )
                      else ...[
                        Positioned(
                          left: 0,
                          right: 0,
                          bottom: 22,
                          child: Center(
                            child: GestureDetector(
                              onTap: report == null
                                  ? null
                                  : () =>
                                        showReportStatusPopup(context, report),
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 28,
                                  vertical: 10,
                                ),
                                decoration: BoxDecoration(
                                  color: statusBadgeColor(currentStatus),
                                  borderRadius: BorderRadius.circular(24),
                                  boxShadow: const [
                                    BoxShadow(
                                      color: Color(0x2A000000),
                                      blurRadius: 10,
                                      offset: Offset(0, 4),
                                    ),
                                  ],
                                ),
                                child: Text(
                                  currentStatus,
                                  style: TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w800,
                                    color: statusBadgeTextColor(currentStatus),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                        Positioned(
                          right: 14,
                          bottom: 20,
                          child: Container(
                            padding: const EdgeInsets.all(6),
                            decoration: BoxDecoration(
                              color: AppColors.white,
                              borderRadius: BorderRadius.circular(28),
                              boxShadow: const [
                                BoxShadow(
                                  color: Color(0x2A000000),
                                  blurRadius: 10,
                                  offset: Offset(0, 4),
                                ),
                              ],
                            ),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                IconButton(
                                  tooltip: 'About Status',
                                  onPressed: report == null
                                      ? null
                                      : () => showReportStatusPopup(
                                          context,
                                          report,
                                        ),
                                  icon: const Icon(
                                    Icons.info_outline_rounded,
                                    color: AppColors.black,
                                  ),
                                ),
                                const Divider(height: 1),
                                IconButton(
                                  tooltip: 'Download .xlsx',
                                  onPressed: () => _downloadReport(report),
                                  icon: const Icon(
                                    Icons.download_rounded,
                                    color: AppColors.black,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildHeader(ReportModel? report) {
    return Container(
      width: double.infinity,
      color: AppColors.white,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Column(
        children: [
          Text(
            report?.title ?? widget.title,
            textAlign: TextAlign.center,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w800,
              color: AppColors.black,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            '${report?.authorName ?? widget.author} • ${report?.formattedDate ?? widget.date}',
            style: const TextStyle(fontSize: 12, color: Color(0xFF555555)),
          ),
        ],
      ),
    );
  }

  Widget _buildSpreadsheetCard(ParsedSheetData? sheet, ReportModel? report) {
    if (sheet == null || sheet.rows.isEmpty) {
      return Container(
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: AppColors.white,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Column(
          children: [
            const Icon(
              Icons.table_chart_outlined,
              size: 42,
              color: AppColors.teal,
            ),
            const SizedBox(height: 8),
            Text(
              report?.fileName ?? 'Dokumen Laporan (.xlsx)',
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 4),
            const Text(
              'Pratinjau isi tabel tidak tersedia.',
              style: TextStyle(fontSize: 12, color: Color(0xFF666666)),
            ),
          ],
        ),
      );
    }

    final maxCols = sheet.rows.fold<int>(
      1,
      (prev, r) => r.length > prev ? r.length : prev,
    );

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(18),
        boxShadow: const [
          BoxShadow(
            color: Color(0x1E000000),
            blurRadius: 10,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: DataTable(
          headingRowColor: WidgetStateProperty.all(
            AppColors.teal.withValues(alpha: 0.14),
          ),
          columnSpacing: 18,
          dataRowMinHeight: 34,
          dataRowMaxHeight: 44,
          border: TableBorder.all(color: const Color(0xFFE0E0E0)),
          columns: List.generate(
            maxCols,
            (c) => DataColumn(
              label: Text(
                c < sheet.rows.first.length
                    ? sheet.rows.first[c]
                    : 'Kolom ${c + 1}',
                style: const TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ),
          rows: sheet.rows.skip(1).map((r) {
            return DataRow(
              cells: List.generate(
                maxCols,
                (c) => DataCell(
                  Text(
                    c < r.length ? r[c] : '',
                    style: const TextStyle(fontSize: 11),
                  ),
                ),
              ),
            );
          }).toList(),
        ),
      ),
    );
  }

  Widget _buildReviewPill(ReportModel report) {
    final approveColor = widget.isKepalaRs
        ? AppColors.teal
        : AppColors.confirmLime;
    final approveLabel = widget.isKepalaRs ? 'Tandai Di Terima' : 'Konfirmasi';

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(30),
        boxShadow: const [
          BoxShadow(
            color: Color(0x2C000000),
            blurRadius: 12,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          ElevatedButton(
            onPressed: () => _handleApproveOrConfirm(report),
            style: ElevatedButton.styleFrom(
              backgroundColor: approveColor,
              foregroundColor: AppColors.black,
              elevation: 0,
              shape: const StadiumBorder(),
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
            ),
            child: Text(
              approveLabel,
              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800),
            ),
          ),
          const SizedBox(width: 8),
          ElevatedButton(
            onPressed: () => _handleReject(report),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.statusRed,
              foregroundColor: AppColors.white,
              elevation: 0,
              shape: const StadiumBorder(),
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
            ),
            child: const Text(
              'Tolak',
              style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800),
            ),
          ),
          const SizedBox(width: 6),
          IconButton(
            tooltip: 'Download .xlsx',
            onPressed: () => _downloadReport(report),
            icon: const Icon(Icons.download_rounded, color: AppColors.black),
          ),
        ],
      ),
    );
  }

  Widget _circleBtn(IconData icon, VoidCallback onTap) {
    return Material(
      color: AppColors.white,
      shape: const CircleBorder(),
      elevation: 3,
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onTap,
        child: SizedBox(
          width: 36,
          height: 36,
          child: Icon(icon, size: 24, color: AppColors.black),
        ),
      ),
    );
  }
}

class _NoteInputDialog extends StatefulWidget {
  final String title;
  final String hint;
  final String confirmLabel;
  final Color confirmColor;
  final Color confirmTextColor;
  final bool requiredInput;

  const _NoteInputDialog({
    required this.title,
    required this.hint,
    required this.confirmLabel,
    required this.confirmColor,
    required this.confirmTextColor,
    required this.requiredInput,
  });

  @override
  State<_NoteInputDialog> createState() => _NoteInputDialogState();
}

class _NoteInputDialogState extends State<_NoteInputDialog> {
  final _ctrl = TextEditingController();
  String? _error;

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: AppColors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      title: Text(
        widget.title,
        style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
      ),
      content: TextField(
        controller: _ctrl,
        maxLines: 4,
        decoration: InputDecoration(
          hintText: widget.hint,
          errorText: _error,
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Batal'),
        ),
        ElevatedButton(
          onPressed: () {
            final text = _ctrl.text.trim();
            if (widget.requiredInput && text.isEmpty) {
              setState(() => _error = 'Catatan wajib diisi');
              return;
            }
            Navigator.pop(context, text);
          },
          style: ElevatedButton.styleFrom(
            backgroundColor: widget.confirmColor,
            foregroundColor: widget.confirmTextColor,
            shape: const StadiumBorder(),
          ),
          child: Text(widget.confirmLabel),
        ),
      ],
    );
  }
}
