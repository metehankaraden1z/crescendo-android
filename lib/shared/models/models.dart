/// JSON shapes returned by the Crescendo API. Field names follow the server (see server.py in crescendo-web).
library;

double? asDouble(Object? value) => value == null ? null : (value as num).toDouble();

int? asInt(Object? value) => value == null ? null : (value as num).toInt();

String asStr(Object? value) => value == null ? '' : '$value';

List<Map<String, dynamic>> asMapList(Object? value) => ((value as List?) ?? const []).cast<Map<String, dynamic>>();

List<String> asStrList(Object? value) => ((value as List?) ?? const []).map((e) => '$e').toList();

/// An album as it appears in bins, lists and search results.
class AlbumSummary {
  const AlbumSummary({required this.id, required this.title, this.artist = '', this.year, this.type, this.avg, this.my});

  factory AlbumSummary.fromJson(Map<String, dynamic> json) => AlbumSummary(
        id: json['id'] as String,
        title: asStr(json['title']),
        artist: asStr(json['artist']),
        year: json['year'] == null ? null : '${json['year']}',
        type: json['type'] as String?,
        avg: asDouble(json['avg']),
        // Profile lists call the owner's rating "score"; everywhere else it is "my".
        my: asInt(json['my'] ?? json['score']),
      );

  final String id;
  final String title;
  final String artist;
  final String? year;
  final String? type;
  final double? avg; // community average, 1–10
  final int? my; // the viewer's (or the profile owner's) rating, 1–10

  /// "2002" or "2015 · EP" (the type is only shown when it isn't a plain album).
  String get meta => [year, if (type != null && type != 'Album') type].whereType<String>().join(' · ');
}

class ArtistSummary {
  const ArtistSummary({required this.id, required this.name, this.meta = ''});

  factory ArtistSummary.fromJson(Map<String, dynamic> json) => ArtistSummary(
        id: json['id'] as String,
        name: asStr(json['name']),
        meta: [
          json['type'],
          json['country'],
          if (json['begin'] != null) 'since ${json['begin']}',
          json['disambiguation'],
        ].whereType<Object>().map((e) => '$e').where((s) => s.isNotEmpty).join(' · '),
      );

  final String id;
  final String name;
  final String meta;
}

/// One row of an activity feed: a listener's ratings of one album in one sitting (track ratings and the
/// album rating are folded together by the server), or an artist rating.
class FeedEvent {
  const FeedEvent({
    required this.kind,
    required this.username,
    required this.score,
    required this.at,
    this.n = 0,
    this.albumId,
    this.albumTitle = '',
    this.artist = '',
    this.firstTitle = '',
    this.itemId,
    this.itemTitle = '',
    this.review = '',
  });

  factory FeedEvent.fromJson(Map<String, dynamic> json) => FeedEvent(
        kind: asStr(json['kind']),
        username: asStr(json['username']),
        score: asDouble(json['score']) ?? 0,
        at: asInt(json['at']) ?? 0,
        n: asInt(json['n']) ?? 0,
        albumId: json['album_id'] as String?,
        albumTitle: asStr(json['album_title']),
        artist: asStr(json['artist']),
        firstTitle: asStr(json['first_title']),
        itemId: json['item_id'] as String?,
        itemTitle: asStr(json['item_title']),
        review: asStr(json['review']),
      );

  final String kind; // "songs", "album" or "artist"
  final String username;
  final double score;
  final int at;
  final int n; // tracks rated in this sitting
  final String? albumId;
  final String albumTitle;
  final String artist;
  final String firstTitle;
  final String? itemId;
  final String itemTitle;
  final String review;
}

class InProgressAlbum {
  const InProgressAlbum({required this.id, required this.title, required this.artist, required this.rated, required this.total});

  factory InProgressAlbum.fromJson(Map<String, dynamic> json) => InProgressAlbum(
        id: json['id'] as String,
        title: asStr(json['title']),
        artist: asStr(json['artist']),
        rated: asInt(json['rated']) ?? 0,
        total: asInt(json['total']) ?? 0,
      );

  final String id;
  final String title;
  final String artist;
  final int rated;
  final int total;
}

class TasteMatch {
  const TasteMatch({required this.percent, this.sharedGenres = const [], this.common = 0});

  static TasteMatch? fromJson(Object? json) {
    if (json is! Map<String, dynamic>) return null;
    return TasteMatch(
      percent: asInt(json['percent']) ?? 0,
      sharedGenres: asStrList(json['shared_genres']),
      common: asInt(json['common']) ?? 0,
    );
  }

  final int percent;
  final List<String> sharedGenres;
  final int common;
}

/// The result of saving a rating: the new community average and count.
class RatingResult {
  const RatingResult({required this.avg, required this.count});

  factory RatingResult.fromJson(Map<String, dynamic> json) =>
      RatingResult(avg: asDouble(json['avg']), count: asInt(json['count']) ?? 0);

  final double? avg;
  final int count;
}
