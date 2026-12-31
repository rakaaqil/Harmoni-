/// Store reaktif pusat untuk daftar laporan, status alur persetujuan,
/// agregasi chart 5 bulan terakhir, dan tanda tangan Kepala Rumah Sakit.

import 'dart:convert';
import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../constants/division_charts.dart';
import '../models/report_model.dart';
import '../services/firebase_report_service.dart';
import '../utils/app_error_message.dart';

class ChartSeriesPoint {
  final String label;
  final List<double> values;

  const ChartSeriesPoint({required this.label, required this.values});
}

class FiveMonthChartData {
  final List<String> monthLabels;
  final List<ChartSeriesPoint> series;

  const FiveMonthChartData({required this.monthLabels, required this.series});
}

class ReportStore extends ChangeNotifier {
  ReportStore._();

  static final ReportStore instance = ReportStore._();

  final List<ReportModel> _reports = [];
  String _kepalaRsName = '';
  Uint8List? _kepalaRsSignatureBytes;
  bool _firebaseSynced = false;
  String? _firebaseScope;
  String? _firebaseError;
  StreamSubscription<List<ReportModel>>? _reportsSubscription;

  List<ReportModel> get reports => List.unmodifiable(_reports);
  String get kepalaRsName => _kepalaRsName;
  Uint8List? get kepalaRsSignatureBytes => _kepalaRsSignatureBytes;
  String? get firebaseError => _firebaseError;

  static const List<String> _shortMonths = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'Mei',
    'Jun',
    'Jul',
    'Agu',
    'Sep',
    'Okt',
    'Nov',
    'Des',
  ];

  /// Sinkronisasi awal dari Firestore (dipanggil sekali saat dashboard dibuka).
  Future<void> syncFromFirebase({String? divisionScope}) async {
    if (_firebaseSynced && _firebaseScope == divisionScope) return;
    if (_firebaseScope != divisionScope) {
      await _reportsSubscription?.cancel();
      _reportsSubscription = null;
      _reports.clear();
      _firebaseSynced = false;
    }
    _firebaseError = null;
    var reportsStreamFailed = false;
    try {
      _reportsSubscription = FirebaseReportService.instance
          .watchReports(division: divisionScope)
          .listen(
            (remoteReports) {
              _reports
                ..clear()
                ..addAll(remoteReports);
              _firebaseError = null;
              notifyListeners();
            },
            onError: (Object error) {
              reportsStreamFailed = true;
              _firebaseSynced = false;
              _firebaseError = appErrorMessage(error);
              _reportsSubscription?.cancel();
              _reportsSubscription = null;
              debugPrint('Firestore reports stream error: $error');
              notifyListeners();
            },
          );
      final sigB64 = await FirebaseReportService.instance
          .fetchKepalaRsSignatureBase64();
      _kepalaRsName =
          await FirebaseReportService.instance.fetchKepalaRsName() ?? '';
      if (sigB64 != null && sigB64.isNotEmpty) {
        _kepalaRsSignatureBytes = base64Decode(sigB64);
      }
      _firebaseSynced = !reportsStreamFailed;
      _firebaseScope = divisionScope;
      notifyListeners();
    } catch (error) {
      _firebaseSynced = false;
      _firebaseScope = null;
      _firebaseError = appErrorMessage(error);
      await _reportsSubscription?.cancel();
      _reportsSubscription = null;
      notifyListeners();
      rethrow;
    }
  }

  List<ReportModel> reportsByDivision(String division) {
    final norm = division.trim().toLowerCase();
    return _reports
        .where((r) => r.division.trim().toLowerCase() == norm)
        .toList();
  }

  List<ReportModel> reportsByAuthor(String email, {String? fallbackName}) {
    final normEmail = email.trim().toLowerCase();
    return _reports.where((r) {
      if (r.authorEmail.trim().toLowerCase() == normEmail) return true;
      if (fallbackName != null &&
          fallbackName.trim().isNotEmpty &&
          r.authorName.trim().toLowerCase() ==
              fallbackName.trim().toLowerCase()) {
        return true;
      }
      return false;
    }).toList();
  }

  ReportModel? findById(String id) {
    for (final r in _reports) {
      if (r.id == id) return r;
    }
    return null;
  }

  void setKepalaRsSignature(Uint8List bytes, {String? kepalaRsName}) {
    _kepalaRsSignatureBytes = bytes;
    if (kepalaRsName != null && kepalaRsName.trim().isNotEmpty) {
      _kepalaRsName = kepalaRsName.trim();
    }
    notifyListeners();
  }

  Future<ReportModel> submitNewReport({
    required String title,
    required String division,
    required ChartDefinition chartDef,
    required String authorEmail,
    required String authorName,
    required String fileName,
    required Uint8List fileBytes,
    required int reportMonth,
    required int reportYear,
    required List<ParsedSheetData> parsedSheets,
    required Map<String, double> extractedMetrics,
  }) async {
    final now = DateTime.now();
    final id = FirebaseReportService.instance.newReportId();
    final report = ReportModel(
      id: id,
      no: id,
      title: title.trim(),
      division: division,
      reportTypeId: chartDef.id,
      reportTypeName: chartDef.title,
      authorEmail: authorEmail,
      authorUid: FirebaseAuth.instance.currentUser?.uid,
      authorName: authorName,
      fileName: fileName,
      localFileBytes: fileBytes,
      reportMonth: reportMonth,
      reportYear: reportYear,
      status: 'Belum Ditinjau',
      updateCount: 0,
      createdAt: now,
      parsedSheets: parsedSheets,
      extractedMetrics: extractedMetrics,
    );

    final savedReport = await FirebaseReportService.instance.saveReport(report);
    _reports.insert(0, savedReport);
    notifyListeners();
    return savedReport;
  }

  Future<ReportModel?> resubmitRejectedReport({
    required String reportId,
    required String fileName,
    required Uint8List fileBytes,
    required int reportMonth,
    required int reportYear,
    required List<ParsedSheetData> parsedSheets,
    required Map<String, double> extractedMetrics,
  }) async {
    final idx = _reports.indexWhere((r) => r.id == reportId);
    if (idx == -1) return null;
    final old = _reports[idx];
    final updated = old.copyWith(
      fileName: fileName,
      localFileBytes: fileBytes,
      reportMonth: reportMonth,
      reportYear: reportYear,
      status: 'Belum Ditinjau',
      updateCount: old.updateCount + 1,
      updatedAt: DateTime.now(),
      parsedSheets: parsedSheets,
      extractedMetrics: extractedMetrics,
    );
    final saved = await FirebaseReportService.instance.saveReport(updated);
    _reports[idx] = saved;
    notifyListeners();
    return saved;
  }

  Future<void> confirmReport(
    String reportId, {
    required String reviewerName,
    String? note,
  }) async {
    final idx = _reports.indexWhere((r) => r.id == reportId);
    if (idx == -1) return;
    final updated = _reports[idx].copyWith(
      status: 'Dikonfirmasi',
      confirmedAt: DateTime.now(),
      confirmedBy: reviewerName,
      confirmedNote: (note != null && note.trim().isNotEmpty)
          ? note.trim()
          : _reports[idx].confirmedNote,
    );
    final saved = await FirebaseReportService.instance.saveReport(updated);
    _reports[idx] = saved;
    notifyListeners();
  }

  Future<void> approveReport(
    String reportId, {
    required String reviewerName,
    String? note,
  }) async {
    final idx = _reports.indexWhere((r) => r.id == reportId);
    if (idx == -1) return;
    final updated = _reports[idx].copyWith(
      status: 'Diterima',
      approvedAt: DateTime.now(),
      approvedBy: reviewerName.isNotEmpty ? reviewerName : _kepalaRsName,
      approvedNote: (note != null && note.trim().isNotEmpty)
          ? note.trim()
          : _reports[idx].approvedNote,
    );
    final saved = await FirebaseReportService.instance.saveReport(updated);
    _reports[idx] = saved;
    notifyListeners();
  }

  Future<void> rejectReport(
    String reportId, {
    required String reviewerName,
    required String reason,
  }) async {
    final idx = _reports.indexWhere((r) => r.id == reportId);
    if (idx == -1) return;
    final updated = _reports[idx].copyWith(
      status: 'Ditolak',
      rejectedAt: DateTime.now(),
      rejectedBy: reviewerName,
      rejectionNote: reason.trim(),
    );
    final saved = await FirebaseReportService.instance.saveReport(updated);
    _reports[idx] = saved;
    notifyListeners();
  }

  /// Menghitung data chart 5 bulan terakhir (hingga [endYear]/[endMonth]) untuk [chartId].
  /// Semua laporan berstatus 'Diterima' pada bulan yang sama otomatis dijumlahkan.
  FiveMonthChartData getChartData(
    String chartId, {
    int? endYear,
    int? endMonth,
  }) {
    final def = DivisionCharts.byId(chartId) ?? DivisionCharts.all.first;
    final periods = <({int year, int month, String label})>[];
    final now = DateTime.now();
    var y = endYear ?? now.year;
    var m = endMonth ?? now.month;
    for (var i = 0; i < 5; i++) {
      periods.insert(0, (year: y, month: m, label: _shortMonths[m - 1]));
      m--;
      if (m < 1) {
        m = 12;
        y--;
      }
    }

    // Kumpulkan semua nama seri dari defaultSeries + metrik aktual pada laporan Diterima
    final seriesNames = List<String>.from(def.defaultSeries);
    final approved = _reports.where(
      (r) => r.reportTypeId == def.id && r.status == 'Diterima',
    );
    for (final r in approved) {
      for (final k in r.extractedMetrics.keys) {
        if (!seriesNames.contains(k) && seriesNames.length < 5) {
          seriesNames.add(k);
        }
      }
    }

    final seriesPoints = <ChartSeriesPoint>[];
    for (var sIdx = 0; sIdx < seriesNames.length; sIdx++) {
      final sName = seriesNames[sIdx];
      final values = <double>[];
      for (var pIdx = 0; pIdx < periods.length; pIdx++) {
        final p = periods[pIdx];
        double sum = 0;
        for (final r in approved) {
          if (r.reportYear == p.year && r.reportMonth == p.month) {
            sum += r.extractedMetrics[sName] ?? 0;
          }
        }
        values.add(sum);
      }
      seriesPoints.add(ChartSeriesPoint(label: sName, values: values));
    }

    return FiveMonthChartData(
      monthLabels: periods.map((p) => p.label).toList(),
      series: seriesPoints,
    );
  }

  /// Mengambil daftar laporan sumber (berstatus Diterima) untuk chart tertentu dan filter bulan/tahun.
  List<ReportModel> getSourceReportsForChart(
    String chartId, {
    int? year,
    int? month,
  }) {
    return _reports.where((r) {
      if (r.reportTypeId != chartId) return false;
      if (r.status != 'Diterima') return false;
      if (year != null && r.reportYear != year) return false;
      if (month != null && r.reportMonth != month) return false;
      return true;
    }).toList();
  }

  void reset() {
    _reportsSubscription?.cancel();
    _reportsSubscription = null;
    _reports.clear();
    _firebaseSynced = false;
    _firebaseScope = null;
    _firebaseError = null;
    _kepalaRsName = '';
    _kepalaRsSignatureBytes = null;
    notifyListeners();
  }
}
