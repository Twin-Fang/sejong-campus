import 'package:flutter/material.dart';

void main() => runApp(const SejongCampusApp());

class SejongCampusApp extends StatelessWidget {
  const SejongCampusApp({super.key});

  @override
  Widget build(BuildContext context) {
    return const MaterialApp(
      title: '세종캠퍼스',
      home: Scaffold(body: Center(child: Text('세종캠퍼스'))),
    );
  }
}
