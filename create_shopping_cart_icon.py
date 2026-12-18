#!/usr/bin/env python3
"""
Creates shopping cart icon for TuckPro using PIL
Similar to the icon you provided
"""
import os
from PIL import Image, ImageDraw, ImageFont

def create_shopping_cart_icon(size=512):
    """Create a shopping cart icon similar to the one provided"""
    # Create new image with light blue background
    img = Image.new('RGBA', (size, size), (100, 200, 255, 255))  # Light blue
    draw = ImageDraw.Draw(img)
    
    # Cart body (white with blue outline)
    cart_width = size * 0.5
    cart_height = size * 0.35
    cart_x = (size - cart_width) / 2
    cart_y = size * 0.2
    
    # Draw cart body rectangle
    draw.rectangle(
        [cart_x, cart_y, cart_x + cart_width, cart_y + cart_height],
        outline=(0, 70, 150),  # Dark blue outline
        width=int(size * 0.02),
        fill=(220, 240, 255)  # Light fill
    )
    
    # Draw cart handle
    handle_x1 = cart_x - size * 0.08
    handle_y1 = cart_y - size * 0.15
    handle_x2 = cart_x + cart_width + size * 0.08
    handle_y2 = cart_y - size * 0.15
    
    draw.line(
        [(handle_x1, handle_y1), (handle_x2, handle_y2)],
        fill=(0, 70, 150),
        width=int(size * 0.03)
    )
    
    # Draw wheels
    wheel_radius = size * 0.08
    wheel_y = cart_y + cart_height + size * 0.05
    wheel_x1 = cart_x + size * 0.15
    wheel_x2 = cart_x + cart_width - size * 0.15
    
    # Left wheel
    draw.ellipse(
        [wheel_x1 - wheel_radius, wheel_y, wheel_x1 + wheel_radius, wheel_y + 2*wheel_radius],
        outline=(0, 70, 150),
        width=int(size * 0.02)
    )
    
    # Right wheel
    draw.ellipse(
        [wheel_x2 - wheel_radius, wheel_y, wheel_x2 + wheel_radius, wheel_y + 2*wheel_radius],
        outline=(0, 70, 150),
        width=int(size * 0.02)
    )
    
    # Draw grid lines inside cart (8 squares)
    grid_x_start = cart_x + size * 0.05
    grid_y_start = cart_y + size * 0.05
    grid_width = (cart_width - size * 0.1) / 4
    grid_height = (cart_height - size * 0.1) / 2
    
    for i in range(1, 4):
        x = grid_x_start + (i * grid_width)
        draw.line(
            [(x, grid_y_start), (x, grid_y_start + (cart_height - size * 0.1))],
            fill=(0, 100, 200),
            width=1
        )
    
    for i in range(1, 2):
        y = grid_y_start + (i * grid_height)
        draw.line(
            [(grid_x_start, y), (grid_x_start + (cart_width - size * 0.1), y)],
            fill=(0, 100, 200),
            width=1
        )
    
    return img

# Generate and save icon
print("Creating shopping cart icon...")
icon = create_shopping_cart_icon(512)

# Save original
icon.save('icon_original.png')
print("✓ Saved original icon (512x512)")

# Create resized versions for each density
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
    
    # Resize
    resized = icon.resize((size, size), Image.Resampling.LANCZOS)
    output_path = os.path.join(mipmap_dir, 'ic_launcher.png')
    resized.save(output_path)
    print(f"✓ Created {density:8} ({size:3}x{size:3})")

print("\n✅ Icon setup complete!")
