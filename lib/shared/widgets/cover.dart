import 'package:material_ui/material_ui.dart';

import '../../core/theme/tokens.dart';
import '../../core/theme/typography.dart';

String coverUrl(String albumId, [int size = 250]) => 'https://coverartarchive.org/release-group/$albumId/front-$size';

/// A record sleeve: square, flat, with a 1px card-stock edge. The 250px art (usually cached from the
/// bins) shows first and a sharper 500px copy fades in over it when [size] is 500. Until art arrives,
/// or when an album has none, the sleeve is plain with the title typed on it, never a colour blob.
/// [sticker] (a [ScoreSticker]) sits on the top-right corner.
class Cover extends StatelessWidget {
  const Cover({super.key, required this.albumId, required this.title, this.size = 250, this.sticker, this.round = false});

  final String? albumId;
  final String title;
  final int size;
  final Widget? sticker;
  final bool round; // artist rows use a round crop

  @override
  Widget build(BuildContext context) {
    Widget art(int s) => Image.network(
          coverUrl(albumId!, s),
          fit: BoxFit.cover,
          gaplessPlayback: true,
          frameBuilder: (context, child, frame, sync) => AnimatedOpacity(
            opacity: frame == null ? 0 : 1,
            duration: const Duration(milliseconds: 200),
            child: child,
          ),
          errorBuilder: (context, error, stack) => const SizedBox.shrink(),
        );

    Widget sleeve = Stack(
      fit: StackFit.expand,
      children: [
        const ColoredBox(color: CrColors.surface2),
        LayoutBuilder(
          builder: (context, box) => Padding(
            padding: EdgeInsets.all(box.maxWidth * 0.1),
            child: Align(
              alignment: Alignment.bottomLeft,
              child: Text(
                title,
                maxLines: 4,
                overflow: TextOverflow.ellipsis,
                style: CrText.ui(size: (box.maxWidth * 0.09).clamp(9, 15), weight: FontWeight.w600, color: CrColors.muted, height: 1.2),
              ),
            ),
          ),
        ),
        if (albumId != null) art(250),
        if (albumId != null && size > 250) art(size),
        const IgnorePointer(
          child: DecoratedBox(
            decoration: BoxDecoration(border: Border.fromBorderSide(BorderSide(color: Color(0x14F2EFE8)))),
          ),
        ),
      ],
    );
    sleeve = round ? ClipOval(child: sleeve) : ClipRect(child: sleeve);

    return AspectRatio(
      aspectRatio: 1,
      child: Stack(
        clipBehavior: Clip.none,
        fit: StackFit.expand,
        children: [
          ExcludeSemantics(child: sleeve),
          if (sticker != null) Positioned(top: 6, right: 6, child: sticker!),
        ],
      ),
    );
  }
}
