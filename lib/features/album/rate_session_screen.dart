import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../core/app_scope.dart';
import '../../core/network/api_exception.dart';
import '../../core/theme/tokens.dart';
import '../../core/theme/typography.dart';
import '../../shared/data/repository.dart';
import '../../shared/format.dart';
import '../../shared/nav.dart';
import '../../shared/widgets/buttons.dart';
import '../../shared/widgets/common.dart';
import '../../shared/widgets/cover.dart';
import '../../shared/widgets/pressable.dart';
import '../../shared/widgets/stars.dart';
import '../../shared/widgets/sticker.dart';

/// Rate an album one song at a time, then the album as a whole.
///
/// Picking a score slaps its sticker on straight away and holds it for a beat ([_hold]) before moving
/// to the next track, so you always see what you gave. Changing a score you had already given offers
/// an undo. Works on the same [AlbumDetail] the album page shows, so it is up to date when you close.
class RateSessionScreen extends StatefulWidget {
  const RateSessionScreen({super.key, required this.album, required this.onShowTab, this.start = 0});

  final AlbumDetail album;
  final int start;

  /// Switches the main tab (this screen sits above the tab bar): 1 = Search, 3 = Me.
  final ValueChanged<int> onShowTab;

  @override
  State<RateSessionScreen> createState() => _RateSessionScreenState();
}

enum _Stage { tracks, album, saved }

class _RateSessionScreenState extends State<RateSessionScreen> {
  static const _hold = Duration(milliseconds: 450);

  late int _idx = widget.start.clamp(0, widget.album.tracks.length - 1);
  _Stage _stage = _Stage.tracks;
  Timer? _advance;
  bool _slap = false; // play the sticker slap for the score just given
  int? _albumScore;
  late final TextEditingController _review = TextEditingController(text: widget.album.myReview);
  bool _saving = false;

  AlbumDetail get a => widget.album;

  @override
  void dispose() {
    _advance?.cancel();
    _review.dispose();
    super.dispose();
  }

  void _go(int index) {
    _advance?.cancel();
    setState(() {
      _slap = false;
      if (index >= a.tracks.length) {
        _enterAlbumStage();
      } else {
        _stage = _Stage.tracks;
        _idx = index.clamp(0, a.tracks.length - 1);
      }
    });
  }

  void _enterAlbumStage() {
    _stage = _Stage.album;
    final avg = a.myTrackAverage;
    _albumScore = a.myScore ?? avg?.round();
  }

  Future<void> _rate(int value) async {
    if (!await requireLogin(context, reason: 'rate')) return;
    if (!mounted) return;
    final repo = context.repo;
    final session = AppScope.read(context);
    final index = _idx;
    final t = a.tracks[index];
    final before = t.my;
    if (value == before) {
      _go(index + 1);
      return;
    }
    // Show it now: the sticker goes on before the server answers, then the session moves on.
    setState(() {
      t.my = value;
      _slap = true;
    });
    _advance?.cancel();
    _advance = Timer(_hold, () {
      if (mounted && _stage == _Stage.tracks && _idx == index) _go(index + 1);
    });
    try {
      final r = await repo.rateSong(song: t.id, album: a.id, score: value);
      t.avg = r.avg;
      t.count = r.count;
      session.touch();
      if (!mounted || before == null) return;
      showToast(
        context,
        '${t.title}: changed from ${fmtScore(before)} to ${fmtScore(value)}',
        actionLabel: 'Undo',
        onAction: () async {
          try {
            final back = await repo.rateSong(song: t.id, album: a.id, score: before);
            t.my = before;
            t.avg = back.avg;
            t.count = back.count;
            session.touch();
            if (mounted) setState(() {});
          } on ApiException catch (e) {
            if (mounted) showToast(context, e.message, error: true);
          }
        },
      );
    } on ApiException catch (e) {
      _advance?.cancel();
      if (!mounted) return;
      setState(() {
        t.my = before;
        _idx = index;
        _stage = _Stage.tracks;
      });
      showToast(context, e.message, error: true);
    }
  }

  Future<void> _saveAlbum() async {
    if (!await requireLogin(context)) return;
    if (!mounted) return;
    if (_albumScore == null) {
      showToast(context, 'Pick a star rating for the album first.', error: true);
      return;
    }
    setState(() => _saving = true);
    try {
      final review = _review.text.trim();
      final r = await context.repo.rateAlbum(album: a.id, score: _albumScore, review: review);
      a
        ..myScore = _albumScore
        ..myReview = review
        ..avg = r.avg
        ..count = r.count;
      if (!mounted) return;
      AppScope.read(context).touch();
      setState(() {
        _stage = _Stage.saved;
        _saving = false;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => _saving = false);
      showToast(context, e.message, error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            _TopBar(album: a),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
                child: ConstrainedBox(
                  constraints: BoxConstraints(minHeight: MediaQuery.sizeOf(context).height * 0.55),
                  child: Center(
                    child: switch (_stage) {
                      _Stage.tracks => _trackStage(),
                      _Stage.album => _albumStage(),
                      _Stage.saved => _savedStage(),
                    },
                  ),
                ),
              ),
            ),
            if (_stage != _Stage.saved) _dots(),
          ],
        ),
      ),
    );
  }

  Widget _trackStage() {
    final t = a.tracks[_idx];
    final width = MediaQuery.sizeOf(context).width;
    final meta = [
      fmtLength(t.lengthMs),
      t.credit,
      t.count > 0 ? 'community average ${fmtScore(t.avg)} from ${plural(t.count, 'rating')}' : 'no community ratings yet',
    ].whereType<String>().where((s) => s.isNotEmpty).join(' · ');
    return Column(
      key: ValueKey('track-$_idx'),
      children: [
        Text('Track ${_idx + 1} of ${a.tracks.length}', style: CrText.number(size: 15, color: CrColors.text2)),
        const SizedBox(height: 16),
        Semantics(
          header: true,
          child: Text(CrText.upper(t.title), textAlign: TextAlign.center, style: CrText.signage(width < 400 ? 44 : 56)),
        ),
        const SizedBox(height: 14),
        Text(meta, textAlign: TextAlign.center, style: CrText.ui(size: 15, color: CrColors.text2)),
        const SizedBox(height: 18),
        Stars(value: t.my, size: (width - 60) / 5 > 56 ? 56 : (width - 60) / 5, label: 'Rate ${t.title}', onChanged: _rate),
        const SizedBox(height: 14),
        SizedBox(
          height: 66,
          child: Semantics(
            liveRegion: true,
            child: Center(
              child: t.my == null
                  ? Text('Tap a star', style: CrText.ui(size: 15, color: CrColors.muted))
                  : ScoreSticker(value: t.my!, size: 60, slap: _slap, semanticLabel: '${fmtScore(t.my)} out of 5'),
            ),
          ),
        ),
        const SizedBox(height: 14),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            CrButton.ghost(label: 'Previous', icon: Icons.chevron_left_rounded, onPressed: _idx == 0 ? null : () => _go(_idx - 1)),
            const SizedBox(width: 12),
            CrButton.quiet(label: t.my == null ? 'Skip' : 'Next', icon: Icons.chevron_right_rounded, onPressed: () => _go(_idx + 1)),
          ],
        ),
      ],
    );
  }

  Widget _albumStage() {
    final rated = a.ratedTracks;
    final total = a.tracks.length;
    final avg = a.myTrackAverage;
    final best = ([...a.tracks.where((t) => t.my != null)]..sort((x, y) => y.my!.compareTo(x.my!))).firstOrNull;
    final width = MediaQuery.sizeOf(context).width;
    return Column(
      key: const ValueKey('album'),
      children: [
        Text(rated == total ? 'Album complete' : '$rated of $total tracks rated', style: CrText.number(size: 15, color: CrColors.text2)),
        const SizedBox(height: 16),
        Semantics(header: true, child: Text('NOW THE ALBUM\nAS A WHOLE', textAlign: TextAlign.center, style: CrText.signage(width < 400 ? 40 : 50))),
        const SizedBox(height: 14),
        Text.rich(
          avg == null
              ? const TextSpan(text: 'You skipped every track. You can still rate the album.')
              : TextSpan(children: [
                  const TextSpan(text: 'Your track average is '),
                  TextSpan(text: fmtScore(avg), style: CrText.ui(size: 15, weight: FontWeight.w800)),
                  if (best != null) ...[
                    const TextSpan(text: ' · favorite: '),
                    TextSpan(text: best.title, style: CrText.ui(size: 15, weight: FontWeight.w800)),
                  ],
                ]),
          textAlign: TextAlign.center,
          style: CrText.ui(size: 15, color: CrColors.text2),
        ),
        const SizedBox(height: 16),
        Stars(
          value: _albumScore,
          size: (width - 60) / 5 > 56 ? 56 : (width - 60) / 5,
          label: 'Album rating',
          onChanged: (v) => setState(() {
            _albumScore = v;
            _slap = true;
          }),
        ),
        const SizedBox(height: 14),
        SizedBox(
          height: 66,
          child: Semantics(
            liveRegion: true,
            child: Center(
              child: _albumScore == null
                  ? Text('Pick a score', style: CrText.ui(size: 15, color: CrColors.muted))
                  : ScoreSticker(value: _albumScore!, size: 60, slap: _slap, semanticLabel: '${fmtScore(_albumScore)} out of 5'),
            ),
          ),
        ),
        const SizedBox(height: 14),
        TextField(
          controller: _review,
          maxLines: 4,
          minLines: 3,
          maxLength: 2000,
          style: CrText.ui(size: 16),
          decoration: const InputDecoration(hintText: 'Add a short review (optional)', counterText: ''),
        ),
        const SizedBox(height: 16),
        Wrap(
          alignment: WrapAlignment.center,
          spacing: 12,
          runSpacing: 12,
          children: [
            CrButton.ghost(label: 'Back to tracks', icon: Icons.chevron_left_rounded, onPressed: () => _go(a.tracks.length - 1)),
            CrButton(label: 'Save album rating', large: true, busy: _saving, onPressed: _saveAlbum),
          ],
        ),
      ],
    );
  }

  Widget _savedStage() {
    final width = MediaQuery.sizeOf(context).width;
    return Column(
      key: const ValueKey('saved'),
      children: [
        Text('Saved', style: CrText.number(size: 15, color: CrColors.text2)),
        const SizedBox(height: 14),
        ScoreSticker(value: a.myScore ?? 0, size: 64, slap: true, semanticLabel: 'Album rating ${fmtScore(a.myScore)} out of 5'),
        const SizedBox(height: 16),
        Semantics(header: true, child: Text("THAT'S A WRAP", textAlign: TextAlign.center, style: CrText.signage(width < 400 ? 44 : 56))),
        const SizedBox(height: 12),
        Text('${a.title} is now part of your Taste DNA.', textAlign: TextAlign.center, style: CrText.ui(size: 15, color: CrColors.text2)),
        const SizedBox(height: 20),
        Wrap(
          alignment: WrapAlignment.center,
          spacing: 12,
          runSpacing: 12,
          children: [
            CrButton(label: 'See my Taste DNA', large: true, onPressed: () {
              Navigator.of(context).pop();
              widget.onShowTab(3);
            }),
            CrButton.ghost(label: 'Rate another album', large: true, onPressed: () {
              Navigator.of(context).pop();
              widget.onShowTab(1);
            }),
            CrButton.quiet(label: 'Back to album', large: true, onPressed: () => Navigator.of(context).pop()),
          ],
        ),
      ],
    );
  }

  /// One 44px-tall target per track with a short bar inside; done tracks light up, the current one is orange.
  Widget _dots() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
      child: Wrap(
        alignment: WrapAlignment.center,
        children: [
          for (final (i, t) in a.tracks.indexed)
            Semantics(
              button: true,
              selected: _stage == _Stage.tracks && i == _idx,
              label: 'Track ${i + 1}: ${t.title}${t.my != null ? ', rated ${fmtScore(t.my)}' : ''}',
              excludeSemantics: true,
              child: Pressable(
                onTap: () => _go(i),
                child: SizedBox(
                  width: 26,
                  height: CrSpace.target,
                  child: Center(
                    child: Container(
                      width: 20,
                      height: _stage == _Stage.tracks && i == _idx ? 12 : 8,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(4),
                        color: _stage == _Stage.tracks && i == _idx
                            ? CrColors.sticker
                            : (t.my != null ? CrColors.text2 : CrColors.surface3),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          Semantics(
            button: true,
            selected: _stage == _Stage.album,
            label: 'Album rating',
            excludeSemantics: true,
            child: Pressable(
              onTap: () => setState(() {
                _advance?.cancel();
                _slap = false;
                _enterAlbumStage();
              }),
              child: SizedBox(
                width: 40,
                height: CrSpace.target,
                child: Center(
                  child: Container(
                    width: 14,
                    height: 14,
                    decoration: BoxDecoration(shape: BoxShape.circle, color: _stage == _Stage.album ? CrColors.sticker : CrColors.surface3),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _TopBar extends StatelessWidget {
  const _TopBar({required this.album});

  final AlbumDetail album;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
      decoration: const BoxDecoration(border: Border(bottom: BorderSide(color: CrColors.line))),
      child: Row(children: [
        SizedBox(width: 44, child: Cover(albumId: album.id, title: album.title)),
        const SizedBox(width: 12),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(album.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: CrText.ui(size: 15, weight: FontWeight.w700)),
            Text(album.artist, maxLines: 1, overflow: TextOverflow.ellipsis, style: CrText.ui(size: 13, color: CrColors.muted)),
          ]),
        ),
        CrIconButton(icon: Icons.close_rounded, label: 'Close', onPressed: () => Navigator.of(context).pop()),
      ]),
    );
  }
}
