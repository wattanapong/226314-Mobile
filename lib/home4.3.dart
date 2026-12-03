import 'ch4.3/HomePage.dart';
import 'ch4.3/ProductGridViewPage.dart';
import 'ch4.3/ProductGridViewPlusPage.dart';
import 'ch4.3/AboutPage.dart';
import 'package:flutter/material.dart';

void main() => runApp(LinkPage());

class LinkPage extends StatelessWidget {
  
  const LinkPage({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      initialRoute: '/',
      routes: {
        '/': (context) => HomePage(),
        '/product': (context)  =>  ProductGridViewPage(),
        '/product_plus': (context)  =>  ProductGridViewPlusPage(),
        '/about': (context) => AboutPage(),
      },
    );
  }
}

