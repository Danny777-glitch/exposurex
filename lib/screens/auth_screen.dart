import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../providers/auth_provider.dart';
import '../providers/votes_provider.dart';
import '../theme/app_theme.dart';

class AuthScreen extends ConsumerStatefulWidget {
  const AuthScreen({super.key});

  @override
  ConsumerState<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends ConsumerState<AuthScreen> {
  final _signInKey = GlobalKey<FormState>();
  final _signUpKey = GlobalKey<FormState>();

  final _inEmail = TextEditingController();
  final _inPassword = TextEditingController();
  final _upUsername = TextEditingController();
  final _upEmail = TextEditingController();
  final _upPassword = TextEditingController();

  bool _isSignUp = false;
  bool _loading = false;
  bool _obscure = true;
  File? _avatarFile;
  String? _error;

  @override
  void dispose() {
    _inEmail.dispose();
    _inPassword.dispose();
    _upUsername.dispose();
    _upEmail.dispose();
    _upPassword.dispose();
    super.dispose();
  }

  String _formatError(Object e) {
    final msg = e.toString();
    if (msg.contains('SocketException') || msg.contains('Failed host lookup')) {
      return 'Cannot reach Supabase server. Check internet or set Android Private DNS to one.one.one.one.';
    }
    if (e is AuthException) return e.message;
    return msg;
  }

  Future<void> _pickAvatar() async {
    final picked = await ImagePicker().pickImage(
      source: ImageSource.gallery,
      maxWidth: 600,
      imageQuality: 85,
    );
    if (picked != null && mounted) {
      setState(() => _avatarFile = File(picked.path));
    }
  }

  Future<void> _signIn() async {
    if (!_signInKey.currentState!.validate()) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      await Supabase.instance.client.auth.signInWithPassword(
        email: _inEmail.text.trim(),
        password: _inPassword.text,
      );
      ref.invalidate(currentProfileProvider);
      ref.invalidate(userVotesProvider);
      if (mounted) context.go('/');
    } catch (e) {
      if (mounted) setState(() => _error = _formatError(e));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _signUp() async {
    if (!_signUpKey.currentState!.validate()) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final supabase = Supabase.instance.client;
      final res = await supabase.auth.signUp(
        email: _upEmail.text.trim(),
        password: _upPassword.text,
        data: {
          'username': _upUsername.text.trim(),
          'avatar_url': '',
        },
      );

      final user = res.user;
      if (user != null && res.session != null && _avatarFile != null) {
        try {
          final ext = _avatarFile!.path.split('.').last.toLowerCase();
          final path = '${user.id}/avatar.$ext';
          await supabase.storage.from('avatars').upload(
                path,
                _avatarFile!,
                fileOptions: const FileOptions(upsert: true),
              );
          final url = supabase.storage.from('avatars').getPublicUrl(path);
          await supabase
              .from('profiles')
              .update({'avatar_url': url}).eq('id', user.id);
        } catch (_) {}
      }

      if (!mounted) return;

      if (res.session == null) {
        setState(() {
          _isSignUp = false;
          _error = null;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Account created! Check your email to confirm, then sign in.',
            ),
          ),
        );
      } else {
        ref.invalidate(currentProfileProvider);
        ref.invalidate(userVotesProvider);
        context.go('/');
      }
    } catch (e) {
      if (mounted) setState(() => _error = _formatError(e));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Account'),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Container(height: 1, color: cs.outlineVariant),
        ),
      ),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: Container(
              padding: const EdgeInsets.all(22),
              decoration: BoxDecoration(
                color: cs.surfaceContainerLowest,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: cs.outline),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'EXPOSUREX // COMMUNITY',
                    style: AppTheme.mono(
                      size: 11,
                      weight: FontWeight.w700,
                      color: cs.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    _isSignUp ? 'Create account' : 'Welcome back',
                    style: const TextStyle(
                      fontSize: 28,
                      fontWeight: FontWeight.w700,
                      letterSpacing: -0.8,
                    ),
                  ),
                  const SizedBox(height: 18),

                  // Monochrome segmented switch
                  Container(
                    padding: const EdgeInsets.all(3),
                    decoration: BoxDecoration(
                      color: cs.surface,
                      borderRadius: BorderRadius.circular(100),
                      border: Border.all(color: cs.outline),
                    ),
                    child: Row(
                      children: [
                        _ModeBtn(
                          label: 'Sign In',
                          active: !_isSignUp,
                          onTap: () => setState(() {
                            _isSignUp = false;
                            _error = null;
                          }),
                        ),
                        _ModeBtn(
                          label: 'Create Account',
                          active: _isSignUp,
                          onTap: () => setState(() {
                            _isSignUp = true;
                            _error = null;
                          }),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),

                  if (!_isSignUp)
                    Form(
                      key: _signInKey,
                      child: Column(
                        children: [
                          TextFormField(
                            controller: _inEmail,
                            keyboardType: TextInputType.emailAddress,
                            decoration: const InputDecoration(labelText: 'Email'),
                            validator: (v) =>
                                (v == null || !v.contains('@')) ? 'Enter a valid email' : null,
                          ),
                          const SizedBox(height: 12),
                          TextFormField(
                            controller: _inPassword,
                            obscureText: _obscure,
                            decoration: InputDecoration(
                              labelText: 'Password',
                              suffixIcon: IconButton(
                                icon: Icon(_obscure
                                    ? Icons.visibility_off_outlined
                                    : Icons.visibility_outlined),
                                onPressed: () =>
                                    setState(() => _obscure = !_obscure),
                              ),
                            ),
                            validator: (v) =>
                                (v == null || v.length < 6) ? 'Minimum 6 characters' : null,
                          ),
                        ],
                      ),
                    )
                  else
                    Form(
                      key: _signUpKey,
                      child: Column(
                        children: [
                          GestureDetector(
                            onTap: _pickAvatar,
                            child: Container(
                              width: 72,
                              height: 72,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: cs.surface,
                                border: Border.all(color: cs.outline),
                                image: _avatarFile != null
                                    ? DecorationImage(
                                        image: FileImage(_avatarFile!),
                                        fit: BoxFit.cover,
                                      )
                                    : null,
                              ),
                              child: _avatarFile == null
                                  ? Icon(Icons.add_a_photo_outlined,
                                      color: cs.onSurfaceVariant)
                                  : null,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'OPTIONAL AVATAR',
                            style: AppTheme.mono(
                              size: 10,
                              color: cs.onSurfaceVariant,
                            ),
                          ),
                          const SizedBox(height: 14),
                          TextFormField(
                            controller: _upUsername,
                            decoration: const InputDecoration(labelText: 'Username'),
                            validator: (v) =>
                                (v == null || v.trim().length < 3) ? 'Minimum 3 characters' : null,
                          ),
                          const SizedBox(height: 12),
                          TextFormField(
                            controller: _upEmail,
                            keyboardType: TextInputType.emailAddress,
                            decoration: const InputDecoration(labelText: 'Email'),
                            validator: (v) =>
                                (v == null || !v.contains('@')) ? 'Enter a valid email' : null,
                          ),
                          const SizedBox(height: 12),
                          TextFormField(
                            controller: _upPassword,
                            obscureText: _obscure,
                            decoration: InputDecoration(
                              labelText: 'Password',
                              suffixIcon: IconButton(
                                icon: Icon(_obscure
                                    ? Icons.visibility_off_outlined
                                    : Icons.visibility_outlined),
                                onPressed: () =>
                                    setState(() => _obscure = !_obscure),
                              ),
                            ),
                            validator: (v) =>
                                (v == null || v.length < 6) ? 'Minimum 6 characters' : null,
                          ),
                        ],
                      ),
                    ),

                  if (_error != null) ...[
                    const SizedBox(height: 14),
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: cs.error.withValues(alpha: 0.08),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: cs.error),
                      ),
                      child: Text(
                        _error!,
                        style: TextStyle(fontSize: 13, color: cs.error),
                      ),
                    ),
                  ],

                  const SizedBox(height: 18),
                  ElevatedButton(
                    onPressed: _loading ? null : (_isSignUp ? _signUp : _signIn),
                    child: _loading
                        ? SizedBox(
                            height: 18,
                            width: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: cs.onPrimary,
                            ),
                          )
                        : Text(_isSignUp ? 'Create Account' : 'Sign In'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ModeBtn extends StatelessWidget {
  final String label;
  final bool active;
  final VoidCallback onTap;

  const _ModeBtn({
    required this.label,
    required this.active,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(
            color: active ? cs.primary : Colors.transparent,
            borderRadius: BorderRadius.circular(100),
          ),
          alignment: Alignment.center,
          child: Text(
            label,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: active ? cs.onPrimary : cs.onSurfaceVariant,
            ),
          ),
        ),
      ),
    );
  }
}
