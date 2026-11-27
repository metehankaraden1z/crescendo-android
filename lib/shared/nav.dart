import 'package:material_ui/material_ui.dart';

import '../core/app_scope.dart';
import '../features/album/album_screen.dart';
import '../features/artist/artist_screen.dart';
import '../features/auth/auth_screen.dart';
import '../features/profile/profile_screen.dart';

/// Pages open inside the current tab, so the tab bar stays on screen (as the web's phone tab bar does).
Future<T?> _push<T>(BuildContext context, Widget page) =>
    Navigator.of(context).push<T>(MaterialPageRoute(builder: (_) => page));

void openAlbum(BuildContext context, String id, {bool rate = false}) => _push(context, AlbumScreen(id: id, startRating: rate));

void openArtist(BuildContext context, String id) => _push(context, ArtistScreen(id: id));

void openUser(BuildContext context, String username) => _push(context, ProfileScreen(username: username));

/// Signs the visitor in when an action needs an account (rating, following, saving, writing).
/// Returns true when there is a signed-in user afterwards. [reason] "rate" changes the wording.
Future<bool> requireLogin(BuildContext context, {String reason = '', AuthMode mode = AuthMode.join}) async {
  final session = AppScope.read(context);
  if (session.isLoggedIn) return true;
  await Navigator.of(context, rootNavigator: true).push(
    MaterialPageRoute(fullscreenDialog: true, builder: (_) => AuthScreen(mode: mode, reason: reason, asPage: true)),
  );
  return session.isLoggedIn;
}
