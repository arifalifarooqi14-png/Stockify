import 'dart:async';
import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';
import '../models/product.dart';
import '../models/customer.dart';
import '../models/user.dart';

/// A singleton helper class that manages SQLite database operations, including
/// initialization, table creation, and CRUD operations.
class DatabaseHelper {
  // Singleton instance of the DatabaseHelper class.
  static final DatabaseHelper instance = DatabaseHelper._init();
  
  // Holds the reference to the underlying SQLite database instance.
  static Database? _database;

  // Private constructor to restrict instantiation from outside the class.
  DatabaseHelper._init();

  /// Gets the initialized database. If it's already open, returns it immediately.
  /// Otherwise, initializes and returns a new database connection.
  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDB('stockify.db');
    return _database!;
  }

  /// Initializes the SQLite database file in the device's application document directory.
  Future<Database> _initDB(String filePath) async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, filePath);

    // Open the SQLite database. Calls _createDB if the database file does not exist yet.
    return await openDatabase(
      path,
      version: 1,
      onCreate: _createDB,
    );
  }

  /// Creates all relational tables in the database during first-time initialization.
  Future _createDB(Database db, int version) async {
    const textType = 'TEXT NOT NULL';
    const integerType = 'INTEGER NOT NULL';
    const realType = 'REAL NOT NULL';

    // 1. Products Table
    await db.execute('''
      CREATE TABLE products (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name $textType,
        barcode $textType,
        category $textType,
        purchase_price $realType,
        sale_price $realType,
        quantity $integerType,
        rack_location $textType,
        description $textType
      )
    ''');

    // 2. Customers Table
    await db.execute('''
      CREATE TABLE customers (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name $textType,
        phone $textType,
        address $textType
      )
    ''');

    // 3. Users Table
    await db.execute('''
      CREATE TABLE users (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        fullName $textType,
        email $textType UNIQUE,
        password $textType,
        createdAt $textType
      )
    ''');



    // Seed initial mock data for immediate UI rendering and testing.
    await _seedData(db);
  }

  /// Seeds the database with default customers and products.
  Future<void> _seedData(Database db) async {
    // Insert Default Customers
    await db.insert('customers', {
      'name': 'Ali Khan',
      'phone': '0333-5556677',
      'address': 'DHA Phase 5, Lahore'
    });
    await db.insert('customers', {
      'name': 'Sana Patel',
      'phone': '0345-8889900',
      'address': 'Clifton, Karachi'
    });

    // Insert Default Products
    await db.insert('products', {
      'name': 'Wireless Bluetooth Mouse',
      'barcode': '11223344',
      'category': 'Electronics',
      'purchase_price': 15.0,
      'sale_price': 25.0,
      'quantity': 45,
      'rack_location': 'Rack A-3',
      'description': 'Ergonomic 2.4GHz wireless mouse with optical sensor.'
    });
    await db.insert('products', {
      'name': 'Cotton Crewneck T-Shirt',
      'barcode': '55667788',
      'category': 'Apparel',
      'purchase_price': 8.0,
      'sale_price': 18.0,
      'quantity': 8, // Seeded with low stock intentionally to test alerts
      'rack_location': 'Rack B-1',
      'description': '100% combed cotton breathable summer t-shirt.'
    });
    await db.insert('products', {
      'name': 'Stainless Steel Water Bottle',
      'barcode': '99001122',
      'category': 'Home & Kitchen',
      'purchase_price': 12.0,
      'sale_price': 22.0,
      'quantity': 15,
      'rack_location': 'Rack C-2',
      'description': 'Double-walled vacuum insulated bottle (1 Litre).'
    });
  }

  // ================= USERS & AUTH CRUD =================

  Future<int> insertUser(User user) async {
    final db = await instance.database;
    return await db.insert('users', user.toMap());
  }

  Future<User?> authenticateUser(String email, String password) async {
    final db = await instance.database;
    final result = await db.query(
      'users',
      where: 'email = ? AND password = ?',
      whereArgs: [email, password],
    );
    if (result.isNotEmpty) {
      return User.fromMap(result.first);
    }
    return null;
  }

  Future<bool> checkEmailExists(String email) async {
    final db = await instance.database;
    final result = await db.query(
      'users',
      where: 'email = ?',
      whereArgs: [email],
    );
    return result.isNotEmpty;
  }

  // ================= PRODUCTS CRUD =================

  Future<int> insertProduct(Product product) async {
    final db = await instance.database;
    return await db.insert('products', product.toMap());
  }

  Future<List<Product>> queryAllProducts() async {
    final db = await instance.database;
    final result = await db.query('products', orderBy: 'name ASC');
    return result.map((json) => Product.fromMap(json)).toList();
  }

  Future<Product?> queryProductById(int id) async {
    final db = await instance.database;
    final result = await db.query('products', where: 'id = ?', whereArgs: [id]);
    if (result.isNotEmpty) {
      return Product.fromMap(result.first);
    }
    return null;
  }

  Future<int> updateProduct(Product product) async {
    final db = await instance.database;
    return await db.update(
      'products',
      product.toMap(),
      where: 'id = ?',
      whereArgs: [product.id],
    );
  }

  Future<int> deleteProduct(int id) async {
    final db = await instance.database;
    return await db.delete(
      'products',
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  // ================= CUSTOMERS CRUD =================

  Future<int> insertCustomer(Customer customer) async {
    final db = await instance.database;
    return await db.insert('customers', customer.toMap());
  }

  Future<List<Customer>> queryAllCustomers() async {
    final db = await instance.database;
    final result = await db.query('customers', orderBy: 'name ASC');
    return result.map((json) => Customer.fromMap(json)).toList();
  }

  Future<int> updateCustomer(Customer customer) async {
    final db = await instance.database;
    return await db.update(
      'customers',
      customer.toMap(),
      where: 'id = ?',
      whereArgs: [customer.id],
    );
  }

  Future<int> deleteCustomer(int id) async {
    final db = await instance.database;
    return await db.delete(
      'customers',
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  // ================= REPORTS & ANALYTICS QUERIES =================

  Future<int> getTotalStockQuantity() async {
    final db = await instance.database;
    final result = await db.rawQuery('SELECT SUM(quantity) as total_qty FROM products');
    return result.first['total_qty'] as int? ?? 0;
  }

  Future<int> getLowStockCount(int threshold) async {
    final db = await instance.database;
    final result = await db.rawQuery('SELECT COUNT(*) as low_count FROM products WHERE quantity <= ?', [threshold]);
    return result.first['low_count'] as int? ?? 0;
  }

  Future<void> clearAllData() async {
    final db = await instance.database;
    await db.delete('products');
    await db.delete('customers');
  }
}
