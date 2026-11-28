import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../core/app_scope.dart';
import '../../core/network/api_exception.dart';
import '../../core/theme/tokens.dart';
import '../../core/theme/typography.dart';
import '../../shared/data/repository.dart';
import '../../shared/models/models.dart';
import '../../shared/nav.dart';
import '../../shared/widgets/album_card.dart';
import '../../shared/widgets/buttons.dart';
import '../../shared/widgets/common.dart';
import '../../shared/widgets/pressable.dart';
import '../../shared/widgets/search_box.dart';

/// Search albums or artists. What Crescendo already knows shows instantly; the full MusicBrainz
/// results replace it a moment later. A query that names an artist ("eminem") leads with their albums.
class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key, required this.request});

  /// Set by the Home search box: the query to run.
  final ValueNotifier<String?> request;

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  final _q = TextEditingController();
  final _focus = FocusNode();
  bool _artists = false;
  Timer? _debounce;
  int _seq = 0;

  String _term = '';
  LocalResults? _local;
  SearchResult? _remote;
  bool _searching = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    widget.request.addListener(_onRequest);
    WidgetsBinding.instance.addPostFrameCallback((_) => _onRequest());
  }

  @override
  void dispose() {
    widget.request.removeListener(_onRequest);
    _debounce?.cancel();
    _q.dispose();
    _focus.dispose();
    super.dispose();
  }

  void _onRequest() {
    final q = widget.request.value;
    if (q == null) return;
    widget.request.value = null;
    _q.text = q;
    _run(q);
  }

  void _onChanged(String v) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 380), () => _run(v.trim()));
  }

  Future<void> _run(String term) async {
    final my = ++_seq;
    final repo = context.repo;
    setState(() {
      _term = term;
      _local = null;
      _remote = null;
      _error = null;
      _searching = term.length >= 2;
    });
    if (term.length < 2) return;
    final remote = repo.search(term, artists: _artists); // MusicBrainz is the slow one: start it now
    unawaited(remote.then((_) {}, onError: (_) {}));
    try {
      final local = await repo.searchLocal(term);
      if (my == _seq && mounted) setState(() => _local = local);
    } on ApiException {
      // local results are best-effort
    }
    try {
      final r = await remote;
      if (my == _seq && mounted) {
        setState(() {
          _remote = r;
          _searching = false;
        });
      }
    } on ApiException catch (e) {
      if (my == _seq && mounted) {
        setState(() {
          _error = e.message;
          _searching = false;
        });
      }
    }
  }

  void _setType(bool artists) {
    if (artists == _artists) return;
    setState(() => _artists = artists);
    _run(_q.text.trim());
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: ListView(
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          padding: const EdgeInsets.fromLTRB(CrSpace.page, 28, CrSpace.page, CrSpace.section),
          children: [
            Semantics(header: true, child: Text('Search', style: CrText.ui(size: 28, weight: FontWeight.w600, height: 1.15))),
            const SizedBox(height: 16),
            SearchBox(
              controller: _q,
              focusNode: _focus,
              hint: 'Album or artist name',
              showButton: false,
              onChanged: _onChanged,
              onSubmit: (q) {
                _debounce?.cancel();
                _run(q);
              },
            ),
            const SizedBox(height: 16),
            _TypeTabs(artists: _artists, onChanged: _setType),
            const SizedBox(height: 16),
            Semantics(
              liveRegion: true,
              child: _searching
                  ? Row(children: [
                      const EqLoader(small: true),
                      const SizedBox(width: 12),
                      Text('Searching all of MusicBrainz…', style: CrText.ui(size: 14, color: CrColors.muted)),
                    ])
                  : _error != null
                      ? Row(children: [
                          Expanded(child: Text(_error!, style: CrText.ui(size: 14, color: CrColors.danger))),
                          CrButton.quiet(label: 'Retry', onPressed: () => _run(_term)),
                        ])
                      : const SizedBox.shrink(),
            ),
            const SizedBox(height: 16),
            ..._results(),
          ],
        ),
      ),
    );
  }

  List<Widget> _results() {
    if (_term.length < 2) return const [EmptyState('Type an album or artist name to search MusicBrainz.')];
    final remote = _remote;
    if (_artists) {
      final list = remote?.artists ?? _local?.artists ?? const <ArtistSummary>[];
      if (remote != null && list.isEmpty) return [EmptyState('No artists found for “$_term”. Try fewer words or check the spelling.')];
      return [for (final a in list) _ArtistRow(artist: a)];
    }
    if (remote == null) {
      final local = _local?.albums ?? const <AlbumSummary>[];
      return local.isEmpty ? const [] : [AlbumGrid(albums: local, showMine: false)];
    }
    if (remote.artist != null) {
      final ar = remote.artist!;
      final studio = remote.artistAlbums.where((a) => a.type != 'EP').toList();
      final eps = remote.artistAlbums.where((a) => a.type == 'EP').toList();
      final block = Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Pressable(
            onTap: () => openArtist(context, ar.id),
            semanticLabel: 'Artist page: ${ar.name}',
            child: Container(
              padding: const EdgeInsets.only(top: 16, bottom: 8),
              decoration: const BoxDecoration(border: Border(top: BorderSide(color: CrColors.line))),
              child: Row(children: [
                Avatar(name: ar.name, size: 52),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(ar.name, style: CrText.ui(size: 24, weight: FontWeight.w600, height: 1.15)),
                    if (ar.meta.isNotEmpty) Text(ar.meta, style: CrText.ui(size: 14, color: CrColors.muted)),
                  ]),
                ),
                const Icon(Icons.chevron_right_rounded, color: CrColors.muted),
              ]),
            ),
          ),
          if (studio.isNotEmpty) ...[_subHead('Albums', studio.length), AlbumGrid(albums: studio, showArtist: false)],
          if (eps.isNotEmpty) ...[_subHead('EPs', eps.length), AlbumGrid(albums: eps, showArtist: false)],
          const SizedBox(height: 32),
        ],
      );
      final others = remote.albums.isEmpty
          ? const SizedBox.shrink()
          : Padding(
              padding: const EdgeInsets.only(bottom: 24),
              child: Column(children: [
                SectionHead(remote.albumsFirst ? 'Best matches' : 'Other results'),
                AlbumGrid(albums: remote.albums, showMine: false),
              ]),
            );
      return remote.albumsFirst ? [others, block] : [block, others];
    }
    if (remote.albums.isEmpty) return [EmptyState('No albums found for “$_term”. Try fewer words or check the spelling.')];
    return [AlbumGrid(albums: remote.albums, showMine: false)];
  }

  Widget _subHead(String title, int n) => Padding(
        padding: const EdgeInsets.only(top: 24, bottom: 16),
        child: Text.rich(
          TextSpan(children: [
            TextSpan(text: title),
            TextSpan(text: '  $n', style: CrText.ui(size: 15, color: CrColors.muted)),
          ]),
          style: CrText.ui(size: 18, weight: FontWeight.w600),
        ),
      );
}

/// Albums | Artists (the selected one is orange: current selection).
class _TypeTabs extends StatelessWidget {
  const _TypeTabs({required this.artists, required this.onChanged});

  final bool artists;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    Widget tab(String label, bool on, bool value) => Semantics(
          selected: on,
          button: true,
          label: label,
          excludeSemantics: true,
          child: Pressable(
            onTap: () => onChanged(value),
            child: Container(
              constraints: const BoxConstraints(minHeight: 40),
              padding: const EdgeInsets.symmetric(horizontal: 16),
              decoration: BoxDecoration(color: on ? CrColors.sticker : Colors.transparent, borderRadius: BorderRadius.circular(4)),
              child: Align(
                widthFactor: 1,
                child: Text(label, style: CrText.ui(size: 15, weight: FontWeight.w600, color: on ? CrColors.onSticker : CrColors.text2)),
              ),
            ),
          ),
        );
    return Align(
      alignment: Alignment.centerLeft,
      child: Container(
        padding: const EdgeInsets.all(4),
        decoration: BoxDecoration(
          color: CrColors.surface,
          borderRadius: BorderRadius.circular(CrRadius.control),
          border: Border.all(color: CrColors.line),
        ),
        child: Row(mainAxisSize: MainAxisSize.min, children: [tab('Albums', !artists, false), tab('Artists', artists, true)]),
      ),
    );
  }
}

class _ArtistRow extends StatelessWidget {
  const _ArtistRow({required this.artist});

  final ArtistSummary artist;

  @override
  Widget build(BuildContext context) {
    return Pressable(
      onTap: () => openArtist(context, artist.id),
      semanticLabel: [artist.name, artist.meta].where((s) => s.isNotEmpty).join(', '),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: const BoxDecoration(border: Border(top: BorderSide(color: CrColors.line))),
        child: Row(children: [
          Avatar(name: artist.name, size: 52),
          const SizedBox(width: 16),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(artist.name, style: CrText.ui(size: 16, weight: FontWeight.w600)),
              if (artist.meta.isNotEmpty) Text(artist.meta, style: CrText.ui(size: 13, color: CrColors.muted)),
            ]),
          ),
        ]),
      ),
    );
  }
}
