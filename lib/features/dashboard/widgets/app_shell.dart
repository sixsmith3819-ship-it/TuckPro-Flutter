import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'dart:io';
import '../../../app/theme/colors.dart';
import '../../../features/authentication/providers/auth_provider.dart';
import '../../../features/authentication/models/user_model.dart';
import '../../products/screens/products_list_screen.dart';
import '../../products/screens/categories_list_screen.dart';
import '../../inventory/screens/inventory_screen.dart';
import '../../low_stock_monitoring/screens/low_stock_screen.dart';
import '../../sales/screens/pos_screen.dart';
import '../../sales/screens/sales_history_screen.dart';
import '../../reports/screens/reports_screen.dart';
import '../../settings/screens/profile_screen.dart';
import '../../settings/screens/settings_screen.dart';
import '../../../core/services/image_service.dart';
import '../../../app/providers/profile_picture_provider.dart';

/// App shell with modern navigation drawer and bottom nav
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
  bool _isDrawerOpen = false;

  @override
  void initState() {
    super.initState();
    _selectedIndex = widget.selectedIndex;
  }

  @override
  void didUpdateWidget(AppShell oldWidget) {
    super.didUpdateWidget(oldWidget);
    // Reset selectedIndex if it changes from outside
    if (oldWidget.selectedIndex != widget.selectedIndex) {
      _selectedIndex = widget.selectedIndex;
    }
  }

  void _onItemTapped(int index) {
    final currentUser = ref.watch(currentUserProvider);
    final isOwner = currentUser?.isOwner ?? false;
    
    // Validate index is within range
    final maxIndex = isOwner ? 5 : 2;
    if (index < 0 || index > maxIndex) {
      return;
    }
    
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
          Navigator.of(context).popUntil((route) => route.isFirst);
          break;
        case 1:
          Navigator.of(context).push(
            MaterialPageRoute(
              builder: (context) => const ProductsListScreen(),
            ),
          );
          break;
        case 2:
          Navigator.of(context).push(
            MaterialPageRoute(
              builder: (context) => const InventoryScreen(),
            ),
          );
          break;
        case 3:
          Navigator.of(context).push(
            MaterialPageRoute(
              builder: (context) => const CategoriesListScreen(),
            ),
          );
          break;
        case 4:
          Navigator.of(context).push(
            MaterialPageRoute(
              builder: (context) => const LowStockScreen(),
            ),
          );
          break;
        case 5:
          Navigator.of(context).push(
            MaterialPageRoute(
              builder: (context) => const ReportsScreen(),
            ),
          );
          break;
      }
    } else {
      // Employee navigation
      switch (index) {
        case 0:
          Navigator.of(context).push(
            MaterialPageRoute(
              builder: (context) => const POSScreen(),
            ),
          );
          break;
        case 1:
          Navigator.of(context).push(
            MaterialPageRoute(
              builder: (context) => const SalesHistoryScreen(),
            ),
          );
          break;
        case 2:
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
      appBar: _buildModernAppBar(context, currentUser, isOwner),
      drawer: _buildModernDrawer(context, isOwner, currentUser),
      body: widget.child,
      bottomNavigationBar: _buildModernBottomNavBar(isOwner),
    );
  }

  /// Build profile icon widget for app bar
  Widget _buildProfileIcon(User? currentUser) {
    if (currentUser?.hasProfilePicture ?? false) {
      return Container(
        padding: const EdgeInsets.all(2),
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(
            color: AppColors.white.withValues(alpha: 0.3),
            width: 2,
          ),
        ),
        child: ClipOval(
          child: currentUser!.profilePicturePath != null
              ? Image.file(
                  File(currentUser.profilePicturePath!),
                  width: 32,
                  height: 32,
                  fit: BoxFit.cover,
                  errorBuilder: (context, error, stackTrace) {
                    return _buildDefaultProfileIcon(currentUser);
                  },
                )
              : _buildDefaultProfileIcon(currentUser),
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: AppColors.white.withValues(alpha: 0.2),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Icon(
        currentUser?.isOwner ?? false
            ? Icons.person_4_rounded
            : Icons.person_rounded,
        color: AppColors.white,
        size: 20,
      ),
    );
  }

  Widget _buildDefaultProfileIcon(User user) {
    return Container(
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            AppColors.primary,
            AppColors.success,
          ],
        ),
      ),
      child: Center(
        child: Text(
          user.name[0].toUpperCase(),
          style: const TextStyle(
            color: AppColors.white,
            fontWeight: FontWeight.w700,
            fontSize: 14,
          ),
        ),
      ),
    );
  }

  /// Build modern app bar
  PreferredSizeWidget _buildModernAppBar(
    BuildContext context,
    User? currentUser,
    bool isOwner,
  ) {
    return AppBar(
      title: Text(
        isOwner ? 'TuckPro Owner' : 'TuckPro POS',
        style: Theme.of(context).textTheme.titleLarge?.copyWith(
              fontWeight: FontWeight.w900,
              color: AppColors.white,
              letterSpacing: -0.3,
            ),
      ),
      backgroundColor: AppColors.primary,
      elevation: 0,
      leading: Builder(
        builder: (context) => Container(
          margin: const EdgeInsets.all(8),
          child: Material(
            color: AppColors.white.withValues(alpha: 0.2),
            borderRadius: BorderRadius.circular(10),
            child: InkWell(
              onTap: () => Scaffold.of(context).openDrawer(),
              borderRadius: BorderRadius.circular(10),
              child: const Icon(
                Icons.menu_rounded,
                color: AppColors.white,
                size: 24,
              ),
            ),
          ),
        ),
      ),
      actions: [
        Container(
          margin: const EdgeInsets.all(8),
          child: PopupMenuButton(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
            icon: _buildProfileIcon(currentUser),
            itemBuilder: (context) => <PopupMenuEntry<String>>[
              PopupMenuItem(
                enabled: false,
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: AppColors.primary.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Icon(
                          currentUser?.isOwner ?? false
                              ? Icons.person_4_rounded
                              : Icons.person_rounded,
                          color: AppColors.primary,
                          size: 20,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Flexible(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              currentUser?.name ?? 'User',
                              style: Theme.of(context)
                                  .textTheme
                                  .labelMedium
                                  ?.copyWith(
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.textPrimary,
                                  ),
                              overflow: TextOverflow.ellipsis,
                            ),
                            const SizedBox(height: 2),
                            Text(
                              currentUser?.getRoleString() ?? 'User',
                              style: Theme.of(context)
                                  .textTheme
                                  .labelSmall
                                  ?.copyWith(
                                    color: AppColors.textSecondary,
                                  ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const PopupMenuDivider(),
              PopupMenuItem(
                child: Row(
                  children: const [
                    Icon(Icons.person_outline, color: AppColors.primary),
                    SizedBox(width: 10),
                    Text('Profile'),
                  ],
                ),
                onTap: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (context) => const ProfileScreen(),
                    ),
                  );
                },
              ),
              PopupMenuItem(
                child: Row(
                  children: const [
                    Icon(Icons.settings_rounded, color: AppColors.primary),
                    SizedBox(width: 10),
                    Text('Settings'),
                  ],
                ),
                onTap: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (context) => const SettingsScreen(),
                    ),
                  );
                },
              ),
              const PopupMenuDivider(),
              PopupMenuItem(
                child: Row(
                  children: const [
                    Icon(Icons.logout_rounded, color: AppColors.error),
                    SizedBox(width: 10),
                    Text('Logout'),
                  ],
                ),
                onTap: () {
                  _showLogoutConfirmation(context, ref);
                },
              ),
            ],
          ),
        ),
      ],
    );
  }

  /// Build modern navigation drawer
  Widget _buildModernDrawer(BuildContext context, bool isOwner, User? user) {
    return Drawer(
      child: Container(
        color: AppColors.background,
        child: ListView(
          padding: EdgeInsets.zero,
          children: [
            // Enhanced modern drawer header
            Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    AppColors.primary,
                    AppColors.primary.withValues(alpha: 0.8),
                  ],
                ),
              ),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(24, 32, 24, 32),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Profile avatar with enhanced styling
                    Container(
                      width: 80,
                      height: 80,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [
                            AppColors.white.withValues(alpha: 0.3),
                            AppColors.white.withValues(alpha: 0.1),
                          ],
                        ),
                        border: Border.all(
                          color: AppColors.white.withValues(alpha: 0.4),
                          width: 2,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.2),
                            blurRadius: 20,
                            offset: const Offset(0, 8),
                          ),
                        ],
                      ),
                      child: Center(
                        child: Container(
                          width: 60,
                          height: 60,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: AppColors.white.withValues(alpha: 0.15),
                          ),
                          child: Icon(
                            isOwner ? Icons.person_4_rounded : Icons.person_rounded,
                            color: AppColors.white,
                            size: 40,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),
                    
                    // User name with better styling
                    Text(
                      user?.name ?? 'User',
                      style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                            color: AppColors.white,
                            fontWeight: FontWeight.w900,
                            letterSpacing: -0.3,
                          ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 8),
                    
                    // Role badge with improved design
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.white.withValues(alpha: 0.2),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: AppColors.white.withValues(alpha: 0.3),
                          width: 1.5,
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            isOwner 
                              ? Icons.admin_panel_settings_rounded 
                              : Icons.verified_user_rounded,
                            color: AppColors.white,
                            size: 14,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            user?.getRoleString() ?? 'User',
                            style: Theme.of(context).textTheme.labelSmall?.copyWith(
                                  color: AppColors.white,
                                  fontWeight: FontWeight.w700,
                                  letterSpacing: 0.5,
                                ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                    
                    // Status indicator
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFF4CAF50).withValues(alpha: 0.2),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: const Color(0xFF4CAF50).withValues(alpha: 0.4),
                          width: 1,
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            width: 8,
                            height: 8,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: const Color(0xFF4CAF50),
                              boxShadow: [
                                BoxShadow(
                                  color: const Color(0xFF4CAF50).withValues(alpha: 0.5),
                                  blurRadius: 6,
                                )
                              ],
                            ),
                          ),
                          const SizedBox(width: 6),
                          Text(
                            'Active',
                            style: Theme.of(context).textTheme.labelSmall?.copyWith(
                                  color: AppColors.white,
                                  fontWeight: FontWeight.w600,
                                ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 8),
            if (isOwner) ...[
              _buildModernDrawerItem(
                context,
                Icons.dashboard_rounded,
                'Dashboard',
                0,
                isActive: _selectedIndex == 0,
              ),
              _buildModernDrawerItem(
                context,
                Icons.shopping_bag_rounded,
                'Products',
                1,
              ),
              _buildModernDrawerItem(
                context,
                Icons.inventory_2_rounded,
                'Inventory',
                2,
              ),
              _buildModernDrawerItem(
                context,
                Icons.category_rounded,
                'Categories',
                3,
              ),
              _buildModernDrawerItem(
                context,
                Icons.warning_amber_rounded,
                'Low Stock',
                4,
              ),
              _buildModernDrawerItem(
                context,
                Icons.assessment_rounded,
                'Reports',
                5,
              ),
            ] else ...[
              _buildModernDrawerItem(
                context,
                Icons.point_of_sale_rounded,
                'Point of Sale',
                0,
                isActive: _selectedIndex == 0,
              ),
              _buildModernDrawerItem(
                context,
                Icons.receipt_long_rounded,
                'Sales History',
                1,
              ),
              _buildModernDrawerItem(
                context,
                Icons.inventory_2_rounded,
                'Stock Check',
                2,
              ),
            ],
            const Spacer(),
            const Divider(indent: 16, endIndent: 16),
            _buildModernDrawerItem(
              context,
              Icons.logout_rounded,
              'Logout',
              -1,
              isLogout: true,
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }

  Widget _buildModernDrawerItem(
    BuildContext context,
    IconData icon,
    String label,
    int index, {
    bool isActive = false,
    bool isLogout = false,
  }) {
    final color = isLogout ? AppColors.error : AppColors.primary;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: () {
            Navigator.pop(context);
            if (isLogout) {
              _showLogoutConfirmation(context, ref);
            } else {
              _onItemTapped(index);
            }
          },
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              color: isActive
                  ? color.withValues(alpha: 0.15)
                  : Colors.transparent,
              borderRadius: BorderRadius.circular(12),
              border: isActive
                  ? Border.all(
                      color: color.withValues(alpha: 0.3),
                      width: 1.5,
                    )
                  : null,
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: isActive ? 0.2 : 0.1),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(
                    icon,
                    color: color,
                    size: 20,
                  ),
                ),
                const SizedBox(width: 12),
                Text(
                  label,
                  style: Theme.of(context).textTheme.labelLarge?.copyWith(
                        color: isActive ? color : AppColors.textPrimary,
                        fontWeight:
                            isActive ? FontWeight.w900 : FontWeight.w600,
                      ),
                ),
                if (isActive) ...[
                  const Spacer(),
                  Container(
                    width: 4,
                    height: 24,
                    decoration: BoxDecoration(
                      color: color,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// Build modern bottom navigation bar
  Widget _buildModernBottomNavBar(bool isOwner) {
    final items = isOwner
        ? [
            const BottomNavigationBarItem(
              icon: Icon(Icons.dashboard_rounded),
              label: 'Dashboard',
            ),
            const BottomNavigationBarItem(
              icon: Icon(Icons.shopping_bag_rounded),
              label: 'Products',
            ),
            const BottomNavigationBarItem(
              icon: Icon(Icons.inventory_2_rounded),
              label: 'Inventory',
            ),
            const BottomNavigationBarItem(
              icon: Icon(Icons.category_rounded),
              label: 'Categories',
            ),
            const BottomNavigationBarItem(
              icon: Icon(Icons.warning_amber_rounded),
              label: 'Alerts',
            ),
            const BottomNavigationBarItem(
              icon: Icon(Icons.assessment_rounded),
              label: 'Reports',
            ),
          ]
        : [
            const BottomNavigationBarItem(
              icon: Icon(Icons.shopping_cart_rounded),
              label: 'POS',
            ),
            const BottomNavigationBarItem(
              icon: Icon(Icons.receipt_rounded),
              label: 'Sales',
            ),
            const BottomNavigationBarItem(
              icon: Icon(Icons.inventory_2_rounded),
              label: 'Stock',
            ),
          ];

    // Ensure currentIndex is within valid range
    int currentIndex = _selectedIndex;
    if (currentIndex < 0 || currentIndex >= items.length) {
      currentIndex = 0;
    }

    return Container(
      decoration: BoxDecoration(
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.12),
            blurRadius: 20,
            offset: const Offset(0, -6),
          ),
        ],
      ),
      child: Theme(
        data: Theme.of(context).copyWith(
          splashColor: AppColors.primary.withValues(alpha: 0.1),
          highlightColor: AppColors.primary.withValues(alpha: 0.08),
        ),
        child: BottomNavigationBar(
          items: items,
          currentIndex: currentIndex,
          type: BottomNavigationBarType.fixed,
          backgroundColor: AppColors.white,
          selectedItemColor: AppColors.primary,
          selectedIconTheme: IconThemeData(
            color: AppColors.primary,
            size: 28,
          ),
          unselectedItemColor: AppColors.textSecondary.withValues(alpha: 0.6),
          unselectedIconTheme: IconThemeData(
            color: AppColors.textSecondary.withValues(alpha: 0.6),
            size: 24,
          ),
          selectedFontSize: 13,
          unselectedFontSize: 11,
          onTap: _onItemTapped,
          elevation: 0,
          mouseCursor: SystemMouseCursors.click,
          enableFeedback: true,
        ),
      ),
    );
  }

  void _showComingSoon(BuildContext context) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: const Text('Feature coming soon'),
        backgroundColor: AppColors.info,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }

  void _showLogoutConfirmation(BuildContext context, WidgetRef ref) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Logout'),
        content: const Text('Are you sure you want to logout?'),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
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
                Navigator.of(context).pushReplacementNamed('/login');
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.error,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            child: const Text('Logout'),
          ),
        ],
      ),
    );
  }
}
