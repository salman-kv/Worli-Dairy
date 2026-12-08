import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../models/product.dart';
import '../../../repositories/catalog_repository.dart';

class ProductsState extends Equatable {
  final bool loading;
  final String? error;
  final List<Product> products;

  const ProductsState({this.loading = true, this.error, this.products = const []});

  @override
  List<Object?> get props => [loading, error, products];
}

/// Controller for the product list: add, edit, switch on or off.
class ProductsCubit extends Cubit<ProductsState> {
  final CatalogRepository _catalog;
  late final StreamSubscription<List<Product>> _sub;

  ProductsCubit(this._catalog) : super(const ProductsState()) {
    _sub = _catalog.watchProducts().listen(
          (list) => emit(ProductsState(loading: false, products: list)),
          onError: (Object e) => emit(const ProductsState(loading: false, error: 'Could not load products. Check your connection.')),
        );
  }

  /// Add (empty id) or edit.
  Future<void> save(Product p) => _catalog.saveProduct(p);

  Future<void> setActive(Product p, bool active) => _catalog.setProductActive(p, active);

  @override
  Future<void> close() {
    _sub.cancel();
    return super.close();
  }
}
