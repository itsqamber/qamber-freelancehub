// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import '../models/account_type.dart';
import '../theme/app_theme.dart';
import '../widgets/auth_components.dart';
import 'login_screen.dart';
import 'signup_screen.dart';

class WelcomeScreen extends StatefulWidget {
  const WelcomeScreen({super.key});

  @override
  State<WelcomeScreen> createState() => _WelcomeScreenState();
}

class _WelcomeScreenState extends State<WelcomeScreen> {
  AccountType _accountType = AccountType.client;

  @override
  Widget build(BuildContext context) => AuthPage(
    title: 'Build what is next.',
    subtitle:
        'A better way to bring great people and meaningful projects together.',
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [AppTheme.navy, AppTheme.blue],
              begin: Alignment.bottomLeft,
              end: Alignment.topRight,
            ),
            borderRadius: BorderRadius.circular(22),
          ),
          child: const Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(Icons.auto_awesome_rounded, color: Colors.white, size: 27),
              SizedBox(height: 18),
              Text(
                'Talent meets opportunity.',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 20,
                  fontWeight: FontWeight.w700,
                ),
              ),
              SizedBox(height: 6),
              Text(
                'Make your next move with confidence.',
                style: TextStyle(color: Colors.white70, height: 1.4),
              ),
            ],
          ),
        ),
        const SizedBox(height: 26),
        const Text(
          'How will you use FreelanceHub?',
          style: TextStyle(color: AppTheme.navy, fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 12),
        AccountTypeSelector(
          value: _accountType,
          onChanged: (value) => setState(() => _accountType = value),
        ),
        const SizedBox(height: 24),
        PrimaryAuthButton(
          label: 'Get started',
          onPressed: () => Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) => SignupScreen(accountType: _accountType),
            ),
          ),
        ),
        const SizedBox(height: 13),
        SizedBox(
          width: double.infinity,
          height: 52,
          child: OutlinedButton(
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(builder: (_) => const LoginScreen()),
            ),
            style: OutlinedButton.styleFrom(
              foregroundColor: AppTheme.navy,
              side: const BorderSide(color: AppTheme.border),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(15),
              ),
            ),
            child: const Text(
              'I already have an account',
              style: TextStyle(fontWeight: FontWeight.w700),
            ),
          ),
        ),
        const SizedBox(height: 20),
        const Center(
          child: Text(
            'By continuing, you agree to our Terms and Privacy Policy.',
            textAlign: TextAlign.center,
            style: TextStyle(color: AppTheme.muted, fontSize: 12),
          ),
        ),
      ],
    ),
  );
}
