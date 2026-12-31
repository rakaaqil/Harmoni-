/// Bar aksi bawah mengambang khusus Staff (Input Laporan & Laporan Saya).

import 'package:flutter/material.dart';

import '../constants/app_colors.dart';

class FloatingActionBar extends StatelessWidget {
  final VoidCallback? onInputLaporan;
  final VoidCallback? onLaporanSaya;
  final VoidCallback? onLogout;

  const FloatingActionBar({
    super.key,
    this.onInputLaporan,
    this.onLaporanSaya,
    this.onLogout,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(26, 4, 26, 16),
      child: Container(
        height: 54,
        padding: const EdgeInsets.all(6),
        decoration: BoxDecoration(
          color: AppColors.white,
          borderRadius: BorderRadius.circular(30),
          boxShadow: const [
            BoxShadow(
              color: Color(0x28000000),
              blurRadius: 12,
              offset: Offset(0, 4),
            ),
          ],
        ),
        child: Row(
          children: [
            Expanded(
              child: _PillBtn(
                label: 'Input Laporan',
                color: AppColors.teal,
                onTap: onInputLaporan ?? () {},
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _PillBtn(
                label: 'Laporan Saya',
                color: AppColors.confirmLime,
                onTap: onLaporanSaya ?? () {},
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PillBtn extends StatelessWidget {
  final String label;
  final Color color;
  final VoidCallback onTap;

  const _PillBtn({
    required this.label,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: color,
      borderRadius: BorderRadius.circular(24),
      child: InkWell(
        borderRadius: BorderRadius.circular(24),
        onTap: onTap,
        child: Center(
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 13.5,
              fontWeight: FontWeight.w800,
              color: AppColors.black,
            ),
          ),
        ),
      ),
    );
  }
}
