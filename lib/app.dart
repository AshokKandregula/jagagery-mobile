import 'package:flutter/cupertino.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import 'adaptive.dart';
import 'api.dart';
import 'cart.dart';
import 'screens/account.dart';
import 'screens/bag.dart';
import 'screens/detail.dart';
import 'screens/tracking.dart';
import 'theme.dart';

typedef ProductLoader = Future<List<Product>> Function();

CurrentLot? _firstSellableLot(List<Product> products) {
  for (final product in products) {
    if (product.isAvailable && product.currentLot != null) {
      return product.currentLot;
    }
  }
  return null;
}

class AnakapalliApp extends StatelessWidget {
  const AnakapalliApp({
    super.key,
    this.platform,
    this.productLoader,
    this.fssaiLicence = const String.fromEnvironment('FSSAI_LICENCE'),
  });

  final TargetPlatform? platform;
  final ProductLoader? productLoader;

  /// The shop's own FSSAI licence number, a build setting (README, Settings).
  /// While it is blank no screen mentions a licence.
  final String fssaiLicence;

  @override
  Widget build(BuildContext context) {
    final target = platform ?? defaultTargetPlatform;
    final loader = productLoader ?? Api.fetchProducts;
    if (target == TargetPlatform.iOS) {
      return CupertinoApp(
        title: 'Anakapalli Jaggery',
        theme: const CupertinoThemeData(
          primaryColor: kJaggery,
          scaffoldBackgroundColor: kPaper,
          barBackgroundColor: kPaper,
        ),
        home: PlatformScope(
          platform: target,
          child: IosHome(productLoader: loader, fssaiLicence: fssaiLicence),
        ),
      );
    }
    return MaterialApp(
      title: 'Anakapalli Jaggery',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: kJaggery),
        scaffoldBackgroundColor: kPaper,
        useMaterial3: true,
      ),
      home: PlatformScope(
        platform: target,
        child: AndroidHome(productLoader: loader, fssaiLicence: fssaiLicence),
      ),
    );
  }
}

class BagButton extends StatelessWidget {
  const BagButton({super.key, this.dark = false});
  final bool dark;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: cart,
      builder: (context, _) => Stack(
        alignment: Alignment.center,
        children: [
          if (usesCupertino(context))
            CupertinoButton(
              padding: const EdgeInsets.all(8),
              onPressed: () => adaptivePush(context, const BagScreen()),
              child: const Icon(CupertinoIcons.bag, color: kJaggery),
            )
          else
            IconButton(
              icon: Icon(
                Icons.shopping_bag_outlined,
                color: dark ? kJaggery : Colors.white,
              ),
              onPressed: () => adaptivePush(context, const BagScreen()),
            ),
          if (cart.count > 0)
            Positioned(
              right: 4,
              top: 3,
              child: Container(
                padding: const EdgeInsets.all(4),
                decoration: const BoxDecoration(
                  color: kAmber,
                  shape: BoxShape.circle,
                ),
                child: Text(
                  '${cart.count}',
                  style: const TextStyle(color: Colors.white, fontSize: 10),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class IosHome extends StatelessWidget {
  const IosHome({
    super.key,
    required this.productLoader,
    required this.fssaiLicence,
  });
  final ProductLoader productLoader;
  final String fssaiLicence;

  @override
  Widget build(BuildContext context) {
    return CupertinoTabScaffold(
      tabBar: CupertinoTabBar(
        activeColor: kJaggery,
        items: const [
          BottomNavigationBarItem(
            icon: Icon(CupertinoIcons.house),
            label: 'Shop',
          ),
          BottomNavigationBarItem(
            icon: Icon(CupertinoIcons.location),
            label: 'Trace',
          ),
          BottomNavigationBarItem(icon: Icon(CupertinoIcons.bag), label: 'Bag'),
          BottomNavigationBarItem(
            icon: Icon(CupertinoIcons.person),
            label: 'You',
          ),
        ],
      ),
      tabBuilder: (context, index) => CupertinoTabView(
        builder: (_) => switch (index) {
          0 => _IosShop(
            productLoader: productLoader,
            fssaiLicence: fssaiLicence,
          ),
          1 => const TraceLandingScreen(),
          2 => const BagScreen(),
          _ => const AccountScreen(),
        },
      ),
    );
  }
}

class _IosShop extends StatefulWidget {
  const _IosShop({required this.productLoader, required this.fssaiLicence});
  final ProductLoader productLoader;
  final String fssaiLicence;

  @override
  State<_IosShop> createState() => _IosShopState();
}

class _IosShopState extends State<_IosShop> {
  late Future<List<Product>> _future;

  @override
  void initState() {
    super.initState();
    _future = widget.productLoader();
  }

  void _retry() => setState(() => _future = widget.productLoader());

  @override
  Widget build(BuildContext context) {
    return CupertinoPageScaffold(
      backgroundColor: kPaper,
      child: CustomScrollView(
        slivers: [
          const CupertinoSliverNavigationBar(
            largeTitle: Text('ANAKAPALLI'),
            trailing: BagButton(dark: true),
          ),
          SliverToBoxAdapter(
            child: _HomeContent(
              future: _future,
              onRetry: _retry,
              fssaiLicence: widget.fssaiLicence,
            ),
          ),
        ],
      ),
    );
  }
}

class AndroidHome extends StatefulWidget {
  const AndroidHome({
    super.key,
    required this.productLoader,
    required this.fssaiLicence,
  });
  final ProductLoader productLoader;
  final String fssaiLicence;

  @override
  State<AndroidHome> createState() => _AndroidHomeState();
}

class _AndroidHomeState extends State<AndroidHome> {
  late Future<List<Product>> _future;
  int _index = 0;

  @override
  void initState() {
    super.initState();
    _future = widget.productLoader();
  }

  void _retry() => setState(() => _future = widget.productLoader());

  @override
  Widget build(BuildContext context) {
    const titles = ['Shop', 'Trace', 'Your bag', 'Your account'];
    return Scaffold(
      appBar: AppBar(
        title: Text(_index == 0 ? 'ANAKAPALLI' : titles[_index]),
        backgroundColor: kJaggery,
        foregroundColor: Colors.white,
        actions: _index == 0 ? const [BagButton()] : null,
      ),
      body: IndexedStack(
        index: _index,
        children: [
          SingleChildScrollView(
            child: _HomeContent(
              future: _future,
              onRetry: _retry,
              fssaiLicence: widget.fssaiLicence,
            ),
          ),
          const TraceLandingScreen(embedded: true),
          const BagScreen(embedded: true),
          const AccountScreen(embedded: true),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (value) => setState(() => _index = value),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.storefront_outlined),
            label: 'Shop',
          ),
          NavigationDestination(
            icon: Icon(Icons.route_outlined),
            label: 'Trace',
          ),
          NavigationDestination(
            icon: Icon(Icons.shopping_bag_outlined),
            label: 'Bag',
          ),
          NavigationDestination(icon: Icon(Icons.person_outline), label: 'You'),
        ],
      ),
    );
  }
}

class _HomeContent extends StatelessWidget {
  const _HomeContent({
    required this.future,
    required this.onRetry,
    required this.fssaiLicence,
  });
  final Future<List<Product>> future;
  final VoidCallback onRetry;
  final String fssaiLicence;

  @override
  Widget build(BuildContext context) {
    final licence = fssaiLicence.trim();
    return FutureBuilder<List<Product>>(
      future: future,
      builder: (context, snap) {
        final products = snap.data ?? const <Product>[];
        final lot = _firstSellableLot(products);
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              margin: const EdgeInsets.fromLTRB(16, 14, 16, 6),
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: kJaggery,
                borderRadius: BorderRadius.circular(18),
              ),
              child: const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'FROM PAN TO PACK',
                    style: TextStyle(
                      color: Color(0xFFF1B969),
                      letterSpacing: 1.6,
                      fontWeight: FontWeight.w700,
                      fontSize: 12,
                    ),
                  ),
                  SizedBox(height: 8),
                  Text(
                    'Fresh off the pan',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 29,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  SizedBox(height: 8),
                  Text(
                    'Single-origin jaggery with a lot number on every pack.',
                    style: TextStyle(color: Color(0xFFFFEBD0), height: 1.4),
                  ),
                ],
              ),
            ),
            if (lot != null)
              Container(
                margin: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: const Color(0xFFFFE4B2),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.inventory_2_outlined, color: kJaggery),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'Lot ${lot.code} is open · ${lot.remainingKg} kg remains',
                        style: const TextStyle(
                          color: kInk,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            const Padding(
              padding: EdgeInsets.fromLTRB(16, 14, 16, 6),
              child: Text(
                'Choose your jaggery',
                style: TextStyle(
                  fontSize: 21,
                  fontWeight: FontWeight.w700,
                  color: kInk,
                ),
              ),
            ),
            if (snap.connectionState != ConnectionState.done)
              const Padding(
                padding: EdgeInsets.all(42),
                child: Center(child: AdaptiveProgress()),
              )
            else if (snap.hasError)
              _StateCard(
                title: 'Could not reach the catalog',
                detail: 'Check your connection and try again.',
                action: 'Retry',
                onPressed: onRetry,
              )
            else if (products.isEmpty)
              const _StateCard(
                title: 'The catalog is being prepared',
                detail: 'Published products will appear here when ready.',
              )
            else
              ...products.map((product) => _ProductTile(product: product)),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 24, 20, 30),
              child: Text(
                [
                  'Pressed in Anakapalli · Packed at source',
                  if (licence.isNotEmpty) 'FSSAI licence $licence',
                ].join('\n'),
                textAlign: TextAlign.center,
                style: const TextStyle(color: kInkSoft, fontSize: 12),
              ),
            ),
          ],
        );
      },
    );
  }
}

class _StateCard extends StatelessWidget {
  const _StateCard({
    required this.title,
    required this.detail,
    this.action,
    this.onPressed,
  });
  final String title;
  final String detail;
  final String? action;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.all(28),
    child: Column(
      children: [
        Text(
          title,
          style: const TextStyle(fontWeight: FontWeight.w700, color: kInk),
        ),
        const SizedBox(height: 6),
        Text(
          detail,
          textAlign: TextAlign.center,
          style: const TextStyle(color: kInkSoft),
        ),
        if (action != null) ...[
          const SizedBox(height: 12),
          if (usesCupertino(context))
            CupertinoButton(onPressed: onPressed, child: Text(action!))
          else
            TextButton(onPressed: onPressed, child: Text(action!)),
        ],
      ],
    ),
  );
}

class _ProductTile extends StatelessWidget {
  const _ProductTile({required this.product});
  final Product product;

  @override
  Widget build(BuildContext context) {
    final variant = product.preferredVariant;
    final price = variant == null
        ? ''
        : '₹${double.parse(variant.price).toStringAsFixed(0)}';
    final content = Container(
      margin: const EdgeInsets.fromLTRB(16, 7, 16, 7),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          Container(
            width: 68,
            height: 68,
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFFD99738), Color(0xFF7A3B12)],
              ),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(Icons.spa_outlined, color: Colors.white),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  product.name,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: kInk,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  product.subtitle.isEmpty
                      ? product.description
                      : '${product.subtitle} · single origin',
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 13, color: kInkSoft),
                ),
                if (!product.isAvailable) ...[
                  const SizedBox(height: 4),
                  const Text(
                    'OUT OF STOCK',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      color: Color(0xFF8B2F24),
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(width: 8),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                price,
                style: const TextStyle(
                  fontWeight: FontWeight.w700,
                  color: kJaggery,
                ),
              ),
              Icon(
                usesCupertino(context)
                    ? CupertinoIcons.chevron_right
                    : Icons.chevron_right,
                size: 18,
                color: kInkSoft,
              ),
            ],
          ),
        ],
      ),
    );
    if (usesCupertino(context)) {
      return CupertinoButton(
        padding: EdgeInsets.zero,
        onPressed: () => adaptivePush(
          context,
          ProductDetailScreen(productId: product.id, initialProduct: product),
        ),
        child: content,
      );
    }
    return InkWell(
      onTap: () => adaptivePush(
        context,
        ProductDetailScreen(productId: product.id, initialProduct: product),
      ),
      child: content,
    );
  }
}

class TraceLandingScreen extends StatefulWidget {
  const TraceLandingScreen({super.key, this.embedded = false});
  final bool embedded;

  @override
  State<TraceLandingScreen> createState() => _TraceLandingScreenState();
}

class _TraceLandingScreenState extends State<TraceLandingScreen> {
  final _order = TextEditingController();

  @override
  void dispose() {
    _order.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final body = ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Container(
          height: 180,
          decoration: BoxDecoration(
            color: const Color(0xFFE6D7C4),
            borderRadius: BorderRadius.circular(18),
          ),
          child: const Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.route_outlined, size: 46, color: kJaggery),
                SizedBox(height: 8),
                Text(
                  'Trace every pack to its lot',
                  style: TextStyle(fontWeight: FontWeight.w700, color: kInk),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 20),
        const Text(
          'Track an order',
          style: TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.w700,
            color: kInk,
          ),
        ),
        const SizedBox(height: 6),
        const Text(
          'Enter the numeric order ID from your confirmation.',
          style: TextStyle(color: kInkSoft),
        ),
        const SizedBox(height: 14),
        AdaptiveField(
          controller: _order,
          label: 'Order ID',
          placeholder: 'For example, 1042',
          keyboardType: TextInputType.number,
          onChanged: (_) => setState(() {}),
        ),
        const SizedBox(height: 14),
        AdaptivePrimaryButton(
          label: 'Show journey',
          icon: Icons.location_on_outlined,
          onPressed: int.tryParse(_order.text) == null
              ? null
              : () => adaptivePush(
                  context,
                  TrackingScreen(orderId: int.parse(_order.text)),
                ),
        ),
      ],
    );
    return widget.embedded ? body : AdaptivePage(title: 'Trace', child: body);
  }
}
