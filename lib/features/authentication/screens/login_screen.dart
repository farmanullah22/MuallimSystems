import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_spacing.dart';
import '../../../core/routing/app_router.dart';
import '../../../core/utils/validators.dart';
import '../../../data/auth/auth_notifier.dart';
import '../../../data/mock/app_state.dart';
import '../../../data/models/auth_models.dart';
import '../widgets/animated_luxury_background.dart';
import '../widgets/animated_muallim_logo.dart';
import '../widgets/gold_gradient_button.dart';
import '../widgets/luxury_text_field.dart';
import '../widgets/premium_auth_card.dart';
import '../widgets/premium_biometric_button.dart';
import '../widgets/premium_brand_title.dart';

class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> with SingleTickerProviderStateMixin {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  WorkspacePortal _selectedPortal = WorkspacePortal.personal;
  bool _showEmailField = false;
  bool _obscurePassword = true;
  bool _loading = false;

  late final AnimationController _entrance;
  late final Animation<double> _formFade;
  late final Animation<Offset> _formSlide;

  @override
  void initState() {
    super.initState();
    final auth = ref.read(authStateProvider);
    _selectedPortal = auth.activePortal;
    if ((auth.ownerEmail ?? '').isNotEmpty) {
      _emailController.text = auth.ownerEmail!;
    } else {
      _showEmailField = true;
    }
    _entrance = AnimationController(vsync: this, duration: const Duration(milliseconds: 900));
    _formFade = CurvedAnimation(parent: _entrance, curve: const Interval(0.15, 1.0, curve: Curves.easeOut));
    _formSlide = Tween<Offset>(begin: const Offset(0, 0.04), end: Offset.zero).animate(
      CurvedAnimation(parent: _entrance, curve: const Interval(0.15, 1.0, curve: Curves.easeOutCubic)),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_entrance.isAnimating && !_entrance.isCompleted) {
      if (MediaQuery.of(context).disableAnimations) {
        _entrance.value = 1;
      } else {
        _entrance.forward();
      }
    }
  }

  @override
  void dispose() {
    _entrance.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _handleSignIn() async {
    FocusScope.of(context).unfocus();
    if (!(_formKey.currentState?.validate() ?? false)) return;
    setState(() => _loading = true);
    final success = await ref.read(authStateProvider.notifier).signIn(
          email: _emailController.text,
          password: _passwordController.text,
          portal: _selectedPortal,
        );
    if (!mounted) return;
    setState(() => _loading = false);
    if (success) context.go(_selectedPortal.route);
  }

  Future<void> _handleBiometricSignIn() async {
    setState(() => _loading = true);
    final success = await ref.read(authStateProvider.notifier).signInWithBiometrics(
          portal: _selectedPortal,
        );
    if (!mounted) return;
    setState(() => _loading = false);
    if (success) context.go(_selectedPortal.route);
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<AuthState>(authStateProvider, (previous, next) {
      if (next.error != null && next.error != previous?.error && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(next.error!)),
        );
      }
    });
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth >= 1020) return _desktop(context);
        return _mobile(context);
      },
    );
  }

  Widget _desktop(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.primaryBackground,
      body: Row(
        children: [
          const Expanded(flex: 11, child: _BrandPanel()),
          Expanded(
            flex: 10,
            child: Container(
              decoration: const BoxDecoration(gradient: AppColors.backgroundSheen),
              child: SafeArea(
                child: Center(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.symmetric(horizontal: 48, vertical: 40),
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 444),
                      child: _animated(
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Row(
                              children: [
                                Container(
                                  width: 34,
                                  height: 34,
                                  decoration: BoxDecoration(
                                    gradient: AppColors.goldGradient,
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  child: const Center(
                                    child: Text('M', style: TextStyle(color: Color(0xFF171104), fontWeight: FontWeight.w800, fontSize: 16)),
                                  ),
                                ),
                                const SizedBox(width: 10),
                                const Text(
                                  'MUALLIM GROUP',
                                  style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, letterSpacing: 2.4, color: AppColors.primaryText),
                                ),
                                const Spacer(),
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
                                  decoration: BoxDecoration(
                                    color: AppColors.softGoldBackground,
                                    borderRadius: BorderRadius.circular(20),
                                    border: Border.all(color: AppColors.primaryGold.withValues(alpha: 0.22)),
                                  ),
                                  child: const Text(
                                    'OWNER ACCESS',
                                    style: TextStyle(fontSize: 8, fontWeight: FontWeight.w700, letterSpacing: 1.2, color: AppColors.deepGold),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 42),
                            const Text(
                              'Welcome back',
                              style: TextStyle(fontSize: 34, fontWeight: FontWeight.w800, letterSpacing: -1.2, height: 1.1, color: AppColors.primaryText),
                            ),
                            const SizedBox(height: 8),
                            const Text(
                              'Sign in to your consolidated workspace — personal finance, company operations and trading.',
                              style: TextStyle(fontSize: 13.5, color: AppColors.secondaryText, height: 1.5),
                            ),
                            const SizedBox(height: 26),
                            Container(
                              padding: const EdgeInsets.all(30),
                              decoration: BoxDecoration(
                                color: AppColors.cardBackground,
                                borderRadius: BorderRadius.circular(26),
                                border: Border.all(color: AppColors.borderSoft),
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.black.withValues(alpha: 0.42),
                                    blurRadius: 42,
                                    offset: const Offset(0, 20),
                                  ),
                                ],
                              ),
                              child: Form(
                                key: _formKey,
                                child: _formFields(),
                              ),
                            ),
                            const SizedBox(height: 20),
                            Row(
                              children: [
                                const Spacer(),
                                Text(
                                  'Secure access to Muallim Group.',
                                  style: TextStyle(
                                    color: AppColors.mutedText.withValues(alpha: 0.85),
                                    fontSize: 10.5,
                                    letterSpacing: 0.4,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _mobile(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return Scaffold(
      backgroundColor: AppColors.primaryBackground,
      body: AnimatedLuxuryWhiteBackground(
        child: SafeArea(
          child: LayoutBuilder(
            builder: (context, constraints) {
              return SingleChildScrollView(
                padding: EdgeInsets.fromLTRB(
                  AppSpacing.screenPadding,
                  16,
                  AppSpacing.screenPadding,
                  bottomInset > 0 ? 24 : 16,
                ),
                child: ConstrainedBox(
                  constraints: BoxConstraints(minHeight: (constraints.maxHeight - 32).clamp(0.0, double.infinity)),
                  child: IntrinsicHeight(
                    child: Column(
                      children: [
                        const SizedBox(height: 12),
                        const AnimatedMuallimLogo(size: 80),
                        const SizedBox(height: 8),
                        const PremiumBrandTitle(),
                        const SizedBox(height: 28),
                        Center(
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 460),
                            child: _animated(
                              Form(
                                key: _formKey,
                                child: PremiumAuthCard(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.stretch,
                                    children: [
                                      const Text(
                                        'Welcome Back',
                                        textAlign: TextAlign.center,
                                        style: TextStyle(
                                          fontSize: 27,
                                          fontWeight: FontWeight.w800,
                                          color: AppColors.primaryText,
                                          letterSpacing: -0.6,
                                        ),
                                      ),
                                      const SizedBox(height: 8),
                                      const Text(
                                        'Sign in to securely access your business dashboard.',
                                        textAlign: TextAlign.center,
                                        style: TextStyle(fontSize: 13, color: AppColors.secondaryText, height: 1.4),
                                      ),
                                      const SizedBox(height: 26),
                                      _formFields(),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                        const Spacer(),
                        const SizedBox(height: 20),
                        Text(
                          'Secure access to Muallim Group.',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: AppColors.mutedText.withValues(alpha: 0.8),
                            fontSize: 11.5,
                            letterSpacing: 1.2,
                          ),
                        ),
                        const SizedBox(height: 8),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _formFields() {
    final ownerEmail = ref.watch(authStateProvider.select((s) => s.ownerEmail ?? ''));
    final hasOwnerEmail = ownerEmail.isNotEmpty;

    IconData portalIcon(WorkspacePortal portal) {
      return switch (portal) {
        WorkspacePortal.personal => Icons.account_balance_wallet_outlined,
        WorkspacePortal.systems => Icons.business_center_outlined,
        WorkspacePortal.trading => Icons.directions_car_outlined,
      };
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text(
          'Select Dashboard',
          style: TextStyle(
            color: AppColors.secondaryText,
            fontSize: 12,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 8),
        DropdownButtonFormField<WorkspacePortal>(
          initialValue: _selectedPortal,
          dropdownColor: AppColors.elevatedCard,
          iconEnabledColor: AppColors.primaryGold,
          style: const TextStyle(
            color: AppColors.primaryText,
            fontSize: 14,
            fontWeight: FontWeight.w600,
          ),
          selectedItemBuilder: (context) => WorkspacePortal.values
              .map(
                (portal) => Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    portal.label,
                    style: const TextStyle(
                      color: AppColors.primaryText,
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              )
              .toList(),
          decoration: InputDecoration(
            filled: true,
            fillColor: AppColors.elevatedCard,
            prefixIcon: Icon(
              portalIcon(_selectedPortal),
              color: AppColors.primaryGold,
              size: 20,
            ),
            contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 15),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: const BorderSide(color: AppColors.borderSoft),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: const BorderSide(color: AppColors.borderSoft),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: const BorderSide(color: AppColors.primaryGold, width: 1.4),
            ),
          ),
          items: WorkspacePortal.values
              .map(
                (portal) => DropdownMenuItem<WorkspacePortal>(
                  value: portal,
                  child: Text(
                    portal.label,
                    style: const TextStyle(
                      color: AppColors.primaryText,
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              )
              .toList(),
          onChanged: _loading
              ? null
              : (value) {
                  if (value != null) {
                    setState(() => _selectedPortal = value);
                  }
                },
        ),
        const SizedBox(height: 8),
        Text(
          _selectedPortal.subtitle,
          style: const TextStyle(
            color: AppColors.mutedText,
            fontSize: 11.5,
          ),
        ),
        const SizedBox(height: 18),
        if (hasOwnerEmail && !_showEmailField) ...[
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(
              color: AppColors.softGoldBackground,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppColors.primaryGold.withValues(alpha: 0.24)),
            ),
            child: Row(
              children: [
                const Icon(Icons.verified_user_outlined, size: 17, color: AppColors.primaryGold),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    ownerEmail,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: AppColors.primaryText,
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                TextButton(
                  onPressed: _loading ? null : () => setState(() => _showEmailField = true),
                  style: TextButton.styleFrom(
                    padding: EdgeInsets.zero,
                    minimumSize: Size.zero,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                  child: const Text(
                    'Change',
                    style: TextStyle(color: AppColors.primaryGold, fontSize: 12),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
        ] else ...[
          LuxuryTextField(
            controller: _emailController,
            label: 'Email Address',
            hint: 'Enter your email',
            icon: Icons.email_outlined,
            keyboardType: TextInputType.emailAddress,
            textInputAction: TextInputAction.next,
            validator: AppValidators.email,
          ),
          const SizedBox(height: 18),
        ],
        LuxuryTextField(
          controller: _passwordController,
          label: 'Password',
          hint: 'Enter your password',
          icon: Icons.lock_outline,
          obscureText: _obscurePassword,
          textInputAction: TextInputAction.done,
          onFieldSubmitted: (_) => _handleSignIn(),
          validator: AppValidators.password,
          suffixIcon: IconButton(
            onPressed: () => setState(() => _obscurePassword = !_obscurePassword),
            icon: Icon(
              _obscurePassword ? Icons.visibility_outlined : Icons.visibility_off_outlined,
              color: AppColors.mutedText,
              size: 20,
            ),
            tooltip: _obscurePassword ? 'Show password' : 'Hide password',
          ),
        ),
        const SizedBox(height: 14),
        Row(
          children: [
            const Expanded(
              child: Text(
                'Session expires automatically after 30 days.',
                style: TextStyle(color: AppColors.secondaryText, fontSize: 11.5),
              ),
            ),
            TextButton(
              onPressed: _loading ? null : () => context.push(AppRoutes.forgotPassword),
              style: TextButton.styleFrom(
                padding: EdgeInsets.zero,
                minimumSize: Size.zero,
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              child: const Text(
                'Forgot Password?',
                style: TextStyle(
                  color: AppColors.primaryGold,
                  fontSize: 12.5,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 24),
        GoldGradientButton(
          label: 'Login to ${_selectedPortal.label}',
          onPressed: _loading ? null : _handleSignIn,
          isLoading: _loading,
        ),
        if (ref.watch(appStateProvider.select((s) => s.settings.biometricEnabled))) ...[
          const SizedBox(height: 22),
          PremiumBiometricButton(onPressed: _handleBiometricSignIn),
        ],
      ],
    );
  }

  Widget _animated(Widget child) {
    return FadeTransition(
      opacity: _formFade,
      child: SlideTransition(position: _formSlide, child: child),
    );
  }
}

class _BrandPanel extends StatelessWidget {
  const _BrandPanel();

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(gradient: AppColors.inkGradient),
      child: Stack(
        clipBehavior: Clip.hardEdge,
        children: [
          Positioned(
            right: -150,
            top: -160,
            child: _GlowOrb(size: 460, color: AppColors.primaryGold.withValues(alpha: 0.32)),
          ),
          Positioned(
            left: -200,
            bottom: -220,
            child: _GlowOrb(size: 500, color: AppColors.info.withValues(alpha: 0.14)),
          ),
          Positioned(
            right: -90,
            bottom: -120,
            child: Container(
              width: 440,
              height: 440,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: AppColors.primaryGold.withValues(alpha: 0.10)),
              ),
            ),
          ),
          Positioned(
            right: -20,
            bottom: -40,
            child: Container(
              width: 300,
              height: 300,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: AppColors.primaryGold.withValues(alpha: 0.06)),
              ),
            ),
          ),
          Positioned.fill(
            child: IgnorePointer(child: CustomPaint(painter: const _PanelGridPainter())),
          ),
          SafeArea(
            child: LayoutBuilder(
              builder: (context, constraints) {
                final titleSize = constraints.maxWidth < 620 ? 42.0 : 54.0;
                return Padding(
                  padding: const EdgeInsets.fromLTRB(52, 40, 52, 34),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            width: 46,
                            height: 46,
                            decoration: BoxDecoration(
                              gradient: AppColors.goldGradient,
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(color: Colors.white.withValues(alpha: 0.22)),
                              boxShadow: [
                                BoxShadow(
                                  color: AppColors.primaryGold.withValues(alpha: 0.30),
                                  blurRadius: 22,
                                  offset: const Offset(0, 10),
                                ),
                              ],
                            ),
                            child: const Center(
                              child: Text(
                                'M',
                                style: TextStyle(color: Color(0xFF171104), fontSize: 22, fontWeight: FontWeight.w800, letterSpacing: -0.5),
                              ),
                            ),
                          ),
                          const SizedBox(width: 13),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Text(
                                'MUALLIM GROUP',
                                style: TextStyle(color: AppColors.onInk, fontSize: 13, fontWeight: FontWeight.w800, letterSpacing: 2.6),
                              ),
                              const SizedBox(height: 3),
                              Text(
                                'BUSINESS SUITE',
                                style: TextStyle(color: AppColors.onInkFaint.withValues(alpha: 0.95), fontSize: 8.5, fontWeight: FontWeight.w600, letterSpacing: 2.4),
                              ),
                            ],
                          ),
                        ],
                      ),
                      Expanded(
                        child: Align(
                          alignment: Alignment.centerLeft,
                          child: SingleChildScrollView(
                            padding: const EdgeInsets.symmetric(vertical: 32),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Row(
                                  children: [
                                    Container(
                                      width: 28,
                                      height: 2,
                                      decoration: BoxDecoration(
                                        gradient: AppColors.goldGradient,
                                        borderRadius: BorderRadius.circular(2),
                                      ),
                                    ),
                                    const SizedBox(width: 10),
                                    const Text(
                                      'PRIVATE OWNER WORKSPACE',
                                      style: TextStyle(color: AppColors.brightGold, fontSize: 9.5, fontWeight: FontWeight.w700, letterSpacing: 2.2),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 20),
                                ShaderMask(
                                  shaderCallback: (rect) => const LinearGradient(
                                    colors: [Colors.white, Color(0xFFF4E4BE), Color(0xFFD8B66A)],
                                    begin: Alignment.topLeft,
                                    end: Alignment.bottomRight,
                                  ).createShader(rect),
                                  child: Text(
                                    'Manage. Grow.\nSucceed.',
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontSize: titleSize,
                                      fontWeight: FontWeight.w800,
                                      letterSpacing: -1.8,
                                      height: 1.06,
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 22),
                                ConstrainedBox(
                                  constraints: const BoxConstraints(maxWidth: 470),
                                  child: const Text(
                                    'One elegant workspace for personal finance, company operations and international vehicle trading — designed for owners who need clarity, not clutter.',
                                    style: TextStyle(color: AppColors.onInkMuted, fontSize: 15, height: 1.65),
                                  ),
                                ),
                                const SizedBox(height: 30),
                                const Wrap(
                                  spacing: 10,
                                  runSpacing: 10,
                                  children: [
                                    _FeatureChip(icon: Icons.account_balance_wallet_outlined, label: 'Personal finance'),
                                    _FeatureChip(icon: Icons.business_center_outlined, label: 'Company system'),
                                    _FeatureChip(icon: Icons.public_rounded, label: 'Global trading'),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                      Row(
                        children: [
                          Container(width: 34, height: 1, color: AppColors.primaryGold.withValues(alpha: 0.5)),
                          const SizedBox(width: 12),
                          const Expanded(
                            child: Text(
                              'Built for owners who think in decades.',
                              style: TextStyle(color: AppColors.onInkMuted, fontSize: 12, fontStyle: FontStyle.italic),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      const Text(
                        '© 2026 Muallim Group  ·  All rights reserved',
                        style: TextStyle(color: AppColors.onInkFaint, fontSize: 10, letterSpacing: 0.5),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _GlowOrb extends StatelessWidget {
  const _GlowOrb({required this.size, required this.color});

  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: RadialGradient(
            colors: [color, color.withValues(alpha: 0.0)],
            stops: const [0.0, 1.0],
          ),
        ),
      ),
    );
  }
}

class _FeatureChip extends StatelessWidget {
  const _FeatureChip({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.055),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.white.withValues(alpha: 0.085)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 15, color: AppColors.brightGold),
          const SizedBox(width: 8),
          Text(
            label,
            style: const TextStyle(color: AppColors.onInkMuted, fontSize: 11.5, fontWeight: FontWeight.w500),
          ),
        ],
      ),
    );
  }
}

class _PanelGridPainter extends CustomPainter {
  const _PanelGridPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = AppColors.primaryGold.withValues(alpha: 0.04)
      ..strokeWidth = 1;

    const step = 42.0;
    for (double x = 0; x <= size.width; x += step) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), paint);
    }
    for (double y = 0; y <= size.height; y += step) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), paint);
    }
  }

  @override
  bool shouldRepaint(covariant _PanelGridPainter oldDelegate) => false;
}
