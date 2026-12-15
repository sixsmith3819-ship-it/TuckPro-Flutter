import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../app/theme/colors.dart';
import '../../../features/authentication/providers/auth_provider.dart';
import '../../../features/authentication/models/user_model.dart';
import '../../products/screens/products_list_screen.dart';
import '../../products/screens/categories_list_screen.dart';
import '../../inventory/screens/inventory_screen.dart';
import '../../purchases/screens/purchases_list_screen.dart';
import '../../low_stock_monitoring/screens/low_stock_screen.dart';
import '../../sales/screens/pos_screen.dart';
import '../../sales/screens/sales_history_screen.dart';

/// App shell with navigation drawer and bottom nav
class AppShell extends ConsumerStatefulWidget {
  final Widget child;
  final int selectedIndex;

  const AppShell({
    Key? key,
    required this.child,
    this.selectedIndex = 0,
  }) : super(key: key);

  @override
  ConsumerState<AppShell> createState() => _AppShellState();
}

class _AppShellState extends ConsumerState<AppShell> {
  late int _selectedIndex;

  @override
  void initState() {
    super.initState();
    _selectedIndex = widget.selectedIndex;
  }

  void _onItemTapped(int index) {
    setState(() {
      _selectedIndex = index;
    });
    _navigateToTab(index);
  }

  void _navigateToTab(int index) {
    final currentUser = ref.watch(currentUserProvider);
    final isOwner = currentUser?.isOwner ?? false;

    if (isOwner) {
      // Owner navigation
      switch (index) {
        case 0:
          // Dashboard - pop to home
          Navigator.of(context).popUntil((route) => route.isFirst);
          break;
        case 1:
          // Products
          Navigator.of(context).push(
            MaterialPageRoute(
              builder: (context) => const ProductsListScreen(),
            ),
          );
          break;
        case 2:
          // Inventory
          Navigator.of(context).push(
            MaterialPageRoute(
              builder: (context) => const InventoryScreen(),
            ),
          );
          break;
        case 3:
          // Purchases
          Navigator.of(context).push(
            MaterialPageRoute(
              builder: (context) => const PurchasesListScreen(),
            ),
          );
          break;
        case 4:
          // Categories
          Navigator.of(context).push(
            MaterialPageRoute(
              builder: (context) => const CategoriesListScreen(),
            ),
          );
          break;
        case 5:
          // Low Stock Alerts
          Navigator.of(context).push(
            MaterialPageRoute(
              builder: (context) => const LowStockScreen(),
            ),
          );
          break;
        case 6:
          // Reports - coming soon
          _showComingSoon(context);
          break;
      }
    } else {
      // Employee navigation
      switch (index) {
        case 0:
          // POS
          Navigator.of(context).push(
            MaterialPageRoute(
              builder: (context) => const POSScreen(),
            ),
          );
          break;
        case 1:
          // Sales History
          Navigator.of(context).push(
            MaterialPageRoute(
              builder: (context) => const SalesHistoryScreen(),
            ),
          );
          break;
        case 2:
          // Stock - inventory for employees
          Navigator.of(context).push(
            MaterialPageRoute(
              builder: (context) => const InventoryScreen(),
            ),
          );
          break;
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final currentUser = ref.watch(currentUserProvider);
    final isOwner = currentUser?.isOwner ?? false;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          isOwner ? 'Owner Dashboard' : 'POS System',
          style: Theme.of(context).textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.w600,
                color: AppColors.white,
              ),
        ),
        backgroundColor: AppColors.primary,
        elevation: 0,
        actions: [
          // User profile icon
          PopupMenuButton(
            icon: Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: AppColors.white.withOpacity(0.2),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(
                currentUser?.isOwner ?? false
                    ? Icons.person_4
                    : Icons.person,
                color: AppColors.white,
                size: 20,
              ),
            ),
            itemBuilder: (context) => <PopupMenuEntry<String>>[
              PopupMenuItem(
                child: Row(
                  children: [
                    Icon(
                      currentUser?.isOwner ?? false
                          ? Icons.person_4
                          : Icons.person,
                      color: AppColors.primary,
                    ),
                    const SizedBox(width: 8),
                    Flexible(
                      child: Text(
                        currentUser?.name ?? 'User',
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
                enabled: false,
              ),
              PopupMenuItem(
                child: Row(
                  children: [
                    const Icon(Icons.badge, color: AppColors.primary),
                    const SizedBox(width: 8),
                    Text(
                      currentUser?.getRoleString() ?? 'User',
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
                enabled: false,
              ),
              const PopupMenuDivider(),
              PopupMenuItem(
                child: Row(
                  children: const [
                    Icon(Icons.person_outline, color: AppColors.primary),
                    SizedBox(width: 8),
                    Text('Account Settings'),
                  ],
                ),
                onTap: () {
                  // Navigate to account settings
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Account Settings - Coming Soon'),
                      backgroundColor: AppColors.info,
                    ),
                  );
                },
              ),
              PopupMenuItem(
                child: Row(
                  children: const [
                    Icon(Icons.logout, color: AppColors.error),
                    SizedBox(width: 8),
                    Text('Logout'),
                  ],
                ),
                onTap: () {
                  _showLogoutConfirmation(context, ref);
                },
              ),
            ],
          ),
        ],
      ),
      drawer: _buildDrawer(context, isOwner, currentUser),
      body: widget.child,
      bottomNavigationBar: _buildBottomNavBar(isOwner),
    );
  }

  /// Build navigation drawer
  Widget _buildDrawer(BuildContext context, bool isOwner, User? user) {
    return Drawer(
      child: ListView(
        padding: EdgeInsets.zero,
        children: [
          DrawerHeader(
            decoration: const BoxDecoration(
              color: AppColors.primary,
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: AppColors.white.withOpacity(0.2),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(
                    isOwner ? Icons.person_4 : Icons.person,
                    color: AppColors.white,
                    size: 32,
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  user?.name ?? 'User',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        color: AppColors.white,
                        fontWeight: FontWeight.w600,
                      ),
                ),
                const SizedBox(height: 4),
                Text(
                  user?.getRoleString() ?? 'User',
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        color: AppColors.white.withOpacity(0.8),
                      ),
                ),
              ],
            ),
          ),
          if (isOwner) ...[
            _DrawerItem(
              icon: Icons.dashboard,
              label: 'Dashboard',
              onTap: () {
                Navigator.pop(context);
                // Navigate to dashboard
              },
            ),
            _DrawerItem(
              icon: Icons.point_of_sale,
              label: 'Point of Sale',
              onTap: () {
                Navigator.pop(context);
                Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (context) => const POSScreen(),
                  ),
                );
              },
            ),
            _DrawerItem(
              icon: Icons.shopping_bag,
              label: 'Products',
              onTap: () {
                Navigator.pop(context);
                _showComingSoon(context);
              },
            ),
            _DrawerItem(
              icon: Icons.inventory_2,
              label: 'Inventory',
              onTap: () {
                Navigator.pop(context);
                _showComingSoon(context);
              },
            ),
            _DrawerItem(
              icon: Icons.people,
              label: 'Employees',
              onTap: () {
                Navigator.pop(context);
                _showComingSoon(context);
              },
            ),
            _DrawerItem(
              icon: Icons.assessment,
              label: 'Reports',
              onTap: () {
                Navigator.pop(context);
                _showComingSoon(context);
              },
            ),
            const Divider(),
            _DrawerItem(
              icon: Icons.settings,
              label: 'Settings',
              onTap: () {
                Navigator.pop(context);
                _showComingSoon(context);
              },
            ),
          ] else ...[
            _DrawerItem(
              icon: Icons.point_of_sale,
              label: 'POS',
              onTap: () {
                Navigator.pop(context);
                Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (context) => const POSScreen(),
                  ),
                );
              },
            ),
            _DrawerItem(
              icon: Icons.receipt,
              label: 'Sales History',
              onTap: () {
                Navigator.pop(context);
                Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (context) => const SalesHistoryScreen(),
                  ),
                );
              },
            ),
            _DrawerItem(
              icon: Icons.inventory_2,
              label: 'Inventory',
              onTap: () {
                Navigator.pop(context);
                _showComingSoon(context);
              },
            ),
          ],
          const Spacer(),
          const Divider(),
          _DrawerItem(
            icon: Icons.logout,
            label: 'Logout',
            iconColor: AppColors.error,
            onTap: () {
              Navigator.pop(context);
              _showLogoutConfirmation(context, ref);
            },
          ),
        ],
      ),
    );
  }

  /// Build bottom navigation bar
  Widget _buildBottomNavBar(bool isOwner) {
    final items = isOwner
        ? [
            const BottomNavigationBarItem(
              icon: Icon(Icons.dashboard),
              label: 'Dashboard',
            ),
            const BottomNavigationBarItem(
              icon: Icon(Icons.shopping_bag),
              label: 'Products',
            ),
            const BottomNavigationBarItem(
              icon: Icon(Icons.inventory_2),
              label: 'Inventory',
            ),
            const BottomNavigationBarItem(
              icon: Icon(Icons.shopping_cart),
              label: 'Purchases',
            ),
            const BottomNavigationBarItem(
              icon: Icon(Icons.category),
              label: 'Categories',
            ),
            const BottomNavigationBarItem(
              icon: Icon(Icons.warning_amber),
              label: 'Alerts',
            ),
            const BottomNavigationBarItem(
              icon: Icon(Icons.assessment),
              label: 'Reports',
            ),
          ]
        : [
            const BottomNavigationBarItem(
              icon: Icon(Icons.shopping_cart),
              label: 'POS',
            ),
            const BottomNavigationBarItem(
              icon: Icon(Icons.receipt),
              label: 'Sales',
            ),
            const BottomNavigationBarItem(
              icon: Icon(Icons.inventory_2),
              label: 'Stock',
            ),
          ];

    return BottomNavigationBar(
      items: items,
      currentIndex: _selectedIndex,
      type: BottomNavigationBarType.fixed,
      backgroundColor: AppColors.white,
      selectedItemColor: AppColors.primary,
      unselectedItemColor: AppColors.textSecondary,
      onTap: _onItemTapped,
      elevation: 8,
    );
  }

  void _showComingSoon(BuildContext context) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Feature coming soon'),
        backgroundColor: AppColors.info,
      ),
    );
  }

  void _showLogoutConfirmation(BuildContext context, WidgetRef ref) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Logout'),
        content: const Text('Are you sure you want to logout?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(context);
              final authNotifier = ref.read(authStateProvider.notifier);
              await authNotifier.logout();
              if (context.mounted) {
                Navigator.of(context).pop();
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.error,
            ),
            child: const Text('Logout'),
          ),
        ],
      ),
    );
  }
}

/// Drawer menu item
class _DrawerItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final Color iconColor;

  const _DrawerItem({
    Key? key,
    required this.icon,
    required this.label,
    required this.onTap,
    this.iconColor = AppColors.primary,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: Icon(icon, color: iconColor),
      title: Text(label),
      onTap: onTap,
      hoverColor: AppColors.gray100,
    );
  }
}
