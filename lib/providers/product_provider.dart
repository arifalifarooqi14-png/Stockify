import 'package:flutter/material.dart';
import '../database/db_helper.dart';
import '../models/product.dart';

/// State management provider for handling Product data.
///
/// This provider handles loading products from the database, filtering them
/// by search queries or categories, and notifying the UI of any state changes.
class ProductProvider with ChangeNotifier {
  /// Internal list of all products fetched from the database.
  List<Product> _products = [];
  
  /// Loading state indicator. True when a database fetch is active.
  bool _isLoading = false;
  
  /// Current search string to filter products by name or barcode.
  String _searchQuery = '';
  
  /// Current selected category to filter products. 'All' shows everything.
  String _selectedCategory = 'All';

  /// Returns a dynamically filtered list of products.
  /// 
  /// The list is filtered first by checking if the name or barcode contains
  /// the search query, and then filtered by the selected category.
  List<Product> get products {
    return _products.where((product) {
      final matchesSearch = product.name.toLowerCase().contains(_searchQuery.toLowerCase()) ||
          product.barcode.contains(_searchQuery);
      final matchesCategory = _selectedCategory == 'All' || product.category == _selectedCategory;
      return matchesSearch && matchesCategory;
    }).toList();
  }

  /// Returns the raw, unfiltered list of all products.
  List<Product> get rawProductsList => _products;

  /// Exposes the current loading state.
  bool get isLoading => _isLoading;
  
  /// Exposes the current search query.
  String get searchQuery => _searchQuery;
  
  /// Exposes the currently active category filter.
  String get selectedCategory => _selectedCategory;

  /// Dynamically generates a list of unique categories from the current product list.
  /// 
  /// Returns a sorted list with 'All' added at the beginning. Used to populate category dropdowns/chips.
  List<String> get categories {
    final list = _products.map((p) => p.category).toSet().toList();
    list.sort();
    return ['All', ...list];
  }

  /// Filters and returns products whose stock quantity has fallen to or below 10.
  /// 
  /// Used primarily on the Dashboard to alert the user of low stock.
  List<Product> get lowStockProducts {
    return _products.where((p) => p.quantity <= 10).toList();
  }

  /// Fetches the latest product data from the SQLite database.
  Future<void> fetchProducts() async {
    _isLoading = true;
    notifyListeners();
    try {
      _products = await DatabaseHelper.instance.queryAllProducts();
    } catch (e) {
      debugPrint("Error fetching products: $e");
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Updates the search string and triggers a UI rebuild to show filtered results.
  void setSearchQuery(String query) {
    _searchQuery = query;
    notifyListeners();
  }

  /// Updates the active category and triggers a UI rebuild to show filtered results.
  void setCategory(String category) {
    _selectedCategory = category;
    notifyListeners();
  }

  /// Adds a new product to the database and refreshes the local list.
  Future<bool> addProduct(Product product) async {
    try {
      await DatabaseHelper.instance.insertProduct(product);
      await fetchProducts();
      return true;
    } catch (e) {
      debugPrint("Error adding product: $e");
      return false;
    }
  }

  /// Updates an existing product in the database and refreshes the local list.
  Future<bool> editProduct(Product product) async {
    try {
      await DatabaseHelper.instance.updateProduct(product);
      await fetchProducts();
      return true;
    } catch (e) {
      debugPrint("Error editing product: $e");
      return false;
    }
  }

  /// Deletes a product from the database by its ID and refreshes the local list.
  Future<bool> removeProduct(int id) async {
    try {
      await DatabaseHelper.instance.deleteProduct(id);
      await fetchProducts();
      return true;
    } catch (e) {
      debugPrint("Error deleting product: $e");
      return false;
    }
  }

  /// Helper method to safely find a product by its ID in the local list.
  /// Returns null if not found instead of throwing a StateError.
  Product? findProductById(int id) {
    try {
      return _products.firstWhere((p) => p.id == id);
    } catch (_) {
      return null;
    }
  }

  // ================= SELL PRODUCT =================

  /// Sells a product, deducting its quantity and updating the database.
  Future<bool> sellProduct(int productId, int quantityToSell) async {
    final productIndex = _products.indexWhere((p) => p.id == productId);
    if (productIndex == -1) return false;

    final product = _products[productIndex];

    if (quantityToSell <= 0 || quantityToSell > product.quantity) {
      return false; // Invalid quantity
    }

    // Calculate new quantity
    final newQuantity = product.quantity - quantityToSell;

    // Create updated product
    final updatedProduct = Product(
      id: product.id,
      name: product.name,
      barcode: product.barcode,
      category: product.category,
      purchasePrice: product.purchasePrice,
      salePrice: product.salePrice,
      quantity: newQuantity,
      rackLocation: product.rackLocation,
      description: product.description,
    );

    // Save to DB
    final dbHelper = DatabaseHelper.instance;
    await dbHelper.updateProduct(updatedProduct);

    // Update state
    await fetchProducts();
    
    return true;
  }
}
