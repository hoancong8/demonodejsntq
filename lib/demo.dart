import 'dart:convert';
import 'package:flutter/foundation.dart'; // kIsWeb
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';
import 'dart:typed_data'; // Cho Web: Uint8List
import 'dart:io' as io;   // Cho App

void main() {
  runApp(
    MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Quản lý món chè',
      home: CheListPage(),
    ),
  );
}

class Che {
  final int id;
  final String ten;
  final String thanhPhan;
  final String hinhAnh;
  final double gia;

  Che({
    required this.id,
    required this.ten,
    required this.thanhPhan,
    required this.hinhAnh,
    required this.gia,
  });


//để chuyển từ json -> object
  factory Che.fromJson(Map<String, dynamic> json) => Che(
        id: json['iMaChe'] is int ? json['iMaChe'] : int.tryParse(json['iMaChe'].toString()) ?? 0,
        ten: json['sTenChe'] ?? '',
        thanhPhan: json['sThanhPhan'] ?? '',
        hinhAnh: json['sHinhAnh'] ?? '',
        gia: double.tryParse(json['dGia'].toString()) ?? 0,
      );
//gửi ngược lại khi gọi post/put
  Map<String, dynamic> toJson() => {
        'sTenChe': ten,
        'sThanhPhan': thanhPhan,
        'sHinhAnh': hinhAnh,
        'dGia': gia,
      };
}

const String baseUrl = 'http://103.157.204.250:3000';

class CheListPage extends StatefulWidget {
  @override
  _CheListPageState createState() => _CheListPageState();
}

class _CheListPageState extends State<CheListPage> {
  List<Che> danhSachChe = [];
  bool isLoading = true;
  XFile? _selectedImage;
  Uint8List? _webImageBytes;
  final ImagePicker _picker = ImagePicker();
  String uploadedImagePath = '';

  @override
  void initState() {
    super.initState();
    taiDuLieu();
  }

  Future<void> taiDuLieu() async {
    try {
      final res = await http.get(Uri.parse('$baseUrl/che'));
      if (res.statusCode == 200) {
        final List jsonData = jsonDecode(res.body);
        setState(() {
          danhSachChe = jsonData.map((e) => Che.fromJson(e)).toList();
          isLoading = false;
        });
      }
    } catch (e) {
      print('Lỗi tải dữ liệu: $e');
    }
  }

  Future<void> themChe(Che che) async {
    await http.post(
      Uri.parse('$baseUrl/che'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode(che.toJson()),
    );
    taiDuLieu();
  }

  Future<void> suaChe(int id, Che che) async {
    await http.put(
      Uri.parse('$baseUrl/che/$id'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode(che.toJson()),
    );
    taiDuLieu();
  }

  Future<void> xoaChe(int id) async {
    await http.delete(Uri.parse('$baseUrl/che/$id'));
    taiDuLieu();
  }

  Future<void> chonAnh() async {
    final picked = await _picker.pickImage(source: ImageSource.gallery);
    if (picked != null) {
      setState(() {
        _selectedImage = picked;
      });

      if (kIsWeb) {
        final bytes = await picked.readAsBytes();
        setState(() => _webImageBytes = bytes);
      }
    }
  }

  Future<String> uploadAnh(XFile image) async {
    final uri = Uri.parse('$baseUrl/upload');
    final request = http.MultipartRequest('POST', uri);

    if (kIsWeb) {
      final bytes = await image.readAsBytes();
      request.files.add(http.MultipartFile.fromBytes(
        'image',
        bytes,
        filename: image.name,
      ));
    } else {
      request.files.add(await http.MultipartFile.fromPath(
        'image',
        image.path,
      ));
    }

    final res = await request.send();
    if (res.statusCode == 200) {
      final resBody = await res.stream.bytesToString();
      final data = jsonDecode(resBody);
      return data['path'];
    } else {
      throw Exception('Upload ảnh thất bại');
    }
  }

  void hienForm({Che? che}) {
    _selectedImage = null;
    _webImageBytes = null;

    final tenCtrl = TextEditingController(text: che?.ten);
    final tpCtrl = TextEditingController(text: che?.thanhPhan);
    final giaCtrl = TextEditingController(text: che?.gia.toString());
    uploadedImagePath = che?.hinhAnh ?? '';

    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: Text(che == null ? 'Thêm chè mới' : 'Sửa chè'),
        content: SingleChildScrollView(
          child: Column(
            children: [
              TextField(controller: tenCtrl, decoration: InputDecoration(labelText: 'Tên chè')),
              TextField(controller: tpCtrl, decoration: InputDecoration(labelText: 'Thành phần')),
              TextField(
                controller: giaCtrl,
                decoration: InputDecoration(labelText: 'Giá'),
                keyboardType: TextInputType.number,
              ),
              SizedBox(height: 10),
              ElevatedButton(onPressed: chonAnh, child: Text('Chọn ảnh')),
              if (_selectedImage != null)
                kIsWeb
                    ? Image.memory(_webImageBytes!, height: 100)
                    : Image.file(io.File(_selectedImage!.path), height: 100),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () async {
              if (tenCtrl.text.isEmpty || tpCtrl.text.isEmpty || giaCtrl.text.isEmpty) {
                ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Nhập đầy đủ thông tin')));
                return;
              }

              if (_selectedImage != null) {
                try {
                  uploadedImagePath = await uploadAnh(_selectedImage!);
                } catch (_) {
                  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Lỗi upload ảnh')));
                  return;
                }
              }

              final newChe = Che(
                id: che?.id ?? 0,
                ten: tenCtrl.text,
                thanhPhan: tpCtrl.text,
                hinhAnh: uploadedImagePath,
                gia: double.tryParse(giaCtrl.text) ?? 0,
              );

              Navigator.pop(context);
              che == null ? themChe(newChe) : suaChe(che.id, newChe);
            },
            child: Text('Lưu'),
          ),
          TextButton(onPressed: () => Navigator.pop(context), child: Text('Hủy')),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('Danh sách chè')),
      body: isLoading
          ? Center(child: CircularProgressIndicator())
          : ListView.builder(
              itemCount: danhSachChe.length,
              itemBuilder: (context, index) {
                final che = danhSachChe[index];
                return ListTile(
                  leading: che.hinhAnh.isNotEmpty
                      ? Image.network(
                          '$baseUrl/${che.hinhAnh}',
                          width: 50,
                          height: 50,
                          fit: BoxFit.cover,
                          errorBuilder: (_, __, ___) => Icon(Icons.broken_image),
                        )
                      : null,
                  title: Text(che.ten),
                  subtitle: Text('${che.gia.toStringAsFixed(0)} VND'),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(icon: Icon(Icons.edit), onPressed: () => hienForm(che: che)),
                      IconButton(icon: Icon(Icons.delete), onPressed: () => xoaChe(che.id)),
                    ],
                  ),
                );
              },
            ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => hienForm(),
        child: Icon(Icons.add),
      ),
    );
  }
}
