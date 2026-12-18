#!/usr/bin/env python3
import urllib.request
import os
from PIL import Image

# Download a shopping cart icon from a free CDN
urls = [
    "https://cdn-icons-png.flaticon.com/512/3050/3050159.png",
    "https://cdn-icons-png.flaticon.com/512/1705/1705233.png",
]

icon = None
for url in urls:
    try:
        print(f"Trying to download from {url}...")
        with urllib.request.urlopen(url, timeout=10) as response:
            icon_data = response.read()
            icon = Image.open(__import__('io').BytesIO(icon_data))
            print(f"✓ Downloaded successfully")
            break
    except Exception as e:
        print(f"  Failed: {e}")
        continue

if icon is None:
    print("Could not download icon. Please manually save icon.png to the project root.")
    exit(1)

# Resize for all densities
densities = {
    'ldpi': 36,
    'mdpi': 48,
    'hdpi': 72,
    'xhdpi': 96,
    'xxhdpi': 144,
    'xxxhdpi': 192,
}

for density, size in densities.items():
    mipmap_dir = f'android/app/src/main/res/mipmap-{density}'
    os.makedirs(mipmap_dir, exist_ok=True)
    resized = icon.resize((size, size), Image.Resampling.LANCZOS)
    output_path = os.path.join(mipmap_dir, 'ic_launcher.png')
    resized.save(output_path, 'PNG')
    print(f'✓ Created {density:8} ({size:3}x{size:3})')

print('Icon setup complete!')
