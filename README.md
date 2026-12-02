# COPPER STREAM

A movie streaming and downloading application built with Flutter, featuring a dark cinema theme with a Gold/Amber (`#FFC107`) accent.

## Features
- Profile selection and creation (`Main`, `Kids`, `Guest`, up to 7 profiles)
- Cinematic Hero Banner and horizontal movie categories (Trending, Popular, Top Rated, Upcoming) powered by TMDB (with a `MockMovieService` fallback)
- Debounced movie search and detailed movie views
- Stream resolution via a local Python/Flask scraper backend (`scrapers/`), with native playback (`video_player` / `chewie`) and in-app WebView or external browser playback for web embeds
- Torrent discovery via YTS and native magnet downloading via `libtorrent_flutter`

## How to Run

### 1. Start the local scraper API (optional, required for stream resolution)
```bash
cd /Users/nchimunyamasenke/Projects/streaming_app/scrapers
./venv/bin/python app.py
```

### 2. Run the Flutter app
```bash
cd /Users/nchimunyamasenke/Projects/streaming_app
flutter run
```
