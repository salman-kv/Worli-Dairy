import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/brand.dart';
import '../../../core/motion.dart';
import '../../../core/theme.dart';
import '../../../repositories/auth_repository.dart';
import '../bloc/auth_bloc.dart';
import 'login_widgets.dart';

/// Step 1: phone number. Step 2: OTP. The OTP is a fixed demo value.
class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  static const _resendSeconds = 20;
  static const _demoAccounts = [
    ('Consumer (active)', '9000000001'),
    ('Consumer (new)', '9000000099'),
    ('Rider', '9100000001'),
    ('Admin', '9200000001'),
  ];

  final _phone = TextEditingController();
  final _otp = TextEditingController();
  bool _otpStep = false;
  String? _phoneError;
  String? _otpError;
  int _shake = 0; // goes up whenever an error should wiggle
  int _resendLeft = 0;
  Timer? _timer;

  @override
  void dispose() {
    _timer?.cancel();
    _phone.dispose();
    _otp.dispose();
    super.dispose();
  }

  /// Plain-language reason the phone number is not usable yet, or null if fine.
  String? _checkPhone(String value) {
    final v = value.trim();
    if (v.isEmpty) return 'Enter your 10 digit mobile number';
    if (v.length < 10) return 'Mobile numbers have 10 digits. You typed ${v.length}.';
    if (!RegExp(r'^[6-9]').hasMatch(v)) return 'Mobile numbers start with 6, 7, 8 or 9';
    return null;
  }

  void _startCooldown() {
    _timer?.cancel();
    setState(() => _resendLeft = _resendSeconds);
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) return t.cancel();
      setState(() => _resendLeft--);
      if (_resendLeft <= 0) t.cancel();
    });
  }

  void _sendOtp() {
    final error = _checkPhone(_phone.text);
    if (error != null) {
      HapticFeedback.selectionClick();
      setState(() {
        _phoneError = error;
        _shake++;
      });
      return;
    }
    setState(() {
      _phoneError = null;
      _otpError = null;
      _otpStep = true;
      _otp.text = AuthRepository.mockOtp; // demo convenience
    });
    _startCooldown();
  }

  void _resend() {
    setState(() {
      _otpError = null;
      _otp.text = AuthRepository.mockOtp;
    });
    _startCooldown();
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(const SnackBar(content: Text('A new code was sent')));
  }

  void _back() {
    _timer?.cancel();
    setState(() {
      _otpStep = false;
      _otpError = null;
    });
  }

  void _verify() {
    if (_otp.text.trim().length != AuthRepository.mockOtp.length) {
      setState(() {
        _otpError = 'Enter the ${AuthRepository.mockOtp.length} digit code';
        _shake++;
      });
      return;
    }
    setState(() => _otpError = null);
    context.read<AuthBloc>().add(LoginSubmitted(_phone.text.trim(), _otp.text.trim()));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: BlocConsumer<AuthBloc, AuthState>(
                // A failed sign in makes the error wiggle, even if the text is the same.
                listenWhen: (a, b) => a is LoggingIn && b is LoggedOut && b.error != null,
                listener: (context, state) => setState(() => _shake++),
                builder: (context, state) {
                  final busy = state is LoggingIn;
                  final error = state is LoggedOut ? state.error : null;
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const Center(child: LogoIntro(child: BrandLogo(height: 90))),
                      const SizedBox(height: 24),
                      FadeSlideIn(delay: const Duration(milliseconds: 150), child: _loginCard(busy, error)),
                      const SizedBox(height: 16),
                      FadeSlideIn(delay: const Duration(milliseconds: 280), child: _demoCard(busy)),
                    ],
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// The white card: heading, phone or OTP step, button and helper text.
  Widget _loginCard(bool busy, String? error) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppColors.line),
      ),
      child: AnimatedSize(
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeOutCubic,
        alignment: Alignment.topCenter,
        child: AnimatedSwitcher(
          duration: const Duration(milliseconds: 250),
          transitionBuilder: (child, animation) => FadeTransition(
            opacity: animation,
            child: SlideTransition(
              position: Tween(begin: const Offset(0.06, 0), end: Offset.zero).animate(animation),
              child: child,
            ),
          ),
          layoutBuilder: (current, previous) => Stack(
            alignment: Alignment.topCenter,
            children: [...previous, ?current],
          ),
          child: Column(
            key: ValueKey(_otpStep),
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: _otpStep ? _otpStepWidgets(busy, error) : _phoneStepWidgets(busy, error),
          ),
        ),
      ),
    );
  }

  List<Widget> _heading(String title, String subtitle) => [
        Text(title, style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w600, color: AppColors.ink)),
        const SizedBox(height: 6),
        Text(subtitle, style: const TextStyle(fontSize: 16, color: AppColors.muted)),
        const SizedBox(height: 22),
      ];

  List<Widget> _phoneStepWidgets(bool busy, String? error) => [
        ..._heading('Welcome', 'Sign in with your mobile number'),
        ShakeOnChange(
          trigger: _shake,
          child: TextField(
            controller: _phone,
            keyboardType: TextInputType.phone,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(10)],
            style: const TextStyle(fontSize: 18),
            decoration: const InputDecoration(labelText: 'Mobile number', prefixText: '+91  '),
            // Once a problem was shown, it clears as soon as the number is fixed.
            onChanged: (v) => setState(() => _phoneError = _phoneError == null ? null : _checkPhone(v)),
            onSubmitted: (_) => _sendOtp(),
          ),
        ),
        ShakeOnChange(trigger: _shake, child: InlineError(_phoneError ?? error)),
        const SizedBox(height: 20),
        _primaryButton(busy, 'Get OTP', _sendOtp),
        const SizedBox(height: 16),
        const Text('Pure A2 milk, at your door by 7 AM',
            textAlign: TextAlign.center, style: TextStyle(fontSize: 15, color: AppColors.muted)),
      ];

  List<Widget> _otpStepWidgets(bool busy, String? error) => [
        ..._heading('Enter the OTP', 'We sent a code to +91 ${_phone.text}'),
        ShakeOnChange(
          trigger: _shake,
          child: TextField(
            controller: _otp,
            keyboardType: TextInputType.number,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(6)],
            style: const TextStyle(fontSize: 18, letterSpacing: 4),
            decoration: InputDecoration(
              labelText: 'OTP sent to +91 ${_phone.text}',
              helperText: 'Demo OTP is ${AuthRepository.mockOtp}',
            ),
            onChanged: (_) => setState(() => _otpError = null),
            onSubmitted: (_) => _verify(),
          ),
        ),
        ShakeOnChange(trigger: _shake, child: InlineError(_otpError ?? error)),
        const SizedBox(height: 20),
        _primaryButton(busy, 'Verify and continue', _verify),
        const SizedBox(height: 8),
        Row(children: [
          TextButton.icon(
            onPressed: busy ? null : _back,
            icon: const Icon(Icons.arrow_back, size: 18),
            label: const Text('Change number'),
          ),
          const Spacer(),
          TextButton(
            onPressed: busy || _resendLeft > 0 ? null : _resend,
            child: Text(_resendLeft > 0 ? 'Resend in ${_resendLeft}s' : 'Resend code'),
          ),
        ]),
      ];

  /// The main button. While signing in it shows a small spinner and "Signing in".
  Widget _primaryButton(bool busy, String label, VoidCallback onPressed) {
    return FilledButton(
      onPressed: busy ? null : onPressed,
      style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(56)),
      child: AnimatedSwitcher(
        duration: const Duration(milliseconds: 200),
        child: busy
            ? const Row(
                key: ValueKey('busy'),
                mainAxisSize: MainAxisSize.min,
                children: [
                  SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2.5, color: Colors.white)),
                  SizedBox(width: 12),
                  Text('Signing in...'),
                ],
              )
            : Text(label, key: ValueKey(label)),
      ),
    );
  }

  /// Second white card: one tap signs in as a demo account.
  Widget _demoCard(bool busy) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppColors.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Demo accounts (tap to sign in)',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: AppColors.ink)),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final (label, phone) in _demoAccounts)
                ActionChip(
                  label: Text(label),
                  labelStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: AppColors.navy),
                  backgroundColor: AppColors.navyLight,
                  side: BorderSide.none,
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
                  onPressed: busy ? null : () => _demoSignIn(phone),
                ),
            ],
          ),
        ],
      ),
    );
  }

  /// One tap: fill in the demo phone and OTP and sign in.
  void _demoSignIn(String phone) {
    setState(() {
      _phone.text = phone;
      _phoneError = null;
      _otpError = null;
      _otpStep = true;
      _otp.text = AuthRepository.mockOtp;
    });
    _verify();
  }
}
