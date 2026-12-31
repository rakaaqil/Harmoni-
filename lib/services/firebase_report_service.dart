/// Layanan Firebase Firestore untuk operasi CRUD laporan, agregasi chart otomatis,
/// dan penyimpanan tanda tangan Kepala Rumah Sakit.

import 'dart:convert';
import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:extension_google_sign_in_as_googleapis_auth/extension_google_sign_in_as_googleapis_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:googleapis/drive/v3.dart' as drive;

import '../models/report_model.dart';

/// Layanan Firebase Firestore untuk laporan, agregasi chart, dan tanda tangan Kepala RS.
class FirebaseReportService {
  FirebaseReportService._();
  static final FirebaseReportService instance = FirebaseReportService._();

  static const String reportsCollection = 'reports';
  static const String aggregatesCollection = 'chart_aggregates';
  static const String usersCollection = 'users';
  static const String settingsCollection = 'app_settings';
  static const String _driveScope =
      'https://www.googleapis.com/auth/drive.file';
  static const String _driveFolderName = 'Harmoni Reports';
  static const String _driveMimeType =
      'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet';
  static const String _driveServerClientId = String.fromEnvironment(
    'GOOGLE_DRIVE_SERVER_CLIENT_ID',
    defaultValue: '1082925509312-v7as266ndg7lmqdlpsl5l7o6bdccu4jc.apps.googleusercontent.com',
  );
  static Future<void>? _driveInitialization;

  String newReportId() =>
      FirebaseFirestore.instance.collection(reportsCollection).doc().id;

  /// Mengunggah atau memperbarui dokumen laporan ke Firestore `reports`.
  Future<ReportModel> saveReport(ReportModel report) async {
    final db = FirebaseFirestore.instance;
    var saved = report;
    String? previousStoragePath;
    if (report.localFileBytes != null) {
      final api = await _driveApi(promptForAccount: true);
      final folderId = await _findOrCreateDriveFolder(api);
      final version = report.updateCount + 1;
      previousStoragePath = report.storagePath;
      final uploaded = await api.files.create(
        drive.File(
          name: '${report.id}_v${version}_${report.fileName}',
          mimeType: _driveMimeType,
          parents: [folderId],
          appProperties: {'harmoniReportId': report.id},
        ),
        uploadMedia: drive.Media(
          Stream<List<int>>.value(report.localFileBytes!),
          report.localFileBytes!.length,
          contentType: _driveMimeType,
        ),
        $fields: 'id',
      );
      final fileId = uploaded.id;
      if (fileId == null || fileId.isEmpty) {
        throw StateError('Google Drive tidak mengembalikan ID file.');
      }
      await _shareReportWithAppUsers(api, fileId, report.authorEmail);
      saved = report.copyWith(
        storagePath: fileId,
        fileUrl: 'https://drive.google.com/file/d/$fileId/view',
      );
    }
    try {
      await db
          .collection(reportsCollection)
          .doc(saved.id)
          .set(
            Map<String, dynamic>.from(saved.toFirestore())
              ..removeWhere((_, value) => value == null),
            SetOptions(merge: true),
          );
    } catch (_) {
      if (report.localFileBytes != null && saved.storagePath != null) {
        try {
          final api = await _driveApi(promptForAccount: false);
          await api.files.delete(saved.storagePath!);
        } catch (_) {
          // Keep the original Firestore error as the operation result.
        }
      }
      rethrow;
    }
    if (previousStoragePath != null &&
        previousStoragePath != saved.storagePath) {
      try {
        final api = await _driveApi(promptForAccount: false);
        await api.files.delete(previousStoragePath);
      } catch (_) {
        // The report update already succeeded; an old file can be cleaned up later.
      }
    }
    return saved.copyWith(clearLocalFileBytes: true);
  }

  /// Drive menyimpan file di akun Google yang sedang mengunggah. Berikan izin
  /// baca kepada akun yang terdaftar di aplikasi agar laporan bisa dibuka dari
  /// akun staf atau pimpinan yang berbeda. File tidak dibuat untuk akses publik.
  Future<void> _shareReportWithAppUsers(
    drive.DriveApi api,
    String fileId,
    String uploaderEmail,
  ) async {
    final users = await FirebaseFirestore.instance
        .collection(usersCollection)
        .get();
    final emails = users.docs
        .map((doc) => (doc.data()['email'] ?? '').toString().trim())
        .where((email) => email.contains('@'))
        .where((email) => email.toLowerCase() != uploaderEmail.toLowerCase())
        .toSet();

    for (final email in emails) {
      await api.permissions.create(
        drive.Permission(type: 'user', role: 'reader', emailAddress: email),
        fileId,
        sendNotificationEmail: false,
      );
    }
  }

  Future<Uint8List?> downloadReportFile(ReportModel report) async {
    if (report.storagePath == null || report.storagePath!.isEmpty) return null;
    final api = await _driveApi(promptForAccount: true);
    final response = await api.files.get(
      report.storagePath!,
      downloadOptions: drive.DownloadOptions.fullMedia,
    );
    if (response is! drive.Media) return null;
    final bytes = <int>[];
    await for (final chunk in response.stream) {
      bytes.addAll(chunk);
      if (bytes.length > 20 * 1024 * 1024) {
        throw StateError('Ukuran file laporan melebihi batas 20 MB.');
      }
    }
    return Uint8List.fromList(bytes);
  }

  Future<drive.DriveApi> _driveApi({required bool promptForAccount}) async {
    final signIn = GoogleSignIn.instance;
    _driveInitialization ??= signIn
        .initialize(
          serverClientId: _driveServerClientId.isEmpty
              ? null
              : _driveServerClientId,
        )
        .catchError((Object error) {
          // A hot restart can leave the plugin initialized in its native layer.
          if (error is StateError &&
              error.message.toString().contains(
                'init() has already been called',
              )) {
            return;
          }
          _driveInitialization = null;
          throw error;
        });
    await _driveInitialization;

    var account = await signIn.attemptLightweightAuthentication();
    if (account == null && promptForAccount) {
      account = await signIn.authenticate(scopeHint: const [_driveScope]);
    }
    if (account == null) {
      throw StateError(
        'Hubungkan akun Google Drive terlebih dahulu untuk mengakses file laporan.',
      );
    }

    final authorization =
        await account.authorizationClient.authorizationForScopes(const [
          _driveScope,
        ]) ??
        (promptForAccount
            ? await account.authorizationClient.authorizeScopes(const [
                _driveScope,
              ])
            : null);
    if (authorization == null) {
      throw StateError(
        'Izin Google Drive tidak tersedia. Buka kembali laporan dan izinkan akses Drive.',
      );
    }
    return drive.DriveApi(
      authorization.authClient(scopes: const [_driveScope]),
    );
  }

  Future<String> _findOrCreateDriveFolder(drive.DriveApi api) async {
    final existing = await api.files.list(
      q: "name = '$_driveFolderName' and mimeType = 'application/vnd.google-apps.folder' and trashed = false",
      spaces: 'drive',
      $fields: 'files(id,name)',
      pageSize: 100,
    );
    final folderIds = existing.files
        ?.where((file) => file.name == _driveFolderName)
        .map((file) => file.id)
        .whereType<String>()
        .toList();
    final folderId = folderIds == null || folderIds.isEmpty
        ? null
        : folderIds.first;
    if (folderId != null) return folderId;

    final folder = await api.files.create(
      drive.File(
        name: _driveFolderName,
        mimeType: 'application/vnd.google-apps.folder',
      ),
      $fields: 'id',
    );
    final createdId = folder.id;
    if (createdId == null || createdId.isEmpty) {
      throw StateError('Google Drive gagal membuat folder laporan.');
    }
    return createdId;
  }

  /// Mengambil seluruh laporan dari Firestore `reports` secara urut terbaru.
  Future<List<ReportModel>> fetchReports() async {
    final snap = await FirebaseFirestore.instance
        .collection(reportsCollection)
        .orderBy('createdAt', descending: true)
        .get();
    return snap.docs
        .map((doc) => ReportModel.fromFirestore(doc.id, doc.data()))
        .toList();
  }

  /// Stream real-time seluruh laporan dari Firestore.
  Stream<List<ReportModel>> watchReports({String? division}) {
    Query<Map<String, dynamic>> query = FirebaseFirestore.instance.collection(
      reportsCollection,
    );
    if (division != null && division.isNotEmpty) {
      query = query.where('division', isEqualTo: division);
    }
    return query
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map(
          (snap) => snap.docs
              .map((doc) => ReportModel.fromFirestore(doc.id, doc.data()))
              .toList(),
        );
  }

  /// Menambahkan metrik laporan yang berstatus Diterima ke koleksi `chart_aggregates`.
  /// Jika ada 2 laporan pada bulan yang sama, nilai metrik otomatis dijumlahkan.
  Future<void> aggregateApprovedReport(ReportModel report) async {
    final db = FirebaseFirestore.instance;
    if (report.extractedMetrics.isEmpty) return;

    final docId =
        '${report.division}_${report.reportTypeId}_${report.reportYear}_${report.reportMonth.toString().padLeft(2, '0')}';
    final docRef = db.collection(aggregatesCollection).doc(docId);

    await db.runTransaction((tx) async {
      final snap = await tx.get(docRef);
      final existing = snap.data() ?? <String, dynamic>{};
      final existingMetrics = Map<String, dynamic>.from(
        (existing['metrics'] as Map?) ?? const {},
      );

      for (final entry in report.extractedMetrics.entries) {
        final prev =
            double.tryParse((existingMetrics[entry.key] ?? 0).toString()) ?? 0;
        existingMetrics[entry.key] = prev + entry.value;
      }

      final sourceIds = List<String>.from(
        (existing['sourceReportIds'] as List?) ?? const [],
      );
      if (!sourceIds.contains(report.id)) {
        sourceIds.add(report.id);
      }

      tx.set(docRef, {
        'division': report.division,
        'reportTypeId': report.reportTypeId,
        'reportTypeName': report.reportTypeName,
        'year': report.reportYear,
        'month': report.reportMonth,
        'periodKey': report.periodKey,
        'metrics': existingMetrics,
        'sourceReportIds': sourceIds,
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
    });
  }

  /// Mengambil atau memperbarui tanda tangan Kepala RS di dokumen `users`.
  Future<void> updateKepalaRsSignature({
    required Uint8List signatureBytes,
    required String kepalaRsName,
  }) async {
    await FirebaseFirestore.instance
        .collection(settingsCollection)
        .doc('kepala_rs')
        .set({
          'signatureBase64': base64Encode(signatureBytes),
          'kepalaRsName': kepalaRsName,
          'signatureUpdatedAt': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true));
  }

  /// Mengambil tanda tangan Kepala RS aktif (jika tersimpan di Firestore).
  Future<String?> fetchKepalaRsSignatureBase64() async {
    final snap = await FirebaseFirestore.instance
        .collection(settingsCollection)
        .doc('kepala_rs')
        .get();
    return snap.data()?['signatureBase64']?.toString();
  }

  Future<String?> fetchKepalaRsName() async {
    final snap = await FirebaseFirestore.instance
        .collection(settingsCollection)
        .doc('kepala_rs')
        .get();
    final name = snap.data()?['kepalaRsName']?.toString().trim();
    return name == null || name.isEmpty ? null : name;
  }
}
