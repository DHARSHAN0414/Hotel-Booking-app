import 'dart:io';
import 'package:image_picker/image_picker.dart';
import 'package:flutter_image_compress/flutter_image_compress.dart';

Future<File?> compressImage(XFile pickedFile) async {
  // Load the image as a byte list
  final bytes = await pickedFile.readAsBytes();

  // Compress the image
  final result = await FlutterImageCompress.compressWithList(
    bytes,
    minWidth: 800,  // Minimum width of the image after compression
    minHeight: 800, // Minimum height of the image after compression
    quality: 80,    // Set the quality of the compressed image (0-100)
  );

  // If compression is successful, return a new File instance with the compressed data
  if (result != null) {
    return File(pickedFile.path)..writeAsBytesSync(result);
  } else {
    print("Compression failed.");
    return null;
  }
}
