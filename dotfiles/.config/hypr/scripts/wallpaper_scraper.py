import json
import urllib.request
import os

# 1. Target URL yang Anda temukan
DATABASE_URL = "https://alexandrosliaskos.github.io/Awesome_Wallpapers/wallpapers_database.json"

# 2. Base URL untuk Raw Images (Agar didownload sebagai gambar, bukan HTML)
# Kita arahkan ke repo 'master' atau 'main'
RAW_BASE_URL = "https://raw.githubusercontent.com/AlexandrosLiaskos/Awesome_Wallpapers/master"

# 3. Path Output
JSON_CONFIG_PATH = os.path.expanduser("~/.config/hypr/wallpaper_sources.json")

def fetch_and_update():
    print(f"[*] Fetching database: {DATABASE_URL}...")
    
    try:
        # Download JSON Database
        req = urllib.request.Request(DATABASE_URL, headers={'User-Agent': 'Mozilla/5.0'})
        with urllib.request.urlopen(req) as url:
            data = json.loads(url.read().decode())
            
        print(f"[+] Database fetched. Found {len(data)} entries.")
        
        new_urls = []
        for item in data:
            # Analisa struktur JSON mereka (biasanya ada key 'url', 'file', atau 'path')
            # Kita asumsikan fieldnya menyimpan relative path
            # Jika item adalah string langsung (list of strings)
            if isinstance(item, str):
                relative_path = item
            # Jika item adalah dict (object)
            elif isinstance(item, dict):
                # Coba cari key yang masuk akal
                relative_path = item.get('url') or item.get('path') or item.get('file') or item.get('name')
            
            if relative_path:
                # Bersihkan path (kadang ada './' di depan)
                clean_path = relative_path.lstrip('./')
                # Gabungkan dengan Raw Base URL
                # Pastikan path menunjuk ke file gambar
                if clean_path.lower().endswith(('.png', '.jpg', '.jpeg', '.webp')):
                    full_url = f"{RAW_BASE_URL}/{clean_path}"
                    new_urls.append(full_url)

        if not new_urls:
            print("[-] No valid image paths found in JSON. Debug first item:", data[0] if data else "Empty")
            return

        # --- UPDATE FILE LOCAL ---
        if not os.path.exists(JSON_CONFIG_PATH):
            existing_data = []
        else:
            try:
                with open(JSON_CONFIG_PATH, 'r') as f:
                    existing_data = json.load(f)
            except:
                existing_data = []

        # Gabungkan dan Hapus Duplikat
        # Gunakan Set untuk kecepatan, lalu kembalikan ke List
        final_set = set(existing_data)
        added_count = 0
        
        for url in new_urls:
            if url not in final_set:
                final_set.add(url) # Add to set
                existing_data.append(url) # Keep order roughly
                added_count += 1
        
        # Simpan kembali
        with open(JSON_CONFIG_PATH, 'w') as f:
            json.dump(existing_data, f, indent=2)
            
        print(f"[+] Success! Added {added_count} new wallpapers.")
        print(f"[*] Total sources in json: {len(existing_data)}")

    except Exception as e:
        print(f"[-] Error: {e}")

if __name__ == "__main__":
    fetch_and_update()
