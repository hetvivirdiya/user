import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/cart_item_model.dart';
import '../models/product_model.dart';
import '../models/user_model.dart';
import '../services/api_service.dart';
import '../theme/app_theme.dart';
import '../widgets/product_card.dart';
import 'bill_screen.dart';
import 'login_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  UserModel _currentUser = UserModel(
    name: 'Customer',
    email: '',
    password: '',
    mobileno: '',
  );

  List<ProductModel> _allProducts = [];
  List<ProductModel> _filteredProducts = [];
  final List<CartItem> _cartItems = [];

  bool _isLoading = true;
  String? _errorMessage;

  final TextEditingController _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _loadUserProfile();
    _fetchProducts();

    _searchController.addListener(_onSearchChanged);
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadUserProfile() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      _currentUser = UserModel(
        name: prefs.getString('user_name') ?? 'Valued Customer',
        email: prefs.getString('user_email') ?? '',
        password: prefs.getString('user_password') ?? '',
        mobileno: prefs.getString('user_mobile') ?? '',
      );
    });
  }

  /// Save reduced stock count permanently in local storage
  Future<void> _saveProductStock(String productId, int newQuantity) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt('stock_$productId', newQuantity);
  }

  /// Fetch products from live API and apply permanently saved stock overrides
  Future<void> _fetchProducts() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final products = await ApiService.fetchProducts();
      final prefs = await SharedPreferences.getInstance();

      // Apply locally persisted reduced stock for each product if available
      for (var product in products) {
        final savedStock = prefs.getInt('stock_${product.id}');
        if (savedStock != null) {
          product.quantity = savedStock;
        }
      }

      setState(() {
        _allProducts = products;
        _filteredProducts = products;
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _isLoading = false;
        _errorMessage = 'Failed to load products: ${e.toString()}';
      });
    }
  }

  void _onSearchChanged() {
    final query = _searchController.text.toLowerCase().trim();
    setState(() {
      if (query.isEmpty) {
        _filteredProducts = List.from(_allProducts);
      } else {
        _filteredProducts = _allProducts.where((product) {
          return product.pname.toLowerCase().contains(query);
        }).toList();
      }
    });
  }

  void _updateProductQuantity(ProductModel product, int newQuantity) {
    setState(() {
      product.selectedQuantity = newQuantity;

      // Update existing item in cart if present
      final cartIndex =
          _cartItems.indexWhere((item) => item.product.id == product.id);
      if (cartIndex != -1) {
        _cartItems[cartIndex].quantity = newQuantity;
      }
    });
  }

  void _toggleAddToCart(ProductModel product) {
    setState(() {
      final cartIndex =
          _cartItems.indexWhere((item) => item.product.id == product.id);
      if (cartIndex != -1) {
        _cartItems.removeAt(cartIndex);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('${product.pname} removed from cart'),
            duration: const Duration(seconds: 1),
          ),
        );
      } else {
        _cartItems.add(CartItem(
          product: product,
          quantity: product.selectedQuantity,
        ));
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('${product.pname} added to cart (Qty: ${product.selectedQuantity})'),
            backgroundColor: AppTheme.success,
            duration: const Duration(seconds: 1),
          ),
        );
      }
    });
  }

  void _generateSingleProductBill(ProductModel product) {
    final item = CartItem(
      product: product,
      quantity: product.selectedQuantity,
    );

    // Calculate new remaining stock
    final int newStock =
        (product.quantity - product.selectedQuantity).clamp(0, product.quantity);

    setState(() {
      product.quantity = newStock;
      product.selectedQuantity = 1;
    });

    // Save stock locally
    _saveProductStock(product.id, newStock);

    // Update stock permanently on live backend API server (update.php)
    ApiService.updateProductQuantity(
      id: product.id,
      newQuantity: newStock,
      pname: product.pname,
      dprice: product.dprice,
      fprice: product.fprice,
    );

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => BillScreen(
          user: _currentUser,
          items: [item],
        ),
      ),
    );
  }

  void _generateCartBill() {
    if (_cartItems.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Your cart is empty. Select products to generate bill.'),
          backgroundColor: AppTheme.danger,
        ),
      );
      return;
    }

    final itemsToBill = List<CartItem>.from(_cartItems);

    // Update stock permanently for all cart items locally & on backend server
    setState(() {
      for (var item in itemsToBill) {
        final int newStock =
            (item.product.quantity - item.quantity).clamp(0, item.product.quantity);
        item.product.quantity = newStock;
        item.product.selectedQuantity = 1;

        _saveProductStock(item.product.id, newStock);

        // Update live API server
        ApiService.updateProductQuantity(
          id: item.product.id,
          newQuantity: newStock,
          pname: item.product.pname,
          dprice: item.product.dprice,
          fprice: item.product.fprice,
        );
      }
      _cartItems.clear();
    });

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => BillScreen(
          user: _currentUser,
          items: itemsToBill,
        ),
      ),
    );
  }

  Future<void> _logout() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.clear();

    if (!mounted) return;
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (context) => const LoginScreen()),
    );
  }

  double get cartTotalFinal =>
      _cartItems.fold(0, (sum, item) => sum + item.totalFinalPrice);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Row(
          children: [
            Icon(Icons.inventory_2_rounded, size: 24),
            SizedBox(width: 8),
            Text(' Inventoryhub '),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh_rounded),
            tooltip: 'Refresh Products',
            onPressed: _fetchProducts,
          ),
          PopupMenuButton<String>(
            icon: const Icon(Icons.account_circle),
            onSelected: (value) {
              if (value == 'logout') _logout();
            },
            itemBuilder: (context) => [
              PopupMenuItem(
                enabled: false,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _currentUser.name,
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        color: AppTheme.textPrimary,
                      ),
                    ),
                    if (_currentUser.email.isNotEmpty)
                      Text(
                        _currentUser.email,
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppTheme.textSecondary,
                        ),
                      ),
                    const Divider(),
                  ],
                ),
              ),
              const PopupMenuItem(
                value: 'logout',
                child: Row(
                  children: [
                    Icon(Icons.logout, color: AppTheme.danger, size: 20),
                    SizedBox(width: 8),
                    Text('Logout', style: TextStyle(color: AppTheme.danger)),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
      body: Column(
        children: [
          // Header Welcome & Search Bar
          Container(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 20),
            decoration: const BoxDecoration(
              color: AppTheme.primary,
              borderRadius: BorderRadius.only(
                bottomLeft: Radius.circular(24),
                bottomRight: Radius.circular(24),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      'Hello, ${_currentUser.name} 👋',
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                const Text(
                  'Select products and set quantity to generate bill & PDF',
                  style: TextStyle(
                    fontSize: 13,
                    color: Colors.white70,
                  ),
                ),
                const SizedBox(height: 14),

                // Search Bar Input
                TextField(
                  controller: _searchController,
                  style: const TextStyle(fontSize: 14),
                  decoration: InputDecoration(
                    hintText: 'Search products by name...',
                    prefixIcon: const Icon(Icons.search, color: AppTheme.primary),
                    suffixIcon: _searchController.text.isNotEmpty
                        ? IconButton(
                            icon: const Icon(Icons.clear, size: 18),
                            onPressed: () {
                              _searchController.clear();
                            },
                          )
                        : null,
                    fillColor: Colors.white,
                    filled: true,
                    contentPadding: const EdgeInsets.symmetric(vertical: 12),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: BorderSide.none,
                    ),
                  ),
                ),
              ],
            ),
          ),

          // Product List Body
          Expanded(
            child: RefreshIndicator(
              onRefresh: _fetchProducts,
              child: _isLoading
                  ? const Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          CircularProgressIndicator(),
                          SizedBox(height: 16),
                          Text('Fetching live products from server...'),
                        ],
                      ),
                    )
                  : _errorMessage != null
                      ? Center(
                          child: Padding(
                            padding: const EdgeInsets.all(24),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              crossAxisAlignment: CrossAxisAlignment.center,
                              children: [
                                const Icon(
                                  Icons.cloud_off_rounded,
                                  size: 64,
                                  color: AppTheme.danger,
                                ),
                                const SizedBox(height: 16),
                                Text(
                                  _errorMessage!,
                                  textAlign: TextAlign.center,
                                  style: const TextStyle(
                                      fontSize: 15, color: AppTheme.textSecondary),
                                ),
                                const SizedBox(height: 20),
                                ElevatedButton.icon(
                                  onPressed: _fetchProducts,
                                  icon: const Icon(Icons.refresh),
                                  label: const Text('Try Again'),
                                ),
                              ],
                            ),
                          ),
                        )
                      : _filteredProducts.isEmpty
                          ? const Center(
                              child: Text(
                                'No products found',
                                style: TextStyle(
                                  fontSize: 16,
                                  color: AppTheme.textSecondary,
                                ),
                              ),
                            )
                          : ListView.builder(
                              padding: const EdgeInsets.all(16),
                              itemCount: _filteredProducts.length,
                              itemBuilder: (context, index) {
                                final product = _filteredProducts[index];
                                final isItemInCart = _cartItems
                                    .any((item) => item.product.id == product.id);

                                return Stack(
                                  children: [
                                    ProductCard(
                                      product: product,
                                      selectedQuantity: product.selectedQuantity,
                                      onQuantityChanged: (newQty) {
                                        _updateProductQuantity(product, newQty);
                                      },
                                      onTap: () {
                                        _generateSingleProductBill(product);
                                      },
                                      onQuickBill: () {
                                        _generateSingleProductBill(product);
                                      },
                                    ),
                                    Positioned(
                                      top: 8,
                                      right: 8,
                                      child: IconButton(
                                        icon: Icon(
                                          isItemInCart
                                              ? Icons.shopping_cart
                                              : Icons.add_shopping_cart,
                                          color: isItemInCart
                                              ? AppTheme.accent
                                              : AppTheme.primaryLight,
                                        ),
                                        onPressed: () => _toggleAddToCart(product),
                                      ),
                                    ),
                                  ],
                                );
                              },
                            ),
            ),
          ),
        ],
      ),

      // Bottom Cart Checkout Bar
      bottomNavigationBar: _cartItems.isNotEmpty
          ? Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.1),
                    blurRadius: 10,
                    offset: const Offset(0, -4),
                  ),
                ],
                borderRadius: const BorderRadius.only(
                  topLeft: Radius.circular(20),
                  topRight: Radius.circular(20),
                ),
              ),
              child: SafeArea(
                child: Row(
                  children: [
                    Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${_cartItems.length} Product(s) Selected',
                          style: const TextStyle(
                            fontSize: 13,
                            color: AppTheme.textSecondary,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        Text(
                          'Total: ₹${cartTotalFinal.toStringAsFixed(2)}',
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: AppTheme.primary,
                          ),
                        ),
                      ],
                    ),
                    const Spacer(),
                    ElevatedButton.icon(
                      onPressed: _generateCartBill,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppTheme.primary,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(
                            horizontal: 20, vertical: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      icon: const Icon(Icons.picture_as_pdf, size: 20),
                      label: const Text(
                        'Generate Bill PDF',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            )
          : null,
    );
  }
}
