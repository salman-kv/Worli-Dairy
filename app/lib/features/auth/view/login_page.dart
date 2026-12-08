import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/brand.dart';
import '../../../core/theme.dart';
import '../../../repositories/auth_repository.dart';
import '../bloc/auth_bloc.dart';

/// Step 1: phone number. Step 2: OTP. The OTP is a fixed demo value.
class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final _phone = TextEditingController();
  final _otp = TextEditingController();
  bool _otpStep = false;
  String? _phoneError;

  static const _demoAccounts = [
    ('Consumer (active)', '9000000001'),
    ('Consumer (new)', '9000000099'),
    ('Rider', '9100000001'),
    ('Admin', '9200000001'),
  ];

  @override
  void dispose() {
    _phone.dispose();
    _otp.dispose();
    super.dispose();
  }

  void _sendOtp() {
    if (!RegExp(r'^[6-9]\d{9}$').hasMatch(_phone.text.trim())) {
      setState(() => _phoneError = 'Enter a valid 10 digit mobile number');
      return;
    }
    setState(() {
      _phoneError = null;
      _otpStep = true;
      _otp.text = AuthRepository.mockOtp; // demo convenience
    });
  }

  void _verify() => context.read<AuthBloc>().add(LoginSubmitted(_phone.text.trim(), _otp.text.trim()));


  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: BlocBuilder<AuthBloc, AuthState>(
                builder: (context, state) {
                  final busy = state is LoggingIn;
                  final error = state is LoggedOut ? state.error : null;
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const Center(child: BrandLogo(height: 90)),
                      const SizedBox(height: 24),
                      _loginCard(context, busy, error),
                      const SizedBox(height: 16),
                      _demoCard(busy),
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

  /// The white card: heading, phone or OTP field, button and helper text.
  Widget _loginCard(BuildContext context, bool busy, String? error) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppColors.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(_otpStep ? 'Enter the OTP' : 'Welcome',
              style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w600, color: AppColors.ink)),
          const SizedBox(height: 6),
          Text(_otpStep ? 'We sent a code to +91 ${_phone.text}' : 'Sign in with your mobile number',
              style: const TextStyle(fontSize: 16, color: AppColors.muted)),
          const SizedBox(height: 22),
          if (!_otpStep)
            TextField(
              controller: _phone,
              keyboardType: TextInputType.phone,
              maxLength: 10,
              style: const TextStyle(fontSize: 18),
              decoration: InputDecoration(
                labelText: 'Mobile number',
                prefixText: '+91  ',
                errorText: _phoneError,
                counterText: '',
              ),
              onSubmitted: (_) => _sendOtp(),
            )
          else
            TextField(
              controller: _otp,
              keyboardType: TextInputType.number,
              maxLength: 6,
              style: const TextStyle(fontSize: 18, letterSpacing: 4),
              decoration: InputDecoration(
                labelText: 'OTP sent to +91 ${_phone.text}',
                helperText: 'Demo OTP is ${AuthRepository.mockOtp}',
                counterText: '',
              ),
              onSubmitted: (_) => _verify(),
            ),
          if (error != null) ...[
            const SizedBox(height: 10),
            Text(error, style: const TextStyle(color: AppColors.red, fontSize: 15)),
          ],
          const SizedBox(height: 20),
          FilledButton(
            onPressed: busy ? null : (_otpStep ? _verify : _sendOtp),
            style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(56)),
            child: busy
                ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2.5, color: Colors.white))
                : Text(_otpStep ? 'Verify and continue' : 'Get OTP'),
          ),
          if (_otpStep)
            TextButton(onPressed: () => setState(() => _otpStep = false), child: const Text('Change number')),
          const SizedBox(height: 12),
          const Text('Pure A2 milk, at your door by 7 AM',
              textAlign: TextAlign.center, style: TextStyle(fontSize: 15, color: AppColors.muted)),
        ],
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
                  onPressed: busy
                      ? null
                      : () {
                          // One tap: fill in the demo phone and OTP and sign in.
                          setState(() {
                            _phone.text = phone;
                            _phoneError = null;
                            _otpStep = true;
                            _otp.text = AuthRepository.mockOtp;
                          });
                          _verify();
                        },
                ),
            ],
          ),
        ],
      ),
    );
  }
}
