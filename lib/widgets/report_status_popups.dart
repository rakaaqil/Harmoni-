/// Kumpulan popup alur status laporan: Popup Agree, Popup Confirmed, dan Popup Reject.
/// Menampilkan timeline, tanggal persetujuan, jumlah update, note, dan tanda tangan.

import 'package:flutter/material.dart';

import '../constants/app_colors.dart';
import '../data/report_store.dart';
import '../models/report_model.dart';

Color statusBadgeColor(String status) {
  return switch (status) {
    'Diterima' => AppColors.teal,
    'Dikonfirmasi' => AppColors.confirmLime,
    'Ditolak' || 'Perbarui' => AppColors.statusRed,
    _ => const Color(0xFFDCDCDC),
  };
}

Color statusBadgeTextColor(String status) {
  return switch (status) {
    'Ditolak' || 'Perbarui' => AppColors.white,
    _ => AppColors.black,
  };
}

/// Menampilkan Popup Agree, Popup Confirmed, atau Popup Reject sesuai status laporan.
Future<void> showReportStatusPopup(
  BuildContext context,
  ReportModel report, {
  bool canUpdate = false,
  VoidCallback? onPerbarui,
}) {
  return showDialog<void>(
    context: context,
    barrierColor: Colors.black45,
    builder: (dialogContext) {
      if (report.status == 'Ditolak') {
        return _RejectPopupDialog(
          report: report,
          canUpdate: canUpdate,
          onPerbarui: () {
            Navigator.pop(dialogContext);
            onPerbarui?.call();
          },
        );
      }
      return _TimelineStatusPopupDialog(report: report);
    },
  );
}

class _TimelineStatusPopupDialog extends StatefulWidget {
  final ReportModel report;

  const _TimelineStatusPopupDialog({required this.report});

  @override
  State<_TimelineStatusPopupDialog> createState() =>
      _TimelineStatusPopupDialogState();
}

class _TimelineStatusPopupDialogState
    extends State<_TimelineStatusPopupDialog> {
  bool _showNote = false;

  String _fmtDate(DateTime? dt) {
    if (dt == null) return '-';
    final d = dt.day.toString().padLeft(2, '0');
    final m = dt.month.toString().padLeft(2, '0');
    return '$d/$m/${dt.year}';
  }

  @override
  Widget build(BuildContext context) {
    final report = widget.report;
    final isApproved = report.status == 'Diterima';
    final isConfirmed = report.status == 'Dikonfirmasi';
    final noteText = report.latestNote?.trim();
    final sigBytes = ReportStore.instance.kepalaRsSignatureBytes;
    final rsName = report.approvedBy ?? ReportStore.instance.kepalaRsName;

    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
      child: Container(
        constraints: const BoxConstraints(maxWidth: 340),
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 20),
        decoration: BoxDecoration(
          color: AppColors.white,
          borderRadius: BorderRadius.circular(28),
          boxShadow: const [
            BoxShadow(
              color: Color(0x33000000),
              blurRadius: 16,
              offset: Offset(0, 6),
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Top Bar: Back, Status Pill, Note button
            Row(
              children: [
                _CircleBackBtn(onTap: () => Navigator.pop(context)),
                const Spacer(),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: statusBadgeColor(report.status),
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: Text(
                    report.status,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: statusBadgeTextColor(report.status),
                    ),
                  ),
                ),
                const Spacer(),
                if (isApproved || isConfirmed)
                  InkWell(
                    onTap: () => setState(() => _showNote = !_showNote),
                    borderRadius: BorderRadius.circular(18),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: _showNote
                            ? AppColors.teal.withValues(alpha: 0.2)
                            : const Color(0xFFDCDCDC),
                        borderRadius: BorderRadius.circular(18),
                      ),
                      child: const Text(
                        'Note',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: AppColors.black,
                        ),
                      ),
                    ),
                  )
                else
                  const SizedBox(width: 44),
              ],
            ),
            if (_showNote) ...[
              const SizedBox(height: 12),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: const Color(0xFFF4F6F6),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: AppColors.borderGray),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      isApproved
                          ? 'Catatan Kepala Rumah Sakit:'
                          : 'Catatan Kepala Divisi:',
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: AppColors.black,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      (noteText == null || noteText.isEmpty)
                          ? 'Tidak ada catatan tambahan.'
                          : noteText,
                      style: const TextStyle(
                        fontSize: 12,
                        color: Color(0xFF444444),
                      ),
                    ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 16),
            // Tanda Tangan Otomatis Kepala RS untuk status Diterima
            if (isApproved) ...[
              SizedBox(
                height: 68,
                child: sigBytes != null
                    ? Image.memory(sigBytes, fit: BoxFit.contain)
                    : Image.asset(
                        'assets/images/tanda_tangan_default.png',
                        fit: BoxFit.contain,
                        errorBuilder: (_, _, _) => const Icon(
                          Icons.draw_rounded,
                          size: 40,
                          color: Color(0xFF1E40AF),
                        ),
                      ),
              ),
              const SizedBox(height: 4),
              Text(
                rsName,
                style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFF1E3A8A),
                ),
              ),
              const SizedBox(height: 16),
            ] else
              const SizedBox(height: 18),

            // Timeline alur status
            _TimelineRow(
              dotColor: isApproved
                  ? AppColors.teal
                  : const Color(0xFFDCDCDC),
              showLineBelow: true,
              title: isApproved
                  ? 'Ditanda Tangani Oleh Kepala Rumah Sakit'
                  : 'Menunggu Tanda Tangan Kepala Rumah Sakit',
              subtitle: isApproved
                  ? 'Pada Tanggal ${_fmtDate(report.approvedAt)}'
                  : 'Belum ditandai terima',
              muted: !isApproved,
            ),
            _TimelineRow(
              dotColor: (isApproved || isConfirmed)
                  ? AppColors.confirmLime
                  : const Color(0xFFDCDCDC),
              showLineBelow: true,
              title: (isApproved || isConfirmed)
                  ? 'Dikonfirmasi Oleh Kepala Divisi ${report.division}'
                  : 'Menunggu Konfirmasi Kepala Divisi ${report.division}',
              subtitle: (isApproved || isConfirmed)
                  ? 'Pada Tanggal ${_fmtDate(report.confirmedAt)}'
                  : 'Belum dikonfirmasi',
              muted: !(isApproved || isConfirmed),
            ),
            _TimelineRow(
              dotColor: const Color(0xFFD9D9D9),
              showLineBelow: false,
              title: 'Laporan ini Diupdate',
              subtitle: '${report.updateCount} X',
              muted: false,
            ),
          ],
        ),
      ),
    );
  }
}

class _RejectPopupDialog extends StatelessWidget {
  final ReportModel report;
  final bool canUpdate;
  final VoidCallback onPerbarui;

  const _RejectPopupDialog({
    required this.report,
    required this.canUpdate,
    required this.onPerbarui,
  });

  @override
  Widget build(BuildContext context) {
    final reason = (report.rejectionNote?.trim().isNotEmpty ?? false)
        ? report.rejectionNote!.trim()
        : 'Laporan ditolak oleh pemeriksa. Silakan periksa kembali isi file .xlsx dan unggah pembaruan.';

    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
      child: Container(
        constraints: const BoxConstraints(maxWidth: 340),
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
        decoration: BoxDecoration(
          color: const Color(0xFFD6D6D6),
          borderRadius: BorderRadius.circular(28),
          boxShadow: const [
            BoxShadow(
              color: Color(0x33000000),
              blurRadius: 16,
              offset: Offset(0, 6),
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                _CircleBackBtn(
                  backgroundColor: AppColors.white,
                  onTap: () => Navigator.pop(context),
                ),
                const Spacer(),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 26,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.statusRed,
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: const Text(
                    'Ditolak',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: AppColors.white,
                    ),
                  ),
                ),
                const Spacer(),
                const SizedBox(width: 34),
              ],
            ),
            const SizedBox(height: 14),
            Container(
              width: double.infinity,
              constraints: const BoxConstraints(minHeight: 140, maxHeight: 230),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppColors.white,
                borderRadius: BorderRadius.circular(18),
              ),
              child: SingleChildScrollView(
                child: Text(
                  reason,
                  style: const TextStyle(
                    fontSize: 12.5,
                    height: 1.45,
                    color: AppColors.black,
                  ),
                ),
              ),
            ),
            if (canUpdate) ...[
              const SizedBox(height: 12),
              Align(
                alignment: Alignment.centerRight,
                child: ElevatedButton(
                  onPressed: onPerbarui,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.white,
                    foregroundColor: AppColors.black,
                    elevation: 2,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 22,
                      vertical: 8,
                    ),
                    shape: const StadiumBorder(),
                  ),
                  child: const Text(
                    'Perbarui',
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _TimelineRow extends StatelessWidget {
  final Color dotColor;
  final bool showLineBelow;
  final String title;
  final String subtitle;
  final bool muted;

  const _TimelineRow({
    required this.dotColor,
    required this.showLineBelow,
    required this.title,
    required this.subtitle,
    required this.muted,
  });

  @override
  Widget build(BuildContext context) {
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 28,
            child: Column(
              children: [
                Container(
                  width: 22,
                  height: 22,
                  decoration: BoxDecoration(
                    color: dotColor,
                    shape: BoxShape.circle,
                  ),
                ),
                if (showLineBelow)
                  Expanded(
                    child: Container(
                      width: 2,
                      margin: const EdgeInsets.symmetric(vertical: 2),
                      color: AppColors.black,
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(bottom: 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                      color: muted ? const Color(0xFF888888) : AppColors.black,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: const TextStyle(
                      fontSize: 11,
                      color: Color(0xFF666666),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _CircleBackBtn extends StatelessWidget {
  final VoidCallback onTap;
  final Color backgroundColor;

  const _CircleBackBtn({
    required this.onTap,
    this.backgroundColor = const Color(0xFFDCDCDC),
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: backgroundColor,
      shape: const CircleBorder(),
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onTap,
        child: const SizedBox(
          width: 34,
          height: 34,
          child: Icon(
            Icons.chevron_left_rounded,
            size: 24,
            color: AppColors.black,
          ),
        ),
      ),
    );
  }
}
