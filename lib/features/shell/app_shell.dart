import 'package:material_ui/material_ui.dart';

import '../../core/app_scope.dart';
import '../../core/theme/tokens.dart';
import '../../core/theme/typography.dart';
import '../../shared/widgets/pressable.dart';
import '../auth/auth_screen.dart';
import '../home/home_screen.dart';
import '../people/people_screen.dart';
import '../profile/profile_screen.dart';
import '../search/search_screen.dart';

/// Home · Search · People · Me (or Log in): the web's phone tab bar. Each tab keeps its own page stack,
/// so albums, artists and profiles open inside the tab with the bar still on screen.
class AppShell extends StatefulWidget {
  const AppShell({super.key});

  /// Lets any screen switch tabs (e.g. the Home search box opens Search with the query).
  static AppShellState of(BuildContext context) => context.findAncestorStateOfType<AppShellState>()!;

  @override
  State<AppShell> createState() => AppShellState();
}

class AppShellState extends State<AppShell> {
  int _tab = 0;
  final _navigators = List.generate(4, (_) => GlobalKey<NavigatorState>());
  final searchRequest = ValueNotifier<String?>(null);

  void select(int tab) {
    if (tab == _tab) {
      _navigators[tab].currentState?.popUntil((r) => r.isFirst); // tapping the current tab goes to its top
    } else {
      setState(() => _tab = tab);
    }
  }

  /// Open the Search tab and run [query].
  void search(String query) {
    _navigators[1].currentState?.popUntil((r) => r.isFirst);
    searchRequest.value = query;
    setState(() => _tab = 1);
  }

  @override
  void dispose() {
    searchRequest.dispose();
    super.dispose();
  }

  Widget _tabRoot(int i, Widget root) => Navigator(
        key: _navigators[i],
        onGenerateRoute: (_) => MaterialPageRoute(builder: (_) => root),
      );

  @override
  Widget build(BuildContext context) {
    final session = AppScope.of(context);
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop) return;
        final nav = _navigators[_tab].currentState;
        if (nav != null && nav.canPop()) {
          nav.pop();
        } else if (_tab != 0) {
          setState(() => _tab = 0);
        } else {
          Navigator.of(context).maybePop();
        }
      },
      child: Scaffold(
        body: IndexedStack(
          index: _tab,
          children: [
            _tabRoot(0, const HomeScreen()),
            _tabRoot(1, SearchScreen(request: searchRequest)),
            _tabRoot(2, const PeopleScreen()),
            _tabRoot(3, const _MeTab()),
          ],
        ),
        bottomNavigationBar: _TabBar(
          index: _tab,
          onSelect: select,
          meLabel: session.isLoggedIn ? 'Me' : 'Log in',
        ),
      ),
    );
  }
}

/// The Me tab follows the session: your profile when signed in, the log-in form when not.
/// (It decides on every build, because the tab's navigator keeps its first page.)
class _MeTab extends StatelessWidget {
  const _MeTab();

  @override
  Widget build(BuildContext context) {
    final session = AppScope.of(context);
    return session.isLoggedIn
        ? ProfileScreen(key: ValueKey(session.username), username: session.username, isTab: true)
        : const AuthScreen(mode: AuthMode.login);
  }
}

class _TabBar extends StatelessWidget {
  const _TabBar({required this.index, required this.onSelect, required this.meLabel});

  final int index;
  final ValueChanged<int> onSelect;
  final String meLabel;

  @override
  Widget build(BuildContext context) {
    final items = [
      (icon: Icons.home_outlined, label: 'Home'),
      (icon: Icons.search_rounded, label: 'Search'),
      (icon: Icons.people_outline_rounded, label: 'People'),
      (icon: Icons.person_outline_rounded, label: meLabel),
    ];
    return DecoratedBox(
      decoration: const BoxDecoration(color: CrColors.bg, border: Border(top: BorderSide(color: CrColors.line))),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: 64,
          child: Row(
            children: [
              for (final (i, item) in items.indexed)
                Expanded(
                  child: Semantics(
                    button: true,
                    selected: i == index,
                    label: item.label,
                    excludeSemantics: true,
                    child: Pressable(
                      onTap: () => onSelect(i),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(item.icon, size: 24, color: i == index ? CrColors.sticker : CrColors.muted),
                          const SizedBox(height: 2),
                          Text(item.label, style: CrText.ui(size: 12, weight: FontWeight.w600, color: i == index ? CrColors.sticker : CrColors.muted, height: 1.2)),
                        ],
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
