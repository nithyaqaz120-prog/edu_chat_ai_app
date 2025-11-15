import 'package:flutter/material.dart';
import 'one_chat_page.dart';

void main() {
  runApp(const AIDemoApp1());
}

class AIDemoApp1 extends StatelessWidget {
  const AIDemoApp1({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: '@AI Group Chat Demo',
      theme: ThemeData(
        primarySwatch: Colors.purple,
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.purple),
      ),
      home: const ChatPage(),
      debugShowCheckedModeBanner: false,
    );
  }
}
