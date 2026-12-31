/// Halaman Upload Report Page khusus Staff (IMP-07 / IMP-29).
/// Mendukung unggah laporan .xlsx baru maupun mode Perbarui (judul terkunci)
/// dengan parsing otomatis ke tabel pratinjau dan metrik chart.

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:file_picker/file_picker.dart';
import 'package:firebase_auth/firebase_auth.dart';

import 'constants/app_colors.dart';
import 'constants/division_charts.dart';
import 'data/report_store.dart';
import 'my_report_page.dart';
import 'models/report_model.dart';
import 'models/user_profile.dart';
import 'services/excel_report_parser.dart';
import 'utils/app_error_message.dart';

class UploadReportPage extends StatefulWidget {
  final UserProfile? profile;
  final ReportModel? resubmitReport;

  const UploadReportPage({super.key, this.profile, this.resubmitReport});

  @override
  State<UploadReportPage> createState() => _UploadReportPageState();
}

class _UploadReportPageState extends State<UploadReportPage> {
  late final TextEditingController _nameController;
  late ChartDefinition _selectedChart;
  String? _attachedFileName;
  Uint8List? _attachedBytes;
  bool _isSending = false;

  bool get _isResubmit => widget.resubmitReport != null;

  String get _staffDivision {
    if (widget.resubmitReport != null) return widget.resubmitReport!.division;
    final raw = widget.profile?.division?.trim();
    if (raw == null || raw.isEmpty || raw == '-') return 'Apotek';
    return raw.replaceFirst(RegExp(r'^Divisi\s+'), '').trim();
  }

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(
      text: widget.resubmitReport?.title ?? '',
    );
    if (widget.resubmitReport != null) {
      _selectedChart =
          DivisionCharts.byId(widget.resubmitReport!.reportTypeId) ??
          DivisionCharts.primaryForDivision(_staffDivision);
    } else {
      _selectedChart = DivisionCharts.primaryForDivision(_staffDivision);
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  Future<void> _pickXlsxFile() async {
    try {
      final selectedFile = await FilePicker.pickFile(
        dialogTitle: 'Pilih file laporan Excel',
        type: FileType.custom,
        allowedExtensions: const ['xlsx'],
      );
      if (selectedFile == null) return;

      final fileName = selectedFile.name;
      if (!fileName.toLowerCase().endsWith('.xlsx')) {
        _showMessage('Pilih file dengan format .xlsx.', isError: true);
        return;
      }

      final bytes = await selectedFile.readAsBytes();
      if (bytes.isEmpty) {
        _showMessage('File yang dipilih kosong.', isError: true);
        return;
      }
      if (!mounted) return;
      setState(() {
        _attachedBytes = bytes;
        _attachedFileName = fileName;
      });
    } catch (error) {
      _showMessage(
        appErrorMessage(error, fallback: 'Tidak bisa membuka file. Coba lagi.'),
        isError: true,
      );
    }
  }

  Future<void> _downloadTemplate(ChartDefinition chart) async {
    try {
      final asset = await rootBundle.load(
        'assets/templates/${chart.templateFileName}',
      );
      final bytes = Uint8List.sublistView(asset);
      final savedUri = await FilePicker.saveFile(
        dialogTitle: 'Simpan template ${chart.title}',
        fileName: chart.templateFileName,
        bytes: bytes,
        mimeType:
            'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet',
      );
      if (savedUri == null) return;
      _showMessage('Template berhasil disimpan ke perangkat.');
    } catch (error) {
      _showMessage(
        appErrorMessage(
          error,
          fallback: 'Gagal menyimpan template. Coba lagi.',
        ),
        isError: true,
      );
    }
  }

  void _showMessage(String message, {bool isError = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          backgroundColor: isError ? AppColors.statusRed : AppColors.teal,
        ),
      );
  }

  Widget _buildDivisionTemplates() {
    final charts = DivisionCharts.byDivision(_staffDivision);
    if (charts.isEmpty) return const SizedBox.shrink();

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(16, 14, 12, 8),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: const [
          BoxShadow(
            color: Color(0x18000000),
            blurRadius: 6,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Template Laporan Divisi',
            style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 2),
          Text(
            'Divisi $_staffDivision · pilih ikon unduh untuk menyimpan template.',
            style: const TextStyle(fontSize: 11, color: Color(0xFF666666)),
          ),
          const SizedBox(height: 6),
          ...charts.map(
            (chart) => ListTile(
              dense: true,
              contentPadding: EdgeInsets.zero,
              leading: const Icon(
                Icons.table_chart_outlined,
                color: AppColors.teal,
              ),
              title: Text(
                chart.title,
                style: const TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
              subtitle: Text(
                chart.templateFileName,
                style: const TextStyle(fontSize: 10.5),
              ),
              trailing: IconButton(
                tooltip: 'Unduh template ${chart.title}',
                onPressed: () => _downloadTemplate(chart),
                icon: const Icon(Icons.download_rounded, color: AppColors.teal),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _submitReport() async {
    final title = _nameController.text.trim();
    if (title.isEmpty || _attachedBytes == null || _attachedFileName == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Harap isi nama laporan dan pilih file .xlsx'),
          backgroundColor: AppColors.statusRed,
        ),
      );
      return;
    }

    setState(() => _isSending = true);
    final parsed = ExcelReportParser.parse(
      _attachedBytes!,
      fallbackChartId: _selectedChart.id,
    );
    final chartDef =
        DivisionCharts.byId(parsed.detectedChartId ?? _selectedChart.id) ??
        _selectedChart;

    try {
      if (_isResubmit) {
        await ReportStore.instance.resubmitRejectedReport(
          reportId: widget.resubmitReport!.id,
          fileName: _attachedFileName!,
          fileBytes: _attachedBytes!,
          reportMonth: parsed.reportMonth,
          reportYear: parsed.reportYear,
          parsedSheets: parsed.sheets,
          extractedMetrics: parsed.metrics,
        );
      } else {
        await ReportStore.instance.submitNewReport(
          title: title,
          division: _staffDivision,
          chartDef: chartDef,
          authorEmail:
              FirebaseAuth.instance.currentUser?.email ??
              widget.profile?.email ??
              'staff@harmoni.com',
          authorName: widget.profile?.name ?? 'Staf $_staffDivision',
          fileName: _attachedFileName!,
          fileBytes: _attachedBytes!,
          reportMonth: parsed.reportMonth,
          reportYear: parsed.reportYear,
          parsedSheets: parsed.sheets,
          extractedMetrics: parsed.metrics,
        );
      }
    } catch (e) {
      debugPrint('Report upload failed: $e');
      if (!mounted) return;
      setState(() => _isSending = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            appErrorMessage(e, fallback: 'Laporan gagal dikirim. Coba lagi.'),
          ),
          backgroundColor: AppColors.statusRed,
        ),
      );
      return;
    }

    if (!mounted) return;
    setState(() => _isSending = false);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          _isResubmit
              ? 'Laporan berhasil diperbarui dan kembali berstatus Belum Ditinjau'
              : 'Laporan berhasil dikirim ke Divisi $_staffDivision',
        ),
        backgroundColor: AppColors.teal,
      ),
    );
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (_) => MyReportPage(profile: widget.profile),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final charts = DivisionCharts.byDivision(_staffDivision);

    return Scaffold(
      backgroundColor: AppColors.bgGray,
      body: Stack(
        children: [
          Column(
            children: [
              _buildHeader(),
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(22, 22, 22, 100),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Nama Laporan',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                          color: AppColors.black,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Container(
                        decoration: BoxDecoration(
                          color: _isResubmit
                              ? const Color(0xFFECECEC)
                              : AppColors.white,
                          borderRadius: BorderRadius.circular(24),
                          boxShadow: const [
                            BoxShadow(
                              color: Color(0x18000000),
                              blurRadius: 6,
                              offset: Offset(0, 2),
                            ),
                          ],
                        ),
                        child: TextField(
                          controller: _nameController,
                          readOnly: _isResubmit,
                          decoration: const InputDecoration(
                            hintText: 'Tulis nama laporan disini',
                            border: InputBorder.none,
                            contentPadding: EdgeInsets.symmetric(
                              horizontal: 18,
                              vertical: 14,
                            ),
                          ),
                        ),
                      ),
                      if (!_isResubmit) ...[
                        const SizedBox(height: 16),
                        const Text(
                          'Jenis Data Chart',
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w800,
                            color: AppColors.black,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          decoration: BoxDecoration(
                            color: AppColors.white,
                            borderRadius: BorderRadius.circular(24),
                            boxShadow: const [
                              BoxShadow(
                                color: Color(0x18000000),
                                blurRadius: 6,
                                offset: Offset(0, 2),
                              ),
                            ],
                          ),
                          child: DropdownButtonHideUnderline(
                            child: DropdownButton<ChartDefinition>(
                              isExpanded: true,
                              value: _selectedChart,
                              items: charts
                                  .map(
                                    (c) => DropdownMenuItem(
                                      value: c,
                                      child: Text(
                                        c.title,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(fontSize: 13.5),
                                      ),
                                    ),
                                  )
                                  .toList(),
                              onChanged: (val) {
                                if (val != null) {
                                  setState(() => _selectedChart = val);
                                }
                              },
                            ),
                          ),
                        ),
                      ],
                      const SizedBox(height: 18),
                      _buildDivisionTemplates(),
                      const SizedBox(height: 20),
                      const Text(
                        'File Laporan',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                          color: AppColors.black,
                        ),
                      ),
                      const SizedBox(height: 8),
                      GestureDetector(
                        onTap: _pickXlsxFile,
                        child: Container(
                          width: double.infinity,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 18,
                            vertical: 14,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.white,
                            borderRadius: BorderRadius.circular(24),
                            boxShadow: const [
                              BoxShadow(
                                color: Color(0x18000000),
                                blurRadius: 6,
                                offset: Offset(0, 2),
                              ),
                            ],
                          ),
                          child: Row(
                            children: [
                              Expanded(
                                child: Text(
                                  _attachedFileName ?? 'Unggah Dokumen .xlsx',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 14,
                                    color: _attachedFileName != null
                                        ? AppColors.black
                                        : const Color(0xFF999999),
                                  ),
                                ),
                              ),
                              if (_attachedFileName != null)
                                GestureDetector(
                                  onTap: () => setState(() {
                                    _attachedFileName = null;
                                    _attachedBytes = null;
                                  }),
                                  child: const Icon(
                                    Icons.close,
                                    size: 18,
                                    color: Color(0xFF666666),
                                  ),
                                )
                              else
                                const Icon(
                                  Icons.upload_file_rounded,
                                  color: AppColors.teal,
                                ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 6),
                      const Padding(
                        padding: EdgeInsets.only(left: 10),
                        child: Text(
                          'Laporan Yang didukung .xlsx',
                          style: TextStyle(
                            fontSize: 11,
                            color: Color(0xFF555555),
                          ),
                        ),
                      ),
                      const SizedBox(height: 22),
                      SizedBox(
                        width: double.infinity,
                        height: 46,
                        child: ElevatedButton(
                          onPressed: _isSending ? null : _submitReport,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.teal,
                            foregroundColor: AppColors.black,
                            elevation: 3,
                            shape: const StadiumBorder(),
                          ),
                          child: _isSending
                              ? const SizedBox(
                                  width: 20,
                                  height: 20,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: AppColors.black,
                                  ),
                                )
                              : Text(
                                  _isResubmit
                                      ? 'Perbarui Laporan'
                                      : 'Kirim Laporan',
                                  style: const TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          Positioned(
            right: 16,
            bottom: 18,
            child: SafeArea(top: false, child: _buildLaporanSayaPill()),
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
              Expanded(
                child: Text(
                  _isResubmit ? 'Perbarui Laporan' : 'Input Laporan',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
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

  Widget _buildLaporanSayaPill() {
    return Material(
      color: AppColors.white,
      borderRadius: BorderRadius.circular(28),
      elevation: 6,
      child: InkWell(
        borderRadius: BorderRadius.circular(28),
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => MyReportPage(profile: widget.profile),
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.all(5),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: AppColors.confirmLime,
                  borderRadius: BorderRadius.circular(22),
                ),
                child: const Text(
                  'Laporan Saya',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                    color: AppColors.black,
                  ),
                ),
              ),
              const SizedBox(width: 6),
              const CircleAvatar(
                radius: 16,
                backgroundColor: Color(0xFFEAEAEA),
                child: Icon(
                  Icons.chevron_right_rounded,
                  color: AppColors.black,
                  size: 22,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
