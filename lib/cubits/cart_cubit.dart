import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:hive/hive.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/product.dart';

class CartItem {
  final Product product;
  int quantity;
  CartItem({required this.product, required this.quantity});

  Map<String, dynamic> toJson() => {
    'product': product.toJson(),
    'quantity': quantity,
  };

  factory CartItem.fromJson(Map<String, dynamic> j) => CartItem(
    product: Product.fromJson(Map<String, dynamic>.from(j['product'])),
    quantity: (j['quantity'] as num).toInt(),
  );
}

class CartState {
  final List<CartItem> items;
  final bool isLoading;
  CartState({this.items = const [], this.isLoading = false});

  double get totalAmount => items.fold(0.0, (p, e) => p + e.product.price * e.quantity);
  int get totalItems => items.fold(0, (p, e) => p + e.quantity);
  int get totalProducts => items.length;
  bool get isEmpty => items.isEmpty;
}

class CartCubit extends Cubit<CartState> {
  final Box _box = Hive.box('cart');
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  CartCubit() : super(CartState()) {
    _loadCart();
  }

  String? get _userId => _auth.currentUser?.uid;

  Future<void> _loadCart() async {
    emit(CartState(isLoading: true));
    
    final userId = _userId;
    if (userId != null) {
      // User is authenticated - load from Firestore
      try {
        final doc = await _firestore.collection('users').doc(userId).collection('cart').doc('items').get();
        if (doc.exists && doc.data() != null) {
          final data = doc.data()!;
          final raw = data['items'] as List<dynamic>?;
          if (raw != null) {
            final items = raw.map((e) => CartItem.fromJson(Map<String, dynamic>.from(e))).toList();
            emit(CartState(items: items));
            // Cache in Hive
            _box.put('items', items.map((e) => e.toJson()).toList());
            return;
          }
        }
      } catch (e) {
        // If Firestore fails, try to load from Hive cache
        print('Error loading from Firestore: $e');
      }
    }
    
    // Fallback to Hive cache (for offline or unauthenticated users)
    _loadFromHive();
  }

  void _loadFromHive() {
    final raw = _box.get('items') as List<dynamic>?;
    if (raw != null) {
      final items = raw.map((e) => CartItem.fromJson(Map<String, dynamic>.from(e))).toList();
      emit(CartState(items: items));
    } else {
      emit(CartState(items: []));
    }
  }

  Future<void> addToCart(Product product) async {
    final existsIndex = state.items.indexWhere((i) => i.product.id == product.id);
    final items = List<CartItem>.from(state.items);
    if (existsIndex == -1) {
      items.add(CartItem(product: product, quantity: 1));
    } else {
      items[existsIndex].quantity += 1;
    }
    await _save(items);
  }

  Future<void> increase(String productId) async {
    final items = List<CartItem>.from(state.items);
    final idx = items.indexWhere((i) => i.product.id.toString() == productId.toString());
    if (idx != -1) {
      items[idx].quantity += 1;
      await _save(items);
    }
  }

  Future<void> decrease(String productId) async {
    final items = List<CartItem>.from(state.items);
    final idx = items.indexWhere((i) => i.product.id.toString() == productId.toString());
    if (idx != -1 && items[idx].quantity > 1) {
      items[idx].quantity -= 1;
      await _save(items);
    }
  }

  Future<void> remove(String productId) async {
    final items = state.items.where((i) => i.product.id.toString() != productId.toString()).toList();
    await _save(items);
  }

  Future<void> clear() async {
    await _save([]);
  }

  Future<void> _save(List<CartItem> items) async {
    // Update local state immediately
    emit(CartState(items: items));
    
    // Save to Hive cache
    _box.put('items', items.map((e) => e.toJson()).toList());
    
    // Save to Firestore if user is authenticated
    final userId = _userId;
    if (userId != null) {
      try {
        await _firestore.collection('users').doc(userId).collection('cart').doc('items').set({
          'items': items.map((e) => e.toJson()).toList(),
          'updatedAt': FieldValue.serverTimestamp(),
        });
      } catch (e) {
        print('Error saving to Firestore: $e');
        // State already updated, so continue
      }
    }
  }

  // Method to reload cart when user logs in
  Future<void> reloadCart() async {
    await _loadCart();
  }

  // Method to clear cart when user logs out
  void clearLocalCart() {
    _box.put('items', []);
    emit(CartState(items: []));
  }
}