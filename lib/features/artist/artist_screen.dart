import 'package:material_ui/material_ui.dart';

import '../../core/app_scope.dart';
import '../../core/network/api_exception.dart';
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
import '../../shared/widgets/pressable.dart';
import '../../shared/widgets/stars.dart';
import '../../shared/widgets/sticker.dart';
import '../album/album_screen.dart' show BackRow;

class ArtistScreen extends StatelessWidget {
  const ArtistScreen({super.key, required this.id});

  final String id;

  @override
  Widget build(BuildContext context) {
    final session = AppScope.of(context);
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: AsyncPage<ArtistDetail>(
          reloadKey: session.username,
          loadingLabel: 'Loading the discography from MusicBrainz…',
          load: () => context.repo.artist(id),
          builder: (context, d, _) => _ArtistBody(artist: d),
        ),
      ),
    );
  }
}

class _ArtistBody extends StatefulWidget {
  const _ArtistBody({required this.artist});

  final ArtistDetail artist;

  @override
  State<_ArtistBody> createState() => _ArtistBodyState();
}

class _ArtistBodyState extends State<_ArtistBody> {
  List<AlbumSummary>? _other;
  bool _loadingOther = false;
  bool _showAllOther = false;

  ArtistDetail get ar => widget.artist;

  Future<void> _rate(int? score) async {
    if (!await requireLogin(context, reason: 'rate')) return;
    if (!mounted) return;
    final before = ar.myScore;
    setState(() => ar.myScore = score);
    try {
      final r = await context.repo.rateArtist(artist: ar.id, score: score);
      if (!mounted) return;
      setState(() {
        ar.avg = r.avg;
        ar.count = r.count;
      });
      AppScope.read(context).touch();
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => ar.myScore = before);
      showToast(context, e.message, error: true);
    }
  }

  Future<void> _loadOther() async {
    setState(() => _loadingOther = true);
    try {
      final list = await context.repo.artistOther(ar.id);
      if (mounted) setState(() => _other = list);
    } on ApiException catch (e) {
      if (mounted) showToast(context, e.message, error: true);
    } finally {
      if (mounted) setState(() => _loadingOther = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final meta = [ar.type, ar.country, ar.years, ar.disambiguation].whereType<String>().where((s) => s.isNotEmpty).toList();
    final studio = ar.studio;
    final eps = ar.eps;
    final other = _other;

    return ListView(
      padding: const EdgeInsets.only(bottom: CrSpace.section),
      children: [
        const BackRow(),
        Padding(
          padding: const EdgeInsets.fromLTRB(CrSpace.page, 20, CrSpace.page, 0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Semantics(header: true, child: Text(CrText.upper(ar.name), style: CrText.signage(width < 400 ? 52 : 64))),
              if (meta.isNotEmpty) ...[
                const SizedBox(height: 16),
                Wrap(spacing: 16, runSpacing: 8, children: [for (final m in meta) Text(m, style: CrText.ui(size: 15, color: CrColors.text2))]),
              ],
              if (ar.genres.isNotEmpty) ...[
                const SizedBox(height: 16),
                Wrap(spacing: 8, runSpacing: 8, children: [for (final g in ar.genres.take(6)) Chip2(g)]),
              ],
              const SizedBox(height: 24),
              _Row(
                label: 'Crescendo average',
                child: ar.avg == null
                    ? Text('No ratings yet', style: CrText.ui(size: 16, weight: FontWeight.w600, color: CrColors.muted))
                    : Row(children: [
                        ScoreSticker(value: ar.avg!, rotate: false),
                        const SizedBox(width: 12),
                        Text(plural(ar.count, 'rating'), style: CrText.ui(size: 16, weight: FontWeight.w600, color: CrColors.muted)),
                      ]),
              ),
              _Row(
                label: 'Your rating of this artist',
                child: RatingLine(value: ar.myScore, size: 32, label: 'Rate ${ar.name}', onChanged: _rate),
              ),
            ],
          ),
        ),
        if (ar.topSongs.isNotEmpty)
          Section(
            child: Column(children: [
              const SectionHead('Top-rated songs'),
              for (final (i, s) in ar.topSongs.indexed)
                Pressable(
                  onTap: () => openAlbum(context, s.albumId),
                  semanticLabel: '${i + 1}. ${s.title}, from ${s.albumTitle}, average ${fmtScore(s.avg)} from ${plural(s.count, 'rating')}',
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    child: Row(children: [
                      SizedBox(width: 26, child: Text('${i + 1}', textAlign: TextAlign.right, style: CrText.number(size: 15, weight: FontWeight.w400, color: CrColors.muted))),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text(s.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: CrText.ui(size: 15, weight: FontWeight.w600)),
                          Text(s.albumTitle, maxLines: 1, overflow: TextOverflow.ellipsis, style: CrText.ui(size: 13, color: CrColors.muted)),
                        ]),
                      ),
                      ScoreLine(value: s.avg, precise: s.avg),
                      Text('  (${s.count})', style: CrText.ui(size: 13, color: CrColors.muted)),
                    ]),
                  ),
                ),
            ]),
          ),
        if (studio.isNotEmpty)
          Section(top: 32, child: Column(children: [SectionHead('Albums', trailing: '${studio.length}'), AlbumGrid(albums: studio, showArtist: false)])),
        if (eps.isNotEmpty)
          Section(top: 32, child: Column(children: [SectionHead('EPs', trailing: '${eps.length}'), AlbumGrid(albums: eps, showArtist: false)])),
        Section(
          top: 32,
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            SectionHead('Live, compilations & more', trailing: other == null ? null : '${other.length}'),
            if (other == null)
              CrButton.ghost(label: 'Show live albums, compilations & more', busy: _loadingOther, onPressed: _loadOther)
            else if (other.isEmpty)
              const EmptyState('No live albums or compilations listed.')
            else ...[
              AlbumGrid(albums: other, showArtist: false, limit: _showAllOther ? null : 12),
              if (!_showAllOther && other.length > 12)
                Padding(
                  padding: const EdgeInsets.only(top: 24),
                  child: Center(child: CrButton.ghost(label: 'Show all ${other.length}', onPressed: () => setState(() => _showAllOther = true))),
                ),
            ],
          ]),
        ),
        if (ar.albums.isEmpty) const Section(top: 24, child: EmptyState('MusicBrainz lists no albums or EPs for this artist.')),
      ],
    );
  }
}

class _Row extends StatelessWidget {
  const _Row({required this.label, required this.child});

  final String label;
  final Widget child;

  @override
  Widget build(BuildContext context) => Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: const BoxDecoration(border: Border(top: BorderSide(color: CrColors.line))),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(label, style: CrText.ui(size: 13, weight: FontWeight.w600, color: CrColors.text2)),
          const SizedBox(height: 8),
          child,
        ]),
      );
}
