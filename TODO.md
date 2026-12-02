# COPPER STREAM — Project Status & TODO

_Snapshot generated: 2026-12-02_

## Where Things Stand

### Git & Workspace
- **Branch:** `main` (1 commit ahead of `origin/main`: `c658898` "Initial").
- **Working Tree:** Dirty — **20 modified tracked files** and **3 untracked files** from in-progress work on in-app WebView streaming and native torrent downloading:
  - **Untracked:**
    - `lib/providers/download_provider.dart`
    - `lib/screens/download_progress_screen.dart`
    - `lib/screens/web_player_screen.dart`
  - **Modified (code & dependencies):**
    - `lib/main.dart`, `lib/screens/home_screen.dart`, `lib/screens/profile_selection_screen.dart`, `lib/screens/video_player_screen.dart`, `lib/services/yts_service.dart`, `lib/widgets/download_bottom_sheet.dart`
    - `scrapers/movie_scraper.py`, `scrapers/requirements.txt`
    - `pubspec.yaml`, `pubspec.lock`, and generated Android/macOS/Linux/Windows platform configs (plus `android/build/reports/problems/problems-report.html`)
- **Un-ignored local Python artifacts:** `scrapers/venv/` and `scrapers/__pycache__/` are present on disk and not excluded in `.gitignore`.

### What's Built
- **Core App & Theme (`lib/main.dart`, `lib/theme.dart`):** Dark UI (`#000000` / `#121212`) with Gold/Amber (`#FFC107`) accent and `Inter`/`Outfit` typography (`google_fonts`), wired with `MultiProvider` (`MovieProvider`, `ProfileProvider`, `DownloadProvider`).
- **Profiles (`lib/providers/profile_provider.dart`, `lib/screens/profile_selection_screen.dart`, `lib/screens/add_profile_screen.dart`):** 3 default in-memory profiles (`Main`, `Kids`, `Guest`), add up to 7 profiles, switch profile from `HomeScreen`.
- **Movie Discovery & Search (`lib/services/movie_service.dart`, `lib/providers/movie_provider.dart`, `lib/screens/home_screen.dart`, `lib/screens/search_screen.dart`, `lib/screens/movie_details_screen.dart`):** TMDB API integration for Trending, Popular, Top Rated, Upcoming, debounced Search (500ms), and IMDB ID lookup (`MockMovieService` also available).
- **Streaming & Playback (`lib/services/scraper_service.dart`, `lib/screens/video_player_screen.dart`, `lib/screens/web_player_screen.dart`):**
  - Connects to the local Flask scraper (`http://10.0.2.2:5000` on Android, `http://127.0.0.1:5000` elsewhere).
  - Plays direct `.mp4`/`.m3u8`/`.mkv` streams with `video_player` + `chewie`.
  - Prompts **Watch in App** (`WebPlayerScreen` via `webview_flutter`) or **Open in Browser** (`url_launcher`) for iframe/web embeds.
- **Torrent Downloads (`lib/services/yts_service.dart`, `lib/widgets/download_bottom_sheet.dart`, `lib/providers/download_provider.dart`, `lib/screens/download_progress_screen.dart`):**
  - Searches YTS across 4 fallback domains (`yts.bz`, `movies-api.accel.li`, `yts.mx`, `yts.ag`) and displays quality options (`2160P`, `1080P`, `720P`) with seeds/peers.
  - Downloads magnets via `libtorrent_flutter` to `<ApplicationSupportDirectory>/Downloads/<movieTitle> (<quality>)`.
- **Python Scraper Backend (`scrapers/app.py`, `scrapers/movie_scraper.py`):**
  - Flask + CORS API (`GET /api/stream`) running 5 concurrent indexers: `ArchiveOrgIndexer`, `VidsrcIndexer` (`vidsrcme.ru`), `TwoEmbedIndexer`, `TorrentioIndexer`, and `YtsIndexer`.

### Health Check (Analysis & Tests)
- **Dart Static Analysis (`analyze_files`):** 0 errors, 1 warning, 2 info lints:
  - Warning: `lib/screens/video_player_screen.dart:208` (`unnecessary_null_comparison` on `widget.movie.posterPath`)
  - Info: `lib/providers/download_provider.dart:53` (`unnecessary_brace_in_string_interps`)
  - Info: `lib/widgets/download_bottom_sheet.dart:184` (`unnecessary_underscores`)
- **Python Syntax (`py_compile`):** `scrapers/app.py` and `scrapers/movie_scraper.py` compile cleanly.
- **Flutter Tests (`run_tests`):** 5 passed, 1 failed:
  - `test/profile_provider_test.dart`: 5/5 passing.
  - `test/widget_test.dart`: Failing (still contains the default counter smoke test; pumping `StreamApp()` directly fails with `ProviderNotFoundException` for `ProfileProvider` and triggers a `RenderFlex` overflow in `ProfileSelectionScreen`).

---

## TODO

### High Priority (Bugs & Broken Tests)
- [ ] **Fix torrent ID mismatch in `lib/providers/download_provider.dart`:** Capture and use the `int` ID returned by `_engine!.addMagnet(...)` as the `_tasks` map key instead of generating `_nextId++` starting at `1` (native IDs can start at `0`, causing `_onTorrentUpdates`, `pauseDownload`, `resumeDownload`, and `removeDownload` to miss or target the wrong torrent).
- [ ] **Allow `taskId == 0` in `lib/widgets/download_bottom_sheet.dart`:** Change `if (taskId > 0)` (line 81) to `if (taskId >= 0)`.
- [ ] **Fix `ProfileSelectionScreen` vertical overflow:** Wrap the centered `Column` in `lib/screens/profile_selection_screen.dart` in a `SingleChildScrollView` so smaller/landscape screens do not throw a `RenderFlex` overflow.
- [ ] **Fix `test/widget_test.dart`:** Replace the default counter smoke test with real smoke tests for `StreamApp` (and either move `MultiProvider` inside `StreamApp` or provide test providers).
- [ ] **Clean up Dart analyzer warning & lints:**
  - `lib/screens/video_player_screen.dart:208`: Replace `widget.movie.posterPath != null` with `widget.movie.posterPath.isNotEmpty`.
  - `lib/providers/download_provider.dart:53`: Change `'${bytesPerSec} B/s'` to `'$bytesPerSec B/s'`.
  - `lib/widgets/download_bottom_sheet.dart:184`: Replace `(_, __)` with `(_, _)`.

### Features & Incomplete UI
- [ ] **Add a Downloads hub/screen:** Add a way to view active and completed downloads from `HomeScreen` (currently `DownloadProgressScreen` is only reachable right after starting a download).
- [ ] **Implement "Open Folder" action:** Replace the `// TODO: open file location` stub in `lib/screens/download_progress_screen.dart`.
- [ ] **Fetch real movie credits & rating in `MovieDetailsScreen`:** Replace hardcoded `"13+"`, `"Cast: Cillian Murphy, Emily Blunt, Matt Damon..."`, and `"Director: Christopher Nolan"` in `lib/screens/movie_details_screen.dart` with TMDB movie details/credits data.
- [ ] **Display dynamic indexer name in `VideoPlayerScreen`:** Replace hardcoded `'Stream found via Vidsrc'` (`lib/screens/video_player_screen.dart:229`) with the actual source/indexer returned by the scraper (or let users pick from multiple returned sources).
- [ ] **Wire up "My List" button:** Implement watchlist state and persistence for the `"My List"` button in `HeroBanner` (`lib/widgets/movie_widgets.dart`).
- [ ] **Wire up "Edit" profiles & Kids filtering:** Implement the `"Edit"` button on `ProfileSelectionScreen` and filter mature content when `Profile.isKids` is `true`.
- [ ] **Integrate movie trailers:** Wire `MovieProvider.fetchTrailerKey` + `youtube_player_iframe` into `MovieDetailsScreen`.
- [ ] **Add local persistence:** Persist user profiles, watchlist, and download history across restarts (e.g., via `sqflite`, which is already in `Podfile.lock`, or `shared_preferences`).

### Backend & Housekeeping
- [ ] **Scraper indexers (`scrapers/movie_scraper.py`):** Implement or remove the commented-out `RabbitStreamIndexer` and `GDriveTelegramIndexer` TODOs; consider adding logging instead of silent `except: pass` blocks.
- [ ] **Update `.gitignore`:** Add `scrapers/venv/` and `scrapers/__pycache__/` (and consider untracking `android/build/reports/problems/problems-report.html`).
- [ ] **Commit or clean up dirty working tree:** Review the 20 modified and 3 untracked files and commit a clean checkpoint.
- [ ] **Externalize TMDB API key:** Move the hardcoded key out of `lib/core/api_config.dart` and `scrapers/movie_scraper.py` into environment config / `--dart-define` before distributing.
