import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../core/theme/app_colors.dart';
import '../../logic/auth/auth_bloc.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _signUp = false;
  bool _obscure = true;

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  void _submit() {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final bloc = context.read<AuthBloc>();
    FocusScope.of(context).unfocus();
    if (_signUp) {
      bloc.add(AuthSignUpRequested(name: _name.text, email: _email.text, password: _password.text));
    } else {
      bloc.add(AuthSignInRequested(email: _email.text, password: _password.text));
    }
  }

  void _fillDemo() {
    setState(() {
      _signUp = false;
      _email.text = 'demo@circle.app';
      _password.text = 'password123';
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Scaffold(
      body: LayoutBuilder(
        builder: (context, constraints) {
          final wide = constraints.maxWidth >= 900;
          final brand = _BrandPanel(wide: wide);
          final form = _buildForm(theme, scheme);
          if (wide) {
            return Row(
              children: [
                Expanded(flex: 5, child: brand),
                Expanded(
                  flex: 4,
                  child: Center(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.all(40),
                      child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 400), child: form),
                    ),
                  ),
                ),
              ],
            );
          }
          return SingleChildScrollView(
            child: Column(
              children: [
                brand,
                Padding(
                  padding: const EdgeInsets.fromLTRB(24, 28, 24, 32),
                  child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 420), child: form),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildForm(ThemeData theme, ColorScheme scheme) {
    return BlocBuilder<AuthBloc, AuthState>(
      builder: (context, state) => Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(_signUp ? 'Create your account' : 'Welcome back',
                style: theme.textTheme.headlineSmall),
            const SizedBox(height: 6),
            Text(
              _signUp
                  ? 'Join local circles and start hosting in minutes.'
                  : 'Log in to see what your circles are planning.',
              style: theme.textTheme.bodyMedium?.copyWith(color: scheme.onSurfaceVariant),
            ),
            const SizedBox(height: 24),
            if (_signUp) ...[
              TextFormField(
                controller: _name,
                textInputAction: TextInputAction.next,
                textCapitalization: TextCapitalization.words,
                decoration: const InputDecoration(labelText: 'Full name'),
                validator: (v) => (v == null || v.trim().length < 2) ? 'Enter your name' : null,
              ),
              const SizedBox(height: 14),
            ],
            TextFormField(
              controller: _email,
              keyboardType: TextInputType.emailAddress,
              textInputAction: TextInputAction.next,
              autofillHints: const [AutofillHints.email],
              decoration: const InputDecoration(labelText: 'Email'),
              validator: (v) => (v == null || !v.contains('@')) ? 'Enter a valid email' : null,
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _password,
              obscureText: _obscure,
              textInputAction: TextInputAction.done,
              onFieldSubmitted: (_) => _submit(),
              decoration: InputDecoration(
                labelText: 'Password',
                suffixIcon: IconButton(
                  tooltip: _obscure ? 'Show password' : 'Hide password',
                  icon: Icon(_obscure ? Icons.visibility_outlined : Icons.visibility_off_outlined),
                  onPressed: () => setState(() => _obscure = !_obscure),
                ),
              ),
              validator: (v) => (v == null || v.length < 6) ? 'At least 6 characters' : null,
            ),
            if (state.error != null) ...[
              const SizedBox(height: 16),
              _ErrorBanner(message: state.error!),
            ],
            const SizedBox(height: 22),
            FilledButton(
              onPressed: state.busy ? null : _submit,
              child: state.busy
                  ? const SizedBox(
                      height: 20,
                      width: 20,
                      child: CircularProgressIndicator(strokeWidth: 2.2, color: Colors.white),
                    )
                  : Text(_signUp ? 'Create account' : 'Log in'),
            ),
            const SizedBox(height: 12),
            Center(
              child: TextButton(
                onPressed: () => setState(() => _signUp = !_signUp),
                child: Text(_signUp ? 'Already have an account? Log in' : "New here? Create an account"),
              ),
            ),
            if (!_signUp) ...[
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: scheme.primary.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  children: [
                    Icon(Icons.info_outline_rounded, size: 18, color: scheme.primary),
                    const SizedBox(width: 10),
                    const Expanded(
                      child: Text('Try the demo account: demo@circle.app / password123',
                          style: TextStyle(fontSize: 13)),
                    ),
                    TextButton(onPressed: _fillDemo, child: const Text('Fill')),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _BrandPanel extends StatelessWidget {
  const _BrandPanel({required this.wide});

  final bool wide;

  @override
  Widget build(BuildContext context) {
    final content = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Container(
          width: 52,
          height: 52,
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.16),
            borderRadius: BorderRadius.circular(16),
          ),
          child: const Icon(Icons.hub_rounded, color: Colors.white, size: 28),
        ),
        const SizedBox(height: 24),
        Text(
          'CircleOfInterest',
          style: TextStyle(
            color: Colors.white,
            fontSize: wide ? 40 : 28,
            fontWeight: FontWeight.w800,
            letterSpacing: -0.8,
            height: 1.1,
          ),
        ),
        const SizedBox(height: 12),
        Text(
          'Find people who share your interests and plan real-world meetups together.',
          style: TextStyle(color: Colors.white.withValues(alpha: 0.85), fontSize: wide ? 17 : 15, height: 1.5),
        ),
        if (wide) ...[
          const SizedBox(height: 36),
          const _Feature(icon: Icons.groups_rounded, text: 'Host small circles or big gatherings'),
          const _Feature(icon: Icons.event_available_rounded, text: 'RSVP and see who is going'),
          const _Feature(icon: Icons.forum_rounded, text: 'Chat with everyone in the event'),
        ],
      ],
    );

    return Container(
      decoration: const BoxDecoration(gradient: AppGradients.hero),
      padding: EdgeInsets.fromLTRB(wide ? 56 : 28, wide ? 56 : 72, wide ? 56 : 28, wide ? 56 : 36),
      child: wide ? content : SizedBox(width: double.infinity, child: content),
    );
  }
}

class _Feature extends StatelessWidget {
  const _Feature({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Row(
        children: [
          Icon(icon, color: Colors.white, size: 22),
          const SizedBox(width: 12),
          Text(text, style: const TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.w600)),
        ],
      ),
    );
  }
}

class _ErrorBanner extends StatelessWidget {
  const _ErrorBanner({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: scheme.error.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Icon(Icons.error_outline_rounded, color: scheme.error, size: 20),
          const SizedBox(width: 10),
          Expanded(child: Text(message, style: TextStyle(color: scheme.error, fontWeight: FontWeight.w600))),
        ],
      ),
    );
  }
}
