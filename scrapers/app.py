from flask import Flask, request, jsonify
from flask_cors import CORS
from movie_scraper import ScraperManager
import os

app = Flask(__name__)
# Enable CORS for all routes so the Flutter app can access it
CORS(app)

scraper = ScraperManager()

@app.route('/api/stream', methods=['GET'])
def get_stream():
    title = request.args.get('title')
    year = request.args.get('year')
    tmdb_id = request.args.get('tmdbId')
    
    if not title:
        return jsonify({"error": "Missing 'title' parameter"}), 400

    print(f"[API] Searching for: {title} ({year}) TMDB: {tmdb_id}")
    
    # Run the multi-indexer scraper manager
    result = scraper.search_all(title, year, tmdb_id)
    
    # If the scraper returned an error, pass it along
    if "error" in result:
        return jsonify(result), 404
        
    return jsonify(result), 200

if __name__ == '__main__':
    # Run on all interfaces so the Android emulator (10.0.2.2) 
    # or physical devices on the same network can reach it.
    app.run(host='0.0.0.0', port=5000, debug=True)
