import 'package:flutter/material.dart';

class BasePage extends StatefulWidget {
  final Widget body;
  final int index;

  const BasePage({super.key, required this.body, required this.index});

  @override
  State createState() {
    return BasePageState();
    
  }
}

class BasePageState extends State<BasePage> {

  final List<String> routes = ['/', '/product', '/product_plus', '/about'];
  late int selectedIndex;

  @override
  void initState() {
    super.initState();
    selectedIndex = widget.index;
  }

  @override
  Widget build(BuildContext context) {

    return Scaffold(
      appBar: AppBar(
        title: const Text('My App'),
      ),
      body: widget.body,
        bottomNavigationBar:
        BottomNavigationBar(
          type: BottomNavigationBarType.fixed,
        currentIndex: selectedIndex,
        selectedItemColor: Colors.amber.shade800,
        unselectedItemColor: Colors.grey.shade700,
        showSelectedLabels: true,
        showUnselectedLabels: true,

          items: const <BottomNavigationBarItem>[
            BottomNavigationBarItem(
              icon: Icon(Icons.home),
              label: 'Home',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.storefront),
              label: 'Product',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.storefront_rounded),
              label: 'Product+',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.info),
              label: 'About',
            ),
          ],
          onTap: (index) {
                if (index == selectedIndex) {
                  return;
                }

                setState(() {
                  selectedIndex = index;
                });

                Navigator.pushReplacementNamed(
                  context,
                  routes[index],
                );
              }
        )
    );
  }
}

