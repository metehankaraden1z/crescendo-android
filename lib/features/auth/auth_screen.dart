import 'package:material_ui/material_ui.dart';

import '../../core/app_scope.dart';
import '../../core/network/api_exception.dart';
import '../../core/theme/tokens.dart';
import '../../core/theme/typography.dart';
import '../../shared/widgets/buttons.dart';
import '../../shared/widgets/common.dart';
import '../../shared/widgets/pressable.dart';
import 'captcha_view.dart';

enum AuthMode { join, login }

final _usernamePattern = RegExp(r'^[A-Za-z0-9._]{3,24}$');

/// Create an account or log in (the web's auth window). Shown in the Me tab when signed out, or as a
/// full-screen page ([asPage]) when an action needs an account.
class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key, this.mode = AuthMode.join, this.reason = '', this.asPage = false});

  final AuthMode mode;
  final String reason;
  final bool asPage;

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  late AuthMode _mode = widget.mode;
  final _user = TextEditingController();
  final _pass = TextEditingController();
  final _userFocus = FocusNode();
  final _passFocus = FocusNode();
  String _error = '';
  bool _busy = false;
  String _captcha = '';
  int _captchaKey = 0; // bump to reload the robot check (tokens are single-use)

  bool get _join => _mode == AuthMode.join;

  @override
  void dispose() {
    _user.dispose();
    _pass.dispose();
    _userFocus.dispose();
    _passFocus.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final session = AppScope.read(context);
    final name = _user.text.trim();
    final pass = _pass.text;
    String error = '';
    FocusNode? focus;
    if (name.isEmpty || pass.isEmpty) {
      error = name.isEmpty && pass.isEmpty ? 'Enter a username and password.' : (name.isEmpty ? 'Enter your username.' : 'Enter your password.');
      focus = name.isEmpty ? _userFocus : _passFocus;
    } else if (_join && !_usernamePattern.hasMatch(name)) {
      error = 'Usernames are 3–24 characters: letters, numbers, dots and underscores.';
      focus = _userFocus;
    } else if (_join && pass.length < 8) {
      error = 'Use at least 8 characters for the password.';
      focus = _passFocus;
    } else if (_join && session.turnstileSiteKey != null && _captcha.isEmpty) {
      error = 'Please complete the “I\'m not a robot” check first.';
    }
    if (error.isNotEmpty) {
      setState(() => _error = error);
      focus?.requestFocus();
      return;
    }
    setState(() {
      _busy = true;
      _error = '';
    });
    try {
      if (_join) {
        await session.register(name, pass, captcha: _captcha);
      } else {
        await session.login(name, pass);
      }
      if (!mounted) return;
      if (_join && widget.reason != 'rate') showToast(context, 'Account created. Search an album to start rating.');
      if (widget.asPage) Navigator.of(context).pop();
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.message;
        _busy = false;
        if (_join) {
          _captcha = '';
          _captchaKey++;
        }
      });
    }
  }

  void _switch() => setState(() {
        _mode = _join ? AuthMode.login : AuthMode.join;
        _error = '';
      });

  @override
  Widget build(BuildContext context) {
    final session = AppScope.of(context);
    final lede = widget.reason == 'rate'
        ? (_join
            ? 'Your rating is ready to save. Create a free account to keep it, and every rating after it.'
            : 'Your rating is ready to save. Log in to keep it.')
        : _join
            ? 'Rate every track you love (and the ones you don\'t). Your taste profile builds itself.'
            : 'Good to have you back.';

    final form = ListView(
      padding: const EdgeInsets.fromLTRB(CrSpace.page, CrSpace.xl, CrSpace.page, CrSpace.xxl),
      children: [
        if (widget.asPage)
          Align(
            alignment: Alignment.centerRight,
            child: CrIconButton(icon: Icons.close_rounded, label: 'Close', onPressed: () => Navigator.of(context).pop()),
          )
        else
          const Align(alignment: Alignment.centerLeft, child: Wordmark()),
        const SizedBox(height: CrSpace.xl),
        Semantics(header: true, child: Text(_join ? 'Create your account' : 'Log in', style: CrText.ui(size: 28, weight: FontWeight.w600, height: 1.15))),
        const SizedBox(height: 8),
        Text(lede, style: CrText.ui(size: 15, color: CrColors.text2)),
        if (_join) ...[
          const SizedBox(height: 16),
          for (final perk in const [
            'Rate albums song by song, in half-stars',
            'Get your Taste DNA: genres, habits, all-time favorites',
            'See how closely your taste matches every listener',
          ])
            Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('•  ', style: CrText.ui(size: 15, color: CrColors.text2)),
                Expanded(child: Text(perk, style: CrText.ui(size: 15, color: CrColors.text2))),
              ]),
            ),
        ],
        const SizedBox(height: 24),
        _Field(
          label: 'Username',
          controller: _user,
          focusNode: _userFocus,
          hint: _join ? '3–24 characters: letters, numbers, dots, underscores.' : null,
          autofill: const [AutofillHints.username],
          onSubmitted: (_) => _passFocus.requestFocus(),
        ),
        const SizedBox(height: 16),
        _Field(
          label: 'Password',
          controller: _pass,
          focusNode: _passFocus,
          obscure: true,
          hint: _join ? 'At least 8 characters.' : null,
          autofill: [_join ? AutofillHints.newPassword : AutofillHints.password],
          onSubmitted: (_) => _submit(),
        ),
        if (_join && session.turnstileSiteKey != null) ...[
          const SizedBox(height: 16),
          CaptchaView(
            key: ValueKey(_captchaKey),
            baseUrl: session.api.baseUrl,
            onToken: (t) => setState(() => _captcha = t),
          ),
        ],
        const SizedBox(height: 8),
        Semantics(
          liveRegion: true,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 22),
            child: Text(_error, style: CrText.ui(size: 14, color: CrColors.danger)),
          ),
        ),
        const SizedBox(height: 12),
        CrButton(label: _join ? 'Create my account' : 'Log in', onPressed: _submit, busy: _busy, large: true, expand: true),
        const SizedBox(height: 12),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(_join ? 'Already have an account? ' : 'New here? ', style: CrText.ui(size: 14, color: CrColors.text2)),
            Pressable(
              onTap: _switch,
              semanticLabel: _join ? 'Log in' : 'Create an account',
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: CrSpace.target),
                child: Align(
                  widthFactor: 1,
                  child: Text(
                    _join ? 'Log in' : 'Create an account',
                    style: CrText.ui(size: 14, weight: FontWeight.w600).copyWith(decoration: TextDecoration.underline),
                  ),
                ),
              ),
            ),
          ],
        ),
      ],
    );

    return Scaffold(body: SafeArea(child: AutofillGroup(child: form)));
  }
}

class _Field extends StatelessWidget {
  const _Field({
    required this.label,
    required this.controller,
    required this.focusNode,
    this.hint,
    this.obscure = false,
    this.autofill = const [],
    this.onSubmitted,
  });

  final String label;
  final TextEditingController controller;
  final FocusNode focusNode;
  final String? hint;
  final bool obscure;
  final List<String> autofill;
  final ValueChanged<String>? onSubmitted;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: CrText.ui(size: 14, weight: FontWeight.w600)),
        const SizedBox(height: 8),
        TextField(
          controller: controller,
          focusNode: focusNode,
          obscureText: obscure,
          autocorrect: false,
          enableSuggestions: !obscure,
          autofillHints: autofill,
          textInputAction: obscure ? TextInputAction.done : TextInputAction.next,
          onSubmitted: onSubmitted,
          style: CrText.ui(size: 16),
          decoration: InputDecoration(constraints: const BoxConstraints(minHeight: 48), semanticCounterText: label),
        ),
        if (hint != null) ...[
          const SizedBox(height: 8),
          Text(hint!, style: CrText.ui(size: 13, color: CrColors.text2)),
        ],
      ],
    );
  }
}
