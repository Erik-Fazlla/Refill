import 'package:flutter/material.dart';

void main() => runApp(const RefillApp());

class RefillApp extends StatelessWidget {
  const RefillApp({super.key});

  @override
  Widget build(BuildContext context) => const MaterialApp(
        title: 'Refill',
        home: Scaffold(body: Center(child: Text('Refill'))),
      );
}
