import 'package:flutter/material.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import '../../services/app_state.dart';
import '../../utils/colors.dart';
import '../../widgets/shared_widgets.dart';

class RegisterScreen extends StatefulWidget {
  final VoidCallback onRegister;
  final VoidCallback onGoLogin;
  const RegisterScreen({super.key, required this.onRegister, required this.onGoLogin});
  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _usernameCtrl = TextEditingController();
  final _handleCtrl = TextEditingController(text: '@');
  final _emailCtrl = TextEditingController();
  final _passCtrl = TextEditingController();
  final _confirmCtrl = TextEditingController();
  bool _obscure = true;
  bool _obscureC = true;
  bool _loading = false;
  String? _error;
  final List<String> _selectedGames = [];

  final _allGames = const [
    {'name': 'Valorant',  'color': BK.val,  'icon': FontAwesomeIcons.crosshairs},
    {'name': 'Roblox',    'color': BK.rblx, 'icon': FontAwesomeIcons.cube},
    {'name': 'Minecraft', 'color': BK.mc,   'icon': FontAwesomeIcons.cubes},
    {'name': 'Crossfire', 'color': BK.cf,   'icon': FontAwesomeIcons.fire},
    {'name': 'LoL',       'color': BK.lol,  'icon': FontAwesomeIcons.shieldHalved},
  ];

  void _submit() async {
    if (_passCtrl.text != _confirmCtrl.text) {
      setState(() => _error = 'Passwords do not match.');
      return;
    }
    setState(() { _loading = true; _error = null; });
    final err = await AppState.register(
      username: _usernameCtrl.text,
      handle: _handleCtrl.text,
      email: _emailCtrl.text,
      password: _passCtrl.text,
      favoriteGames: List.from(_selectedGames),
    );
    if (!mounted) return;
    if (err != null) {
      setState(() { _error = err; _loading = false; });
    } else {
      widget.onRegister();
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
              const SizedBox(height: 40),
              Row(
                children: [
                  GestureDetector(
                    onTap: widget.onGoLogin,
                    child: Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: BK.card,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: BK.border),
                      ),
                      child: Icon(Icons.arrow_back_ios_new,
                          color: BK.sub, size: 16),
                    ),
                  ),
                  const SizedBox(width: 16),
                  ShaderMask(
                    shaderCallback: (b) => LinearGradient(
                      colors: [BK.accent, BK.cyan],
                    ).createShader(b),
                    child: const Text('BLYNK',
                        style: TextStyle(
                          fontSize: 22, fontWeight: FontWeight.w900,
                          letterSpacing: 3, color: Colors.white,
                        )),
                  ),
                ],
              ),
              const SizedBox(height: 32),
              Text('Create your account 🎮',
                  style: TextStyle(
                      color: BK.text, fontSize: 22, fontWeight: FontWeight.bold)),
              const SizedBox(height: 4),
              Text('Join the gamer community',
                  style: TextStyle(color: BK.sub, fontSize: 14)),
              const SizedBox(height: 28),

              const Label('Display Name'),
              Field(
                controller: _usernameCtrl,
                hint: 'Your gamer name',
                icon: FontAwesomeIcons.solidUser,
              ),
              const SizedBox(height: 14),

              const Label('Handle'),
              Field(
                controller: _handleCtrl,
                hint: '@yourtag',
                icon: FontAwesomeIcons.at,
                onChanged: (v) {
                  if (!v.startsWith('@')) {
                    _handleCtrl.text = '@${v.replaceAll('@', '')}';
                    _handleCtrl.selection = TextSelection.fromPosition(
                        TextPosition(offset: _handleCtrl.text.length));
                  }
                },
              ),
              const SizedBox(height: 14),

              const Label('Email'),
              Field(
                controller: _emailCtrl,
                hint: 'you@email.com',
                icon: FontAwesomeIcons.envelope,
                keyboardType: TextInputType.emailAddress,
              ),
              const SizedBox(height: 14),

              const Label('Password'),
              Field(
                controller: _passCtrl,
                hint: 'Min. 6 characters',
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
              const SizedBox(height: 14),

              const Label('Confirm Password'),
              Field(
                controller: _confirmCtrl,
                hint: 'Re-enter password',
                icon: FontAwesomeIcons.lock,
                obscure: _obscureC,
                suffix: GestureDetector(
                  onTap: () => setState(() => _obscureC = !_obscureC),
                  child: Icon(
                    _obscureC ? FontAwesomeIcons.eyeSlash : FontAwesomeIcons.eye,
                    color: BK.sub, size: 16,
                  ),
                ),
              ),
              const SizedBox(height: 22),

              Text('Your Favourite Games',
                  style: TextStyle(
                      color: BK.text, fontSize: 15, fontWeight: FontWeight.bold)),
              const SizedBox(height: 4),
              Text('Select the games you play',
                  style: TextStyle(color: BK.sub, fontSize: 12)),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8, runSpacing: 8,
                children: _allGames.map((g) {
                  final name = g['name'] as String;
                  final color = g['color'] as Color;
                  final selected = _selectedGames.contains(name);
                  return GestureDetector(
                    onTap: () => setState(() {
                      selected
                          ? _selectedGames.remove(name)
                          : _selectedGames.add(name);
                    }),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      padding: const EdgeInsets.symmetric(
                          horizontal: 14, vertical: 9),
                      decoration: BoxDecoration(
                        color: selected ? color.withOpacity(0.2) : BK.card,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: selected ? color : BK.border,
                          width: selected ? 1.5 : 1,
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(g['icon'] as IconData,
                              color: selected ? color : BK.sub, size: 13),
                          const SizedBox(width: 7),
                          Text(name,
                              style: TextStyle(
                                color: selected ? color : BK.sub,
                                fontWeight: selected
                                    ? FontWeight.bold
                                    : FontWeight.normal,
                                fontSize: 13,
                              )),
                        ],
                      ),
                    ),
                  );
                }).toList(),
              ),

              if (_error != null) ...[
                const SizedBox(height: 12),
                ErrorBox(_error!),
              ],
              const SizedBox(height: 24),

              GradientButton(
                label: 'Create Account',
                loading: _loading,
                onTap: _submit,
              ),
              const SizedBox(height: 24),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text('Already have an account? ',
                      style: TextStyle(color: BK.sub, fontSize: 14)),
                  GestureDetector(
                    onTap: widget.onGoLogin,
                    child: Text('Sign In',
                        style: TextStyle(
                            color: BK.accent,
                            fontWeight: FontWeight.bold,
                            fontSize: 14)),
                  ),
                ],
              ),
              const SizedBox(height: 40),
            ],
          ),
        ),
      ),
    );
  }
}