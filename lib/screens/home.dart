import 'package:flutter/material.dart';

import '../data/db.dart';
import '../data/models.dart';
import '../data/repo.dart';
import '../theme.dart';
import '../widgets/brand.dart';
import 'billing.dart';
import 'branch.dart';
import 'customers.dart';
import 'dashboard.dart';
import 'eye_test.dart';
import 'guide.dart';
import 'login.dart';
import 'payments.dart';
import 'products.dart';
import 'purchase.dart';
import 'reports.dart';
import 'sales.dart';
import 'settings.dart';
import 'stock.dart';
import 'suppliers.dart';
import 'transfer.dart';

/// Every shop, one tap away — for the owner, Head Office and the accountant.
class BranchesScreen extends StatefulWidget {
  const BranchesScreen({super.key});
  @override
  State<BranchesScreen> createState() => _BranchesScreenState();
}

class _BranchesScreenState extends State<BranchesScreen> {
  List<Shop> _shops = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    Repo.myShops().then((s) {
      if (mounted) {
        setState(() {
          _shops = s;
          _loading = false;
        });
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Branches')),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : ListView.separated(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
              itemCount: _shops.length,
              separatorBuilder: (_, __) => const SizedBox(height: 8),
              itemBuilder: (_, i) {
                final s = _shops[i];
                return Card(
                  child: ListTile(
                    leading: Icon(
                      s.isHq ? Icons.warehouse_outlined : Icons.storefront_outlined,
                      color: s.isHq ? AinakColors.cyan : AinakColors.brand,
                    ),
                    title: Text(s.shortName,
                        style: const TextStyle(
                            fontSize: 13.5, fontWeight: FontWeight.w600)),
                    subtitle: Text(
                      '${s.code} · ${s.location}'
                      '${s.managerName.isEmpty ? '' : ' · ${s.managerName}'}',
                      style: const TextStyle(fontSize: 11, color: AinakColors.muted),
                    ),
                    trailing: const Icon(Icons.chevron_right,
                        color: AinakColors.muted),
                    onTap: () => Navigator.of(context).push(MaterialPageRoute(
                        builder: (_) => BranchScreen(shop: s))),
                  ),
                );
              },
            ),
    );
  }
}

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});
  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _tab = 0;
  String _shopName = 'All shops';

  @override
  void initState() {
    super.initState();
    _loadShopName();
  }

  Future<void> _loadShopName() async {
    final id = Session.activeShopId;
    if (id == null) {
      if (mounted) setState(() => _shopName = 'All shops');
      return;
    }
    final s = await Repo.shop(id);
    if (mounted)
      setState(
        () =>
            _shopName = s == null ? 'Shop #$id' : '${s.code} · ${s.shortName}',
      );
  }

  @override
  Widget build(BuildContext context) {
    final tabs = [
      const DashboardTab(),
      const BillingScreen(),
      const StockScreen(),
      const SalesScreen(),
      const SettingsScreen(),
    ];
    return Scaffold(
      appBar: AppBar(
        titleSpacing: 16,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                AinakLogo(height: 20, wordmark: false),
                const SizedBox(width: 7),
                const Flexible(
                  child: Text(
                    'The Ainak',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: AinakColors.brand.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    // "ACCOUNTANT" is too wide for a 360 px app bar
                    Session.role == 'accountant'
                        ? 'ACCOUNTS'
                        : Session.role.toUpperCase(),
                    maxLines: 1,
                    style: const TextStyle(
                      fontSize: 9.5,
                      color: AinakColors.brand,
                      letterSpacing: 0.6,
                    ),
                  ),
                ),
              ],
            ),
            Text(
              _shopLabel(),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 12,
                color: AinakColors.muted,
                fontWeight: FontWeight.w400,
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Switch shop',
            icon: const Icon(Icons.storefront_outlined),
            onPressed: () => _switchShop(context),
          ),
          IconButton(
            tooltip: 'More',
            icon: const Icon(Icons.more_vert),
            onPressed: () => _openMenu(context),
          ),
        ],
      ),
      body: IndexedStack(index: _tab, children: tabs),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tab,
        onDestinationSelected: (i) => setState(() => _tab = i),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.dashboard_outlined),
            selectedIcon: Icon(Icons.dashboard),
            label: 'Home',
          ),
          NavigationDestination(
            icon: Icon(Icons.point_of_sale_outlined),
            selectedIcon: Icon(Icons.point_of_sale),
            label: 'Billing',
          ),
          NavigationDestination(
            icon: Icon(Icons.inventory_2_outlined),
            selectedIcon: Icon(Icons.inventory_2),
            label: 'Stock',
          ),
          NavigationDestination(
            icon: Icon(Icons.receipt_long_outlined),
            selectedIcon: Icon(Icons.receipt_long),
            label: 'Bills',
          ),
          NavigationDestination(
            icon: Icon(Icons.settings_outlined),
            selectedIcon: Icon(Icons.settings),
            label: 'Setup',
          ),
        ],
      ),
    );
  }

  String _shopLabel() => _shopName;

  Future<void> _switchShop(BuildContext context) async {
    final shops = await Repo.myShops();
    if (!context.mounted) return;
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: AinakColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Padding(
              padding: EdgeInsets.fromLTRB(18, 16, 18, 8),
              child: Text(
                'Switch shop',
                style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
              ),
            ),
            for (final s in shops)
              ListTile(
                leading: Icon(
                  s.isHq ? Icons.warehouse_outlined : Icons.storefront_outlined,
                  color: s.isHq ? AinakColors.cyan : AinakColors.brand,
                ),
                title: Text(s.shortName),
                subtitle: Text(
                  s.location,
                  style: const TextStyle(
                    fontSize: 11,
                    color: AinakColors.muted,
                  ),
                ),
                trailing: Session.activeShopId == s.id
                    ? const Icon(
                        Icons.check_circle,
                        color: AinakColors.green,
                        size: 20,
                      )
                    : null,
                onTap: () async {
                  await Repo.switchShop(s.id);
                  if (ctx.mounted) Navigator.pop(ctx);
                  if (mounted) setState(() {});
                  await _loadShopName();
                },
              ),
            const SizedBox(height: 10),
          ],
        ),
      ),
    );
  }

  Future<void> _openMenu(BuildContext context) async {
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: AinakColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => SafeArea(
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Padding(
                padding: EdgeInsets.fromLTRB(18, 16, 18, 4),
                child: Row(
                  children: [
                    Text(
                      'All features',
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
              for (final e in <List<Object>>[
                if (Session.canSeeAllShopsAllowed())
                  [
                    Icons.storefront_outlined,
                    'Branches — open any shop',
                    const BranchesScreen()
                  ],
                [Icons.people_outline, 'Customers', const CustomersScreen()],
                [
                  Icons.remove_red_eye_outlined,
                  'Eye tests (Rx slips)',
                  const EyeTestsScreen(),
                ],
                [
                  Icons.category_outlined,
                  'Products / catalogue',
                  const ProductsScreen(),
                ],
                if (Session.canManageSuppliers())
                  [
                    Icons.local_shipping_outlined,
                    'Suppliers (add / edit / delete)',
                    const SuppliersScreen()
                  ],
                if (Session.canPurchase())
                  [
                    Icons.shopping_cart_outlined,
                    'Purchase from supplier',
                    const PurchaseScreen(),
                  ],
                if (Session.canTransfer())
                  [
                    Icons.swap_horiz,
                    'Transfer stock HO → branch',
                    const TransferScreen(),
                  ],
                [
                  Icons.payments_outlined,
                  'Payments & receivables',
                  const PaymentsScreen(),
                ],
                [
                  Icons.insert_chart_outlined,
                  'Reports & PDF exports',
                  const ReportsScreen(),
                ],
                [
                  Icons.settings_outlined,
                  'Settings, backup & users',
                  const SettingsScreen(),
                ],
                [
                  Icons.menu_book_outlined,
                  'Operations guide (how to use)',
                  const GuideScreen(),
                ],
              ]) ...[
                ListTile(
                  leading: Icon(e[0] as IconData, color: AinakColors.brand),
                  title: Text(e[1] as String),
                  trailing: const Icon(
                    Icons.chevron_right,
                    color: AinakColors.muted,
                  ),
                  onTap: () {
                    Navigator.pop(ctx);
                    Navigator.of(
                      context,
                    ).push(MaterialPageRoute(builder: (_) => e[2] as Widget));
                  },
                ),
              ],
              const Divider(),
              ListTile(
                leading: const Icon(Icons.lock_outline, color: AinakColors.red),
                title: const Text('Log out'),
                onTap: () async {
                  Navigator.pop(ctx);
                  Session.clear();
                  await Db.close();
                  if (context.mounted) {
                    await Navigator.of(context).pushAndRemoveUntil(
                      MaterialPageRoute(builder: (_) => const LoginScreen()),
                      (r) => false,
                    );
                  }
                },
              ),
              const SizedBox(height: 8),
            ],
          ),
        ),
      ),
    );
  }
}
