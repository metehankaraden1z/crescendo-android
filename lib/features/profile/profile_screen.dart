import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../core/app_scope.dart';
import '../../core/network/api_exception.dart';
import '../../core/theme/tokens.dart';
import '../../core/theme/typography.dart';
import '../../shared/data/repository.dart';
import '../../shared/format.dart';
import '../../shared/nav.dart';
import '../../shared/widgets/album_card.dart';
import '../../shared/widgets/async_page.dart';
import '../../shared/widgets/buttons.dart';
import '../../shared/widgets/common.dart';
import '../../shared/widgets/cover.dart';
import '../../shared/widgets/feed_item.dart';
import '../../shared/widgets/pressable.dart';
import '../../shared/widgets/stars.dart';
import '../album/album_screen.dart' show BackRow;
import '../shell/app_shell.dart';
import 'account_sheet.dart';

/// A listener's page and Taste DNA. [isTab] when it is your own page in the Me tab.
class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key, required this.username, this.isTab = false});

  final String username;
  final bool isTab;

  @override
  Widget build(BuildContext context) {
    final session = AppScope.of(context);
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: AsyncPage<ProfileData>(
          reloadKey: session.revision,
          load: () => context.repo.user(username),
          builder: (context, d, reload) => _ProfileBody(data: d, reload: reload),
        ),
      ),
    );
  }
}

class _ProfileBody extends StatefulWidget {
  const _ProfileBody({required this.data, required this.reload});

  final ProfileData data;
  final Future<void> Function() reload;

  @override
  State<_ProfileBody> createState() => _ProfileBodyState();
}

class _ProfileBodyState extends State<_ProfileBody> {
  bool _followBusy = false;

  ProfileData get d => widget.data;

  Future<void> _toggleFollow() async {
    if (!await requireLogin(context)) return;
    if (!mounted) return;
    setState(() => _followBusy = true);
    try {
      await context.repo.setFollowing(d.username, !d.isFollowing);
      if (!mounted) return;
      AppScope.read(context).touch(); // reloads this page and the home feed
    } on ApiException catch (e) {
      if (mounted) showToast(context, e.message, error: true);
    } finally {
      if (mounted) setState(() => _followBusy = false);
    }
  }

  Future<void> _editBio() async {
    final controller = TextEditingController(text: d.bio);
    final saved = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      useRootNavigator: true,
      builder: (sheet) => Padding(
        padding: EdgeInsets.fromLTRB(20, 24, 20, MediaQuery.viewInsetsOf(sheet).bottom + 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Edit bio', style: CrText.ui(size: 24, weight: FontWeight.w800)),
            const SizedBox(height: 6),
            Text('A line or two about what you listen to.', style: CrText.ui(size: 15, color: CrColors.text2)),
            const SizedBox(height: 16),
            TextField(controller: controller, maxLength: 280, minLines: 3, maxLines: 5, autofocus: true, style: CrText.ui(size: 16)),
            const SizedBox(height: 8),
            CrButton(label: 'Save', expand: true, large: true, onPressed: () => Navigator.of(sheet).pop(true)),
          ],
        ),
      ),
    );
    if (saved != true || !mounted) return;
    try {
      await context.repo.updateBio(controller.text);
      if (mounted) AppScope.read(context).touch();
    } on ApiException catch (e) {
      if (mounted) showToast(context, e.message, error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final session = AppScope.of(context);
    final me = d.isMe;
    final width = MediaQuery.sizeOf(context).width;

    final stats = [
      (d.songs, 'Songs'),
      (d.albums, 'Albums'),
      (d.artists, 'Artists'),
      (d.followers, 'Followers'),
      (d.following, 'Following'),
    ];

    Widget? side;
    if (me) {
      side = Wrap(spacing: 8, runSpacing: 8, children: [
        CrButton.ghost(label: 'Edit bio', onPressed: _editBio),
        CrButton.ghost(label: 'Account', onPressed: () => showAccountSheet(context)),
        CrButton.quiet(label: 'Log out', onPressed: () => session.logout()),
      ]);
    } else {
      side = Wrap(
        spacing: 16,
        runSpacing: 12,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          if (d.match != null) _MatchRing(percent: d.match!.percent),
          if (d.match != null)
            SizedBox(
              width: math.min(220, width - 180),
              child: Text(
                [
                  d.match!.sharedGenres.isNotEmpty ? 'You both love ${d.match!.sharedGenres.take(3).join(', ')}' : 'Rate more to sharpen this',
                  if (d.match!.common > 0) '${plural(d.match!.common, 'rating')} in common',
                ].join(' · '),
                style: CrText.ui(size: 13, color: CrColors.text2),
              ),
            ),
          if (!session.isLoggedIn)
            CrButton.ghost(label: 'See your match %', onPressed: () => requireLogin(context))
          else
            CrButton(
              label: d.isFollowing ? 'Following' : 'Follow',
              kind: d.isFollowing ? CrButtonKind.ghost : CrButtonKind.primary,
              selected: d.isFollowing,
              busy: _followBusy,
              onPressed: _toggleFollow,
            ),
        ],
      );
    }

    return ListView(
      padding: const EdgeInsets.only(bottom: CrSpace.section),
      children: [
        const BackRow(),
        Padding(
          padding: const EdgeInsets.fromLTRB(CrSpace.page, 16, CrSpace.page, 0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Avatar(name: d.username, size: 96),
              const SizedBox(height: 18),
              Semantics(header: true, child: Text(CrText.upper(d.username), style: CrText.signage(width < 400 ? 44 : 56))),
              const SizedBox(height: 12),
              Text('Listener since ${monthYear(d.joined)}', style: CrText.ui(size: 13, color: CrColors.muted)),
              if (d.bio.isNotEmpty || me) ...[
                const SizedBox(height: 10),
                Text(
                  d.bio.isNotEmpty ? d.bio : "Add a bio so people know what you're into.",
                  style: CrText.ui(size: 16, color: d.bio.isNotEmpty ? CrColors.text2 : CrColors.muted),
                ),
              ],
              const SizedBox(height: 14),
              Wrap(spacing: 22, runSpacing: 6, children: [
                for (final (n, label) in stats)
                  Text.rich(TextSpan(children: [
                    TextSpan(text: fmtCount(n), style: CrText.number(size: 15, weight: FontWeight.w800)),
                    TextSpan(text: ' $label'),
                  ]), style: CrText.ui(size: 15, color: CrColors.text2)),
              ]),
              const SizedBox(height: 18),
              side,
            ],
          ),
        ),
        if (d.isEmpty)
          Section(
            top: 28,
            child: me
                ? EmptyState('Your Taste DNA appears once you start rating.',
                    action: CrButton(label: 'Rate your first album', onPressed: () => AppShell.of(context).select(1)))
                : const EmptyState('No ratings yet.'),
          )
        else ...[
          Section(
            top: 28,
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              SectionHead(me ? 'What your ears are into' : 'What ${d.username} is into'),
              _GenreFingerprint(genres: d.genres),
              const SizedBox(height: 24),
              _SongRatings(data: d),
            ]),
          ),
          if (me && d.inProgress.isNotEmpty)
            Section(top: 32, child: Column(children: [const SectionHead('Continue rating'), for (final p in d.inProgress) ProgressCard(album: p)])),
          if (d.topAlbums.isNotEmpty)
            Section(top: 32, child: Column(children: [const SectionHead('Top albums'), AlbumGrid(albums: d.topAlbums, stickerMine: true)])),
          if (d.topSongs.isNotEmpty)
            Section(
              top: 32,
              child: Column(children: [
                const SectionHead('Top songs'),
                for (final (i, s) in d.topSongs.indexed)
                  Pressable(
                    onTap: () => openAlbum(context, s.albumId),
                    semanticLabel: '${i + 1}. ${s.title} by ${s.artist}, from ${s.albumTitle}, ${fmtScore(s.score)} of 5',
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      child: Row(children: [
                        SizedBox(width: 26, child: Text('${i + 1}', textAlign: TextAlign.right, style: CrText.number(size: 15, weight: FontWeight.w400, color: CrColors.muted))),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            Text(s.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: CrText.ui(size: 15, weight: FontWeight.w600)),
                            Text('${s.artist} · ${s.albumTitle}', maxLines: 1, overflow: TextOverflow.ellipsis, style: CrText.ui(size: 13, color: CrColors.muted)),
                          ]),
                        ),
                        Stars(value: s.score, size: 15),
                      ]),
                    ),
                  ),
              ]),
            ),
          if (d.topArtists.isNotEmpty)
            Section(
              top: 32,
              child: Column(children: [
                const SectionHead('Top artists'),
                for (final a in d.topArtists)
                  Pressable(
                    onTap: () => openArtist(context, a.id),
                    semanticLabel: '${a.name}, ${plural(a.n, 'rating')}, ${fmtScore(a.score)} of 5',
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 6),
                      child: Row(children: [
                        SizedBox(
                          width: 52,
                          child: a.coverAlbum != null ? Cover(albumId: a.coverAlbum, title: a.name, round: true) : Avatar(name: a.name, size: 52),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            Text(a.name, style: CrText.ui(size: 15, weight: FontWeight.w700)),
                            Text(plural(a.n, 'rating'), style: CrText.ui(size: 13, color: CrColors.muted)),
                          ]),
                        ),
                        ScoreLine(value: a.score, precise: a.score),
                      ]),
                    ),
                  ),
              ]),
            ),
          if (d.recent.isNotEmpty)
            Section(top: 32, child: Column(children: [const SectionHead('Recent activity'), Feed(events: d.recent)])),
        ],
        if (d.listenLater.isNotEmpty)
          Section(top: 32, child: Column(children: [const SectionHead('Listen later'), AlbumGrid(albums: d.listenLater)])),
      ],
    );
  }
}

/// Taste match: an orange disc with the percentage (current selection / score colour).
class _MatchRing extends StatelessWidget {
  const _MatchRing({required this.percent});

  final int percent;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: '$percent% taste match',
      excludeSemantics: true,
      child: Container(
        width: 108,
        height: 108,
        decoration: const BoxDecoration(color: CrColors.sticker, shape: BoxShape.circle),
        child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
          Text('$percent%', style: CrText.number(size: 30, weight: FontWeight.w800, color: CrColors.onSticker)),
          Text('taste match', style: CrText.ui(size: 11, weight: FontWeight.w700, color: CrColors.onSticker, height: 1.1)),
        ]),
      ),
    );
  }
}

class _GenreFingerprint extends StatelessWidget {
  const _GenreFingerprint({required this.genres});

  final List<({String name, double weight})> genres;

  @override
  Widget build(BuildContext context) {
    final sum = genres.fold<double>(0, (s, g) => s + g.weight);
    return Padding(
      padding: const EdgeInsets.only(top: 4), // sits right under the section's own rule
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('Genre fingerprint', style: CrText.ui(size: 18, weight: FontWeight.w800)),
        const SizedBox(height: 4),
        Text("Share of taste by genre, weighted toward what's rated highest.", style: CrText.ui(size: 14, color: CrColors.text2)),
        const SizedBox(height: 14),
        if (genres.isEmpty)
          Text('No genre data yet for the rated albums.', style: CrText.ui(size: 14, color: CrColors.muted))
        else
          for (final g in genres)
            Semantics(
              label: '${g.name}, ${sum == 0 ? 0 : (g.weight / sum * 100).round()}% of taste',
              excludeSemantics: true,
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Row(children: [
                  SizedBox(width: 118, child: Text(g.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: CrText.ui(size: 14, color: CrColors.text2))),
                  const SizedBox(width: 10),
                  Expanded(
                    child: SizedBox(
                      height: 12,
                      child: Stack(fit: StackFit.expand, children: [
                        const ColoredBox(color: CrColors.surface3),
                        FractionallySizedBox(alignment: Alignment.centerLeft, widthFactor: g.weight.clamp(0, 1), child: const ColoredBox(color: CrColors.text2)),
                      ]),
                    ),
                  ),
                  SizedBox(
                    width: 44,
                    child: Text('${sum == 0 ? 0 : (g.weight / sum * 100).round()}%', textAlign: TextAlign.right, style: CrText.number(size: 13, weight: FontWeight.w400, color: CrColors.text2)),
                  ),
                ]),
              ),
            ),
      ]),
    );
  }
}

class _SongRatings extends StatelessWidget {
  const _SongRatings({required this.data});

  final ProfileData data;

  @override
  Widget build(BuildContext context) {
    final dist = data.distribution.length == 10 ? data.distribution : List.filled(10, 0);
    final total = dist.fold<int>(0, (s, n) => s + n);
    final maxBar = math.max(1, dist.reduce(math.max));
    String verdict = '';
    if (total >= 5 && data.average != null) {
      final high = dist.sublist(7).fold<int>(0, (s, n) => s + n) / total;
      final low = dist.sublist(0, 4).fold<int>(0, (s, n) => s + n) / total;
      final mode = dist.indexOf(maxBar) + 1;
      if (data.average! >= 7.6) {
        verdict = 'Generous ear: ${(high * 100).round()}% of song ratings are 4 stars or higher';
      } else if (data.average! <= 5.2) {
        verdict = 'Tough critic: ${(low * 100).round()}% of song ratings are 2 stars or lower';
      } else {
        verdict = 'Balanced listener: most often rates songs ${fmtScore(mode)}';
      }
    }
    return Container(
      padding: const EdgeInsets.only(top: 14),
      decoration: const BoxDecoration(border: Border(top: BorderSide(color: CrColors.line))),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Text('Song ratings', style: CrText.ui(size: 18, weight: FontWeight.w800)),
        const SizedBox(height: 4),
        Text('How ${plural(total, 'song rating')} are spread across the 5-star scale.', style: CrText.ui(size: 14, color: CrColors.text2)),
        const SizedBox(height: 16),
        Semantics(
          label: 'Rating distribution: ${[for (var i = 0; i < 10; i++) '${fmtScore(i + 1)} stars ${dist[i]}'].join(', ')}',
          excludeSemantics: true,
          child: Container(
            height: 150,
            decoration: const BoxDecoration(border: Border(bottom: BorderSide(color: CrColors.line2))),
            child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
              for (var i = 0; i < 10; i++)
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 1.5),
                    child: FractionallySizedBox(
                      heightFactor: dist[i] / maxBar,
                      child: const DecoratedBox(
                        decoration: BoxDecoration(color: CrColors.text2, borderRadius: BorderRadius.vertical(top: Radius.circular(2))),
                      ),
                    ),
                  ),
                ),
            ]),
          ),
        ),
        const SizedBox(height: 6),
        ExcludeSemantics(
          child: Row(children: [
            for (var i = 0; i < 10; i++)
              Expanded(child: Text(i.isOdd ? '${(i + 1) ~/ 2}' : '', textAlign: TextAlign.center, style: CrText.number(size: 12, weight: FontWeight.w400, color: CrColors.text2))),
          ]),
        ),
        const SizedBox(height: 12),
        Row(children: [
          Expanded(
            child: Text.rich(TextSpan(children: [
              const TextSpan(text: 'Average '),
              TextSpan(text: fmtScore(data.average), style: CrText.ui(size: 14, weight: FontWeight.w800, color: CrColors.text)),
              const TextSpan(text: ' of 5'),
            ]), style: CrText.ui(size: 14, color: CrColors.text2)),
          ),
          Text(plural(total, 'song'), style: CrText.ui(size: 14, color: CrColors.text2)),
        ]),
        if (verdict.isNotEmpty)
          Container(
            margin: const EdgeInsets.only(top: 16),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: CrColors.surface2,
              borderRadius: BorderRadius.circular(CrRadius.control),
              border: Border.all(color: CrColors.line2),
            ),
            child: Text(verdict, style: CrText.ui(size: 15, weight: FontWeight.w600)),
          ),
      ]),
    );
  }
}
