import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:hive/hive.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/product.dart';

class WishlistState {
  final List<Product> products;
  final bool isLoading;
  WishlistState({this.products = const [], this.isLoading = false});

  bool get isEmpty => products.isEmpty;

  get ids => null;
  bool contains(int productId) => products.any((p) => p.id == productId);
}

class WishlistCubit extends Cubit<WishlistState> {
  final Box _box = Hive.box('wishlist');
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  WishlistCubit() : super(WishlistState()) {
    _loadWishlist();
  }

  String? get _userId => _auth.currentUser?.uid;

  Future<void> _loadWishlist() async {
    emit(WishlistState(isLoading: true));
    
    final userId = _userId;
    if (userId != null) {
      // User is authenticated - load from Firestore
      try {
        final doc = await _firestore.collection('users').doc(userId).collection('wishlist').doc('products').get();
        if (doc.exists && doc.data() != null) {
          final data = doc.data()!;
          final raw = data['products'] as List<dynamic>?;
          if (raw != null) {
            final products = raw.map((e) => Product.fromJson(Map<String, dynamic>.from(e))).toList();
            emit(WishlistState(products: products));
            // Cache in Hive
            _box.put('products', products.map((e) => e.toJson()).toList());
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
    final raw = _box.get('products') as List<dynamic>?;
    if (raw != null) {
      final products = raw.map((e) => Product.fromJson(Map<String, dynamic>.from(e))).toList();
      emit(WishlistState(products: products));
    } else {
      emit(WishlistState(products: []));
    }
  }

  Future<void> add(Product product) async {
    final products = List<Product>.from(state.products);
    if (!products.any((p) => p.id == product.id)) {
      products.add(product);
      await _save(products);
    }
  }

  Future<void> remove(int productId) async {
    final products = state.products.where((p) => p.id != productId).toList();
    await _save(products);
  }

  Future<void> clear() async {
    await _save([]);
  }

  Future<void> _save(List<Product> products) async {
    // Update local state immediately
    emit(WishlistState(products: products));
    
    // Save to Hive cache
    _box.put('products', products.map((e) => e.toJson()).toList());
    
    // Save to Firestore if user is authenticated
    final userId = _userId;
    if (userId != null) {
      try {
        await _firestore.collection('users').doc(userId).collection('wishlist').doc('products').set({
          'products': products.map((e) => e.toJson()).toList(),
          'updatedAt': FieldValue.serverTimestamp(),
        });
      } catch (e) {
        print('Error saving to Firestore: $e');
        // State already updated, so continue
      }
    }
  }

  // Method to reload wishlist when user logs in
  Future<void> reloadWishlist() async {
    await _loadWishlist();
  }

  // Method to clear wishlist when user logs out
  void clearLocalWishlist() {
    _box.put('products', []);
    emit(WishlistState(products: []));
  }
}