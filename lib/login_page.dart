/// Halaman Login Page (IMP-01 / IMP-20).
/// Menangani autentikasi Firebase Auth dan pengalihan dashboard sesuai role.

import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import 'super_admin_dashboard_page.dart';
import 'constants/user_options.dart';
import 'kepala_divisi_dashboard_page.dart';
import 'kepala_rs_dashboard_page.dart';
import 'models/user_profile.dart';
import 'staff_dashboard_page.dart';

const _ink = Color(0xFF000000);
const _teal = Color(0xFF12B5AE);
const _inputBg = Color(0xFFD9D9D9);
const _placeholderGray = Color(0xFF6B6B6B);

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final _usernameController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _isLoading = false;
  String? _errorMessage;

  @override
  void dispose() {
    _usernameController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _handleLogin() async {
    final email = _usernameController.text.trim();
    final password = _passwordController.text.trim();

    if (email.isEmpty || password.isEmpty) {
      setState(() => _errorMessage = 'Email dan kata sandi harus diisi');
      return;
    }

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      String authEmail = email;
      if (!email.contains('@')) {
        setState(() {
          _isLoading = false;
          _errorMessage = 'Masukkan alamat email yang terdaftar';
        });
        return;
      }

      final credential = await FirebaseAuth.instance.signInWithEmailAndPassword(
        email: authEmail,
        password: password,
      );

      final data = await _fetchProfileData(credential.user, authEmail);

      if (data == null) {
        await FirebaseAuth.instance.signOut();
        if (!mounted) return;
        setState(() {
          _isLoading = false;
          _errorMessage =
              'Profil pengguna belum terdaftar. Hubungi administrator.';
        });
        return;
      }

      if (normalizeStatus(data['status']) == 'nonaktif') {
        await FirebaseAuth.instance.signOut();
        if (!mounted) return;
        setState(() {
          _isLoading = false;
          _errorMessage = 'Akun pengguna dinonaktifkan';
        });
        return;
      }

      final profile = _buildProfile(
        data: data,
        user: credential.user,
        inputEmail: authEmail,
      );

      if (!mounted) return;

      final Widget destination;
      if (profile.isSuperAdmin) {
        destination = const SuperAdminDashboardPage();
      } else if (profile.role == 'kepala_rs') {
        destination = KepalaRsDashboardPage(profile: profile);
      } else if (profile.role == 'kepala_divisi') {
        destination = KepalaDivisiDashboardPage(profile: profile);
      } else {
        destination = StaffDashboardPage(profile: profile);
      }

      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (context) => destination),
      );
    } on FirebaseAuthException catch (e) {
      if (!mounted) return;
      final message = switch (e.code) {
        'wrong-password' => 'Kata sandi salah',
        'user-not-found' => 'Pengguna tidak ditemukan',
        'invalid-email' => 'Format email tidak valid',
        'invalid-credential' => 'Email atau kata sandi salah',
        'user-disabled' => 'Akun pengguna dinonaktifkan',
        'too-many-requests' => 'Terlalu banyak percobaan, coba lagi nanti',
        'network-request-failed' => 'Koneksi jaringan bermasalah',
        _ => 'Terjadi kesalahan, coba lagi',
      };
      setState(() {
        _isLoading = false;
        _errorMessage = message;
      });
    } catch (e) {
      debugPrint('Error saat login: $e');
      await FirebaseAuth.instance.signOut();
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _errorMessage = 'Terjadi kesalahan, coba lagi';
      });
    }
  }

  Future<Map<String, dynamic>?> _fetchProfileData(
    User? user,
    String email,
  ) async {
    final users = FirebaseFirestore.instance.collection('users');
    final uid = user?.uid;

    if (uid != null && uid.isNotEmpty) {
      final byUid = await users.doc(uid).get();
      if (byUid.exists && byUid.data() != null) return byUid.data();
    }

    final exactSnap = await users
        .where('email', isEqualTo: email)
        .limit(1)
        .get();
    if (exactSnap.docs.isNotEmpty) return exactSnap.docs.first.data();

    final lowerEmail = email.toLowerCase();
    if (lowerEmail != email) {
      final lowerSnap = await users
          .where('email', isEqualTo: lowerEmail)
          .limit(1)
          .get();
      if (lowerSnap.docs.isNotEmpty) return lowerSnap.docs.first.data();
    }

    return null;
  }

  UserProfile _buildProfile({
    required Map<String, dynamic>? data,
    required User? user,
    required String inputEmail,
  }) {
    final effectiveEmail = (data?['email'] ?? user?.email ?? inputEmail)
        .toString()
        .trim();
    final resolvedData = data;
    final emailPrefix = effectiveEmail.split('@').first;
    final rawName =
        (resolvedData?['name'] ??
                resolvedData?['nama'] ??
                resolvedData?['username'] ??
                user?.displayName ??
                emailPrefix)
            .toString()
            .trim();
    final rawDivision = (resolvedData?['division'] ?? resolvedData?['divisi'])
        ?.toString()
        .trim();

    final rawRoleFromDoc = (resolvedData?['role'] ?? resolvedData?['peran'])
        ?.toString()
        .trim()
        .toLowerCase();
    final String normalizedRole;
    if (rawRoleFromDoc != null && rawRoleFromDoc.isNotEmpty) {
      normalizedRole = switch (rawRoleFromDoc) {
        'super_admin' ||
        'super admin' ||
        'admin' ||
        'superadmin' => 'super_admin',
        'kepala_rs' ||
        'kepala rumah sakit' ||
        'kepala rs' ||
        'kars' ||
        'karumkit' => 'kepala_rs',
        'kepala_divisi' || 'kepala divisi' || 'kadiv' => 'kepala_divisi',
        _ => 'staff_divisi',
      };
    } else {
      throw StateError('Profil pengguna tidak memiliki role yang valid.');
    }

    return UserProfile(
      email: effectiveEmail.isEmpty ? inputEmail : effectiveEmail,
      name: rawName.isEmpty ? emailPrefix : rawName,
      role: normalizedRole,
      division: (rawDivision == null || rawDivision.isEmpty)
          ? null
          : rawDivision,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            return SingleChildScrollView(
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: constraints.maxHeight),
                child: Align(
                  alignment: const Alignment(0, -0.08),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 24,
                      vertical: 28,
                    ),
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 312),
                      child: Container(
                        padding: const EdgeInsets.fromLTRB(20, 22, 20, 26),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(27),
                          boxShadow: const [
                            BoxShadow(
                              color: Color(0x38000000),
                              blurRadius: 15,
                              offset: Offset(0, 7),
                            ),
                          ],
                        ),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Image.asset(
                              'assets/images/harmoni_logo.png',
                              width: 190,
                              height: 58,
                              fit: BoxFit.contain,
                            ),
                            const SizedBox(height: 3),
                            const Text(
                              'Pelaporan Cerdas, Pelayanan Berkualitas',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 12.5,
                                height: 1.15,
                                color: _ink,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 28),
                            _LoginField(
                              controller: _usernameController,
                              hintText: 'Email',
                            ),
                            const SizedBox(height: 25),
                            _LoginField(
                              controller: _passwordController,
                              hintText: 'Kata Sandi',
                              obscureText: true,
                              onSubmitted: (_) =>
                                  _isLoading ? null : _handleLogin(),
                            ),
                            const SizedBox(height: 25),
                            SizedBox(
                              width: double.infinity,
                              height: 40,
                              child: ElevatedButton(
                                onPressed: _isLoading ? null : _handleLogin,
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: _teal,
                                  foregroundColor: _ink,
                                  disabledBackgroundColor: _teal.withValues(
                                    alpha: 0.6,
                                  ),
                                  elevation: 4,
                                  shadowColor: const Color(0x55000000),
                                  shape: const StadiumBorder(),
                                  padding: EdgeInsets.zero,
                                ),
                                child: _isLoading
                                    ? const SizedBox(
                                        width: 21,
                                        height: 21,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2.3,
                                          color: _ink,
                                        ),
                                      )
                                    : const Text(
                                        'MASUK',
                                        style: TextStyle(
                                          fontSize: 16,
                                          fontWeight: FontWeight.w800,
                                        ),
                                      ),
                              ),
                            ),
                            if (_errorMessage != null) ...[
                              const SizedBox(height: 13),
                              Text(
                                _errorMessage!,
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                  fontSize: 13,
                                  color: Colors.red,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

class _LoginField extends StatelessWidget {
  const _LoginField({
    required this.controller,
    required this.hintText,
    this.obscureText = false,
    this.onSubmitted,
  });

  final TextEditingController controller;
  final String hintText;
  final bool obscureText;
  final ValueChanged<String>? onSubmitted;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 52,
      child: TextField(
        controller: controller,
        obscureText: obscureText,
        keyboardType: obscureText
            ? TextInputType.text
            : TextInputType.emailAddress,
        textInputAction: obscureText
            ? TextInputAction.done
            : TextInputAction.next,
        onSubmitted: onSubmitted,
        decoration: InputDecoration(
          hintText: hintText,
          hintStyle: const TextStyle(
            fontSize: 16,
            color: _placeholderGray,
            fontWeight: FontWeight.w700,
          ),
          filled: true,
          fillColor: _inputBg,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(19),
            borderSide: BorderSide.none,
          ),
          contentPadding: const EdgeInsets.symmetric(horizontal: 17),
        ),
        style: const TextStyle(fontSize: 16, color: _ink),
      ),
    );
  }
}
