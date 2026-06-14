import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/auth_provider.dart';
import '../../providers/theme_provider.dart';
import '../../providers/product_provider.dart';
import '../../providers/customer_provider.dart';
import '../../widgets/dashboard_card.dart';
import '../auth/login_screen.dart';
import '../products/product_list_screen.dart';
import '../customers/customer_list_screen.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({Key? key}) : super(key: key);

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  int _currentIndex = 0;
  bool _isInit = true;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_isInit) {
      // Fetch initial data
      Provider.of<ProductProvider>(context, listen: false).fetchProducts();
      Provider.of<CustomerProvider>(context, listen: false).fetchCustomers();
      _isInit = false;
    }
  }

  // Reload statistics
  Future<void> _refreshStats() async {
    await Provider.of<ProductProvider>(context, listen: false).fetchProducts();
    if (!mounted) return;
    await Provider.of<CustomerProvider>(context, listen: false).fetchCustomers();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final authProvider = Provider.of<AuthProvider>(context);
    final themeProvider = Provider.of<ThemeProvider>(context);

    // Dynamic Pages mapped to Bottom Navigation
    final List<Widget> pages = [
      _buildDashboardHome(context, isDark, authProvider, themeProvider),
      const ProductListScreen(),
      const CustomerListScreen(),
    ];

    final List<String> titles = [
      'Stockify Portal',
      'Inventory Catalog',
      'Customer Directory',
    ];

    return Scaffold(
      appBar: AppBar(
        title: Text(titles[_currentIndex]),
        actions: [
          IconButton(
            icon: Icon(themeProvider.isDarkMode ? Icons.light_mode : Icons.dark_mode),
            onPressed: () => themeProvider.toggleTheme(),
            tooltip: 'Toggle Theme',
          ),
          if (_currentIndex == 0)
            IconButton(
               icon: const Icon(Icons.refresh),
               onPressed: _refreshStats,
               tooltip: 'Refresh Stats',
            ),
        ],
      ),
      drawer: Drawer(
        child: Column(
          children: [
            // Drawer Header
            UserAccountsDrawerHeader(
              decoration: BoxDecoration(
                color: theme.primaryColor,
              ),
              accountName: Text(
                authProvider.userName.isNotEmpty ? authProvider.userName : 'Loading...',
                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
              ),
              accountEmail: Text(authProvider.userEmail),
              currentAccountPicture: CircleAvatar(
                backgroundColor: isDark ? Colors.grey[800] : Colors.white,
                child: Text(
                  authProvider.userName.isNotEmpty ? authProvider.userName[0].toUpperCase() : 'U',
                  style: TextStyle(
                    fontSize: 32,
                    fontWeight: FontWeight.bold,
                    color: theme.primaryColor,
                  ),
                ),
              ),
            ),
            
            // Drawer Items
            _buildDrawerTile(
              context,
              icon: Icons.dashboard_outlined,
              title: 'Dashboard Home',
              onTap: () {
                Navigator.of(context).pop();
                setState(() => _currentIndex = 0);
              },
            ),
            _buildDrawerTile(
              context,
              icon: Icons.inventory_2_outlined,
              title: 'Product Inventory',
              onTap: () {
                Navigator.of(context).pop();
                setState(() => _currentIndex = 1);
              },
            ),
            _buildDrawerTile(
              context,
              icon: Icons.people_alt_outlined,
              title: 'Customers Directory',
              onTap: () {
                Navigator.of(context).pop();
                setState(() => _currentIndex = 2);
              },
            ),
            const Spacer(),
            const Divider(),
            _buildDrawerTile(
              context,
              icon: Icons.logout_outlined,
              title: 'Sign Out',
              color: theme.colorScheme.error,
              onTap: () {
                Navigator.of(context).pop();
                authProvider.logout();
                Navigator.of(context).pushReplacement(
                  MaterialPageRoute(builder: (_) => const LoginScreen()),
                );
              },
            ),
            const SizedBox(height: 16),
          ],
        ),
      ),
      body: pages[_currentIndex],
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _currentIndex,
        onTap: (index) {
          setState(() {
            _currentIndex = index;
          });
        },
        type: BottomNavigationBarType.fixed,
        items: const [
          BottomNavigationBarItem(
            icon: Icon(Icons.dashboard),
            label: 'Home',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.inventory),
            label: 'Products',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.people),
            label: 'Customers',
          ),
        ],
      ),
    );
  }

  Widget _buildDrawerTile(
    BuildContext context, {
    required IconData icon,
    required String title,
    required VoidCallback onTap,
    Color? color,
  }) {
    final theme = Theme.of(context);
    return ListTile(
      leading: Icon(icon, color: color ?? theme.textTheme.bodyLarge?.color?.withOpacity(0.7)),
      title: Text(
        title,
        style: TextStyle(
          fontWeight: FontWeight.w600,
          color: color ?? theme.textTheme.bodyLarge?.color,
        ),
      ),
      onTap: onTap,
    );
  }

  // Dashboard Tab Content
  Widget _buildDashboardHome(
    BuildContext context,
    bool isDark,
    AuthProvider auth,
    ThemeProvider themeProvider,
  ) {
    final productProvider = Provider.of<ProductProvider>(context);
    final customerProvider = Provider.of<CustomerProvider>(context);

    // Calculate metrics
    final totalStockItems = productProvider.rawProductsList.length;
    final totalQtySum = productProvider.rawProductsList.fold<int>(0, (sum, p) => sum + p.quantity);
    final lowStockCount = productProvider.lowStockProducts.length;
    final totalCustomers = customerProvider.customers.length;

    return RefreshIndicator(
      onRefresh: _refreshStats,
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(20.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header Greetings
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Hello, ${auth.userName} 👋',
                      style: const TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                        letterSpacing: -0.5,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Here is your business overview for today',
                      style: TextStyle(
                        fontSize: 13,
                        color: isDark ? Colors.blueGrey[400] : Colors.blueGrey[600],
                      ),
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 24),

            // Statistics Grid (4 items)
            GridView.count(
              crossAxisCount: 2,
              crossAxisSpacing: 16,
              mainAxisSpacing: 16,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              childAspectRatio: 1.15,
              children: [
                DashboardCard(
                  title: 'Total Customers',
                  value: totalCustomers.toString(),
                  icon: Icons.people_outline,
                  color: const Color(0xFF10B981),
                  subtitle: 'Registered clients',
                  onTap: () {
                    setState(() => _currentIndex = 2);
                  },
                ),
                DashboardCard(
                  title: 'Low Stock Alerts',
                  value: lowStockCount.toString(),
                  icon: Icons.warning_amber_outlined,
                  color: lowStockCount > 0 ? Colors.redAccent : Colors.amber,
                  subtitle: lowStockCount > 0 ? 'Critical' : 'Healthy',
                  onTap: () {
                    // Navigate to products catalog filter
                    productProvider.setCategory('All');
                    setState(() => _currentIndex = 1);
                  },
                ),
                DashboardCard(
                  title: 'Total Categories',
                  value: (productProvider.categories.length > 0 ? productProvider.categories.length - 1 : 0).toString(),
                  icon: Icons.category_outlined,
                  color: Colors.indigo,
                  onTap: () {
                    setState(() => _currentIndex = 1);
                  },
                ),
                DashboardCard(
                  title: 'Total Inventory Stock',
                  value: totalQtySum.toString(),
                  icon: Icons.inventory_2_outlined,
                  color: Colors.lightBlue,
                  subtitle: '$totalStockItems unique products',
                  onTap: () {
                    setState(() => _currentIndex = 1);
                  },
                ),
              ],
            ),

            const SizedBox(height: 28),

            // Low Stock Warnings section (If any exist)
            if (lowStockCount > 0) ...[
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    '⚠️ Low Stock Warnings',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  TextButton(
                    onPressed: () {
                      setState(() => _currentIndex = 1);
                    },
                    child: const Text('View All'),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              ListView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: productProvider.lowStockProducts.length > 3
                    ? 3
                    : productProvider.lowStockProducts.length,
                itemBuilder: (context, index) {
                  final prod = productProvider.lowStockProducts[index];
                  return Card(
                    color: isDark ? const Color(0xFF2D1F2F) : const Color(0xFFFEF2F2),
                    margin: const EdgeInsets.only(bottom: 10),
                    child: ListTile(
                      leading: CircleAvatar(
                        backgroundColor: Colors.red.withOpacity(0.15),
                        child: const Icon(Icons.warning, color: Colors.red),
                      ),
                      title: Text(
                        prod.name,
                        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                      ),
                      subtitle: Text(
                        'Category: ${prod.category} | Location: ${prod.rackLocation}',
                        style: TextStyle(fontSize: 12, color: isDark ? Colors.blueGrey[400] : Colors.blueGrey[600]),
                      ),
                      trailing: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(
                            'Qty: ${prod.quantity}',
                            style: const TextStyle(
                              color: Colors.red,
                              fontWeight: FontWeight.bold,
                              fontSize: 14,
                            ),
                          ),
                          const SizedBox(height: 2),
                          const Text(
                            'Need Restock',
                            style: TextStyle(fontSize: 10, color: Colors.redAccent),
                          ),
                        ],
                      ),
                      onTap: () {
                         setState(() => _currentIndex = 1);
                      },
                    ),
                  );
                },
              ),
              const SizedBox(height: 20),
            ],

            // Quick Nav Links
            const Text(
              'Quick Actions',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 14),

            // Quick Nav Buttons
            Row(
              children: [
                _buildQuickActionBtn(
                  context,
                  label: 'View Products',
                  icon: Icons.inventory_2,
                  color: Colors.teal,
                  onTap: () => setState(() => _currentIndex = 1),
                ),
                const SizedBox(width: 12),
                _buildQuickActionBtn(
                  context,
                  label: 'View Customers',
                  icon: Icons.people,
                  color: Colors.purple,
                  onTap: () => setState(() => _currentIndex = 2),
                ),
              ],
            ),
            const SizedBox(height: 40),
          ],
        ),
      ),
    );
  }

  Widget _buildQuickActionBtn(
    BuildContext context, {
    required String label,
    required IconData icon,
    required Color color,
    required VoidCallback onTap,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Expanded(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 8),
          decoration: BoxDecoration(
            color: color.withOpacity(0.08),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
               color: color.withOpacity(isDark ? 0.25 : 0.15),
               width: 1,
            ),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, color: color, size: 28),
              const SizedBox(height: 10),
              Text(
                label,
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 13,
                  color: isDark ? Colors.blueGrey[200] : Colors.blueGrey[800],
                ),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
