/// Parser murni Dart untuk membaca file .xlsx (ZIP + XML) tanpa dependensi eksternal.
/// Mengekstrak jenis chart, bulan/tahun pelaporan, tabel pratinjau, dan metrik chart.

import 'dart:convert';
import 'dart:io' show ZLibDecoder;
import 'dart:typed_data';

import '../constants/division_charts.dart';
import '../models/report_model.dart';

class ParsedExcelReport {
  final String? detectedChartId;
  final int reportMonth;
  final int reportYear;
  final List<ParsedSheetData> sheets;
  final Map<String, double> metrics;

  const ParsedExcelReport({
    this.detectedChartId,
    required this.reportMonth,
    required this.reportYear,
    required this.sheets,
    required this.metrics,
  });
}

/// Parser murni Dart untuk membaca file `.xlsx` (ZIP + XML) tanpa dependensi eksternal.
class ExcelReportParser {
  ExcelReportParser._();

  static const Map<String, int> _monthNames = {
    'januari': 1,
    'jan': 1,
    'februari': 2,
    'feb': 2,
    'maret': 3,
    'mar': 3,
    'april': 4,
    'apr': 4,
    'mei': 5,
    'may': 5,
    'juni': 6,
    'jun': 6,
    'juli': 7,
    'jul': 7,
    'agustus': 8,
    'agu': 8,
    'aug': 8,
    'september': 9,
    'sep': 9,
    'oktober': 10,
    'okt': 10,
    'oct': 10,
    'november': 11,
    'nov': 11,
    'desember': 12,
    'des': 12,
    'dec': 12,
  };

  static ParsedExcelReport parse(
    Uint8List bytes, {
    String? fallbackChartId,
    int? fallbackMonth,
    int? fallbackYear,
  }) {
    final entries = _extractZipEntries(bytes);
    final sharedStrings = _parseSharedStrings(entries['xl/sharedStrings.xml']);
    final sheetNames = _parseSheetNames(entries['xl/workbook.xml']);

    final parsedSheets = <ParsedSheetData>[];
    for (var i = 0; i < sheetNames.length; i++) {
      final path = 'xl/worksheets/sheet${i + 1}.xml';
      final sheetBytes = entries[path];
      if (sheetBytes == null) continue;
      final rows = _parseWorksheetRows(sheetBytes, sharedStrings);
      if (rows.isNotEmpty) {
        parsedSheets.add(ParsedSheetData(sheetName: sheetNames[i], rows: rows));
      }
    }

    String? detectedChartId = fallbackChartId;
    var month = fallbackMonth ?? DateTime.now().month;
    var year = fallbackYear ?? DateTime.now().year;
    final metrics = <String, double>{};

    if (parsedSheets.isNotEmpty) {
      final firstRows = parsedSheets.first.rows;
      for (final row in firstRows) {
        if (row.isEmpty) continue;
        final key = row[0].trim().toUpperCase();
        if (key == 'JENIS_CHART_ID' && row.length > 1 && row[1].trim().isNotEmpty) {
          detectedChartId = row[1].trim();
        }
        if (key.contains('BULAN')) {
          for (var c = 0; c < row.length; c++) {
            final cell = row[c].trim();
            final parsedM = _tryParseMonth(cell);
            if (parsedM != null) month = parsedM;
            if (cell.toUpperCase() == 'TAHUN' && c + 1 < row.length) {
              final y = int.tryParse(row[c + 1].trim());
              if (y != null && y >= 2000 && y <= 2100) year = y;
            }
          }
        }
        if (key.startsWith('TAHUN')) {
          final match = RegExp(r'(20\d{2})').firstMatch(row.join(' '));
          if (match != null) {
            year = int.tryParse(match.group(1)!) ?? year;
          }
        }
      }

      // Ekstrak metrik dari tabel data (mencari header NO / KATEGORI / JUMLAH)
      _extractMetricsFromRows(firstRows, metrics);
    }

    if (detectedChartId != null && metrics.isEmpty) {
      final def = DivisionCharts.byId(detectedChartId);
      if (def != null) {
        for (final s in def.defaultSeries) {
          metrics[s] = 0;
        }
      }
    }

    return ParsedExcelReport(
      detectedChartId: detectedChartId,
      reportMonth: month,
      reportYear: year,
      sheets: parsedSheets,
      metrics: metrics,
    );
  }

  static void _extractMetricsFromRows(
    List<List<String>> rows,
    Map<String, double> out,
  ) {
    int headerRowIdx = -1;
    int labelCol = 1;
    int valueCol = 2;

    for (var r = 0; r < rows.length; r++) {
      final upper = rows[r].map((e) => e.trim().toUpperCase()).toList();
      if (upper.any((c) => c.contains('KATEGORI') || c == 'DIAGNOSA' || c == 'DX' || c.contains('JENIS PEMBAYARAN'))) {
        headerRowIdx = r;
        for (var c = 0; c < upper.length; c++) {
          if (upper[c].contains('KATEGORI') || upper[c] == 'DIAGNOSA' || upper[c] == 'DX' || upper[c].contains('JENIS PEMBAYARAN')) {
            labelCol = c;
          } else if (upper[c] == 'JUMLAH' || upper[c] == 'TOTAL' || upper[c] == 'NILAI') {
            valueCol = c;
          }
        }
        break;
      }
    }

    if (headerRowIdx == -1) return;

    for (var r = headerRowIdx + 1; r < rows.length; r++) {
      final row = rows[r];
      if (row.length <= labelCol) continue;
      final label = row[labelCol].trim();
      if (label.isEmpty) continue;
      final upperLabel = label.toUpperCase();
      if (upperLabel == 'TOTAL' || upperLabel == 'JUMLAH') continue;

      double val = 0;
      if (valueCol < row.length) {
        val = double.tryParse(row[valueCol].trim().replaceAll(',', '.')) ?? 0;
      } else {
        // Jika format multi-kolom (contoh: LK + PR), jumlahkan semua angka di baris
        for (var c = labelCol + 1; c < row.length; c++) {
          val += double.tryParse(row[c].trim().replaceAll(',', '.')) ?? 0;
        }
      }
      out[label] = (out[label] ?? 0) + val;
    }
  }

  static int? _tryParseMonth(String raw) {
    final clean = raw.replaceAll(':', '').trim().toLowerCase();
    final numVal = int.tryParse(clean);
    if (numVal != null && numVal >= 1 && numVal <= 12) return numVal;
    for (final entry in _monthNames.entries) {
      if (clean.contains(entry.key)) return entry.value;
    }
    return null;
  }

  static Map<String, Uint8List> _extractZipEntries(Uint8List bytes) {
    final result = <String, Uint8List>{};
    var offset = 0;
    final bd = ByteData.sublistView(bytes);

    while (offset + 30 <= bytes.length) {
      final sig = bd.getUint32(offset, Endian.little);
      if (sig != 0x04034B50) break; // Local file header signature

      final method = bd.getUint16(offset + 8, Endian.little);
      var compSize = bd.getUint32(offset + 18, Endian.little);
      final nameLen = bd.getUint16(offset + 26, Endian.little);
      final extraLen = bd.getUint16(offset + 28, Endian.little);

      final nameStart = offset + 30;
      final nameEnd = nameStart + nameLen;
      if (nameEnd > bytes.length) break;
      final name = utf8.decode(bytes.sublist(nameStart, nameEnd), allowMalformed: true);
      final dataStart = nameEnd + extraLen;

      if (compSize == 0 && (bd.getUint16(offset + 6, Endian.little) & 0x08) != 0) {
        // Fallback jika memakai data descriptor
        var scan = dataStart;
        while (scan + 4 <= bytes.length) {
          if (bd.getUint32(scan, Endian.little) == 0x04034B50 ||
              bd.getUint32(scan, Endian.little) == 0x02014B50) {
            break;
          }
          scan++;
        }
        compSize = scan - dataStart;
      }

      final dataEnd = dataStart + compSize;
      if (dataEnd > bytes.length) break;

      final compressed = bytes.sublist(dataStart, dataEnd);
      if (method == 0) {
        result[name] = compressed;
      } else if (method == 8) {
        try {
          final decoded = ZLibDecoder(raw: true).convert(compressed);
          result[name] = Uint8List.fromList(decoded);
        } catch (_) {}
      }
      offset = dataEnd;
    }
    return result;
  }

  static List<String> _parseSharedStrings(Uint8List? xmlBytes) {
    if (xmlBytes == null) return const [];
    final xml = utf8.decode(xmlBytes, allowMalformed: true);
    final siRegex = RegExp(r'<si[^>]*>(.*?)</si>', dotAll: true);
    final tRegex = RegExp(r'<t[^>]*>(.*?)</t>', dotAll: true);
    final list = <String>[];
    for (final si in siRegex.allMatches(xml)) {
      final buf = StringBuffer();
      for (final t in tRegex.allMatches(si.group(1) ?? '')) {
        buf.write(_unescapeXml(t.group(1) ?? ''));
      }
      list.add(buf.toString());
    }
    return list;
  }

  static List<String> _parseSheetNames(Uint8List? xmlBytes) {
    if (xmlBytes == null) return const ['Sheet1'];
    final xml = utf8.decode(xmlBytes, allowMalformed: true);
    final sheetRegex = RegExp(r'<sheet[^>]*name="([^"]+)"');
    final names = sheetRegex
        .allMatches(xml)
        .map((m) => _unescapeXml(m.group(1) ?? 'Sheet'))
        .toList();
    return names.isEmpty ? const ['Sheet1'] : names;
  }

  static List<List<String>> _parseWorksheetRows(
    Uint8List xmlBytes,
    List<String> sharedStrings,
  ) {
    final xml = utf8.decode(xmlBytes, allowMalformed: true);
    final rowRegex = RegExp(r'<row[^>]*>(.*?)</row>', dotAll: true);
    final cellRegex = RegExp(
      r'<c\s+([^>]*?)(?:>(.*?)</c>|/>)',
      dotAll: true,
    );
    final refAttrRegex = RegExp(r'r="([A-Z]+)\d+"');
    final typeAttrRegex = RegExp(r't="([^"]+)"');
    final vRegex = RegExp(r'<v[^>]*>(.*?)</v>', dotAll: true);
    final isRegex = RegExp(r'<t[^>]*>(.*?)</t>', dotAll: true);

    final rows = <List<String>>[];
    for (final rowMatch in rowRegex.allMatches(xml)) {
      final rowContent = rowMatch.group(1) ?? '';
      final cellsByCol = <int, String>{};
      var maxCol = -1;

      for (final cellMatch in cellRegex.allMatches(rowContent)) {
        final attrs = cellMatch.group(1) ?? '';
        final body = cellMatch.group(2) ?? '';
        final refMatch = refAttrRegex.firstMatch(attrs);
        final colIdx = refMatch != null ? _colLetterToIndex(refMatch.group(1)!) : (maxCol + 1);
        if (colIdx > maxCol) maxCol = colIdx;

        final type = typeAttrRegex.firstMatch(attrs)?.group(1);
        var value = '';
        if (type == 'inlineStr') {
          value = isRegex
              .allMatches(body)
              .map((m) => _unescapeXml(m.group(1) ?? ''))
              .join();
        } else {
          final vText = vRegex.firstMatch(body)?.group(1);
          if (vText != null) {
            if (type == 's') {
              final idx = int.tryParse(vText.trim());
              if (idx != null && idx >= 0 && idx < sharedStrings.length) {
                value = sharedStrings[idx];
              }
            } else {
              value = _unescapeXml(vText);
            }
          }
        }
        cellsByCol[colIdx] = value;
      }

      if (maxCol >= 0) {
        final rowList = List<String>.generate(
          maxCol + 1,
          (i) => cellsByCol[i] ?? '',
        );
        if (rowList.any((c) => c.trim().isNotEmpty)) {
          rows.add(rowList);
        }
      }
    }
    return rows;
  }

  static int _colLetterToIndex(String col) {
    var result = 0;
    for (var i = 0; i < col.length; i++) {
      result = result * 26 + (col.codeUnitAt(i) - 64);
    }
    return result - 1;
  }

  static String _unescapeXml(String input) {
    return input
        .replaceAll('&amp;', '&')
        .replaceAll('&lt;', '<')
        .replaceAll('&gt;', '>')
        .replaceAll('&quot;', '"')
        .replaceAll('&apos;', "'");
  }
}
