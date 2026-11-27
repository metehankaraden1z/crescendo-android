import 'package:material_ui/material_ui.dart';

import '../../core/app_scope.dart';
import '../../core/theme/tokens.dart';
import '../../core/theme/typography.dart';
import '../../shared/data/repository.dart';
import '../../shared/format.dart';
import '../../shared/models/models.dart';
import '../../shared/nav.dart';
import '../../shared/widgets/album_card.dart';
import '../../shared/widgets/async_page.dart';
import '../../shared/widgets/buttons.dart';
import '../../shared/widgets/common.dart';
import '../../shared/widgets/cover.dart';
import '../../shared/widgets/feed_item.dart';
import '../../shared/widgets/pressable.dart';
import '../../shared/widgets/search_box.dart';
import '../../shared/widgets/sticker.dart';
import '../shell/app_shell.dart';

/// Home: the shop window when signed out (landing), "What are we rating today?" when signed in.
class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final session = AppScope.of(context);
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: AsyncPage<HomeData>(
          reloadKey: session.revision,
          load: () => context.repo.home(),
          initial: session.isLoggedIn ? null : const _Landing(data: null),
          builder: (context, data, _) => session.isLoggedIn ? _Welcome(data: data) : _Landing(data: data),
        ),
      ),
    );
  }
}

/// Wordmark on the left; "Join free" on the right when signed out (the web's phone top bar).
class TopBar extends StatelessWidget {
  const TopBar({super.key});

  @override
  Widget build(BuildContext context) {
    final session = AppScope.of(context);
    return Container(
      height: 60,
      padding: const EdgeInsets.symmetric(horizontal: CrSpace.page),
      decoration: const BoxDecoration(border: Border(bottom: BorderSide(color: CrColors.line))),
      child: Row(
        children: [
          const Wordmark(size: 21),
          const Spacer(),
          if (!session.isLoggedIn) CrButton(label: 'Join free', onPressed: () => requireLogin(context)),
        ],
      ),
    );
  }
}

void _search(BuildContext context, String q) {
  if (q.isNotEmpty) AppShell.of(context).search(q);
}

// ---------------------------------------------------------------- landing (signed out)

class _Landing extends StatefulWidget {
  const _Landing({required this.data});

  final HomeData? data;

  @override
  State<_Landing> createState() => _LandingState();
}

class _LandingState extends State<_Landing> {
  final _q = TextEditingController();

  @override
  void dispose() {
    _q.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final data = widget.data;
    return ListView(
      padding: const EdgeInsets.only(bottom: CrSpace.section),
      children: [
        const TopBar(),
        Padding(
          padding: const EdgeInsets.fromLTRB(CrSpace.page, 36, CrSpace.page, 0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Semantics(header: true, child: Text('EVERY SONG\nGETS A SCORE.', style: CrText.signage(54))),
              const SizedBox(height: 18),
              Text(
                'Search any album, give each track its own rating in half-stars, and Crescendo turns your ratings into a profile of your taste.',
                style: CrText.ui(size: 17, color: CrColors.text2),
              ),
              const SizedBox(height: 24),
              SearchBox(controller: _q, onSubmit: (q) => _search(context, q)),
              const SizedBox(height: 6),
              Wrap(
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 12,
                children: [
                  Text('Try', style: CrText.ui(size: 14, color: CrColors.muted)),
                  for (final t in const ['Blonde', 'Kid A', 'Rumours', 'To Pimp a Butterfly'])
                    TextLink(label: t, size: 14, onTap: () => _search(context, t)),
                ],
              ),
              const SizedBox(height: 28),
              _Bin(data: data),
            ],
          ),
        ),
        if (data != null && data.recent.isNotEmpty) ...[
          Section(child: Column(children: [const SectionHead('Fresh ratings'), Feed(events: data.recent.take(6).toList())])),
          if (data.topRated.isNotEmpty)
            Section(child: Column(children: [const SectionHead('Highest rated'), AlbumGrid(albums: data.topRated, limit: 4)])),
        ],
        Section(
          child: Container(
            padding: const EdgeInsets.only(top: 32),
            decoration: const BoxDecoration(border: Border(top: BorderSide(color: CrColors.text, width: 2))),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('START WITH A RECORD\nYOU KNOW BY HEART.', style: CrText.signage(36)),
                const SizedBox(height: 10),
                Text('Free, no ads, and nothing deciding what you should like.', style: CrText.ui(size: 16, color: CrColors.text2)),
                const SizedBox(height: 18),
                CrButton(label: 'Create a free account', large: true, onPressed: () => requireLogin(context)),
              ],
            ),
          ),
        ),
        const _Credits(),
      ],
    );
  }
}

/// The shop window: six real records from the shelf, each wearing its community score.
class _Bin extends StatelessWidget {
  const _Bin({required this.data});

  final HomeData? data;

  @override
  Widget build(BuildContext context) {
    final seen = <String>{};
    final records = <AlbumSummary>[];
    for (final a in [...?data?.trending, ...?data?.topRated]) {
      if (seen.add(a.id) && records.length < 6) records.add(a);
    }
    if (data != null && records.length < 3) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        LayoutBuilder(builder: (context, box) {
          const gap = 8.0;
          final w = (box.maxWidth - gap * 2) / 3;
          return Wrap(
            spacing: gap,
            runSpacing: gap,
            children: [
              for (var i = 0; i < 6; i++)
                Transform.translate(
                  offset: Offset(0, i % 3 == 1 ? 18 : 0), // the middle column sits lower, like a flipped bin
                  child: SizedBox(
                    width: w,
                    child: i < records.length
                        ? Pressable(
                            onTap: () => openAlbum(context, records[i].id),
                            semanticLabel: '${records[i].title} by ${records[i].artist}'
                                '${records[i].avg != null ? ', average ${fmtScore(records[i].avg)} of 5' : ''}',
                            child: Cover(
                              albumId: records[i].id,
                              title: records[i].title,
                              sticker: records[i].avg == null ? null : ScoreSticker(value: records[i].avg!, size: 38),
                            ),
                          )
                        : const AspectRatio(aspectRatio: 1, child: ColoredBox(color: CrColors.surface2)),
                  ),
                ),
            ],
          );
        }),
        const SizedBox(height: 26),
        Text('On the shelf right now: what listeners are rating on Crescendo, with their average scores.',
            style: CrText.ui(size: 14, color: CrColors.muted)),
      ],
    );
  }
}

class _Credits extends StatelessWidget {
  const _Credits();

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(CrSpace.page, 48, CrSpace.page, 0),
        child: Text('Music data from MusicBrainz · Cover art from the Cover Art Archive',
            style: CrText.ui(size: 13, color: CrColors.text2)),
      );
}

// ---------------------------------------------------------------- welcome (signed in)

class _Welcome extends StatefulWidget {
  const _Welcome({required this.data});

  final HomeData data;

  @override
  State<_Welcome> createState() => _WelcomeState();
}

class _WelcomeState extends State<_Welcome> {
  final _q = TextEditingController();

  @override
  void dispose() {
    _q.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final d = widget.data;
    final name = AppScope.of(context).username;
    final fresh = d.songs == 0 && d.albums == 0;
    final shell = AppShell.of(context);
    return ListView(
      padding: const EdgeInsets.only(bottom: CrSpace.section),
      children: [
        const TopBar(),
        Padding(
          padding: const EdgeInsets.fromLTRB(CrSpace.page, 28, CrSpace.page, 0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Semantics(
                header: true,
                child: Text(fresh ? "Let's rate your first album, $name." : 'What are we rating today, $name?',
                    style: CrText.ui(size: 28, weight: FontWeight.w800, height: 1.15)),
              ),
              const SizedBox(height: 18),
              SearchBox(controller: _q, hint: 'Search an album to rate', onSubmit: (q) => _search(context, q)),
              if (!fresh) ...[
                const SizedBox(height: 10),
                Wrap(
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 18,
                  children: [
                    _Stat(d.songs, 'songs'),
                    _Stat(d.albums, 'albums'),
                    _Stat(d.artists, 'artists rated'),
                    TextLink(label: 'See my Taste DNA', accent: true, onTap: () => shell.select(3)),
                  ],
                ),
              ],
            ],
          ),
        ),
        if (d.inProgress.isNotEmpty)
          Section(
            top: 28,
            child: Column(children: [const SectionHead('Continue rating'), for (final p in d.inProgress) ProgressCard(album: p)]),
          ),
        if (d.trending.isNotEmpty) ...[
          const Section(child: SectionHead('Hot on Crescendo')),
          AlbumScroller(albums: d.trending),
        ] else
          const Section(child: EmptyState('Nothing trending yet. Your ratings could start it.')),
        Section(
          top: 24,
          child: Column(children: [
            const SectionHead('From people you follow'),
            if (d.followingFeed.isEmpty)
              EmptyState("You're not following anyone yet.",
                  action: CrButton.ghost(label: 'Find listeners like you', onPressed: () => shell.select(2)))
            else
              Feed(events: d.followingFeed),
          ]),
        ),
        Section(child: Column(children: [const SectionHead('Everyone'), Feed(events: d.recent.take(10).toList())])),
        const _Credits(),
      ],
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat(this.n, this.label);

  final int n;
  final String label;

  @override
  Widget build(BuildContext context) => Text.rich(
        TextSpan(children: [
          TextSpan(text: fmtCount(n), style: CrText.number(size: 15, weight: FontWeight.w700)),
          TextSpan(text: ' $label'),
        ]),
        style: CrText.ui(size: 15, color: CrColors.text2),
      );
}
