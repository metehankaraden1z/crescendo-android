import 'package:material_ui/material_ui.dart';

import '../../core/theme/tokens.dart';
import '../../core/theme/typography.dart';
import '../format.dart';
import '../models/models.dart';
import '../nav.dart';
import 'common.dart';
import 'cover.dart';
import 'pressable.dart';
import 'sticker.dart';

/// A record in the bin: the community average is its price sticker; your own score is a labelled line
/// under it ("You: 4.5"). On a profile's top albums the owner's score is the sticker instead ([stickerMine]).
class AlbumCard extends StatelessWidget {
  const AlbumCard({super.key, required this.album, this.showArtist = true, this.showMine = true, this.stickerMine = false});

  final AlbumSummary album;
  final bool showArtist;
  final bool showMine;
  final bool stickerMine;

  @override
  Widget build(BuildContext context) {
    final a = album;
    final sticker = stickerMine
        ? (a.my == null ? null : ScoreSticker(value: a.my!, mine: true))
        : (a.avg == null ? null : ScoreSticker(value: a.avg!));
    final you = showMine && !stickerMine && a.my != null ? 'You: ${fmtScore(a.my)}' : null;
    final label = [
      a.title,
      if (showArtist && a.artist.isNotEmpty) 'by ${a.artist}',
      if (a.avg != null && !stickerMine) 'average ${fmtScore(a.avg)} of 5',
      if (a.my != null) '${stickerMine ? 'their score' : 'your score'} ${fmtScore(a.my)}',
      if (a.meta.isNotEmpty) a.meta,
    ].join(', ');
    return Pressable(
      onTap: () => openAlbum(context, a.id),
      semanticLabel: label,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Cover(albumId: a.id, title: a.title, sticker: sticker),
          const SizedBox(height: 12),
          Text(a.title, maxLines: 2, overflow: TextOverflow.ellipsis, style: CrText.ui(size: 15, weight: FontWeight.w600, height: 1.25)),
          if (showArtist && a.artist.isNotEmpty)
            Text(a.artist, maxLines: 1, overflow: TextOverflow.ellipsis, style: CrText.ui(size: 14, color: CrColors.muted, height: 1.35)),
          if (you != null || a.meta.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 2),
              child: Text.rich(
                TextSpan(children: [
                  if (you != null) TextSpan(text: you, style: CrText.ui(size: 13, weight: FontWeight.w600, color: CrColors.text)),
                  if (you != null && a.meta.isNotEmpty) const TextSpan(text: '   '),
                  if (a.meta.isNotEmpty) TextSpan(text: a.meta),
                ]),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: CrText.ui(size: 13, color: CrColors.muted),
              ),
            ),
        ],
      ),
    );
  }
}

/// Two records per row on a phone (the web's bin under 520px).
class AlbumGrid extends StatelessWidget {
  const AlbumGrid({super.key, required this.albums, this.showArtist = true, this.showMine = true, this.stickerMine = false, this.limit});

  final List<AlbumSummary> albums;
  final bool showArtist;
  final bool showMine;
  final bool stickerMine;
  final int? limit;

  @override
  Widget build(BuildContext context) {
    final list = limit == null ? albums : albums.take(limit!).toList();
    return LayoutBuilder(builder: (context, box) {
      final columns = box.maxWidth >= 640 ? 4 : (box.maxWidth >= 460 ? 3 : 2);
      const gap = 14.0;
      final w = (box.maxWidth - gap * (columns - 1)) / columns;
      return Wrap(
        spacing: gap,
        runSpacing: 24,
        children: [
          for (final a in list)
            SizedBox(width: w, child: AlbumCard(album: a, showArtist: showArtist, showMine: showMine, stickerMine: stickerMine)),
        ],
      );
    });
  }
}

/// A horizontally flipped bin (Hot on Crescendo).
class AlbumScroller extends StatelessWidget {
  const AlbumScroller({super.key, required this.albums});

  final List<AlbumSummary> albums;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 262,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: CrSpace.page),
        itemCount: albums.length,
        separatorBuilder: (_, _) => const SizedBox(width: 16),
        itemBuilder: (context, i) => SizedBox(width: 156, child: AlbumCard(album: albums[i])),
      ),
    );
  }
}

/// An album you started rating: cover, title, "7 of 14 tracks", progress bar.
class ProgressCard extends StatelessWidget {
  const ProgressCard({super.key, required this.album});

  final InProgressAlbum album;

  @override
  Widget build(BuildContext context) {
    final p = album;
    return Pressable(
      onTap: () => openAlbum(context, p.id),
      semanticLabel: '${p.title} by ${p.artist}, ${p.rated} of ${p.total} tracks rated',
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: const BoxDecoration(border: Border(top: BorderSide(color: CrColors.line))),
        child: Row(
          children: [
            SizedBox(width: 64, child: Cover(albumId: p.id, title: p.title)),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(p.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: CrText.ui(size: 15, weight: FontWeight.w600)),
                  Text('${p.artist} · ${p.rated} of ${p.total} tracks', maxLines: 1, overflow: TextOverflow.ellipsis,
                      style: CrText.ui(size: 13, color: CrColors.muted)),
                  const SizedBox(height: 8),
                  ProgressBar(fraction: p.total == 0 ? 0 : p.rated / p.total),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
