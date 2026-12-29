// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import '../models/account_type.dart';
import 'profile_dashboard_screen.dart';

class AuthCompleteScreen extends StatelessWidget {
  const AuthCompleteScreen({this.accountType, super.key});

  final AccountType? accountType;

  @override
  Widget build(BuildContext context) =>
      ProfileDashboardScreen(accountType: accountType);
}
