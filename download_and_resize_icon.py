#!/usr/bin/env python3
import os
import sys
from io import BytesIO

try:
    from PIL import Image
    import urllib.request
except ImportError:
    print("Error: PIL/Pillow not installed. Install with: pip install pillow")
    sys.exit(1)

# Download a shopping cart icon from a free source
# Using a URL-encoded SVG that creates a shopping cart
icon_url = "https://raw.githubusercontent.com/google/material-design-icons/master/png/shopping_cart/materialicons/24px.png"
densities = {
    'ldpi': 36,
    'mdpi': 48,
    'hdpi': 72,
    'xhdpi': 96,
    'xxhdpi': 144,
    'xxxhdpi': 192,
}

print(f"Downloading shopping cart icon from {icon_url}...")
try:
    with urllib.request.urlopen(icon_url, timeout=10) as response:
        image_data = response.read()
    icon = Image.open(BytesIO(image_data)).convert('RGBA')
    print(f"Downloaded successfully. Size: {icon.size}")
except Exception as e:
    print(f"Error downloading icon: {e}")
    sys.exit(1)

# Create resized versions for each density
for density, size in densities.items():
    mipmap_dir = f'android/app/src/main/res/mipmap-{density}'
    os.makedirs(mipmap_dir, exist_ok=True)
    
    # Resize with high quality
    resized = icon.resize((size, size), Image.Resampling.LANCZOS)
    output_path = os.path.join(mipmap_dir, 'ic_launcher.png')
    resized.save(output_path, 'PNG')
    print(f"✓ Created {density:8} ({size:3}x{size:3}): {output_path}")

print("\n✅ Icon setup complete!")
