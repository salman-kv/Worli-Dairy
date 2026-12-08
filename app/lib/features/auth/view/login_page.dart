import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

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
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: BlocBuilder<AuthBloc, AuthState>(
                builder: (context, state) {
                  final busy = state is LoggingIn;
                  final error = state is LoggedOut ? state.error : null;
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const _Brand(),
                      const SizedBox(height: 36),
                      Text(_otpStep ? 'Enter the OTP' : 'Sign in with your phone',
                          style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700)),
                      const SizedBox(height: 16),
                      if (!_otpStep)
                        TextField(
                          controller: _phone,
                          keyboardType: TextInputType.phone,
                          maxLength: 10,
                          decoration: InputDecoration(
                            labelText: 'Mobile number',
                            prefixText: '+91  ',
                            errorText: _phoneError,
                            counterText: '',
                          ),
                          onSubmitted: (_) => _sendOtp(),
                        )
                      else ...[
                        TextField(
                          controller: _otp,
                          keyboardType: TextInputType.number,
                          maxLength: 6,
                          decoration: InputDecoration(
                            labelText: 'OTP sent to +91 ${_phone.text}',
                            helperText: 'Demo OTP is ${AuthRepository.mockOtp}',
                            counterText: '',
                          ),
                          onSubmitted: (_) => _verify(),
                        ),
                      ],
                      if (error != null) ...[
                        const SizedBox(height: 8),
                        Text(error, style: const TextStyle(color: AppColors.red)),
                      ],
                      const SizedBox(height: 16),
                      FilledButton(
                        onPressed: busy ? null : (_otpStep ? _verify : _sendOtp),
                        child: busy
                            ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2.5))
                            : Text(_otpStep ? 'Verify and continue' : 'Get OTP'),
                      ),
                      if (_otpStep)
                        TextButton(onPressed: () => setState(() => _otpStep = false), child: const Text('Change number')),
                      const SizedBox(height: 28),
                      const Text('Demo accounts (tap to sign in)', style: TextStyle(color: AppColors.muted, fontWeight: FontWeight.w600)),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          for (final (label, phone) in _demoAccounts)
                            ActionChip(
                              label: Text(label),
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
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Brand extends StatelessWidget {
  const _Brand();

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Container(
          width: 84,
          height: 84,
          decoration: const BoxDecoration(color: AppColors.green, shape: BoxShape.circle),
          child: const Icon(Icons.water_drop_rounded, color: AppColors.goldLight, size: 44),
        ),
        const SizedBox(height: 16),
        Text('Worli Dairy',
            style: Theme.of(context).textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.w800, color: AppColors.green)),
        const SizedBox(height: 4),
        const Text('Pure A2 milk, at your door by 7 AM', style: TextStyle(color: AppColors.muted)),
      ],
    );
  }
}
