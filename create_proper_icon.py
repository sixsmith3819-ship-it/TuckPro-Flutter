#!/usr/bin/env python3
"""
Creates a properly scaled shopping cart icon with padding for TuckPro
Prevents the zoomed-in effect by adding proper margins
"""
import os
from PIL import Image, ImageDraw

def create_proper_shopping_cart_icon(size=512):
    """Create a shopping cart icon with proper padding"""
    # Create new image with light blue background
    img = Image.new('RGBA', (size, size), (100, 200, 255, 255))  # Light blue background
    draw = ImageDraw.Draw(img)
    
    # Add padding - keep icon in 70% of canvas
    padding = size * 0.15
    working_size = size - (padding * 2)
    
    # Cart body
    cart_width = working_size * 0.6
    cart_height = working_size * 0.4
    cart_x = padding + (working_size - cart_width) / 2
    cart_y = padding + working_size * 0.1
    
    # Draw cart body rectangle with rounded corners
    cart_outline_width = max(1, int(size * 0.015))
    draw.rectangle(
        [cart_x, cart_y, cart_x + cart_width, cart_y + cart_height],
        outline=(0, 70, 150),  # Dark blue outline
        width=cart_outline_width,
        fill=(220, 240, 255)  # Light blue fill
    )
    
    # Draw cart handle (arc-like)
    handle_height = working_size * 0.2
    handle_x1 = cart_x - working_size * 0.08
    handle_y1 = cart_y - handle_height
    handle_x2 = cart_x + cart_width + working_size * 0.08
    handle_y2 = cart_y - handle_height
    
    # Handle lines (left and right sides)
    handle_width = max(1, int(size * 0.025))
    draw.line(
        [(handle_x1, handle_y1), (cart_x + working_size * 0.05, cart_y)],
        fill=(0, 70, 150),
        width=handle_width
    )
    draw.line(
        [(handle_x2, handle_y2), (cart_x + cart_width - working_size * 0.05, cart_y)],
        fill=(0, 70, 150),
        width=handle_width
    )
    # Top handle bar
    draw.line(
        [(handle_x1, handle_y1), (handle_x2, handle_y2)],
        fill=(0, 70, 150),
        width=handle_width
    )
    
    # Draw wheels
    wheel_radius = working_size * 0.07
    wheel_y = cart_y + cart_height + working_size * 0.05
    wheel_x1 = cart_x + cart_width * 0.2
    wheel_x2 = cart_x + cart_width * 0.8
    wheel_outline = max(1, int(size * 0.02))
    
    # Left wheel
    draw.ellipse(
        [wheel_x1 - wheel_radius, wheel_y - wheel_radius, 
         wheel_x1 + wheel_radius, wheel_y + wheel_radius],
        outline=(0, 70, 150),
        width=wheel_outline
    )
    # Wheel center dot
    draw.ellipse(
        [wheel_x1 - wheel_radius * 0.3, wheel_y - wheel_radius * 0.3,
         wheel_x1 + wheel_radius * 0.3, wheel_y + wheel_radius * 0.3],
        fill=(0, 70, 150)
    )
    
    # Right wheel
    draw.ellipse(
        [wheel_x2 - wheel_radius, wheel_y - wheel_radius,
         wheel_x2 + wheel_radius, wheel_y + wheel_radius],
        outline=(0, 70, 150),
        width=wheel_outline
    )
    # Wheel center dot
    draw.ellipse(
        [wheel_x2 - wheel_radius * 0.3, wheel_y - wheel_radius * 0.3,
         wheel_x2 + wheel_radius * 0.3, wheel_y + wheel_radius * 0.3],
        fill=(0, 70, 150)
    )
    
    # Draw grid lines inside cart (4x2 grid = 8 squares)
    grid_x_start = cart_x + working_size * 0.05
    grid_y_start = cart_y + working_size * 0.05
    grid_width = (cart_width - working_size * 0.1) / 4
    grid_height = (cart_height - working_size * 0.1) / 2
    grid_line_width = max(1, int(size * 0.01))
    
    # Vertical lines
    for i in range(1, 4):
        x = grid_x_start + (i * grid_width)
        draw.line(
            [(x, grid_y_start), (x, grid_y_start + (cart_height - working_size * 0.1))],
            fill=(150, 200, 240),
            width=grid_line_width
        )
    
    # Horizontal line
    y = grid_y_start + grid_height
    draw.line(
        [(grid_x_start, y), (grid_x_start + (cart_width - working_size * 0.1), y)],
        fill=(150, 200, 240),
        width=grid_line_width
    )
    
    return img

# Generate and save icon
print("Creating properly scaled shopping cart icon with padding...")
icon = create_proper_shopping_cart_icon(512)

# Save original
icon.save('icon_original.png')
print("✓ Saved original icon (512x512) with proper padding")

# Create resized versions for each density
densities = {
    'ldpi': 36,
    'mdpi': 48,
    'hdpi': 72,
    'xhdpi': 96,
    'xxhdpi': 144,
    'xxxhdpi': 192,
}

print("\nResizing for all Android densities:")
for density, size in densities.items():
    mipmap_dir = f'android/app/src/main/res/mipmap-{density}'
    os.makedirs(mipmap_dir, exist_ok=True)
    
    # Resize with high quality
    resized = icon.resize((size, size), Image.Resampling.LANCZOS)
    output_path = os.path.join(mipmap_dir, 'ic_launcher.png')
    resized.save(output_path, 'PNG')
    print(f"✓ Created {density:8} ({size:3}x{size:3})")

print("\n✅ Icon setup complete with proper padding!")
