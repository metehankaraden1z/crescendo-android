# Crescendo for Android and iOS

The phone app for **Crescendo**, the track-by-track music rating app. Search any album on MusicBrainz, rate
it song by song in half-stars, rate the album as a whole, and watch your Taste DNA build itself.

One Flutter codebase builds both the Android and the iOS app. It works like the website and looks like it:
the same "record store" design (vinyl-black ground, one sticker-orange accent for scores, Anton signage for
titles; see `DESIGN.md` in the web project) and the same server API, so ratings made in the app show up on the
website and the other way round.

## Features (same as the website)

- **Browse without an account.** Signing in is asked for when you rate, follow, save or write.
- **Accounts:** create an account (with the server's "I'm not a robot" check when it is switched on), log in,
  change or set a password, sign out of every device, delete your account. The session is kept in the iOS
  Keychain / Android Keystore.
- **Home:** signed out, the shop window: "Every song gets a score", search, and real albums wearing their
  community scores, fresh ratings and the highest rated. Signed in: your stats, albums you're part-way
  through, what's hot, and feeds from people you follow and from everyone.
- **Search:** albums and artists. Albums Crescendo already knows appear at once; MusicBrainz results follow.
  Searching an artist's name ("eminem") leads with their albums and EPs.
- **Album page:** the community average as a score sticker, your album rating, the tracklist with community
  bars and your star rating for every song, Listen Later, reviews, and writing your own.
- **Rate track by track:** one song at a time. Your score lands as a sticker and stays for a moment before the
  next song; changing a score you already gave offers Undo. Then the album as a whole, with an optional review.
- **Artist page:** details, genres, community average, your rating of the artist, top-rated songs, albums, EPs,
  and live albums and compilations on request.
- **Profiles:** Taste DNA (genre fingerprint, rating chart, verdict), top albums, songs and artists, recent
  activity, Listen Later, taste match with you, and Follow.
- **People:** every listener, ranked by how closely their taste matches yours.

Phones get the same four tabs as the website's phone layout: Home, Search, People and Me.

## Requirements

- Flutter 3.47 or newer (Dart 3.13+)
- Android: the Android SDK (Android Studio, or the command-line tools) and an emulator or a phone with USB debugging
- iOS: a Mac with Xcode 16+ and CocoaPods (Apple only allows building iOS apps on macOS)
- A running Crescendo server (`python3 server.py` in the web project)

## Run it

```bash
flutter pub get
flutter run
```

By default the app connects to `http://10.0.2.2:8000` on the Android emulator (how it reaches a server on the
same computer) and `http://127.0.0.1:8000` on the iOS simulator. To use another server:

```bash
flutter run --dart-define=API_BASE_URL=http://192.168.1.20:8000
```

On a real phone, start the server with `python3 server.py --host 0.0.0.0` and use your computer's address.
Plain HTTP is only allowed for local development; release builds need the server behind HTTPS.

### iOS

On a Mac:

```bash
cd ios && pod install && cd ..
flutter run -d ios
```

To put it on an iPhone or the App Store you need an Apple Developer account; set your team under
Runner → Signing & Capabilities in Xcode.

## Sign-up robot check

When the server has Cloudflare Turnstile switched on (`CRESCENDO_TURNSTILE_SITEKEY` / `_SECRET`), sign-up
needs its "I'm not a robot" check. A native app can't draw that widget itself, so the app opens the server's
own `/captcha.html` in a small web view and receives the token through a JavaScript channel.

## Project structure

```
lib/
├── main.dart                 # app setup, session check
├── core/
│   ├── config/               # server address
│   ├── network/              # API client, secure session storage, errors
│   ├── session/              # who is signed in, sign-in options
│   └── theme/                # colours, type, motion, app theme
├── shared/
│   ├── data/                 # one repository with every server call and its data shapes
│   ├── models/               # album, artist, feed, match models
│   ├── nav.dart              # opening pages and asking for sign-in
│   └── widgets/              # sleeve covers, score stickers, stars, buttons, feed rows…
└── features/
    ├── shell/                # Home · Search · People · Me tabs
    ├── home/  search/  people/
    ├── album/                # album page and track-by-track rating
    ├── artist/
    ├── profile/              # profile, Taste DNA, account settings
    └── auth/                 # create account / log in, robot check
```

Music data from [MusicBrainz](https://musicbrainz.org), cover art from the
[Cover Art Archive](https://coverartarchive.org).
