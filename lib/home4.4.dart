import 'ch4.4/HomePage.dart';
import 'ch4.4/ProductGridViewPage.dart';
import 'ch4.4/ProductGridViewPlusPage.dart';
import 'ch4.4/AboutPage.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

void main() => runApp(const LinkPage());

final GoRouter _router = GoRouter(
  routes: <RouteBase>[
    GoRoute(
      path: '/',
      builder: (BuildContext context, GoRouterState state) {
        return const HomePage();
      },
    ),
    GoRoute(
      path: '/product',
      builder: (BuildContext context, GoRouterState state) {
        return const ProductGridViewPage();
      },
    ),
    GoRoute(
      path: '/product_plus',
      builder: (BuildContext context, GoRouterState state) {
        return const ProductGridViewPlusPage();
      },
    ),
    GoRoute(
      path: '/about',
      builder: (BuildContext context, GoRouterState state) {
        return const AboutPage();
      },
    ),
  ],
  errorBuilder: (context, state) => const Text('404 - Page Not Found'),
);

class LinkPage extends StatelessWidget {
  const LinkPage({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      routerConfig: _router,
    );
  }
}

