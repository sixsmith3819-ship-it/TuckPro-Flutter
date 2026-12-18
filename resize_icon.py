#!/usr/bin/env python3
import os
import sys
from PIL import Image

# Icon sizes for different Android densities
icon_sizes = {
    'ldpi': 36,
    'mdpi': 48,
    'hdpi': 72,
    'xhdpi': 96,
    'xxhdpi': 144,
    'xxxhdpi': 192,
}

# Open the original icon
icon_path = 'icon.png'
if not os.path.exists(icon_path):
    print(f"Error: {icon_path} not found")
    sys.exit(1)

original_icon = Image.open(icon_path)
print(f"Original icon size: {original_icon.size}")

# Create resized versions for each density
for density, size in icon_sizes.items():
    # Create mipmap directory
    mipmap_dir = f'android/app/src/main/res/mipmap-{density}'
    os.makedirs(mipmap_dir, exist_ok=True)
    
    # Resize and save
    resized = original_icon.resize((size, size), Image.Resampling.LANCZOS)
    output_path = os.path.join(mipmap_dir, 'ic_launcher.png')
    resized.save(output_path, 'PNG')
    print(f"✓ Created {density} ({size}x{size}): {output_path}")

print("\nIcon resizing complete!")
