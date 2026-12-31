/// Komponen popup Filter status/periode dan Select Year Dropdown yang terpasang
/// tepat di bawah tombol pemicunya.

import 'package:flutter/material.dart';

import '../constants/app_colors.dart';

class ReportFilterSelection {
  final String? status; // null = semua
  final int? year;
  final int? month;

  const ReportFilterSelection({
    this.status,
    this.year,
    this.month,
  });

  bool get hasAny => status != null || year != null || month != null;
}

Rect? rectFromKey(GlobalKey? key) {
  final ctx = key?.currentContext;
  if (ctx == null) return null;
  final box = ctx.findRenderObject() as RenderBox?;
  if (box == null || !box.hasSize) return null;
  final offset = box.localToGlobal(Offset.zero);
  return offset & box.size;
}

/// Popup Filter sesuai prototipe `Filter.png` dan posisi di bawah tombol Filter.
Future<ReportFilterSelection?> showReportFilterPopup(
  BuildContext context, {
  ReportFilterSelection initial = const ReportFilterSelection(),
  GlobalKey? anchorKey,
}) {
  final anchorRect = rectFromKey(anchorKey);

  return showGeneralDialog<ReportFilterSelection>(
    context: context,
    barrierDismissible: true,
    barrierLabel: 'Tutup Filter',
    barrierColor: Colors.black26,
    transitionDuration: const Duration(milliseconds: 160),
    pageBuilder: (dialogCtx, _, _) {
      final size = MediaQuery.of(dialogCtx).size;
      final content = Material(
        color: Colors.transparent,
        child: _FilterCard(initial: initial),
      );
      if (anchorRect != null) {
        final top = (anchorRect.bottom + 8).clamp(40.0, size.height - 320.0);
        final right = (size.width - anchorRect.right).clamp(12.0, 40.0);
        return Align(
          alignment: Alignment.topRight,
          child: Padding(
            padding: EdgeInsets.only(top: top, right: right),
            child: content,
          ),
        );
      }
      return Center(child: content);
    },
  );
}

class _FilterCard extends StatefulWidget {
  final ReportFilterSelection initial;

  const _FilterCard({required this.initial});

  @override
  State<_FilterCard> createState() => _FilterCardState();
}

class _FilterCardState extends State<_FilterCard> {
  String? _status;
  late int _year;
  late int _month;
  bool _useDate = false;

  @override
  void initState() {
    super.initState();
    _status = widget.initial.status;
    _year = widget.initial.year ?? 2026;
    _month = widget.initial.month ?? 12;
    _useDate = widget.initial.year != null && widget.initial.month != null;
  }

  void _stepMonth(int delta) {
    setState(() {
      _useDate = true;
      _month += delta;
      if (_month > 12) {
        _month = 1;
        _year++;
      } else if (_month < 1) {
        _month = 12;
        _year--;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final periodText = '$_year,${_month.toString().padLeft(2, '0')}';

    return Container(
      width: 236,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(24),
        boxShadow: const [
          BoxShadow(
            color: Color(0x33000000),
            blurRadius: 14,
            offset: Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          _statusPill('Ditolak', AppColors.statusRed, AppColors.white),
          const SizedBox(height: 7),
          _statusPill('Diterima', AppColors.teal, AppColors.black),
          const SizedBox(height: 7),
          _statusPill('Dikonfirmasi', AppColors.confirmLime, AppColors.black),
          const SizedBox(height: 7),
          _statusPill(
            'Belum Ditinjau',
            const Color(0xFFDCDCDC),
            AppColors.black,
          ),
          const SizedBox(height: 10),
          // Date picker bar
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 5),
            decoration: BoxDecoration(
              color: const Color(0xFFF3F3F3),
              borderRadius: BorderRadius.circular(22),
              border: Border.all(
                color: _useDate ? AppColors.teal : AppColors.borderGray,
              ),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                InkWell(
                  onTap: () => _stepMonth(-1),
                  child: const Icon(
                    Icons.chevron_left,
                    size: 18,
                    color: AppColors.black,
                  ),
                ),
                GestureDetector(
                  onTap: () => setState(() => _useDate = !_useDate),
                  child: Text(
                    _useDate ? periodText : 'Semua',
                    style: const TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                      color: AppColors.black,
                    ),
                  ),
                ),
                InkWell(
                  onTap: () => _stepMonth(1),
                  child: const Icon(
                    Icons.chevron_right,
                    size: 18,
                    color: AppColors.black,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              GestureDetector(
                onTap: () => Navigator.pop(
                  context,
                  const ReportFilterSelection(),
                ),
                child: const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 4, vertical: 4),
                  child: Text(
                    'Reset',
                    style: TextStyle(fontSize: 11.5, color: Color(0xFF666666)),
                  ),
                ),
              ),
              const Spacer(),
              Material(
                color: AppColors.white,
                elevation: 2,
                borderRadius: BorderRadius.circular(20),
                child: InkWell(
                  borderRadius: BorderRadius.circular(20),
                  onTap: () {
                    Navigator.pop(
                      context,
                      ReportFilterSelection(
                        status: _status,
                        year: _useDate ? _year : null,
                        month: _useDate ? _month : null,
                      ),
                    );
                  },
                  child: const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.check,
                          size: 15,
                          color: AppColors.teal,
                        ),
                        SizedBox(width: 4),
                        Text(
                          'Terapkan',
                          style: TextStyle(
                            fontSize: 12,
                            color: AppColors.teal,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _statusPill(String label, Color bg, Color fg) {
    final selected = _status == label;
    return GestureDetector(
      onTap: () => setState(() => _status = selected ? null : label),
      child: Container(
        width: double.infinity,
        height: 30,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(18),
          border: selected
              ? Border.all(color: AppColors.black, width: 2.0)
              : null,
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w700,
            color: fg,
          ),
        ),
      ),
    );
  }
}

/// Popup `Select Year Dropdown.png` tepat di bawah tombol 2026,12 pada Data Summary Page.
Future<({int year, int month})?> showYearMonthDropdownPopup(
  BuildContext context, {
  required int initialYear,
  required int initialMonth,
  GlobalKey? anchorKey,
}) {
  final anchorRect = rectFromKey(anchorKey);

  return showGeneralDialog<({int year, int month})>(
    context: context,
    barrierDismissible: true,
    barrierLabel: 'Tutup Pilihan Tanggal',
    barrierColor: Colors.black26,
    transitionDuration: const Duration(milliseconds: 160),
    pageBuilder: (dialogCtx, _, _) {
      final size = MediaQuery.of(dialogCtx).size;
      final content = Material(
        color: Colors.transparent,
        child: _YearMonthCard(
          initialYear: initialYear,
          initialMonth: initialMonth,
        ),
      );
      if (anchorRect != null) {
        final top = (anchorRect.bottom + 8).clamp(40.0, size.height - 90.0);
        final right = (size.width - anchorRect.right).clamp(12.0, 40.0);
        return Align(
          alignment: Alignment.topRight,
          child: Padding(
            padding: EdgeInsets.only(top: top, right: right),
            child: content,
          ),
        );
      }
      return Center(child: content);
    },
  );
}

class _YearMonthCard extends StatefulWidget {
  final int initialYear;
  final int initialMonth;

  const _YearMonthCard({
    required this.initialYear,
    required this.initialMonth,
  });

  @override
  State<_YearMonthCard> createState() => _YearMonthCardState();
}

class _YearMonthCardState extends State<_YearMonthCard> {
  late int _year;
  late int _month;

  @override
  void initState() {
    super.initState();
    _year = widget.initialYear;
    _month = widget.initialMonth;
  }

  void _step(int delta) {
    setState(() {
      _month += delta;
      if (_month > 12) {
        _month = 1;
        _year++;
      } else if (_month < 1) {
        _month = 12;
        _year--;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final label = '$_year,${_month.toString().padLeft(2, '0')}';
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(30),
        boxShadow: const [
          BoxShadow(
            color: Color(0x33000000),
            blurRadius: 12,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _roundBtn(Icons.chevron_left, () => _step(-1)),
          const SizedBox(width: 6),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
            decoration: BoxDecoration(
              color: const Color(0xFFDCDCDC),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              label,
              style: const TextStyle(
                fontSize: 14.5,
                fontWeight: FontWeight.w700,
                color: AppColors.black,
              ),
            ),
          ),
          const SizedBox(width: 6),
          _roundBtn(Icons.chevron_right, () => _step(1)),
          const SizedBox(width: 6),
          _roundBtn(
            Icons.calendar_today_outlined,
            () => Navigator.pop(context, (year: _year, month: _month)),
            iconSize: 17,
          ),
        ],
      ),
    );
  }

  Widget _roundBtn(
    IconData icon,
    VoidCallback onTap, {
    double iconSize = 20,
  }) {
    return Material(
      color: const Color(0xFFDCDCDC),
      shape: const CircleBorder(),
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onTap,
        child: SizedBox(
          width: 32,
          height: 32,
          child: Icon(icon, size: iconSize, color: AppColors.black),
        ),
      ),
    );
  }
}
