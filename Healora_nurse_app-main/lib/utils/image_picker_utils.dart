import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart' as path;
import 'dart:developer' as developer;

class ImagePickerUtils {
  static final ImagePicker _picker = ImagePicker();

  /// Create a copy of the image file in the app's temporary directory
  static Future<File?> _createCopyInAppDirectory(XFile original) async {
    try {
      final appDir = await getTemporaryDirectory();
      final fileName = path.basename(original.path);
      final localPath = path.join(appDir.path, fileName);

      final bytes = await original.readAsBytes();
      final localFile = File(localPath);
      await localFile.writeAsBytes(bytes);

      developer.log('Created local copy of image at: $localPath',
          name: 'ImagePickerUtils');
      return localFile;
    } catch (e) {
      developer.log('Error creating local copy of image: $e',
          name: 'ImagePickerUtils', error: e);
      return null;
    }
  }

  /// Pick image from camera with error handling
  static Future<File?> pickImageFromCamera({
    int imageQuality = 80,
    BuildContext? context,
  }) async {
    try {
      // Try to directly access the camera without checking permissions first
      // This avoids the MissingPluginException for checkPermissionStatus
      final XFile? photo = await _picker.pickImage(
        source: ImageSource.camera,
        imageQuality: imageQuality,
      );

      if (photo == null) return null;

      // Create a copy in app directory to ensure we have consistent access
      return await _createCopyInAppDirectory(photo);
    } catch (e) {
      developer.log('Error picking image from camera: $e',
          name: 'ImagePickerUtils', error: e);

      if (context != null) {
        String errorMessage = 'Could not access camera';
        if (e.toString().contains('MissingPluginException')) {
          errorMessage = 'Camera plugin not available on this device.';
        }
        _showErrorDialog(context, errorMessage);
      }
      return null;
    }
  }

  /// Pick image from gallery with error handling
  static Future<File?> pickImageFromGallery({
    int imageQuality = 80,
    BuildContext? context,
  }) async {
    try {
      // Try to directly access the gallery without checking permissions first
      // This avoids the MissingPluginException for checkPermissionStatus
      final XFile? image = await _picker.pickImage(
        source: ImageSource.gallery,
        imageQuality: imageQuality,
      );

      if (image == null) return null;

      // Create a copy in app directory to ensure we have consistent access
      return await _createCopyInAppDirectory(image);
    } catch (e) {
      developer.log('Error picking image from gallery: $e',
          name: 'ImagePickerUtils', error: e);

      if (context != null) {
        String errorMessage = 'Could not access gallery';
        if (e.toString().contains('MissingPluginException')) {
          errorMessage = 'Gallery plugin not available on this device.';
        }
        _showErrorDialog(context, errorMessage);
      }
      return null;
    }
  }

  /// Show error dialog
  static void _showErrorDialog(BuildContext context, String message) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Image Selection Error'),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }

  /// Show image source selection dialog (camera or gallery)
  static Future<File?> showImageSourceDialog({
    required BuildContext context,
    required String title,
    int imageQuality = 80,
  }) async {
    final source = await showDialog<ImageSource>(
      context: context,
      builder: (ctx) {
        final isDarkMode = Theme.of(ctx).brightness == Brightness.dark;
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20.0),
          ),
          backgroundColor: isDarkMode ? Colors.grey[850] : Colors.white,
          title: Text(
            title,
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: isDarkMode ? Colors.white : Colors.black87,
            ),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                leading: Container(
                  padding: EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Colors.pink.withOpacity(0.1),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(Icons.camera_alt, color: Colors.pink),
                ),
                title: Text(
                  'Take a photo',
                  style: TextStyle(
                    color: isDarkMode ? Colors.white : Colors.black87,
                  ),
                ),
                onTap: () => Navigator.of(ctx).pop(ImageSource.camera),
              ),
              ListTile(
                leading: Container(
                  padding: EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Colors.pink.withOpacity(0.1),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(Icons.photo_library, color: Colors.pink),
                ),
                title: Text(
                  'Choose from gallery',
                  style: TextStyle(
                    color: isDarkMode ? Colors.white : Colors.black87,
                  ),
                ),
                onTap: () => Navigator.of(ctx).pop(ImageSource.gallery),
              ),
            ],
          ),
        );
      },
    );

    if (source == null) return null;

    if (source == ImageSource.camera) {
      return await pickImageFromCamera(
          imageQuality: imageQuality, context: context);
    } else {
      return await pickImageFromGallery(
          imageQuality: imageQuality, context: context);
    }
  }

  /// Direct methods to skip the dialog and go straight to the source

  /// Open camera directly
  static Future<File?> openCamera({
    required BuildContext context,
    int imageQuality = 80,
  }) async {
    return await pickImageFromCamera(
        imageQuality: imageQuality, context: context);
  }

  /// Open gallery directly
  static Future<File?> openGallery({
    required BuildContext context,
    int imageQuality = 80,
  }) async {
    return await pickImageFromGallery(
        imageQuality: imageQuality, context: context);
  }
}
