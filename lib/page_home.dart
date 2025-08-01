import 'dart:convert';

import 'package:apporderntq/demo.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

class PageHome extends StatefulWidget {
  const PageHome({super.key});

  @override
  State<PageHome> createState() => _PageHomeState();
}

class _PageHomeState extends State<PageHome> {
  List<Che> danhSachChe = [];
  var isLoading = true;
  Future<void> taiDuLieu() async {
    try {
      final res = await http.get(Uri.parse('$baseUrl/che'));
      if (res.statusCode == 200) {
        final List jsonData = jsonDecode(res.body);
        setState(() {
          danhSachChe = jsonData.map((e) => Che.fromJson(e)).toList();
          print(danhSachChe.length);
          isLoading = false;
        });
      }
    } catch (e) {
      print('Lỗi tải dữ liệu: $e');
    }
  }

  @override
  void initState() {
    // TODO: implement initState
    super.initState();
    taiDuLieu();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SingleChildScrollView(
        child: Column(
          children: [
            GridView.count(
              crossAxisCount: 2, // 2 item mỗi hàng
              childAspectRatio: 150 / 200, // tỉ lệ width / height
              shrinkWrap: true, // để GridView tự co lại theo nội dung
              physics: NeverScrollableScrollPhysics(), // để không cuộn riêng
              children: List.generate(danhSachChe.length, (index) {
                return Card(
                  margin: EdgeInsets.all(8),
                  // color: Colors.white70,
                  // alignment: Alignment.center,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        flex: 6,
                        child: ClipRRect(
                          borderRadius: BorderRadius.only(
                            topLeft: Radius.circular(20),
                            topRight: Radius.circular(20),
                          ),
                          child: Image.network(
                            "${baseUrl}/${danhSachChe[index].hinhAnh}",
                            fit: BoxFit.fitWidth,
                            width: double.infinity,
                            errorBuilder: (context, error, stackTrace) {
                              return Icon(Icons.image);
                            },
                          ),
                        ),
                      ),
                      Expanded(
                        flex: 3,
                        child: Text(
                          "Sữa chua mít trân châu",
                          style: TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              }),
            ),
          ],
        ),
      ),
    );
  }
}

class NoScrollGlowBehavior extends ScrollBehavior {
  @override
  Widget buildScrollbar(
    BuildContext context,
    Widget child,
    ScrollableDetails details,
  ) {
    return child; // Không vẽ thanh scrollbar
  }
}
