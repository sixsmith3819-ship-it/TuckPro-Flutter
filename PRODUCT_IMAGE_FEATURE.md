# Product Photo Capture & Fast-Checkout Grid Feature

## Overview
This feature allows store owners to add product images and displays them in a visual grid on the POS sales screen for quick product selection.

## Implementation Status

### ✅ Completed Components

#### 1. **Database Model Updates**
- **File**: `lib/features/products/models/product_model.dart`
- **Changes**: 
  - Added `imagePath` field (nullable String) to store local file path
  - Updated `fromMap()`, `toMap()`, and `copyWith()` methods
  - Updated `create()` factory method to accept optional image path

#### 2. **Image Processing Service**
- **File**: `lib/core/services/product_image_service.dart`
- **Features**:
  - `compressAndSaveImage()`: Compresses image to 300x300px, 80% JPEG quality, <50KB
  - `deleteImage()`: Removes image files when products are deleted
  - `deleteOldImageIfNew()`: Cleans up replaced images
  - `cleanupOrphanedImages()`: Maintenance function for orphaned files
  - `getStorageStats()`: Reports image storage usage
- **Storage**: Files saved to app's documents directory under `product_images/` folder

#### 3. **Image Picker Widget**
- **File**: `lib/features/products/widgets/product_image_picker.dart`
- **Features**:
  - Camera capture with `ImageSource.camera`
  - Gallery selection with `ImageSource.gallery`
  - 1:1 square crop using `image_cropper` package
  - Preview with Retake/Remove buttons
  - Callback system for parent widget integration
  - Optional image (product saves without image)

#### 4. **Product Grid Card Widget**
- **File**: `lib/features/sales/widgets/product_grid_card.dart`
- **Features**:
  - Displays product image asynchronously with caching
  - Fallback to color-coded placeholder (first 2 letters of product name)
  - Shows product name, price, and stock quantity
  - Selection state highlighting
  - Out-of-stock and low-stock indicators
  - Responsive square card layout

### 📋 Next Steps for Integration

#### 1. **Database Schema Migration**
Add `image_path` column to products table in `database_migration.dart`:
```dart
// In _createProductsTable()
await db.execute('''
  ALTER TABLE products ADD COLUMN image_path TEXT
''');
```

#### 2. **Product Repository Updates**
Update `lib/features/products/repositories/product_repository.dart`:
- Modify `createProduct()` to handle image saving via `ProductImageService`
- Modify `updateProduct()` to handle image replacement
- Modify `deleteProduct()` to cleanup images via `ProductImageService.deleteImage()`

#### 3. **Product Form Screen Integration**
In `lib/features/products/screens/product_form_screen.dart`:
```dart
// Add to form
ProductImagePicker(
  productName: _nameController.text,
  initialImage: _selectedImage,
  initialImagePath: widget.product?.imagePath,
  onImageSelected: (imageFile) async {
    if (imageFile != null) {
      // Will be called by ProductImageService in repository
      _selectedImagePath = await ProductImageService.compressAndSaveImage(
        imageFile: imageFile,
        productId: _productId,
      );
    }
  },
  onImageRemoved: () {
    _selectedImagePath = null;
  },
)

// Update product submission
// Ensure imagePath is included in product data
```

#### 4. **POS Screen Grid Implementation**
In `lib/features/sales/screens/pos_screen.dart`:
- Replace linear product list with `GridView.builder()`
- Use 3-4 columns depending on screen size
- Use `ProductGridCard` widget for each product
- Implement tap handler to add product to cart:

```dart
GridView.builder(
  gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
    crossAxisCount: MediaQuery.of(context).size.width > 600 ? 4 : 3,
    crossAxisSpacing: 12,
    mainAxisSpacing: 12,
    childAspectRatio: 1,
  ),
  itemCount: products.length,
  itemBuilder: (context, index) {
    final product = products[index];
    return ProductGridCard(
      product: product,
      onTap: () => _addProductToCart(product),
      isSelected: _selectedProductIds.contains(product.id),
    );
  },
)
```

#### 5. **Dependencies Required**
Already added to `pubspec.yaml`:
- `image: ^4.0.0` - Image processing/compression
- `path_provider: ^2.1.0` - App storage directory access
- `image_picker: ^1.0.0` - Camera and gallery access
- `image_cropper: ^1.5.0` - Image cropping functionality

#### 6. **Android Permissions**
Add to `android/app/src/main/AndroidManifest.xml`:
```xml
<uses-permission android:name="android.permission.CAMERA" />
<uses-permission android:name="android.permission.READ_EXTERNAL_STORAGE" />
<uses-permission android:name="android.permission.WRITE_EXTERNAL_STORAGE" />
```

#### 7. **iOS Permissions**
Add to `ios/Runner/Info.plist`:
```xml
<key>NSCameraUsageDescription</key>
<string>Camera permission needed to capture product photos</string>
<key>NSPhotoLibraryUsageDescription</key>
<string>Photo library access needed to select product images</string>
```

## File Storage Architecture

```
App Documents Directory
├── product_images/
│   ├── product_id_1_1234567890.jpg (compressed, <50KB)
│   ├── product_id_2_1234567891.jpg
│   └── ...
└── tuckpro.db (main database)
```

**Storage Efficiency**:
- Each image: ~20-50KB (after compression)
- 100 products with images: ~3-5MB maximum
- Automatic cleanup when products are deleted

## Image Compression Details

**Input**: Any image format (PNG, JPEG, WebP, etc.)
**Processing**:
1. Decode image
2. Resize to 300x300px (maintains aspect ratio, white background padding)
3. Encode as JPEG with 80% quality
4. Check size (target <50KB)
5. If >50KB, re-encode at 60% quality
6. If still >50KB, return error

**Output**: JPEG file ~20-50KB

## Usage Examples

### Owner Adding Product with Image
1. Owner navigates to "Add Product"
2. Fills in product details (name, price, stock, etc.)
3. Taps "Take Photo" to capture with device camera
4. Crops image to square 1:1 aspect ratio
5. Reviews preview and confirms
6. Product saved with compressed image stored locally

### Cashier Fast Checkout
1. Cashier opens POS screen
2. Sees 3-4 column grid of products with:
   - Product image (if available)
   - Product name
   - Price
   - Stock quantity indicator
3. Taps product card to add to cart
4. Multiple taps increase quantity
5. Fast checkout without searching/filtering

## Performance Considerations

✅ **Optimized**:
- Images compressed to 300x300px max
- File size capped at 50KB
- Async image loading with FutureBuilder
- Placeholder rendering while loading
- Native file storage (not database blob)
- Caching through Image.file()

⚠️ **Monitor**:
- Storage usage on devices with 100+ products
- Scroll performance on devices with 200+ products
- Consider pagination if >200 products

## Troubleshooting

| Issue | Solution |
|-------|----------|
| Camera not working | Check AndroidManifest.xml permissions |
| Images not displaying | Verify file exists in app documents directory |
| "Out of memory" errors | Reduce max image dimension or quality |
| Slow grid scrolling | Implement pagination or lazy loading |
| Storage bloat | Run `ProductImageService.cleanupOrphanedImages()` |

## Future Enhancements

1. **Image Gallery Management**: Owner view to bulk upload/manage product images
2. **Barcode Integration**: Scan barcode and auto-populate image
3. **Cloud Sync**: Optional backup of product images to cloud storage
4. **Batch Operations**: Add images to multiple products at once
5. **Image Search**: Search products by uploaded image
6. **AR Preview**: View products in AR using camera

