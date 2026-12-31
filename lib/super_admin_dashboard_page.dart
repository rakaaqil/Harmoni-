/// Halaman Dashboard Super Admin (IMP-05 / IMP-16 / IMP-17 / IMP-18).
/// Mengelola data pengguna (tambah, ubah, aktif/nonaktif) dan tanda tangan Kepala RS.

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';

import 'constants/app_colors.dart';
import 'constants/user_options.dart';
import 'data/report_store.dart';
import 'login_page.dart';
import 'widgets/admin/admin_action_bar.dart';
import 'widgets/admin/admin_filter_sheet.dart';
import 'widgets/admin/admin_search_bar.dart';
import 'widgets/admin/user_form_sheet.dart';
import 'widgets/admin/user_table.dart';
import 'utils/app_error_message.dart';

class SuperAdminDashboardPage extends StatefulWidget {
  /// Optional seam for tests; defaults to live Firestore query.
  final Stream<List<Map<String, dynamic>>>? Function()? usersStream;
  const SuperAdminDashboardPage({super.key, this.usersStream});

  @override
  State<SuperAdminDashboardPage> createState() => _SuperAdminDashboardPageState();
}

class _SuperAdminDashboardPageState extends State<SuperAdminDashboardPage> {
  final _search = TextEditingController();
  String? _filterRole;
  String? _filterDivision;
  String? _filterStatus;
  String? _selectedEmail;
  Map<String, dynamic>? _selectedUser;
  int _page = 0;

  late final Stream<List<Map<String, dynamic>>>? _usersStream;

  final List<Map<String, dynamic>> _localUsers = [];

  /// In-memory overrides applied when a user is edited or added in this session.
  final Map<String, Map<String, dynamic>> _sessionEdits = {};
  final List<Map<String, dynamic>> _sessionAdded = [];

  /// Latest unfiltered snapshot, used to resolve the selected user.
  List<Map<String, dynamic>> _allUsers = const [];

  /// Page count of the currently filtered list.
  int _pageCount = 1;

  @override
  void initState() {
    super.initState();
    if (widget.usersStream == null) {
      _usersStream = _defaultUsersStream();
    } else {
      _usersStream = widget.usersStream!();
    }
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bgGray,
      body: SafeArea(
        child: Column(
          children: [
            _header(),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
              child: AdminSearchBar(
                controller: _search,
                onChanged: (_) => setState(() => _page = 0),
                onFilter: _openFilter,
                filterActive:
                    _filterRole != null ||
                    _filterDivision != null ||
                    _filterStatus != null,
              ),
            ),
            Expanded(
              child: StreamBuilder<List<Map<String, dynamic>>>(
                stream: _usersStream,
                builder: (context, snapshot) {
                  if (snapshot.hasError) {
                    return Center(
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: Text(
                          appErrorMessage(snapshot.error!),
                          textAlign: TextAlign.center,
                        ),
                      ),
                    );
                  }
                  if (widget.usersStream != null) {
                    if (!snapshot.hasData) {
                      return const Center(child: CircularProgressIndicator());
                    }
                    _allUsers = _mergeUsers(
                      baseUsers: snapshot.data!,
                      remoteUsers: const [],
                    );
                  } else {
                    _allUsers = _mergeUsers(
                      baseUsers: _localUsers,
                      remoteUsers: snapshot.data ?? const [],
                    );
                  }
                  final users = _applyFilters(_allUsers);
                  _pageCount = UserTable.pageCountFor(users.length);
                  final page = _page.clamp(0, _pageCount - 1);
                  return SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(16, 18, 16, 8),
                    child: UserTable(
                      users: users,
                      page: page,
                      selectedEmail: _selectedEmail,
                      onSelect: _onRowTap,
                      onPrev: () => _goToPage(page - 1),
                      onNext: () => _goToPage(page + 1),
                    ),
                  );
                },
              ),
            ),
            AdminActionBar(onEdit: _onEditPressed, onAdd: _addUser),
          ],
        ),
      ),
    );
  }

  Stream<List<Map<String, dynamic>>> _defaultUsersStream() {
    return FirebaseFirestore.instance
        .collection('users')
        .snapshots()
        .map(
          (snap) => snap.docs
              .map((d) => <String, dynamic>{'id': d.id, ...d.data()})
              .toList(),
        );
  }

  List<Map<String, dynamic>> _mergeUsers({
    required List<Map<String, dynamic>> baseUsers,
    required List<Map<String, dynamic>> remoteUsers,
  }) {
    final merged = <Map<String, dynamic>>[
      for (final u in baseUsers) Map<String, dynamic>.from(u),
    ];

    for (final remote in remoteUsers) {
      final remoteEmail = extractUserEmail(remote).toLowerCase();
      final remoteId = remote['id']?.toString();
      final index = merged.indexWhere((item) {
        final itemEmail = extractUserEmail(item).toLowerCase();
        final itemId = item['id']?.toString();
        return (remoteEmail.isNotEmpty && itemEmail == remoteEmail) ||
            (remoteId != null && remoteId.isNotEmpty && itemId == remoteId);
      });
      if (index >= 0) {
        merged[index] = {...merged[index], ...remote};
      } else {
        merged.add(Map<String, dynamic>.from(remote));
      }
    }

    for (var i = 0; i < merged.length; i++) {
      final item = merged[i];
      final keyById = item['id']?.toString();
      final keyByEmail = extractUserEmail(item).toLowerCase();
      final edit =
          (keyById != null ? _sessionEdits[keyById] : null) ??
          (keyByEmail.isNotEmpty ? _sessionEdits[keyByEmail] : null);
      if (edit != null) {
        merged[i] = {...item, ...edit};
      }
    }

    for (final added in _sessionAdded) {
      final addedEmail = extractUserEmail(added).toLowerCase();
      final exists = merged.any(
        (u) => extractUserEmail(u).toLowerCase() == addedEmail,
      );
      if (!exists) {
        merged.add(Map<String, dynamic>.from(added));
      }
    }

    return merged;
  }

  List<Map<String, dynamic>> _applyFilters(List<Map<String, dynamic>> all) {
    final query = _search.text.trim().toLowerCase();
    return all.where((data) {
      final email = extractUserEmail(data);
      final name = extractUserName(data);
      final role = extractUserRole(data);
      final division = extractUserDivision(data) ?? '';
      if (query.isNotEmpty &&
          !email.toLowerCase().contains(query) &&
          !name.toLowerCase().contains(query)) {
        return false;
      }
      if (_filterRole != null && role != _filterRole) {
        return false;
      }
      if (_filterDivision != null && division != _filterDivision) {
        return false;
      }
      if (_filterStatus != null &&
          normalizeStatus(data['status']) != _filterStatus) {
        return false;
      }
      return true;
    }).toList();
  }

  void _goToPage(int page) {
    if (page < 0 || page >= _pageCount) return;
    setState(() => _page = page);
  }

  void _onRowTap(Map<String, dynamic> data) {
    final email = extractUserEmail(data);
    setState(() {
      _selectedEmail = email;
      _selectedUser = data;
    });
    _editUser(data);
  }

  void _openFilter() => showAdminFilterSheet(
    context: context,
    role: _filterRole,
    division: _filterDivision,
    status: _filterStatus,
    onChanged: (role, division, status) => setState(() {
      _filterRole = role;
      _filterDivision = division;
      _filterStatus = status;
      _page = 0;
    }),
  );

  Future<void> _logout() async {
    await FirebaseAuth.instance.signOut();
    ReportStore.instance.reset();
    if (!mounted) return;
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (_) => const LoginPage()),
      (_) => false,
    );
  }

  Widget _header() => Container(
    width: double.infinity,
    height: 66,
    color: Colors.white,
    child: Stack(
      alignment: Alignment.center,
      children: [
        Positioned(
          left: 30,
          child: InkResponse(
            key: const ValueKey('admin-logout'),
            onTap: _logout,
            radius: 22,
            child: Container(
              width: 41,
              height: 41,
              decoration: const BoxDecoration(
                color: Color(0xFFD9D9D9),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.logout_rounded,
                size: 22,
                color: AppColors.logoutRed,
              ),
            ),
          ),
        ),
        const Text(
          'Data Pengguna',
          style: TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.w800,
            height: 1,
            letterSpacing: -0.4,
            color: Colors.black,
          ),
        ),
      ],
    ),
  );

  void _onEditPressed() {
    final email = _selectedEmail;
    Map<String, dynamic>? selected = _selectedUser;
    if (email != null && email.isNotEmpty) {
      for (final u in _allUsers) {
        if (extractUserEmail(u) == email) {
          selected = u;
          break;
        }
      }
    }
    if (selected == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Pilih pengguna di tabel terlebih dahulu'),
        ),
      );
      return;
    }
    _editUser(selected);
  }

  void _addUser() {
    showUserFormSheet(
      context: context,
      title: 'Tambah Pengguna',
      isEdit: false,
      onSave: (name, email, role, division, status, [password]) async {
        if (password == null || password.isEmpty) {
          throw StateError('Password awal wajib diisi.');
        }
        final payload = <String, dynamic>{
          'name': name,
          'email': email,
          'role': role,
          'division': division,
          'status': 'aktif',
        };

        final app = await Firebase.initializeApp(
          name: 'admin_create_${DateTime.now().millisecondsSinceEpoch}',
          options: Firebase.app().options,
        );
        late final String createdUid;
        User? createdUser;
        try {
          final cred = await FirebaseAuth.instanceFor(app: app)
              .createUserWithEmailAndPassword(email: email, password: password);
          createdUser = cred.user;
          final uid = cred.user?.uid;
          if (uid == null || uid.isEmpty) {
            throw StateError('Firebase tidak mengembalikan UID pengguna.');
          }
          createdUid = uid;
          await FirebaseFirestore.instance
              .collection('users')
              .doc(createdUid)
              .set(payload);
        } catch (_) {
          try {
            await createdUser?.delete();
          } catch (_) {
            // Preserve the original user creation or profile write error.
          }
          rethrow;
        } finally {
          await app.delete();
        }
        if (mounted) {
          setState(() {
            _localUsers.add({'id': createdUid, ...payload});
            _sessionAdded.add({'id': createdUid, ...payload});
          });
        }
      },
    );
  }

  void _editUser(Map<String, dynamic> data) {
    final initialName = extractUserName(data);
    final initialEmail = extractUserEmail(data);
    final initialRole = extractUserRole(data);
    final initialDivision = extractUserDivision(data);
    final initialStatus = normalizeStatus(data['status']);

    showUserFormSheet(
      context: context,
      title: 'Edit Pengguna',
      isEdit: true,
      initialName: initialName,
      initialEmail: initialEmail,
      initialRole: initialRole,
      initialDivision: initialDivision,
      initialStatus: initialStatus,
      onSave: (name, email, role, division, status, [password]) async {
        if (email.trim().toLowerCase() != initialEmail.trim().toLowerCase()) {
          throw StateError('Email akun tidak dapat diubah dari formulir ini.');
        }
        final payload = <String, dynamic>{
          'name': name,
          'email': email,
          'role': role,
          'division': division,
          'status': status,
        };
        final docId = data['id'] as String?;
        if (docId == null || docId.isEmpty) {
          throw StateError('UID pengguna tidak ditemukan.');
        }
        await FirebaseFirestore.instance
            .collection('users')
            .doc(docId)
            .set(payload, SetOptions(merge: true));
        if (mounted) {
          setState(() {
            _sessionEdits[docId] = {'id': docId, ...data, ...payload};
            final idx = _localUsers.indexWhere((u) => u['id'] == docId);
            if (idx >= 0) _localUsers[idx] = {'id': docId, ...data, ...payload};
            _selectedEmail = email;
            _selectedUser = {'id': docId, ...data, ...payload};
          });
        }
      },
      onSendPasswordReset: (email) async {
        await FirebaseAuth.instance.sendPasswordResetEmail(email: email);
      },
    );
  }
}
