import 'package:material_ui/material_ui.dart';

import '../../core/app_scope.dart';
import '../../core/network/api_exception.dart';
import '../../core/theme/tokens.dart';
import '../../core/theme/typography.dart';
import '../../shared/widgets/buttons.dart';
import '../../shared/widgets/common.dart';

/// Account settings (the web's Account window): change or set a password, sign out everywhere, delete.
Future<void> showAccountSheet(BuildContext context) => showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useRootNavigator: true,
      builder: (_) => const _AccountSheet(),
    );

class _AccountSheet extends StatefulWidget {
  const _AccountSheet();

  @override
  State<_AccountSheet> createState() => _AccountSheetState();
}

class _AccountSheetState extends State<_AccountSheet> {
  final _current = TextEditingController();
  final _next = TextEditingController();
  final _delete = TextEditingController();
  String _pwError = '';
  String _delError = '';
  bool _pwBusy = false;
  bool _delBusy = false;

  @override
  void dispose() {
    _current.dispose();
    _next.dispose();
    _delete.dispose();
    super.dispose();
  }

  Future<void> _changePassword(bool hasPassword) async {
    if (_next.text.length < 8) {
      setState(() => _pwError = 'Use at least 8 characters for the new password.');
      return;
    }
    setState(() {
      _pwBusy = true;
      _pwError = '';
    });
    final session = AppScope.read(context);
    try {
      final user = await session.api.changePassword(_current.text, _next.text);
      session.setUser(user);
      if (!mounted) return;
      Navigator.of(context).pop();
      showToast(context, hasPassword ? 'Password changed. Other devices were signed out.' : 'Password set.');
    } on ApiException catch (e) {
      if (mounted) setState(() => _pwError = e.message);
    } finally {
      if (mounted) setState(() => _pwBusy = false);
    }
  }

  Future<void> _logoutEverywhere() async {
    final session = AppScope.read(context);
    try {
      await session.api.logoutEverywhere();
    } on ApiException catch (e) {
      if (mounted) showToast(context, e.message, error: true);
      return;
    }
    session.setUser(null);
    if (!mounted) return;
    Navigator.of(context).pop();
    showToast(context, 'Signed out of every device.');
  }

  Future<void> _deleteAccount(bool hasPassword) async {
    setState(() {
      _delBusy = true;
      _delError = '';
    });
    final session = AppScope.read(context);
    try {
      await session.api.deleteAccount(password: hasPassword ? _delete.text : null, confirm: hasPassword ? null : _delete.text);
    } on ApiException catch (e) {
      if (mounted) {
        setState(() {
          _delError = e.message;
          _delBusy = false;
        });
      }
      return;
    }
    session.setUser(null);
    if (!mounted) return;
    Navigator.of(context).pop();
    showToast(context, 'Your account was deleted.');
  }

  @override
  Widget build(BuildContext context) {
    final session = AppScope.of(context);
    final pw = session.hasPassword;
    final google = (session.user?['google'] as bool?) ?? false;

    Widget field(String label, TextEditingController c, {bool obscure = true}) => Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: CrText.ui(size: 14, weight: FontWeight.w600)),
            const SizedBox(height: 6),
            TextField(controller: c, obscureText: obscure, autocorrect: false, enableSuggestions: false, style: CrText.ui(size: 16)),
            const SizedBox(height: 14),
          ],
        );

    Widget section(String title, String? text, List<Widget> children, {bool danger = false}) => Container(
          margin: const EdgeInsets.only(top: 20),
          padding: const EdgeInsets.only(top: 20),
          decoration: const BoxDecoration(border: Border(top: BorderSide(color: CrColors.line))),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Text(title, style: CrText.ui(size: 18, weight: FontWeight.w800, color: danger ? CrColors.danger : CrColors.text)),
            if (text != null) ...[
              const SizedBox(height: 6),
              Text(text, style: CrText.ui(size: 14, color: CrColors.text2)),
            ],
            const SizedBox(height: 14),
            ...children,
          ]),
        );

    return SafeArea(
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(20, 24, 20, MediaQuery.viewInsetsOf(context).bottom + 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(children: [
              Expanded(child: Text('Account', style: CrText.ui(size: 26, weight: FontWeight.w800))),
              CrIconButton(icon: Icons.close_rounded, label: 'Close', onPressed: () => Navigator.of(context).pop()),
            ]),
            const SizedBox(height: 6),
            Text.rich(TextSpan(children: [
              const TextSpan(text: 'Signed in as '),
              TextSpan(text: session.username, style: CrText.ui(size: 15, weight: FontWeight.w800)),
              TextSpan(text: google ? ' · linked to Google.' : '.'),
            ]), style: CrText.ui(size: 15, color: CrColors.text2)),
            section(pw ? 'Change password' : 'Set a password', pw ? null : 'You sign in with Google. A password lets you log in with your username too.', [
              if (pw) field('Current password', _current),
              field('New password', _next),
              Text('At least 8 characters. Other devices get signed out.', style: CrText.ui(size: 13, color: CrColors.text2)),
              Semantics(liveRegion: true, child: Padding(padding: const EdgeInsets.symmetric(vertical: 8), child: Text(_pwError, style: CrText.ui(size: 14, color: CrColors.danger)))),
              CrButton(label: pw ? 'Change password' : 'Set password', expand: true, busy: _pwBusy, onPressed: () => _changePassword(pw)),
            ]),
            section('Sessions', 'Lost a device or used a shared computer? Sign out of Crescendo everywhere, including here.', [
              CrButton.ghost(label: 'Sign out of all devices', expand: true, onPressed: _logoutEverywhere),
            ]),
            section('Delete account', "Permanently deletes your account and every rating, review, follow and list. This can't be undone.", [
              field(pw ? 'Password' : 'Type ${session.username} to confirm', _delete, obscure: pw),
              Semantics(liveRegion: true, child: Padding(padding: const EdgeInsets.only(bottom: 8), child: Text(_delError, style: CrText.ui(size: 14, color: CrColors.danger)))),
              CrButton(label: 'Delete my account', kind: CrButtonKind.danger, expand: true, busy: _delBusy, onPressed: () => _deleteAccount(pw)),
            ], danger: true),
          ],
        ),
      ),
    );
  }
}
