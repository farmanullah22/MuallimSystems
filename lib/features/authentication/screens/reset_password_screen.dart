import 'package:flutter/material.dart';

import 'forgot_password_screen.dart';

/// The offline reset flow combines recovery-code verification and the new
/// password on one screen. This route is kept for deep links.
class ResetPasswordScreen extends StatelessWidget {
  const ResetPasswordScreen({super.key});

  @override
  Widget build(BuildContext context) => const ForgotPasswordScreen();
}
