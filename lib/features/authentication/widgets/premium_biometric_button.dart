import 'dart:ui';
import 'package:flutter/material.dart';
import '../../../core/constants/app_colors.dart';

class PremiumBiometricButton extends StatefulWidget {
  const PremiumBiometricButton({
    super.key,
    required this.onPressed,
    this.supported = true,
  });

  final VoidCallback onPressed;
  final bool supported;

  @override
  State<PremiumBiometricButton> createState() => _PremiumBiometricButtonState();
}

class _PremiumBiometricButtonState extends State<PremiumBiometricButton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulse;
  bool _authenticating = false;

  @override
  void initState() {
    super.initState();
    _pulse = AnimationController(vsync: this, duration: const Duration(milliseconds: 1600));
  }

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  Future<void> _handleTap() async {
    if (_authenticating) return;
    setState(() => _authenticating = true);
    _pulse.repeat();
    widget.onPressed();
    await Future<void>.delayed(const Duration(milliseconds: 900));
    if (!mounted) return;
    _pulse.stop();
    _pulse.reset();
    setState(() => _authenticating = false);
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.supported) return const SizedBox.shrink();
    return Column(
      children: [
        Row(
          children: [
            Expanded(child: Divider(color: AppColors.border.withValues(alpha: 0.6))),
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 14),
              child: Text('or', style: TextStyle(color: AppColors.mutedText, fontSize: 12)),
            ),
            Expanded(child: Divider(color: AppColors.border.withValues(alpha: 0.6))),
          ],
        ),
        const SizedBox(height: 18),
        GestureDetector(
          onTap: _handleTap,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(34),
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
              child: AnimatedBuilder(
                animation: _pulse,
                builder: (context, _) {
                  final glow = _authenticating ? (0.14 + 0.14 * (0.5 + 0.5 * (1 - (_pulse.value - 0.5).abs() * 2))) : 0.08;
                  return Container(
                    width: 62,
                    height: 62,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: const LinearGradient(
                        colors: [Color(0x33D8B66A), Color(0x11B99045)],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      border: Border.all(color: AppColors.primaryGold.withValues(alpha: 0.40), width: 1.2),
                      boxShadow: [
                        BoxShadow(
                          color: AppColors.primaryGold.withValues(alpha: glow),
                          blurRadius: _authenticating ? 20 : 12,
                          spreadRadius: _authenticating ? 1 : 0,
                        ),
                      ],
                    ),
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        if (_authenticating)
                          SizedBox(
                            width: 62,
                            height: 62,
                            child: CircularProgressIndicator(
                              value: _pulse.value,
                              strokeWidth: 1.8,
                              color: AppColors.primaryGold.withValues(alpha: 0.8),
                              backgroundColor: Colors.transparent,
                            ),
                          ),
                        const Icon(Icons.fingerprint, color: AppColors.primaryGold, size: 30),
                      ],
                    ),
                  );
                },
              ),
            ),
          ),
        ),
        const SizedBox(height: 10),
        const Text(
          'Authenticate with Biometrics',
          style: TextStyle(color: AppColors.secondaryText, fontSize: 12, fontWeight: FontWeight.w500),
        ),
      ],
    );
  }
}
