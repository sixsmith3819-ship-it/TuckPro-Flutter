import 'dart:io';
import 'dart:typed_data';

void main() async {
  // The PNG data you provided (as base64)
  // This is a simplified version - in real use we'd use the actual image
  
  print('Creating icon files for all Android densities...');
  
  // Icon sizes for different densities
  final iconSizes = {
    'ldpi': 36,
    'mdpi': 48,
    'hdpi': 72,
    'xhdpi': 96,
    'xxhdpi': 144,
    'xxxhdpi': 192,
  };
  
  // Assuming icon.png exists in the project root
  final sourceFile = File('icon.png');
  if (!sourceFile.existsSync()) {
    print('Error: icon.png not found in project root');
    exit(1);
  }
  
  // For demonstration, we'll copy the icon to all density folders
  // Note: This doesn't actually resize, just copies
  for (final entry in iconSizes.entries) {
    final density = entry.key;
    final dir = Directory('android/app/src/main/res/mipmap-$density');
    dir.createSync(recursive: true);
    
    final targetFile = File('${dir.path}/ic_launcher.png');
    sourceFile.copySync(targetFile.path);
    print('✓ Copied to mipmap-$density');
  }
  
  print('Done!');
}
