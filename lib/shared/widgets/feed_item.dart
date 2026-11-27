import 'package:material_ui/material_ui.dart';

import '../../core/theme/tokens.dart';
import '../../core/theme/typography.dart';
import '../format.dart';
import '../models/models.dart';
import '../nav.dart';
import 'common.dart';
import 'cover.dart';
import 'pressable.dart';
import 'stars.dart';

/// One feed row: who rated what, the score, when, and the review if there is one.
/// Tapping the avatar opens the listener; tapping the rest opens the album (or artist).
class FeedItem extends StatelessWidget {
  const FeedItem({super.key, required this.event});

  final FeedEvent event;

  @override
  Widget build(BuildContext context) {
    final e = event;
    final bold = CrText.ui(size: 15, weight: FontWeight.w700);
    final List<InlineSpan> what;
    String detail = '';
    if (e.kind == 'songs') {
      what = e.n > 1
          ? [TextSpan(text: e.username, style: bold), TextSpan(text: ' rated ${e.n} tracks from '), TextSpan(text: e.albumTitle, style: bold)]
          : [
              TextSpan(text: e.username, style: bold),
              const TextSpan(text: ' rated '),
              TextSpan(text: e.firstTitle, style: bold),
              TextSpan(text: ' from ', style: CrText.ui(size: 15, color: CrColors.muted)),
              TextSpan(text: e.albumTitle, style: bold),
            ];
      if (e.n > 1) detail = 'track average';
    } else if (e.kind == 'album') {
      what = [TextSpan(text: e.username, style: bold), const TextSpan(text: ' rated '), TextSpan(text: e.albumTitle, style: bold)];
      if (e.n > 0) detail = 'album · ${plural(e.n, 'track')} rated';
    } else {
      what = [TextSpan(text: e.username, style: bold), const TextSpan(text: ' rated the artist '), TextSpan(text: e.itemTitle, style: bold)];
    }
    final when = [timeAgo(e.at), if (e.kind != 'artist' && e.artist.isNotEmpty) e.artist].join(' · ');
    void open() => e.albumId != null ? openAlbum(context, e.albumId!) : (e.itemId != null ? openArtist(context, e.itemId!) : null);

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Pressable(
            onTap: () => openUser(context, e.username),
            semanticLabel: 'Open ${e.username}',
            child: const SizedBox(width: CrSpace.target, height: CrSpace.target).withChild(Avatar(name: e.username)),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Pressable(
              onTap: open,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text.rich(TextSpan(children: what), style: CrText.ui(size: 15, color: CrColors.text, height: 1.4)),
                  const SizedBox(height: 4),
                  Wrap(
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: 10,
                    runSpacing: 2,
                    children: [
                      ScoreLine(value: e.score),
                      if (detail.isNotEmpty) Text(detail, style: CrText.ui(size: 13, color: CrColors.muted)),
                      Text(when, style: CrText.ui(size: 13, color: CrColors.muted)),
                    ],
                  ),
                  if (e.review.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: 6),
                      child: Text(
                        '“${e.review.length > 180 ? '${e.review.substring(0, 180)}…' : e.review}”',
                        style: CrText.ui(size: 14, color: CrColors.text2),
                      ),
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(width: 12),
          if (e.albumId != null)
            Pressable(onTap: open, child: SizedBox(width: 52, child: Cover(albumId: e.albumId, title: e.albumTitle)))
          else
            Avatar(name: e.itemTitle, size: 52),
        ],
      ),
    );
  }
}

extension on SizedBox {
  Widget withChild(Widget child) => SizedBox(width: width, height: height, child: Align(alignment: Alignment.topLeft, child: child));
}

/// A list of feed rows separated by hairlines.
class Feed extends StatelessWidget {
  const Feed({super.key, required this.events, this.empty = 'No ratings yet.'});

  final List<FeedEvent> events;
  final String empty;

  @override
  Widget build(BuildContext context) {
    if (events.isEmpty) return EmptyState(empty);
    return Column(children: [for (final e in events) FeedItem(event: e)]);
  }
}
