/// Overlay popup profil pada Dashboard (Ganti Password & tombol Keluar).

import 'package:flutter/material.dart';

import '../constants/app_colors.dart';

class ProfileMenuOverlay extends StatelessWidget {
  final LayerLink profileLink;
  final VoidCallback onClose;
  final VoidCallback onChangePassword;
  final VoidCallback onLogout;

  const ProfileMenuOverlay({
    super.key,
    required this.profileLink,
    required this.onClose,
    required this.onChangePassword,
    required this.onLogout,
  });

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        Positioned.fill(
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: onClose,
          ),
        ),
        Positioned(
          top: 0,
          left: 0,
          child: CompositedTransformFollower(
            link: profileLink,
            targetAnchor: Alignment.bottomRight,
            followerAnchor: Alignment.topRight,
            offset: const Offset(0, 6),
            showWhenUnlinked: false,
            child: Material(
              color: Colors.transparent,
              child: Container(
                width: 178,
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: AppColors.white,
                  borderRadius: BorderRadius.circular(22),
                  boxShadow: const [
                    BoxShadow(
                      color: Color(0x38000000),
                      blurRadius: 14,
                      offset: Offset(0, 6),
                    ),
                  ],
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Ganti Password pill
                    InkWell(
                      key: const ValueKey('profile-menu-change-password'),
                      borderRadius: BorderRadius.circular(18),
                      onTap: onChangePassword,
                      child: Container(
                        width: double.infinity,
                        height: 38,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: const Color(0xFFD6D6D6),
                          borderRadius: BorderRadius.circular(18),
                        ),
                        child: const Text(
                          'Ganti Password',
                          style: TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w700,
                            color: AppColors.black,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    // Split Keluar pill (icon | Keluar)
                    InkWell(
                      key: const ValueKey('profile-menu-logout'),
                      borderRadius: BorderRadius.circular(18),
                      onTap: onLogout,
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(18),
                        child: Container(
                          width: double.infinity,
                          height: 36,
                          color: const Color(0xFFD6D6D6),
                          child: Row(
                            children: [
                              const SizedBox(
                                width: 42,
                                child: Center(
                                  child: Icon(
                                    Icons.logout_rounded,
                                    size: 18,
                                    color: AppColors.logoutRed,
                                  ),
                                ),
                              ),
                              Container(
                                width: 2,
                                height: double.infinity,
                                color: AppColors.white,
                              ),
                              const Expanded(
                                child: Center(
                                  child: Text(
                                    'Keluar',
                                    style: TextStyle(
                                      fontSize: 13.5,
                                      fontWeight: FontWeight.w700,
                                      color: AppColors.logoutRed,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
