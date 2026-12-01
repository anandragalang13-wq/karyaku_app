import 'package:flutter/material.dart';
import '../theme/app_colors.dart';

/// Header dengan logo KARYAKU transparan, dipakai bersama di halaman Login & Register.
class AuthHeader extends StatelessWidget {
  final String subtitle;
  const AuthHeader({super.key, required this.subtitle});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 40),
      decoration: const BoxDecoration(
        color: Colors.white,
      ),
      child: Column(
        children: [
          // Logo tanpa kotak/background - transparan menyatu dengan header
          Image.asset(
            'assets/images/logo.png',
            width: 88,
            height: 88,
            fit: BoxFit.contain,
            errorBuilder: (context, error, stackTrace) => const Icon(
              Icons.menu_book_rounded,
              color: AppColors.primaryNavy,
              size: 48,
            ),
          ),
          const SizedBox(height: 14),
          const Text(
            'KARYAKU',
            style: TextStyle(
              color: AppColors.primaryNavy,
              fontSize: 24,
              fontWeight: FontWeight.w800,
              letterSpacing: 1.0,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            subtitle,
            style: TextStyle(color: AppColors.textSecondary, fontSize: 13),
          ),
        ],
      ),
    );
  }
}
