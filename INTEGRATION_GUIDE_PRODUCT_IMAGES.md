# Product Image Feature - Integration Guide

## Quick Start (5 Steps)

### Step 1: Run `flutter pub get`
```bash
flutter pub get
```

This installs the new dependencies:
- `image: ^4.0.0`
- `path_provider: ^2.1.0`
- `image_picker: ^1.0.0`
- `image_cropper: ^1.5.0`

### Step 2: Database Migration (in `database_service.dart`)

In the `_initializeDatabase()` method, add after creating tables:

```dart
// Apply image migration
await ImageMigrationHelper.migrateProductsTableForImages(_database);
```

Add import:
```dart
import '../database/image_migration_helper.dart';
```

### Step 3: Product Repository Updates

**File**: `lib/features/products/repositories/product_repository.dart`

#### Update `createProduct()` method:
```dart
Future<Product> createProduct(Product product, File? imageFile) async {
  String? imagePath;
  
  // Handle image if provided
  if (imageFile != null) {
    imagePath = await ProductImageService.compressAndSaveImage(
      imageFile: imageFile,
      productId: product.id,
    );
  }

  // Create product with image path
  final productWithImage = product.copyWith(imagePath: imagePath);
  
  // ... rest of creation logic
  await _database.insert('products', productWithImage.toMap());
  return productWithImage;
}
```

#### Update `updateProduct()` method:
```dart
Future<void> updateProduct(Product product, File? newImageFile) async {
  String? imagePath = product.imagePath;
  
  // Handle new image if provided
  if (newImageFile != null) {
    imagePath = await ProductImageService.compressAndSaveImage(
      imageFile: newImageFile,
      productId: product.id,
    );
    // Clean up old image
    await ProductImageService.deleteOldImageIfNew(
      product.imagePath,
      imagePath,
    );
  }

  final productWithImage = product.copyWith(imagePath: imagePath);
  await _database.update(
    'products',
    productWithImage.toMap(),
    where: 'id = ?',
    whereArgs: [product.id],
  );
}
```

#### Update `deleteProduct()` method:
```dart
Future<void> deleteProduct(String productId) async {
  final product = await getProductById(productId);
  
  // Clean up image file
  if (product.imagePath != null) {
    await ProductImageService.deleteImage(product.imagePath);
  }
  
  await _database.delete(
    'products',
    where: 'id = ?',
    whereArgs: [productId],
  );
}
```

Add imports:
```dart
import '../../services/product_image_service.dart';
import 'dart:io';
```

### Step 4: Product Form Screen Updates

**File**: `lib/features/products/screens/product_form_screen.dart`

Add state variables:
```dart
late File? _selectedImage;
late String? _selectedImagePath;
```

Add widget to form (before submit button):
```dart
ProductImagePicker(
  productName: _nameController.text,
  initialImage: _selectedImage,
  initialImagePath: widget.product?.imagePath,
  onImageSelected: (imageFile) async {
    setState(() => _selectedImage = imageFile);
    
    if (imageFile != null) {
      _selectedImagePath = await ProductImageService.compressAndSaveImage(
        imageFile: imageFile,
        productId: widget.product?.id ?? 'new_product',
      );
    }
  },
  onImageRemoved: () {
    setState(() {
      _selectedImage = null;
      _selectedImagePath = null;
    });
  },
)
```

Update form submission:
```dart
// Before calling repository create/update
final imagePath = _selectedImagePath ?? widget.product?.imagePath;
final productWithImage = product.copyWith(imagePath: imagePath);

// Use productWithImage instead of product
await _repository.createProduct(productWithImage, _selectedImage);
```

Add imports:
```dart
import '../../../core/services/product_image_service.dart';
import '../widgets/product_image_picker.dart';
import 'dart:io';
```

### Step 5: POS Screen Grid Implementation

**File**: `lib/features/sales/screens/pos_screen.dart`

Replace the product list widget with a grid. Find where products are displayed and replace with:

```dart
// Replace existing product list/selection widget with:
Consumer(
  builder: (context, ref, child) {
    final productsAsync = ref.watch(allProductsProvider);
    
    return productsAsync.when(
      data: (products) {
        return GridView.builder(
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: MediaQuery.of(context).size.width > 600 ? 4 : 3,
            crossAxisSpacing: 12,
            mainAxisSpacing: 12,
            childAspectRatio: 0.95,
          ),
          itemCount: products.length,
          itemBuilder: (context, index) {
            final product = products[index];
            return ProductGridCard(
              product: product,
              onTap: () => _addProductToCart(product),
              isSelected: false, // Set based on your logic
            );
          },
        );
      },
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (error, stack) => Center(child: Text('Error: $error')),
    );
  },
)
```

Add import:
```dart
import '../widgets/product_grid_card.dart';
```

---

## Android Permissions

**File**: `android/app/src/main/AndroidManifest.xml`

Add inside `<manifest>` tag:
```xml
<uses-permission android:name="android.permission.CAMERA" />
<uses-permission android:name="android.permission.READ_EXTERNAL_STORAGE" />
<uses-permission android:name="android.permission.WRITE_EXTERNAL_STORAGE" />
```

## iOS Permissions

**File**: `ios/Runner/Info.plist`

Add before closing `</dict>`:
```xml
<key>NSCameraUsageDescription</key>
<string>Camera permission needed to capture product photos</string>
<key>NSPhotoLibraryUsageDescription</key>
<string>Photo library access needed to select product images</string>
<key>NSPhotoLibraryAddUsageDescription</key>
<string>Permission to save photos to library</string>
```

---

## Testing Checklist

- [ ] `flutter pub get` completes without errors
- [ ] Database migration runs successfully on app startup
- [ ] Can add product without image (optional)
- [ ] Can take photo from camera (Android)
- [ ] Can select image from gallery (Android)
- [ ] Image crops to 1:1 square
- [ ] Image preview displays before saving
- [ ] Can retake/remove image
- [ ] Product saves with compressed image
- [ ] Product grid displays with images
- [ ] Fallback placeholder shows when no image
- [ ] Tapping product card adds to cart
- [ ] Image files cleaned up when product deleted
- [ ] App works offline (all images stored locally)

---

## File Reference

| File | Purpose |
|------|---------|
| `lib/core/services/product_image_service.dart` | Image compression, storage, cleanup |
| `lib/core/database/image_migration_helper.dart` | Database migration for image_path column |
| `lib/features/products/models/product_model.dart` | Product model with imagePath field |
| `lib/features/products/widgets/product_image_picker.dart` | Camera/gallery picker + crop UI |
| `lib/features/sales/widgets/product_grid_card.dart` | POS grid product card display |

---

## Troubleshooting

**"Error: image_picker not found"**
- Run `flutter pub get` again
- Clean: `flutter clean && flutter pub get`

**"Camera doesn't work on Android"**
- Check AndroidManifest.xml has camera permissions
- Check app has runtime permissions (Android 6+)

**"Images not showing in grid"**
- Verify image files exist: Check app's documents/product_images/ directory
- Check product.imagePath is set correctly in database
- Review logs for ImageMigrationHelper or ProductImageService errors

**"Out of memory errors"**
- Reduce MAX_IMAGE_DIMENSION from 300 to 256
- Reduce JPEG_QUALITY from 80 to 70

**"Storage bloat on device"**
- Run cleanup: `ProductImageService.cleanupOrphanedImages(validProductIds)`
- Check storage stats: `ProductImageService.getStorageStats()`

---

## Next Phase Enhancements

1. **Image Gallery Management**: Owner bulk upload interface
2. **Barcode Integration**: Auto-load product image from barcode
3. **Cloud Sync**: Optional backup to Google Drive
4. **Performance**: Pagination for 200+ products
5. **AR Preview**: View products in real space

