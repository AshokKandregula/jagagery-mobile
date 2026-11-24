import 'dart:io' show Platform;

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import 'app.dart' as adaptive;

export 'app.dart';

import 'api.dart';
import 'cart.dart';
import 'screens/account.dart';
import 'screens/bag.dart';
import 'screens/detail.dart';
import 'theme.dart';

void main() => runApp(const adaptive.AnakapalliApp());

/// Platform-adaptive root: Cupertino on iOS, Material on Android — same backend,
/// same brand, each platform's native UI grammar (design 3e–3j).
class LegacyAnakapalliApp extends StatelessWidget {
  const LegacyAnakapalliApp({super.key});

  @override
  Widget build(BuildContext context) {
    if (Platform.isIOS) {
      return const CupertinoApp(
        title: 'Anakapalli Jaggery',
        theme: CupertinoThemeData(
          primaryColor: kJaggery,
          scaffoldBackgroundColor: kPaper,
        ),
        home: IosHome(),
      );
    }
    return MaterialApp(
      title: 'Anakapalli Jaggery',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: kJaggery),
        scaffoldBackgroundColor: kPaper,
        useMaterial3: true,
      ),
      home: const AndroidHome(),
    );
  }
}

/// A bag icon showing the live item count; tapping opens the bag. Works on both
/// platforms (the deeper flow is Material, pushed via MaterialPageRoute).
class BagButton extends StatelessWidget {
  const BagButton({super.key, this.dark = false});
  final bool dark;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: cart,
      builder: (context, _) {
        final count = cart.count;
        return Stack(
          alignment: Alignment.center,
          children: [
            IconButton(
              icon: Icon(
                Icons.shopping_bag_outlined,
                color: dark ? kJaggery : Colors.white,
              ),
              onPressed: () => Navigator.of(
                context,
              ).push(MaterialPageRoute(builder: (_) => const BagScreen())),
            ),
            if (count > 0)
              Positioned(
                right: 6,
                top: 6,
                child: Container(
                  padding: const EdgeInsets.all(4),
                  decoration: const BoxDecoration(
                    color: kAmber,
                    shape: BoxShape.circle,
                  ),
                  child: Text(
                    '$count',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}

// ---------------------------------------------------------------------------
// iOS home — Cupertino rhythm (large title nav bar, grouped list).
// ---------------------------------------------------------------------------
class IosHome extends StatefulWidget {
  const IosHome({super.key});
  @override
  State<IosHome> createState() => _IosHomeState();
}

class _IosHomeState extends State<IosHome> {
  late Future<List<Product>> _future;

  @override
  void initState() {
    super.initState();
    _future = Api.fetchProducts();
  }

  @override
  Widget build(BuildContext context) {
    return CupertinoPageScaffold(
      child: CustomScrollView(
        slivers: [
          const CupertinoSliverNavigationBar(
            largeTitle: Text('ANAKAPALLI'),
            trailing: BagButton(dark: true),
          ),
          const SliverToBoxAdapter(
            child: Padding(
              padding: EdgeInsets.fromLTRB(16, 8, 16, 4),
              child: Text(
                'Availability is shown for each pack',
                style: TextStyle(color: kAmber, fontWeight: FontWeight.w600),
              ),
            ),
          ),
          _ProductSliver(future: _future),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Android home — Material 3 rhythm (app bar, cards, bottom nav).
// ---------------------------------------------------------------------------
class AndroidHome extends StatefulWidget {
  const AndroidHome({super.key});
  @override
  State<AndroidHome> createState() => _AndroidHomeState();
}

class _AndroidHomeState extends State<AndroidHome> {
  late Future<List<Product>> _future;

  @override
  void initState() {
    super.initState();
    _future = Api.fetchProducts();
  }

  void _onNav(int index) {
    if (index == 2) {
      Navigator.of(
        context,
      ).push(MaterialPageRoute(builder: (_) => const BagScreen()));
    } else if (index == 3) {
      Navigator.of(
        context,
      ).push(MaterialPageRoute(builder: (_) => const AccountScreen()));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('ANAKAPALLI'),
        backgroundColor: kJaggery,
        foregroundColor: Colors.white,
        actions: const [BagButton()],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: 0,
        onDestinationSelected: _onNav,
        destinations: const [
          NavigationDestination(icon: Icon(Icons.storefront), label: 'Shop'),
          NavigationDestination(icon: Icon(Icons.timeline), label: 'Trace'),
          NavigationDestination(icon: Icon(Icons.shopping_bag), label: 'Bag'),
          NavigationDestination(icon: Icon(Icons.person), label: 'You'),
        ],
      ),
      body: FutureBuilder<List<Product>>(
        future: _future,
        builder: (context, snap) =>
            SingleChildScrollView(child: _buildBody(snap)),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Shared rendering helpers.
// ---------------------------------------------------------------------------
class _ProductSliver extends StatelessWidget {
  const _ProductSliver({required this.future});
  final Future<List<Product>> future;

  @override
  Widget build(BuildContext context) {
    return SliverToBoxAdapter(
      child: FutureBuilder<List<Product>>(
        future: future,
        builder: (context, snap) => _buildBody(snap),
      ),
    );
  }
}

Widget _buildBody(AsyncSnapshot<List<Product>> snap) {
  if (snap.connectionState != ConnectionState.done) {
    return const Padding(
      padding: EdgeInsets.all(40),
      child: Center(child: Text('Loading…')),
    );
  }
  if (snap.hasError) {
    return const Padding(
      padding: EdgeInsets.all(40),
      child: Center(child: Text('Could not reach the catalog API.')),
    );
  }
  final products = snap.data ?? [];
  return Column(
    children: products.map((p) => _ProductTile(product: p)).toList(),
  );
}

class _ProductTile extends StatelessWidget {
  const _ProductTile({required this.product});
  final Product product;

  @override
  Widget build(BuildContext context) {
    final v = product.preferredVariant;
    final priceText = v != null
        ? '₹ ${double.parse(v.price).toStringAsFixed(0)}'
        : '';

    return GestureDetector(
      onTap: () => Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => ProductDetailScreen(productId: product.id),
        ),
      ),
      child: Container(
        margin: const EdgeInsets.fromLTRB(12, 6, 12, 0),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      product.name,
                      style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w600,
                        color: kInk,
                      ),
                    ),
                    if (v?.sku != null)
                      Text(
                        v!.sku!,
                        style: const TextStyle(fontSize: 12, color: kInkSoft),
                      ),
                    if (!product.isAvailable)
                      const Text(
                        'OUT OF STOCK',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                          color: Color(0xFF8B2F24),
                        ),
                      ),
                  ],
                ),
              ),
              Text(
                priceText,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: kJaggery,
                ),
              ),
              const Icon(Icons.chevron_right, color: kInkSoft),
            ],
          ),
        ),
      ),
    );
  }
}
