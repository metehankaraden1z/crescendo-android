import '../../core/network/api_service.dart';
import '../models/models.dart';

// ---------------------------------------------------------------- home

class HomeData {
  const HomeData({
    required this.trending,
    required this.topRated,
    required this.recent,
    required this.followingFeed,
    required this.inProgress,
    required this.songs,
    required this.albums,
    required this.artists,
  });

  factory HomeData.fromJson(Map<String, dynamic> json) {
    final counts = (json['my_counts'] as Map<String, dynamic>?) ?? const {};
    return HomeData(
      trending: asMapList(json['trending']).map(AlbumSummary.fromJson).toList(),
      topRated: asMapList(json['top_rated']).map(AlbumSummary.fromJson).toList(),
      recent: asMapList(json['recent']).map(FeedEvent.fromJson).toList(),
      followingFeed: asMapList(json['following_feed']).map(FeedEvent.fromJson).toList(),
      inProgress: asMapList(json['in_progress']).map(InProgressAlbum.fromJson).toList(),
      songs: asInt(counts['songs']) ?? 0,
      albums: asInt(counts['albums']) ?? 0,
      artists: asInt(counts['artists']) ?? 0,
    );
  }

  final List<AlbumSummary> trending;
  final List<AlbumSummary> topRated;
  final List<FeedEvent> recent;
  final List<FeedEvent> followingFeed;
  final List<InProgressAlbum> inProgress;
  final int songs;
  final int albums;
  final int artists;
}

// ---------------------------------------------------------------- search

class LocalResults {
  const LocalResults({this.albums = const [], this.artists = const []});

  factory LocalResults.fromJson(Map<String, dynamic> json) => LocalResults(
        albums: asMapList(json['albums']).map(AlbumSummary.fromJson).toList(),
        artists: asMapList(json['artists']).map(ArtistSummary.fromJson).toList(),
      );

  final List<AlbumSummary> albums;
  final List<ArtistSummary> artists;
}

class SearchResult {
  const SearchResult({this.albums = const [], this.artists = const [], this.artist, this.artistAlbums = const [], this.albumsFirst = false});

  final List<AlbumSummary> albums;
  final List<ArtistSummary> artists; // only for an artist search

  /// Set when the query names an artist ("eminem"): their discography leads the results.
  final ArtistSummary? artist;
  final List<AlbumSummary> artistAlbums;
  final bool albumsFirst;
}

// ---------------------------------------------------------------- album

class Track {
  Track({
    required this.id,
    required this.title,
    required this.disc,
    required this.position,
    this.lengthMs,
    this.credit,
    this.avg,
    this.count = 0,
    this.my,
  });

  factory Track.fromJson(Map<String, dynamic> json) => Track(
        id: json['id'] as String,
        title: asStr(json['title']),
        disc: asInt(json['disc']) ?? 1,
        position: asInt(json['position']) ?? 0,
        lengthMs: asInt(json['length_ms']),
        credit: json['artist_credit'] as String?,
        avg: asDouble(json['avg']),
        count: asInt(json['count']) ?? 0,
        my: asInt(json['my']),
      );

  final String id;
  final String title;
  final int disc;
  final int position;
  final int? lengthMs;
  final String? credit; // only set when it differs from the album artist
  double? avg;
  int count;
  int? my;
}

class Review {
  const Review({required this.username, required this.score, required this.review, required this.updatedAt});

  factory Review.fromJson(Map<String, dynamic> json) => Review(
        username: asStr(json['username']),
        score: asInt(json['score']),
        review: asStr(json['review']),
        updatedAt: asInt(json['updated_at']),
      );

  final String username;
  final int? score;
  final String review;
  final int? updatedAt;
}

class AlbumDetail {
  AlbumDetail({
    required this.id,
    required this.title,
    required this.artist,
    required this.artistId,
    required this.year,
    required this.type,
    required this.secondary,
    required this.genres,
    required this.tracks,
    required this.avg,
    required this.count,
    required this.reviews,
    required this.signedIn,
    required this.myScore,
    required this.myReview,
    required this.listenLater,
  });

  factory AlbumDetail.fromJson(Map<String, dynamic> json) {
    final album = json['album'] as Map<String, dynamic>;
    final stats = json['stats'] as Map<String, dynamic>;
    final mine = json['mine'] as Map<String, dynamic>?;
    return AlbumDetail(
      id: album['id'] as String,
      title: asStr(album['title']),
      artist: asStr(album['artist']),
      artistId: album['artist_id'] as String?,
      year: album['year'] == null ? null : '${album['year']}',
      type: album['type'] as String?,
      secondary: asStrList(album['secondary']),
      genres: asStrList(album['genres']),
      tracks: asMapList(json['tracks']).map(Track.fromJson).toList(),
      avg: asDouble(stats['avg']),
      count: asInt(stats['count']) ?? 0,
      reviews: asMapList(json['reviews']).map(Review.fromJson).toList(),
      signedIn: mine != null,
      myScore: asInt(mine?['score']),
      myReview: asStr(mine?['review']),
      listenLater: (mine?['listen_later'] as bool?) ?? false,
    );
  }

  final String id;
  final String title;
  final String artist;
  final String? artistId;
  final String? year;
  final String? type;
  final List<String> secondary;
  final List<String> genres;
  final List<Track> tracks;
  double? avg;
  int count;
  List<Review> reviews;
  final bool signedIn;
  int? myScore;
  String myReview;
  bool listenLater;

  /// "Album · 2002" (web: type, secondary types and year).
  String get meta => [type ?? 'Release', ...secondary, year].whereType<String>().join(' · ');

  int get ratedTracks => tracks.where((t) => t.my != null).length;

  double? get myTrackAverage {
    final rated = tracks.where((t) => t.my != null).toList();
    if (rated.isEmpty) return null;
    return rated.fold<int>(0, (sum, t) => sum + t.my!) / rated.length;
  }
}

// ---------------------------------------------------------------- artist

class ArtistSong {
  const ArtistSong({required this.title, required this.albumId, required this.albumTitle, required this.avg, required this.count});

  factory ArtistSong.fromJson(Map<String, dynamic> json) => ArtistSong(
        title: asStr(json['title']),
        albumId: json['album_id'] as String,
        albumTitle: asStr(json['album_title']),
        avg: asDouble(json['avg']) ?? 0,
        count: asInt(json['count']) ?? 0,
      );

  final String title;
  final String albumId;
  final String albumTitle;
  final double avg;
  final int count;
}

class ArtistDetail {
  ArtistDetail({
    required this.id,
    required this.name,
    required this.type,
    required this.country,
    required this.disambiguation,
    required this.begin,
    required this.end,
    required this.genres,
    required this.albums,
    required this.avg,
    required this.count,
    required this.topSongs,
    required this.myScore,
  });

  factory ArtistDetail.fromJson(Map<String, dynamic> json) {
    final a = json['artist'] as Map<String, dynamic>;
    final stats = (json['stats'] as Map<String, dynamic>?) ?? const {};
    final mine = json['mine'] as Map<String, dynamic>?;
    return ArtistDetail(
      id: a['id'] as String,
      name: asStr(a['name']),
      type: a['type'] as String?,
      country: a['country'] as String?,
      disambiguation: a['disambiguation'] as String?,
      begin: a['begin'] == null ? null : '${a['begin']}',
      end: a['end'] == null ? null : '${a['end']}',
      genres: asStrList(a['genres']),
      albums: asMapList(json['albums']).map((m) => (album: AlbumSummary.fromJson(m), secondary: asStrList(m['secondary']))).toList(),
      avg: asDouble(stats['avg']),
      count: asInt(stats['count']) ?? 0,
      topSongs: asMapList(json['top_songs']).map(ArtistSong.fromJson).toList(),
      myScore: asInt(mine?['score']),
    );
  }

  final String id;
  final String name;
  final String? type;
  final String? country;
  final String? disambiguation;
  final String? begin;
  final String? end;
  final List<String> genres;
  final List<({AlbumSummary album, List<String> secondary})> albums;
  double? avg;
  int count;
  final List<ArtistSong> topSongs;
  int? myScore;

  String? get years => begin == null ? null : '$begin–${end ?? 'present'}';

  List<AlbumSummary> get studio =>
      [for (final a in albums) if (a.album.type == 'Album' && a.secondary.isEmpty) a.album];

  List<AlbumSummary> get eps => [for (final a in albums) if (a.album.type == 'EP' && a.secondary.isEmpty) a.album];
}

// ---------------------------------------------------------------- profile

class TopSong {
  const TopSong({required this.title, required this.artist, required this.albumId, required this.albumTitle, required this.score});

  factory TopSong.fromJson(Map<String, dynamic> json) => TopSong(
        title: asStr(json['title']),
        artist: asStr(json['artist']),
        albumId: json['album_id'] as String,
        albumTitle: asStr(json['album_title']),
        score: asInt(json['score']) ?? 0,
      );

  final String title;
  final String artist;
  final String albumId;
  final String albumTitle;
  final int score;
}

class TopArtist {
  const TopArtist({required this.id, required this.name, required this.score, required this.n, this.coverAlbum});

  factory TopArtist.fromJson(Map<String, dynamic> json) => TopArtist(
        id: json['id'] as String,
        name: asStr(json['name']),
        score: asDouble(json['explicit']) ?? asDouble(json['avg']) ?? 0,
        n: asInt(json['n']) ?? 0,
        coverAlbum: json['cover_album'] as String?,
      );

  final String id;
  final String name;
  final double score;
  final int n;
  final String? coverAlbum;
}

class ProfileData {
  const ProfileData({
    required this.username,
    required this.bio,
    required this.joined,
    required this.songs,
    required this.albums,
    required this.artists,
    required this.followers,
    required this.following,
    required this.average,
    required this.distribution,
    required this.genres,
    required this.topAlbums,
    required this.topSongs,
    required this.topArtists,
    required this.inProgress,
    required this.listenLater,
    required this.recent,
    required this.isMe,
    required this.match,
    required this.isFollowing,
  });

  factory ProfileData.fromJson(Map<String, dynamic> json) {
    final user = json['user'] as Map<String, dynamic>;
    final counts = json['counts'] as Map<String, dynamic>;
    return ProfileData(
      username: asStr(user['username']),
      bio: asStr(user['bio']),
      joined: asInt(user['joined']),
      songs: asInt(counts['songs']) ?? 0,
      albums: asInt(counts['albums']) ?? 0,
      artists: asInt(counts['artists']) ?? 0,
      followers: asInt(counts['followers']) ?? 0,
      following: asInt(counts['following']) ?? 0,
      average: asDouble(counts['avg']),
      distribution: ((json['distribution'] as List?) ?? const []).map((v) => asInt(v) ?? 0).toList(),
      genres: [for (final g in asMapList(json['genres'])) (name: asStr(g['name']), weight: asDouble(g['weight']) ?? 0)],
      topAlbums: asMapList(json['top_albums']).map(AlbumSummary.fromJson).toList(),
      topSongs: asMapList(json['top_songs']).map(TopSong.fromJson).toList(),
      topArtists: asMapList(json['top_artists']).map(TopArtist.fromJson).toList(),
      inProgress: asMapList(json['in_progress']).map(InProgressAlbum.fromJson).toList(),
      listenLater: asMapList(json['listen_later']).map(AlbumSummary.fromJson).toList(),
      recent: asMapList(json['recent']).map(FeedEvent.fromJson).toList(),
      isMe: (json['is_me'] as bool?) ?? false,
      match: TasteMatch.fromJson(json['match']),
      isFollowing: (json['following'] as bool?) ?? false,
    );
  }

  final String username;
  final String bio;
  final int? joined;
  final int songs;
  final int albums;
  final int artists;
  final int followers;
  final int following;
  final double? average; // 1–10
  final List<int> distribution; // song ratings per score 1..10
  final List<({String name, double weight})> genres; // weight relative to the top genre
  final List<AlbumSummary> topAlbums;
  final List<TopSong> topSongs;
  final List<TopArtist> topArtists;
  final List<InProgressAlbum> inProgress;
  final List<AlbumSummary> listenLater;
  final List<FeedEvent> recent;
  final bool isMe;
  final TasteMatch? match;
  final bool isFollowing;

  bool get isEmpty => songs == 0 && albums == 0 && artists == 0;
}

// ---------------------------------------------------------------- people

class Person {
  const Person({required this.username, required this.ratings, required this.topGenres, required this.following, this.match});

  factory Person.fromJson(Map<String, dynamic> json) => Person(
        username: asStr(json['username']),
        ratings: asInt(json['ratings']) ?? 0,
        topGenres: asStrList(json['top_genres']),
        following: (json['following'] as bool?) ?? false,
        match: TasteMatch.fromJson(json['match']),
      );

  final String username;
  final int ratings;
  final List<String> topGenres;
  final bool following;
  final TasteMatch? match;
}

// ---------------------------------------------------------------- repository

/// Every call the app makes, one method per server route.
class Repository {
  Repository(this._api);

  final ApiService _api;

  Future<HomeData> home() async => HomeData.fromJson(await _api.get('/api/home'));

  Future<LocalResults> searchLocal(String q) async =>
      LocalResults.fromJson(await _api.get('/api/search/local', query: {'q': q}));

  Future<SearchResult> search(String q, {bool artists = false}) async {
    final json = await _api.get('/api/search', query: {'q': q, if (artists) 'type': 'artist'});
    if (artists) return SearchResult(artists: asMapList(json['results']).map(ArtistSummary.fromJson).toList());
    final artist = json['artist'] as Map<String, dynamic>?;
    return SearchResult(
      albums: asMapList(json['results']).map(AlbumSummary.fromJson).toList(),
      artist: artist == null ? null : ArtistSummary.fromJson(artist),
      artistAlbums: asMapList(json['artist_albums']).map(AlbumSummary.fromJson).toList(),
      albumsFirst: (json['albums_first'] as bool?) ?? false,
    );
  }

  Future<AlbumDetail> album(String id) async => AlbumDetail.fromJson(await _api.get('/api/album/$id'));

  Future<ArtistDetail> artist(String id) async => ArtistDetail.fromJson(await _api.get('/api/artist/$id'));

  Future<List<AlbumSummary>> artistOther(String id) async =>
      asMapList((await _api.get('/api/artist/$id/other'))['albums']).map(AlbumSummary.fromJson).toList();

  Future<ProfileData> user(String username) async =>
      ProfileData.fromJson(await _api.get('/api/users/${Uri.encodeComponent(username)}'));

  Future<List<Person>> people() async => asMapList((await _api.get('/api/people'))['people']).map(Person.fromJson).toList();

  /// [score] 1–10, or null to clear the rating.
  Future<RatingResult> rateSong({required String song, required String album, int? score}) async =>
      RatingResult.fromJson(await _api.put('/api/ratings/song', {'song': song, 'album': album, 'score': score}));

  Future<RatingResult> rateAlbum({required String album, int? score, String review = ''}) async =>
      RatingResult.fromJson(await _api.put('/api/ratings/album', {'album': album, 'score': score, 'review': review}));

  Future<RatingResult> rateArtist({required String artist, int? score, String review = ''}) async =>
      RatingResult.fromJson(await _api.put('/api/ratings/artist', {'artist': artist, 'score': score, 'review': review}));

  Future<void> setListenLater(String album, bool on) =>
      on ? _api.post('/api/listen-later/$album') : _api.delete('/api/listen-later/$album');

  Future<void> setFollowing(String username, bool on) {
    final path = '/api/users/${Uri.encodeComponent(username)}/follow';
    return on ? _api.post(path) : _api.delete(path);
  }

  Future<void> updateBio(String bio) => _api.put('/api/me', {'bio': bio});
}
