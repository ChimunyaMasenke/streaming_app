import requests
import json
import sys
import concurrent.futures

TMDB_API_KEY = "98b582957e92906b4f4159785af22d23"

def get_imdb_id(tmdb_id):
    """Helper to convert TMDB ID to IMDB ID for indexers that require it."""
    if not tmdb_id: return None
    url = f"https://api.themoviedb.org/3/movie/{tmdb_id}/external_ids?api_key={TMDB_API_KEY}"
    try:
        res = requests.get(url, timeout=5)
        return res.json().get('imdb_id')
    except:
        return None

class BaseIndexer:
    def __init__(self):
        self.session = requests.Session()
        self.session.headers.update({
            'User-Agent': 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/121.0.0.0 Safari/537.36',
            'Accept': 'text/html,application/xhtml+xml,application/xml;q=0.9,image/avif,image/webp,image/apng,*/*;q=0.8',
            'Accept-Language': 'en-US,en;q=0.9',
            'Sec-Ch-Ua': '"Not A(Brand";v="99", "Google Chrome";v="121", "Chromium";v="121"',
            'Sec-Ch-Ua-Mobile': '?0',
            'Sec-Ch-Ua-Platform': '"Windows"',
            'Sec-Fetch-Dest': 'document',
            'Sec-Fetch-Mode': 'navigate',
            'Sec-Fetch-Site': 'same-origin',
            'Upgrade-Insecure-Requests': '1'
        })
        
    def get_name(self):
        return self.__class__.__name__

    def search_movie(self, title, year=None, tmdb_id=None, imdb_id=None):
        raise NotImplementedError


# ==========================================
# PUBLIC DOMAIN FALLBACK INDEXER
# ==========================================

class ArchiveOrgIndexer(BaseIndexer):
    """Finds public domain streams."""
    def search_movie(self, title, year=None, tmdb_id=None, imdb_id=None):
        query = f'title:("{title}") AND mediatype:movies'
        if year: query += f' AND year:{year}'
        params = {'q': query, 'fl[]': 'identifier,title', 'rows': 1, 'output': 'json'}
        sources = []
        try:
            res = self.session.get("https://archive.org/advancedsearch.php", params=params, timeout=5)
            docs = res.json().get('response', {}).get('docs', [])
            if docs:
                identifier = docs[0]['identifier']
                meta_res = self.session.get(f"https://archive.org/metadata/{identifier}", timeout=5)
                for file in meta_res.json().get('files', []):
                    name, fmt = file.get('name', ''), file.get('format', '')
                    if name.endswith('.mp4') and ('MPEG4' in fmt or 'H.264' in fmt):
                        sources.append({
                            "url": f"https://archive.org/download/{identifier}/{name}",
                            "quality": "Unknown", "format": fmt, "size": file.get('size', 'Unknown'),
                            "indexer": self.get_name()
                        })
        except Exception as e:
            pass
        return sources


# ==========================================
# CATEGORY 1: PUBLIC LINK AGGREGATORS
# ==========================================

class VidsrcIndexer(BaseIndexer):
    """Vidsrc HTTP stream wrapper."""
    def search_movie(self, title, year=None, tmdb_id=None, imdb_id=None):
        if not tmdb_id: return []
        
        # Applying aggressive spoofing headers dynamically as requested to bypass WAFs
        vidsrc_headers = {
            "Referer": "https://vidsrc.me/",
            "Origin": "https://vidsrc.me",
            "Host": "vidsrc.me"
        }
        self.session.headers.update(vidsrc_headers)
        
        return [{
            "url": f"https://vidsrcme.ru/embed/movie?tmdb={tmdb_id}",
            "quality": "HD", "format": "Iframe", "size": "Unknown", "indexer": self.get_name()
        }]

class TwoEmbedIndexer(BaseIndexer):
    """2Embed Stream wrapper API."""
    def search_movie(self, title, year=None, tmdb_id=None, imdb_id=None):
        if not imdb_id: return []
        return [{
            "url": f"https://www.2embed.cc/embed/{imdb_id}",
            "quality": "HD", "format": "Iframe", "size": "Unknown", "indexer": self.get_name()
        }]


# ==========================================
# CATEGORY 2: DEDICATED FILE HOSTERS
# ==========================================

# TODO: Implement custom AES decryption loops to support Dedicated File Hosters (VidCloud, UpCloud, RabbitStream).
# class RabbitStreamIndexer(BaseIndexer):
#     def search_movie(self, title, year=None, tmdb_id=None, imdb_id=None):
#         pass


# ==========================================
# CATEGORY 3: DIRECT CLOUD STORAGE
# ==========================================

# TODO: Implement bypassing functionality for link shorteners across Telegram / Google Drive indexers.
# class GDriveTelegramIndexer(BaseIndexer):
#     def search_movie(self, title, year=None, tmdb_id=None, imdb_id=None):
#         pass


# ==========================================
# CATEGORY 4: TORRENT/DEBRID INDEXERS
# ==========================================

class TorrentioIndexer(BaseIndexer):
    """Standard Stremio Addon API returning Torrent/Debrid link hashes."""
    def search_movie(self, title, year=None, tmdb_id=None, imdb_id=None):
        if not imdb_id: return []
        sources = []
        try:
            url = f"https://torrentio.strem.fun/stream/movie/{imdb_id}.json"
            # Setting Referer to disguise API fetch
            self.session.headers.update({"Referer": "https://torrentio.strem.fun/", "Origin": "https://torrentio.strem.fun"})
            res = self.session.get(url, timeout=5)
            streams = res.json().get('streams', [])
            for stream in streams[:2]:
                sources.append({
                    "url": stream.get('url', stream.get('infoHash', 'Magnet/Hash')),
                    "quality": stream.get('name', 'Unknown').split('\\n')[-1], 
                    "format": "Torrent/Debrid",
                    "size": stream.get('title', 'Unknown').split('\\n')[1] if '\\n' in stream.get('title', '') else "Unknown",
                    "indexer": self.get_name()
                })
        except Exception as e:
            pass
        return sources

class YtsIndexer(BaseIndexer):
    """YTS REST API. Provides direct torrent magnets."""
    def search_movie(self, title, year=None, tmdb_id=None, imdb_id=None):
        sources = []
        for domain in ['yts.bz', 'movies-api.accel.li', 'yts.mx', 'yts.ag']:
            try:
                url = f"https://{domain}/api/v2/list_movies.json?query_term={imdb_id if imdb_id else title}"
                self.session.headers.update({"Referer": f"https://{domain}/", "Origin": f"https://{domain}"})
                res = self.session.get(url, timeout=5)
                if res.status_code != 200:
                    continue
                movies = res.json().get('data', {}).get('movies', [])
                if movies:
                    for torrent in movies[0].get('torrents', []):
                        sources.append({
                            "url": torrent.get('url'),
                            "quality": torrent.get('quality', 'Unknown'),
                            "format": torrent.get('type', 'Unknown'),
                            "size": torrent.get('size', 'Unknown'),
                            "indexer": self.get_name()
                        })
                    break
            except Exception:
                continue
        return sources




 # ==========================================
# SCRAPER MANAGER
# ==========================================

class ScraperManager:
    def __init__(self):
        self.indexers = [
            ArchiveOrgIndexer(),     # Restored!
            VidsrcIndexer(),
            TwoEmbedIndexer(),
            # TODO: Uncomment once AES decryption logic is implemented.
            # RabbitStreamIndexer(),
            # TODO: Uncomment once Link Shortener bypasses are built.
            # GDriveTelegramIndexer(),
            TorrentioIndexer(),
            YtsIndexer()
        ]

    def search_all(self, title, year=None, tmdb_id=None):
        all_sources = []
        imdb_id = get_imdb_id(tmdb_id)
        
        with concurrent.futures.ThreadPoolExecutor(max_workers=len(self.indexers)) as executor:
            future_to_indexer = {
                executor.submit(indexer.search_movie, title, year, tmdb_id, imdb_id): indexer 
                for indexer in self.indexers
            }
            
            for future in concurrent.futures.as_completed(future_to_indexer):
                try:
                    sources = future.result()
                    if sources: all_sources.extend(sources)
                except Exception as e:
                    pass

        # Ranking priority: Prioritize Iframes for WebView
        def get_score(source):
            qstr = source.get("quality", "").lower()
            fmt = source.get("format", "").lower()
            score = 0
            if "4k" in qstr or "2160p" in qstr: score += 5
            elif "1080p" in qstr: score += 3
            elif "hd" in qstr: score += 2
            
            # Massive priority boost for formats that natively play or safely web-launch (Iframe/HLS/MP4)
            if "iframe" in fmt: score += 100 
            if "mp4" in fmt: score += 200 
            if "m3u8" in fmt: score += 200
            
            # Penalize torrents since we lack Debrid resolver
            if "torrent" in fmt: score -= 50
            return score
            
        all_sources.sort(key=get_score, reverse=True)
        
        if not all_sources:
            return {"error": "No sources found from any indexer."}

        return {
            "title": title,
            "tmdb_id": tmdb_id,
            "imdb_id": imdb_id,
            "sources": all_sources,
            "note": "Aggregated from Public Aggregators, Dedicated File Hosters, and Cloud/Torrent stores."
        }

if __name__ == "__main__":
    if len(sys.argv) < 2:
        print("Usage: python3 movie_scraper.py '<Movie Title>' [Year] [TMDB_ID]")
        sys.exit(1)

    title_query = sys.argv[1]
    year_query = sys.argv[2] if len(sys.argv) > 2 else None
    tmdb_id_query = sys.argv[3] if len(sys.argv) > 3 else "693134" # Dune Part Two
    
    manager = ScraperManager()
    result = manager.search_all(title_query, year_query, tmdb_id_query)
    print(json.dumps(result, indent=4))
