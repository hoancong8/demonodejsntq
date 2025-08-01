import 'dart:io' show File;
import 'dart:typed_data'; // cho Web
import 'package:flutter/foundation.dart'; // để dùng kIsWeb
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';

void main() => runApp(MaterialApp(home: UploadImagePage()));

class UploadImagePage extends StatefulWidget {
  @override
  _UploadImagePageState createState() => _UploadImagePageState();
}

class _UploadImagePageState extends State<UploadImagePage> {
  File? _imageFile;
  Uint8List? _webImage; // ảnh dạng byte cho web
  XFile? _pickedFile;
  final picker = ImagePicker();
  String? uploadedImageUrl;

  Future<void> pickImage() async {
    final picked = await picker.pickImage(source: ImageSource.gallery);

    if (picked != null) {
      setState(() {
        _pickedFile = picked;
        uploadedImageUrl = null;
      });

      if (kIsWeb) {
        final bytes = await picked.readAsBytes();
        setState(() => _webImage = bytes);
      } else {
        setState(() => _imageFile = File(picked.path));
      }
    }
  }

  Future<void> uploadImage() async {
    if (_pickedFile == null) return;

    final uri = Uri.parse('http://103.157.204.250:3000/upload');
    final request = http.MultipartRequest('POST', uri);

    if (kIsWeb) {
      final bytes = await _pickedFile!.readAsBytes();
      final multipartFile = http.MultipartFile.fromBytes(
        'image',
        bytes,
        filename: _pickedFile!.name,
      );
      request.files.add(multipartFile);
    } else {
      request.files.add(await http.MultipartFile.fromPath(
        'image',
        _imageFile!.path,
      ));
    }

    try {
      final response = await request.send();
      if (response.statusCode == 200) {
        final respStr = await response.stream.bytesToString();
        print("Upload success: $respStr");

        final urlMatch = RegExp(r'"url"\s*:\s*"([^"]+)"').firstMatch(respStr);
        final imageUrl = urlMatch != null ? urlMatch.group(1) : null;

        setState(() => uploadedImageUrl = imageUrl);
      } else {
        print("Upload failed: ${response.statusCode}");
      }
    } catch (e) {
      print("Upload error: $e");
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: Text('Upload Image to VPS')),
        body: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (_pickedFile != null)
                kIsWeb
                    ? Image.memory(_webImage!, height: 200)
                    : Image.file(_imageFile!, height: 200),
              if (_pickedFile == null) Text("No image selected."),
              const SizedBox(height: 16),
              ElevatedButton(onPressed: pickImage, child: Text("Pick Image")),
              const SizedBox(height: 8),
              ElevatedButton(onPressed: uploadImage, child: Text("Upload Image")),
              const SizedBox(height: 16),
              if (uploadedImageUrl != null)
                Column(
                  children: [
                    Text("Image uploaded at:"),
                    SizedBox(height: 10),
                    SelectableText(uploadedImageUrl ?? ""),
                    SizedBox(height: 10),
                    Image.network(uploadedImageUrl!)
                  ],
                )
            ],
          ),
        ),
      );
}
