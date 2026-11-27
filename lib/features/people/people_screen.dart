import 'package:material_ui/material_ui.dart';

import '../../core/app_scope.dart';
import '../../core/theme/tokens.dart';
import '../../core/theme/typography.dart';
import '../../shared/data/repository.dart';
import '../../shared/format.dart';
import '../../shared/nav.dart';
import '../../shared/widgets/async_page.dart';
import '../../shared/widgets/buttons.dart';
import '../../shared/widgets/common.dart';
import '../../shared/widgets/pressable.dart';

/// Listeners, ranked by how closely their taste matches yours when you're signed in.
class PeopleScreen extends StatelessWidget {
  const PeopleScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final session = AppScope.of(context);
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: AsyncPage<List<Person>>(
          reloadKey: session.revision,
          loadingLabel: 'Comparing tastes…',
          load: () => context.repo.people(),
          builder: (context, people, _) {
            final width = MediaQuery.sizeOf(context).width;
            return ListView(
              padding: const EdgeInsets.fromLTRB(CrSpace.page, 28, CrSpace.page, CrSpace.section),
              children: [
                Semantics(
                  header: true,
                  child: Text(session.isLoggedIn ? 'PEOPLE WHO HEAR\nWHAT YOU HEAR' : 'MEET THE\nLISTENERS', style: CrText.signage(width < 400 ? 44 : 54)),
                ),
                const SizedBox(height: 14),
                Text(
                  session.isLoggedIn
                      ? 'Ranked by how closely their ratings and genre fingerprint line up with yours. The more you rate, the sharper this gets.'
                      : 'Create an account and rate a few albums. Crescendo then ranks everyone here by how closely they match your taste.',
                  style: CrText.ui(size: 16, color: CrColors.text2),
                ),
                if (!session.isLoggedIn) ...[
                  const SizedBox(height: 18),
                  Align(alignment: Alignment.centerLeft, child: CrButton(label: 'Find my matches', onPressed: () => requireLogin(context))),
                ],
                const SizedBox(height: 28),
                if (people.isEmpty) const EmptyState('No other listeners have rated anything yet.') else for (final p in people) _PersonRow(person: p),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _PersonRow extends StatelessWidget {
  const _PersonRow({required this.person});

  final Person person;

  @override
  Widget build(BuildContext context) {
    final p = person;
    final sub = [plural(p.ratings, 'rating'), if (p.following) 'following'].join(' · ');
    return Pressable(
      onTap: () => openUser(context, p.username),
      semanticLabel: [
        p.username,
        if (p.topGenres.isNotEmpty) p.topGenres.join(', '),
        sub,
        if (p.match != null) '${p.match!.percent}% taste match',
      ].join(', '),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 16),
        decoration: const BoxDecoration(border: Border(top: BorderSide(color: CrColors.line))),
        child: Row(children: [
          Avatar(name: p.username, size: 48),
          const SizedBox(width: 16),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(p.username, style: CrText.ui(size: 17, weight: FontWeight.w800)),
              Text(p.topGenres.isEmpty ? '—' : p.topGenres.join(' · '), style: CrText.ui(size: 13, color: CrColors.text2)),
              Text(sub, style: CrText.ui(size: 13, color: CrColors.muted)),
            ]),
          ),
          if (p.match != null)
            Container(
              width: 48,
              height: 48,
              alignment: Alignment.center,
              decoration: const BoxDecoration(color: CrColors.sticker, shape: BoxShape.circle),
              child: Text('${p.match!.percent}%', style: CrText.number(size: 13, weight: FontWeight.w800, color: CrColors.onSticker)),
            ),
        ]),
      ),
    );
  }
}
