import 'package:material_ui/material_ui.dart';

import '../../core/app_scope.dart';
import '../../core/network/api_exception.dart';
import '../../core/theme/tokens.dart';
import '../../core/theme/typography.dart';
import '../../shared/data/repository.dart';
import '../../shared/format.dart';
import '../../shared/nav.dart';
import '../../shared/widgets/async_page.dart';
import '../../shared/widgets/buttons.dart';
import '../../shared/widgets/common.dart';
import '../../shared/widgets/cover.dart';
import '../../shared/widgets/pressable.dart';
import '../../shared/widgets/stars.dart';
import '../../shared/widgets/sticker.dart';
import '../shell/app_shell.dart';
import 'rate_session_screen.dart';

/// The record pulled from the bin: the back of the sleeve, where every track gets its own score.
class AlbumScreen extends StatelessWidget {
  const AlbumScreen({super.key, required this.id, this.startRating = false});

  final String id;
  final bool startRating;

  @override
  Widget build(BuildContext context) {
    final session = AppScope.of(context);
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: AsyncPage<AlbumDetail>(
          reloadKey: session.username, // signing in brings your own ratings in
          loadingLabel: 'Pulling the tracklist from MusicBrainz…',
          load: () => context.repo.album(id),
          builder: (context, d, reload) => _AlbumBody(album: d, startRating: startRating, reload: reload),
        ),
      ),
    );
  }
}

/// A back button row for pushed pages.
class BackRow extends StatelessWidget {
  const BackRow({super.key});

  @override
  Widget build(BuildContext context) {
    if (!Navigator.of(context).canPop()) return const SizedBox(height: 12);
    return Padding(
      padding: const EdgeInsets.fromLTRB(CrSpace.page - 4, 8, CrSpace.page, 0),
      child: Align(
        alignment: Alignment.centerLeft,
        child: Pressable(
          onTap: () => Navigator.of(context).maybePop(),
          semanticLabel: 'Back',
          child: const SizedBox(
            width: CrSpace.target,
            height: CrSpace.target,
            child: Icon(Icons.arrow_back_rounded, color: CrColors.text),
          ),
        ),
      ),
    );
  }
}

class _AlbumBody extends StatefulWidget {
  const _AlbumBody({required this.album, required this.startRating, required this.reload});

  final AlbumDetail album;
  final bool startRating;
  final Future<void> Function() reload;

  @override
  State<_AlbumBody> createState() => _AlbumBodyState();
}

class _AlbumBodyState extends State<_AlbumBody> {
  late final TextEditingController _review = TextEditingController(text: widget.album.myReview);
  bool _savingReview = false;

  AlbumDetail get a => widget.album;

  @override
  void initState() {
    super.initState();
    if (widget.startRating && a.tracks.isNotEmpty) WidgetsBinding.instance.addPostFrameCallback((_) => _openSession());
  }

  @override
  void dispose() {
    _review.dispose();
    super.dispose();
  }

  Future<void> _openSession([int? index]) async {
    final first = a.tracks.indexWhere((t) => t.my == null);
    final shell = AppShell.of(context);
    await Navigator.of(context, rootNavigator: true).push(MaterialPageRoute(
      fullscreenDialog: true,
      builder: (_) => RateSessionScreen(album: a, onShowTab: shell.select, start: index ?? (first < 0 ? 0 : first)),
    ));
    if (mounted) setState(() => _review.text = a.myReview);
  }

  Future<void> _rateSong(Track t, int? score) async {
    if (!await requireLogin(context, reason: 'rate')) return;
    if (!mounted) return;
    final before = t.my;
    setState(() => t.my = score);
    try {
      final r = await context.repo.rateSong(song: t.id, album: a.id, score: score);
      if (!mounted) return;
      setState(() {
        t.avg = r.avg;
        t.count = r.count;
      });
      AppScope.read(context).touch();
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => t.my = before);
      showToast(context, e.message, error: true);
    }
  }

  Future<void> _rateAlbum(int? score) async {
    if (!await requireLogin(context, reason: 'rate')) return;
    if (!mounted) return;
    final before = a.myScore;
    setState(() => a.myScore = score);
    try {
      final r = await context.repo.rateAlbum(album: a.id, score: score, review: score == null ? '' : a.myReview);
      if (!mounted) return;
      setState(() {
        a.avg = r.avg;
        a.count = r.count;
      });
      AppScope.read(context).touch();
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => a.myScore = before);
      showToast(context, e.message, error: true);
    }
  }

  Future<void> _toggleListenLater() async {
    if (!await requireLogin(context)) return;
    if (!mounted) return;
    final on = !a.listenLater;
    try {
      await context.repo.setListenLater(a.id, on);
      if (!mounted) return;
      setState(() => a.listenLater = on);
      showToast(context, on ? 'Saved to Listen Later' : 'Removed from Listen Later');
      AppScope.read(context).touch();
    } on ApiException catch (e) {
      if (mounted) showToast(context, e.message, error: true);
    }
  }

  Future<void> _saveReview() async {
    if (!await requireLogin(context)) return;
    if (!mounted) return;
    if (a.myScore == null) {
      showToast(context, 'Give the album a star rating first, then save your review.', error: true);
      return;
    }
    setState(() => _savingReview = true);
    try {
      final text = _review.text.trim();
      final repo = context.repo;
      await repo.rateAlbum(album: a.id, score: a.myScore, review: text);
      a.myReview = text;
      final fresh = await repo.album(a.id);
      if (!mounted) return;
      setState(() => a.reviews = fresh.reviews);
      showToast(context, 'Review saved');
    } on ApiException catch (e) {
      if (mounted) showToast(context, e.message, error: true);
    } finally {
      if (mounted) setState(() => _savingReview = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final signedIn = AppScope.of(context).isLoggedIn;
    final discs = a.tracks.map((t) => t.disc).toSet().length;
    final trackAvg = a.myTrackAverage;
    final width = MediaQuery.sizeOf(context).width;

    final rows = <Widget>[];
    int? lastDisc;
    for (final t in a.tracks) {
      if (discs > 1 && t.disc != lastDisc) {
        rows.add(Padding(
          padding: const EdgeInsets.fromLTRB(4, 18, 4, 8),
          child: Text('Disc ${t.disc}', style: CrText.ui(size: 14, weight: FontWeight.w800)),
        ));
      }
      lastDisc = t.disc;
      rows.add(_TrackRow(track: t, onRate: (v) => _rateSong(t, v)));
    }

    return ListView(
      padding: const EdgeInsets.only(bottom: CrSpace.section),
      children: [
        const BackRow(),
        Padding(
          padding: const EdgeInsets.fromLTRB(CrSpace.page, 12, CrSpace.page, 0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(width: (width * 0.78).clamp(200, 300), child: Cover(albumId: a.id, title: a.title, size: 500)),
              const SizedBox(height: 22),
              Semantics(header: true, child: Text(CrText.upper(a.title), style: CrText.signage(width < 400 ? 40 : 48))),
              const SizedBox(height: 12),
              Wrap(
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Text('by ', style: CrText.ui(size: 18, color: CrColors.text2)),
                  if (a.artistId != null)
                    Pressable(
                      onTap: () => openArtist(context, a.artistId!),
                      semanticLabel: 'Artist: ${a.artist}',
                      child: Text(a.artist,
                          style: CrText.ui(size: 18, weight: FontWeight.w700).copyWith(
                              decoration: TextDecoration.underline, decorationColor: CrColors.line3)),
                    )
                  else
                    Text(a.artist, style: CrText.ui(size: 18, weight: FontWeight.w700)),
                  Text(' · ${a.meta}', style: CrText.ui(size: 18, color: CrColors.muted)),
                ],
              ),
              if (a.genres.isNotEmpty) ...[
                const SizedBox(height: 16),
                Wrap(spacing: 8, runSpacing: 8, children: [for (final g in a.genres.take(6)) Chip2(g)]),
              ],
              const SizedBox(height: 22),
              _ScoreRow(
                label: 'Crescendo average',
                child: a.avg == null
                    ? Text('No ratings yet', style: CrText.ui(size: 16, weight: FontWeight.w600, color: CrColors.muted))
                    : Row(children: [
                        ScoreSticker(value: a.avg!, rotate: false),
                        const SizedBox(width: 10),
                        Text(plural(a.count, 'rating'), style: CrText.ui(size: 16, weight: FontWeight.w600, color: CrColors.muted)),
                      ]),
              ),
              _ScoreRow(
                label: 'Your album rating',
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  RatingLine(value: a.myScore, size: 32, label: 'Rate the album ${a.title}', onChanged: _rateAlbum),
                  if (trackAvg != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: Text('Your track average: ${fmtScore(trackAvg)}', style: CrText.ui(size: 13, color: CrColors.muted)),
                    ),
                ]),
              ),
              const SizedBox(height: 20),
              Wrap(spacing: 10, runSpacing: 10, children: [
                if (a.tracks.isNotEmpty) CrButton(label: 'Rate track by track', icon: Icons.play_arrow_rounded, large: true, onPressed: _openSession),
                CrButton.ghost(
                  label: a.listenLater ? 'In Listen Later' : 'Listen later',
                  icon: a.listenLater ? Icons.bookmark_rounded : Icons.bookmark_border_rounded,
                  large: true,
                  selected: a.listenLater,
                  onPressed: _toggleListenLater,
                ),
              ]),
            ],
          ),
        ),
        if (signedIn && a.tracks.isNotEmpty) _Progress(album: a, onResume: () => _openSession()),
        Padding(
          padding: const EdgeInsets.fromLTRB(CrSpace.page, 20, CrSpace.page, 0),
          child: a.tracks.isEmpty
              ? const EmptyState("MusicBrainz doesn't have a tracklist for this release yet. You can still rate the album as a whole.")
              : Container(
                  decoration: const BoxDecoration(border: Border(top: BorderSide(color: CrColors.text, width: 2))),
                  child: Column(children: rows),
                ),
        ),
        Section(
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            const SectionHead('What listeners say'),
            if (a.reviews.isEmpty) const EmptyState('No written reviews yet. Be the first.') else for (final r in a.reviews) _ReviewItem(review: r),
          ]),
        ),
        Section(
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            const SectionHead('Write a review'),
            TextField(
              controller: _review,
              maxLines: 5,
              minLines: 4,
              maxLength: 2000,
              readOnly: !signedIn,
              onTap: signedIn ? null : () => requireLogin(context),
              style: CrText.ui(size: 16),
              decoration: InputDecoration(
                hintText: signedIn ? 'What makes this album work (or not)?' : 'Log in to write a review.',
                counterText: '',
              ),
            ),
            const SizedBox(height: 12),
            Row(children: [
              Expanded(child: Text('Saved with your album rating.', style: CrText.ui(size: 13, color: CrColors.muted))),
              CrButton.quiet(label: 'Save review', busy: _savingReview, onPressed: _saveReview),
            ]),
          ]),
        ),
      ],
    );
  }
}

/// A shelf row (no tile): label above the value, under a hairline.
class _ScoreRow extends StatelessWidget {
  const _ScoreRow({required this.label, required this.child});

  final String label;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 12),
      decoration: const BoxDecoration(border: Border(top: BorderSide(color: CrColors.line))),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(label, style: CrText.ui(size: 13, weight: FontWeight.w700, color: CrColors.text2)),
        const SizedBox(height: 8),
        child,
      ]),
    );
  }
}

class _Progress extends StatelessWidget {
  const _Progress({required this.album, required this.onResume});

  final AlbumDetail album;
  final VoidCallback onResume;

  @override
  Widget build(BuildContext context) {
    final rated = album.ratedTracks;
    final total = album.tracks.length;
    final done = rated == total;
    return Padding(
      padding: const EdgeInsets.fromLTRB(CrSpace.page, 20, CrSpace.page, 0),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 14),
        decoration: const BoxDecoration(border: Border(top: BorderSide(color: CrColors.line))),
        child: done
            ? Row(children: [
                Container(
                  width: 28,
                  height: 28,
                  decoration: const BoxDecoration(color: CrColors.sticker, shape: BoxShape.circle),
                  child: const Icon(Icons.check_rounded, size: 18, color: CrColors.onSticker),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text.rich(TextSpan(children: [
                    TextSpan(text: 'Album complete. ', style: CrText.ui(size: 15, weight: FontWeight.w800)),
                    TextSpan(text: 'You rated all $total tracks, average ${fmtScore(album.myTrackAverage)}.'),
                  ]), style: CrText.ui(size: 15)),
                ),
              ])
            : Row(children: [
                Text.rich(TextSpan(children: [
                  TextSpan(text: '$rated', style: CrText.number(size: 15, weight: FontWeight.w800)),
                  TextSpan(text: ' of $total rated'),
                ]), style: CrText.ui(size: 15)),
                const SizedBox(width: 14),
                Expanded(child: ProgressBar(fraction: rated / total)),
                const SizedBox(width: 14),
                CrButton.quiet(label: rated == 0 ? 'Start' : 'Continue', onPressed: onResume),
              ]),
      ),
    );
  }
}

class _TrackRow extends StatelessWidget {
  const _TrackRow({required this.track, required this.onRate});

  final Track track;
  final ValueChanged<int?> onRate;

  @override
  Widget build(BuildContext context) {
    final t = track;
    final rated = t.my != null;
    return Container(
      padding: const EdgeInsets.fromLTRB(4, 10, 0, 4),
      decoration: const BoxDecoration(border: Border(bottom: BorderSide(color: CrColors.line))),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 28,
            child: Text('${t.position}',
                textAlign: TextAlign.right,
                style: CrText.number(size: 15, weight: rated ? FontWeight.w700 : FontWeight.w400, color: rated ? CrColors.sticker : CrColors.muted)),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(children: [
                  Expanded(child: Text(t.title, maxLines: 2, overflow: TextOverflow.ellipsis, style: CrText.ui(size: 16, weight: FontWeight.w600, height: 1.3))),
                  if (fmtLength(t.lengthMs).isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(left: 10, right: 4),
                      child: Text(fmtLength(t.lengthMs), style: CrText.number(size: 14, weight: FontWeight.w400, color: CrColors.muted)),
                    ),
                ]),
                if (t.credit != null) Text(t.credit!, maxLines: 1, overflow: TextOverflow.ellipsis, style: CrText.ui(size: 13, color: CrColors.muted)),
                const SizedBox(height: 6),
                Semantics(
                  label: t.avg == null ? 'No community ratings' : 'Community average ${fmtScore(t.avg)}, ${plural(t.count, 'rating')}',
                  excludeSemantics: true,
                  child: Row(children: [
                    Text('Avg', style: CrText.ui(size: 13, weight: FontWeight.w700, color: CrColors.text2)),
                    const SizedBox(width: 10),
                    Expanded(
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(3),
                        child: SizedBox(
                          height: 6,
                          child: Stack(fit: StackFit.expand, children: [
                            const ColoredBox(color: CrColors.surface3),
                            FractionallySizedBox(
                              alignment: Alignment.centerLeft,
                              widthFactor: ((t.avg ?? 0) / 10).clamp(0, 1),
                              child: const ColoredBox(color: CrColors.text2),
                            ),
                          ]),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    SizedBox(width: 28, child: Text(t.avg == null ? '–' : fmtScore(t.avg), style: CrText.number(size: 13, color: CrColors.text2))),
                    SizedBox(width: 34, child: Text(t.count > 0 ? '(${t.count})' : '', style: CrText.ui(size: 13, color: CrColors.muted))),
                  ]),
                ),
                RatingLine(value: t.my, size: 28, label: 'Rate ${t.title}', onChanged: onRate),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ReviewItem extends StatelessWidget {
  const _ReviewItem({required this.review});

  final Review review;

  @override
  Widget build(BuildContext context) {
    final r = review;
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 16),
      decoration: const BoxDecoration(border: Border(bottom: BorderSide(color: CrColors.line))),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Pressable(onTap: () => openUser(context, r.username), semanticLabel: 'Open ${r.username}', child: Avatar(name: r.username)),
          const SizedBox(width: 12),
          Expanded(
            child: Pressable(
              onTap: () => openUser(context, r.username),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(r.username, style: CrText.ui(size: 15, weight: FontWeight.w700)),
                Text(timeAgo(r.updatedAt), style: CrText.ui(size: 13, color: CrColors.muted)),
              ]),
            ),
          ),
          if (r.score != null) ScoreLine(value: r.score!),
        ]),
        const SizedBox(height: 8),
        Text(r.review, style: CrText.ui(size: 15, color: CrColors.text2)),
      ]),
    );
  }
}
