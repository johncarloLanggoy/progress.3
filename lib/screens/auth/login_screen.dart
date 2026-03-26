import 'package:flutter/material.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import '../../services/app_state.dart';
import '../../utils/colors.dart';
import '../../widgets/theme_switcher.dart';
import '../../widgets/shared_widgets.dart';

class LoginScreen extends StatefulWidget {
  final VoidCallback onLogin;
  final VoidCallback onGoRegister;
  const LoginScreen({super.key, required this.onLogin, required this.onGoRegister});
  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _emailCtrl = TextEditingController();
  final _passCtrl = TextEditingController();
  bool _obscure = true;
  bool _loading = false;
  String? _error;

  void _submit() async {
    setState(() { _loading = true; _error = null; });
    final err = await AppState.login(
      email: _emailCtrl.text,
      password: _passCtrl.text,
    );
    if (!mounted) return;
    if (err != null) {
      setState(() { _error = err; _loading = false; });
    } else {
      widget.onLogin();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: BK.bg,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 28),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 60),
              Center(
                child: Column(
                  children: [
                    Container(
                      width: 80, height: 80,
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [BK.accent, BK.pink],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        borderRadius: BorderRadius.circular(24),
                        boxShadow: [BoxShadow(
                          color: BK.accent.withOpacity(0.4),
                          blurRadius: 24, offset: const Offset(0, 8),
                        )],
                      ),
                      child: const Icon(FontAwesomeIcons.gamepad,
                          color: Colors.white, size: 36),
                    ),
                    const SizedBox(height: 20),
                    ShaderMask(
                      shaderCallback: (b) => LinearGradient(
                        colors: [BK.accent, BK.cyan],
                      ).createShader(b),
                      child: const Text('BLYNK',
                          style: TextStyle(
                            fontSize: 38, fontWeight: FontWeight.w900,
                            letterSpacing: 4, color: Colors.white,
                          )),
                    ),
                    const SizedBox(height: 6),
                    Text('The Social Platform for Gamers',
                        style: TextStyle(color: BK.sub, fontSize: 13)),
                  ],
                ),
              ),
              const SizedBox(height: 48),
              Text('Welcome back 👋',
                  style: TextStyle(
                      color: BK.text, fontSize: 22, fontWeight: FontWeight.bold)),
              const SizedBox(height: 4),
              Text('Sign in to your account',
                  style: TextStyle(color: BK.sub, fontSize: 14)),
              const SizedBox(height: 28),

              const Label('Email'),
              Field(
                controller: _emailCtrl,
                hint: 'you@email.com',
                icon: FontAwesomeIcons.envelope,
                keyboardType: TextInputType.emailAddress,
              ),
              const SizedBox(height: 16),

              const Label('Password'),
              Field(
                controller: _passCtrl,
                hint: '••••••••',
                icon: FontAwesomeIcons.lock,
                obscure: _obscure,
                suffix: GestureDetector(
                  onTap: () => setState(() => _obscure = !_obscure),
                  child: Icon(
                    _obscure ? FontAwesomeIcons.eyeSlash : FontAwesomeIcons.eye,
                    color: BK.sub, size: 16,
                  ),
                ),
              ),

              if (_error != null) ...[
                const SizedBox(height: 12),
                ErrorBox(_error!),
              ],

              const SizedBox(height: 28),
              GradientButton(
                label: 'Sign In',
                loading: _loading,
                onTap: _submit,
              ),
              const SizedBox(height: 28),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text("Don't have an account? ",
                      style: TextStyle(color: BK.sub, fontSize: 14)),
                  GestureDetector(
                    onTap: widget.onGoRegister,
                    child: Text('Sign Up',
                        style: TextStyle(
                            color: BK.accent,
                            fontWeight: FontWeight.bold,
                            fontSize: 14)),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              const ThemeSwitcher(),
              const SizedBox(height: 40),
            ],
          ),
        ),
      ),
    );
  }
}