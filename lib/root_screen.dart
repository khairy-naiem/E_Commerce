import 'package:ecommerce/cubits/cart_cubit.dart';
import 'package:ecommerce/cubits/settings_cubit.dart';
import 'package:ecommerce/cubits/wishlist_cubit.dart';
import 'package:ecommerce/cubits/auth_cubit.dart';
import 'package:ecommerce/pages/cart_page.dart';
import 'package:ecommerce/pages/home_page.dart';
import 'package:ecommerce/pages/login_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class RootScreen extends StatefulWidget {
  const RootScreen({super.key});

  @override
  State<RootScreen> createState() => _RootScreenState();
}

class _RootScreenState extends State<RootScreen> {
  int selectedIndex = 0;

  @override
  Widget build(BuildContext context) {
    // Listen to auth state changes and reload cart/wishlist when user logs in
    return BlocListener<AuthCubit, AuthState>(
      listener: (context, authState) {
        // When user logs in, reload cart and wishlist from Firestore
        if (authState.isAuthenticated && authState.user != null) {
          context.read<CartCubit>().reloadCart();
          context.read<WishlistCubit>().reloadWishlist();
        }
      },
      child: _buildContent(),
    );
  }

  Widget _buildContent() {
    final pages = [
      const HomePage(),
      const CartPage(),
      // Wishlist Page
      BlocBuilder<WishlistCubit, WishlistState>(
        builder: (context, state) {
          return Scaffold(
            appBar: AppBar(
              title: const Text("Wishlist"),
              actions: [
                if (!state.isEmpty)
                  IconButton(
                    onPressed: () {
                      context.read<WishlistCubit>().clear();
                    },
                    icon: const Icon(Icons.delete),
                  ),
              ],
            ),
            body: state.isEmpty
                ? const Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.favorite_border, size: 80, color: Colors.grey),
                  SizedBox(height: 20),
                  Text(
                    "Wishlist is empty",
                    style: TextStyle(fontSize: 18, color: Colors.grey),
                  ),
                ],
              ),
            )
                : ListView.builder(
              padding: const EdgeInsets.all(20),
              itemCount: state.products.length,
              itemBuilder: (context, index) {
                final product = state.products[index];
                return Card(
                  margin: const EdgeInsets.symmetric(vertical: 8),
                  child: ListTile(
                    leading: Image.network(
                      product.thumbnail,
                      width: 50,
                      height: 50,
                      fit: BoxFit.cover,
                    ),
                    title: Text(product.title),
                    subtitle: Text("\$${product.price.toStringAsFixed(2)}"),
                    trailing: IconButton(
                      icon: const Icon(Icons.delete, color: Colors.red),
                      onPressed: () {
                        context.read<WishlistCubit>().remove(product.id);
                      },
                    ),
                  ),
                );
              },
            ),
          );
        },
      ),
      // Profile Page with Dark Mode Toggle
      BlocBuilder<AuthCubit, AuthState>(
        builder: (context, authState) {
          return BlocBuilder<SettingsCubit, SettingsState>(
            builder: (context, settingsState) {
              final isDark = settingsState.themeMode == ThemeMode.dark;
              final userData = authState.userData;
              final firstName = userData?['firstName'] ?? '';
              final lastName = userData?['lastName'] ?? '';
              final email = userData?['email'] ?? authState.user?.email ?? '';
              final username = userData?['username'] ?? '';
              final fullName = '$firstName $lastName'.trim();
              final displayName = fullName.isNotEmpty ? fullName : username.isNotEmpty ? username : 'User';

              return Scaffold(
                appBar: AppBar(
                  title: const Text("Profile"),
                ),
                body: SingleChildScrollView(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // User Info Section
                      Center(
                        child: Column(
                          children: [
                            CircleAvatar(
                              radius: 50,
                              backgroundColor: Theme.of(context).colorScheme.primary,
                              child: Text(
                                displayName.isNotEmpty ? displayName[0].toUpperCase() : 'U',
                                style: const TextStyle(
                                  fontSize: 40,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                            const SizedBox(height: 20),
                            Text(
                              displayName,
                              style: const TextStyle(
                                fontSize: 24,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 5),
                            Text(
                              email,
                              style: TextStyle(
                                fontSize: 16,
                                color: Colors.grey[600],
                              ),
                            ),
                            if (authState.isOnline)
                              Container(
                                margin: const EdgeInsets.only(top: 8),
                                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                                decoration: BoxDecoration(
                                  color: Colors.green,
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: const Text(
                                  'Online',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 12,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              )
                            else
                              Container(
                                margin: const EdgeInsets.only(top: 8),
                                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                                decoration: BoxDecoration(
                                  color: Colors.orange,
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: const Text(
                                  'Offline',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 12,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 40),
                      const Divider(),
                      const SizedBox(height: 20),
                      // User Details
                      if (username.isNotEmpty)
                        ListTile(
                          leading: const Icon(Icons.person, color: Colors.blue),
                          title: const Text("Username"),
                          subtitle: Text(username),
                        ),
                      if (firstName.isNotEmpty || lastName.isNotEmpty)
                        ListTile(
                          leading: const Icon(Icons.badge, color: Colors.blue),
                          title: const Text("Full Name"),
                          subtitle: Text(fullName),
                        ),
                      ListTile(
                        leading: const Icon(Icons.email, color: Colors.blue),
                        title: const Text("Email"),
                        subtitle: Text(email),
                      ),
                      const SizedBox(height: 20),
                      const Divider(),
                      const SizedBox(height: 20),
                      // Dark Mode Toggle
                      ListTile(
                        leading: Icon(
                          isDark ? Icons.dark_mode : Icons.light_mode,
                          color: isDark ? Colors.yellow : Colors.orange,
                        ),
                        title: const Text("Dark Mode"),
                        trailing: Switch(
                          value: isDark,
                          onChanged: (_) {
                            context.read<SettingsCubit>().toggleTheme();
                          },
                        ),
                      ),
                      const SizedBox(height: 10),
                      // Language
                      ListTile(
                        leading: const Icon(Icons.language, color: Colors.blue),
                        title: const Text("Language"),
                        trailing: Text(
                          settingsState.locale.languageCode == 'ar' ? 'العربية' : 'English',
                          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                        ),
                        onTap: () {
                          final currentLang = settingsState.locale.languageCode;
                          final newLang = currentLang == 'ar' ? 'en' : 'ar';
                          context.read<SettingsCubit>().setLanguage(newLang);
                        },
                      ),
                      const SizedBox(height: 20),
                      const Divider(),
                      const SizedBox(height: 20),
                      ListTile(
                        leading: const Icon(Icons.info_outline, color: Colors.green),
                        title: const Text("About App"),
                        trailing: const Icon(Icons.arrow_forward_ios, size: 16),
                        onTap: () {},
                      ),
                      const SizedBox(height: 30),
                      FilledButton.icon(
                        style: FilledButton.styleFrom(
                          backgroundColor: Colors.redAccent,
                          minimumSize: const Size.fromHeight(50),
                        ),
                        icon: const Icon(Icons.logout),
                        label: const Text("Logout"),
                        onPressed: () async {
                          // Clear cart and wishlist when logging out
                          context.read<CartCubit>().clearLocalCart();
                          context.read<WishlistCubit>().clearLocalWishlist();
                          await context.read<AuthCubit>().logout();
                          if (!context.mounted) return;
                          Navigator.pushAndRemoveUntil(
                            context,
                            MaterialPageRoute(builder: (_) => const LoginScreen()),
                            (route) => false,
                          );
                        },
                      ),
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
    ];

    return Scaffold(
      body: pages[selectedIndex],
      bottomNavigationBar: BlocBuilder<CartCubit, CartState>(
        builder: (context, cartState) {
          return BlocBuilder<WishlistCubit, WishlistState>(
            builder: (context, wishlistState) {
              return NavigationBar(
                selectedIndex: selectedIndex,
                onDestinationSelected: (index) {
                  setState(() {
                    selectedIndex = index;
                  });
                },
                destinations: [
                  const NavigationDestination(
                    icon: Icon(Icons.home_outlined),
                    label: "Home",
                  ),
                  NavigationDestination(
                    icon: Stack(
                      children: [
                        const Icon(Icons.shopping_cart_outlined),
                        if (!cartState.isEmpty)
                          Positioned(
                            right: 0,
                            top: 0,
                            child: CircleAvatar(
                              radius: 8,
                              backgroundColor: Colors.red,
                              child: Text(
                                cartState.totalProducts.toString(),
                                style: const TextStyle(
                                  fontSize: 10,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                    label: "Cart",
                  ),
                  NavigationDestination(
                    icon: Stack(
                      children: [
                        const Icon(Icons.favorite_outline),
                        if (!wishlistState.isEmpty)
                          Positioned(
                            right: 0,
                            top: 0,
                            child: CircleAvatar(
                              radius: 8,
                              backgroundColor: Colors.pink,
                              child: Text(
                                wishlistState.products.length.toString(),
                                style: const TextStyle(
                                  fontSize: 10,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                    label: "Wishlist",
                  ),
                  const NavigationDestination(
                    icon: Icon(Icons.person_outline),
                    label: "Profile",
                  ),
                ],
              );
            },
          );
        },
      ),
    );
  }
}