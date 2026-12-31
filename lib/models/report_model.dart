/// Model data laporan (ReportModel) dan sheet hasil parsing (ParsedSheetData)
/// untuk penyimpanan Firestore maupun state lokal.

import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart';

class ParsedSheetData {
  final String sheetName;
  final List<List<String>> rows;

  const ParsedSheetData({required this.sheetName, required this.rows});

  Map<String, dynamic> toMap() => {
    'sheetName': sheetName,
    'rows': rows.map((r) => {'cells': r}).toList(),
  };

  factory ParsedSheetData.fromMap(Map<String, dynamic> map) {
    final rawRows = (map['rows'] as List?) ?? const [];
    final parsedRows = rawRows.map((item) {
      if (item is Map && item['cells'] is List) {
        return (item['cells'] as List).map((e) => e.toString()).toList();
      }
      if (item is List) {
        return item.map((e) => e.toString()).toList();
      }
      return <String>[];
    }).toList();
    return ParsedSheetData(
      sheetName: (map['sheetName'] ?? 'Sheet1').toString(),
      rows: parsedRows,
    );
  }
}

class ReportModel {
  final String id;
  final String no;
  final String title;
  final String division;
  final String reportTypeId;
  final String reportTypeName;
  final String authorEmail;
  final String? authorUid;
  final String authorName;
  final String fileName;
  final String? fileUrl;
  final String? storagePath;
  final Uint8List? localFileBytes;
  final int reportMonth;
  final int reportYear;
  final String status; // Belum Ditinjau, Dikonfirmasi, Diterima, Ditolak
  final int updateCount;
  final DateTime createdAt;
  final DateTime? updatedAt;
  final DateTime? confirmedAt;
  final String? confirmedBy;
  final String? confirmedNote;
  final DateTime? approvedAt;
  final String? approvedBy;
  final String? approvedNote;
  final String? approvedSignatureUrl;
  final DateTime? rejectedAt;
  final String? rejectedBy;
  final String? rejectionNote;
  final List<ParsedSheetData> parsedSheets;
  final Map<String, double> extractedMetrics;

  const ReportModel({
    required this.id,
    required this.no,
    required this.title,
    required this.division,
    required this.reportTypeId,
    required this.reportTypeName,
    required this.authorEmail,
    this.authorUid,
    required this.authorName,
    required this.fileName,
    this.fileUrl,
    this.storagePath,
    this.localFileBytes,
    required this.reportMonth,
    required this.reportYear,
    required this.status,
    this.updateCount = 0,
    required this.createdAt,
    this.updatedAt,
    this.confirmedAt,
    this.confirmedBy,
    this.confirmedNote,
    this.approvedAt,
    this.approvedBy,
    this.approvedNote,
    this.approvedSignatureUrl,
    this.rejectedAt,
    this.rejectedBy,
    this.rejectionNote,
    this.parsedSheets = const [],
    this.extractedMetrics = const {},
  });

  String get formattedDate {
    final d = (updatedAt ?? createdAt);
    final dd = d.day.toString().padLeft(2, '0');
    final mm = d.month.toString().padLeft(2, '0');
    return '$dd/$mm/${d.year}';
  }

  String get periodKey =>
      '$reportYear-${reportMonth.toString().padLeft(2, '0')}';

  /// Note terakhir yang relevan sesuai status laporan.
  String? get latestNote {
    if (status == 'Ditolak') return rejectionNote;
    if (status == 'Diterima') return approvedNote ?? confirmedNote;
    if (status == 'Dikonfirmasi') return confirmedNote;
    return null;
  }

  ReportModel copyWith({
    String? id,
    String? no,
    String? title,
    String? division,
    String? reportTypeId,
    String? reportTypeName,
    String? authorEmail,
    String? authorUid,
    String? authorName,
    String? fileName,
    String? fileUrl,
    String? storagePath,
    Uint8List? localFileBytes,
    bool clearLocalFileBytes = false,
    int? reportMonth,
    int? reportYear,
    String? status,
    int? updateCount,
    DateTime? createdAt,
    DateTime? updatedAt,
    DateTime? confirmedAt,
    String? confirmedBy,
    String? confirmedNote,
    DateTime? approvedAt,
    String? approvedBy,
    String? approvedNote,
    String? approvedSignatureUrl,
    DateTime? rejectedAt,
    String? rejectedBy,
    String? rejectionNote,
    List<ParsedSheetData>? parsedSheets,
    Map<String, double>? extractedMetrics,
  }) {
    return ReportModel(
      id: id ?? this.id,
      no: no ?? this.no,
      title: title ?? this.title,
      division: division ?? this.division,
      reportTypeId: reportTypeId ?? this.reportTypeId,
      reportTypeName: reportTypeName ?? this.reportTypeName,
      authorEmail: authorEmail ?? this.authorEmail,
      authorUid: authorUid ?? this.authorUid,
      authorName: authorName ?? this.authorName,
      fileName: fileName ?? this.fileName,
      fileUrl: fileUrl ?? this.fileUrl,
      storagePath: storagePath ?? this.storagePath,
      localFileBytes: clearLocalFileBytes
          ? null
          : (localFileBytes ?? this.localFileBytes),
      reportMonth: reportMonth ?? this.reportMonth,
      reportYear: reportYear ?? this.reportYear,
      status: status ?? this.status,
      updateCount: updateCount ?? this.updateCount,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      confirmedAt: confirmedAt ?? this.confirmedAt,
      confirmedBy: confirmedBy ?? this.confirmedBy,
      confirmedNote: confirmedNote ?? this.confirmedNote,
      approvedAt: approvedAt ?? this.approvedAt,
      approvedBy: approvedBy ?? this.approvedBy,
      approvedNote: approvedNote ?? this.approvedNote,
      approvedSignatureUrl: approvedSignatureUrl ?? this.approvedSignatureUrl,
      rejectedAt: rejectedAt ?? this.rejectedAt,
      rejectedBy: rejectedBy ?? this.rejectedBy,
      rejectionNote: rejectionNote ?? this.rejectionNote,
      parsedSheets: parsedSheets ?? this.parsedSheets,
      extractedMetrics: extractedMetrics ?? this.extractedMetrics,
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'no': no,
      'title': title,
      'division': division,
      'reportTypeId': reportTypeId,
      'reportTypeName': reportTypeName,
      'authorEmail': authorEmail,
      'authorUid': authorUid,
      'authorName': authorName,
      'fileName': fileName,
      'fileUrl': fileUrl,
      'storagePath': storagePath,
      'reportMonth': reportMonth,
      'reportYear': reportYear,
      'periodKey': periodKey,
      'status': status,
      'updateCount': updateCount,
      'createdAt': Timestamp.fromDate(createdAt),
      'updatedAt': updatedAt != null ? Timestamp.fromDate(updatedAt!) : null,
      'confirmedAt': confirmedAt != null
          ? Timestamp.fromDate(confirmedAt!)
          : null,
      'confirmedBy': confirmedBy,
      'confirmedNote': confirmedNote,
      'approvedAt': approvedAt != null ? Timestamp.fromDate(approvedAt!) : null,
      'approvedBy': approvedBy,
      'approvedNote': approvedNote,
      'approvedSignatureUrl': approvedSignatureUrl,
      'rejectedAt': rejectedAt != null ? Timestamp.fromDate(rejectedAt!) : null,
      'rejectedBy': rejectedBy,
      'rejectionNote': rejectionNote,
      'parsedSheets': parsedSheets.map((s) => s.toMap()).toList(),
      'extractedMetrics': extractedMetrics,
    };
  }

  static DateTime? _parseDate(dynamic val) {
    if (val is Timestamp) return val.toDate();
    if (val is DateTime) return val;
    if (val is String) return DateTime.tryParse(val);
    return null;
  }

  factory ReportModel.fromFirestore(String id, Map<String, dynamic> data) {
    final rawMetrics = (data['extractedMetrics'] as Map?) ?? const {};
    final metrics = <String, double>{};
    for (final entry in rawMetrics.entries) {
      final v = double.tryParse(entry.value.toString());
      if (v != null) metrics[entry.key.toString()] = v;
    }
    final rawSheets = (data['parsedSheets'] as List?) ?? const [];
    final sheets = rawSheets
        .whereType<Map>()
        .map((m) => ParsedSheetData.fromMap(Map<String, dynamic>.from(m)))
        .toList();

    return ReportModel(
      id: id,
      no: (data['no'] ?? id).toString(),
      title: (data['title'] ?? '').toString(),
      division: (data['division'] ?? 'Apotek').toString(),
      reportTypeId: (data['reportTypeId'] ?? 'apotek_pemakaian_obat')
          .toString(),
      reportTypeName: (data['reportTypeName'] ?? 'Pemakaian Obat').toString(),
      authorEmail: (data['authorEmail'] ?? '').toString(),
      authorUid: data['authorUid']?.toString(),
      authorName: (data['authorName'] ?? '').toString(),
      fileName: (data['fileName'] ?? 'laporan.xlsx').toString(),
      fileUrl: data['fileUrl']?.toString(),
      storagePath: data['storagePath']?.toString(),
      reportMonth:
          (data['reportMonth'] as num?)?.toInt() ?? DateTime.now().month,
      reportYear: (data['reportYear'] as num?)?.toInt() ?? DateTime.now().year,
      status: (data['status'] ?? 'Belum Ditinjau').toString(),
      updateCount: (data['updateCount'] as num?)?.toInt() ?? 0,
      createdAt: _parseDate(data['createdAt']) ?? DateTime.now(),
      updatedAt: _parseDate(data['updatedAt']),
      confirmedAt: _parseDate(data['confirmedAt']),
      confirmedBy: data['confirmedBy']?.toString(),
      confirmedNote: data['confirmedNote']?.toString(),
      approvedAt: _parseDate(data['approvedAt']),
      approvedBy: data['approvedBy']?.toString(),
      approvedNote: data['approvedNote']?.toString(),
      approvedSignatureUrl: data['approvedSignatureUrl']?.toString(),
      rejectedAt: _parseDate(data['rejectedAt']),
      rejectedBy: data['rejectedBy']?.toString(),
      rejectionNote: data['rejectionNote']?.toString(),
      parsedSheets: sheets,
      extractedMetrics: metrics,
    );
  }
}
