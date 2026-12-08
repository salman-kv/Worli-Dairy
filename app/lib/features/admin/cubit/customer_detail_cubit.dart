import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../models/money.dart';
import '../../../models/profile.dart';
import '../../../repositories/admin_repository.dart';

class CustomerDetailState extends Equatable {
  final bool loading;
  final String? error;
  final Profile? profile;
  final List<LedgerEntry> ledger;

  const CustomerDetailState({this.loading = true, this.error, this.profile, this.ledger = const []});

  @override
  List<Object?> get props => [loading, error, profile?.balance, profile?.name, ledger.map((e) => e.id).toList()];
}

/// Controller for one customer: live balance, ledger and manual adjustments.
class CustomerDetailCubit extends Cubit<CustomerDetailState> {
  final AdminRepository _admin;
  final String phone;
  final _listeners = <StreamSubscription<dynamic>>[];
  Profile? _profile;
  List<LedgerEntry> _ledger = [];
  bool _gotProfile = false;

  CustomerDetailCubit(this._admin, this.phone) : super(const CustomerDetailState()) {
    _listeners.add(_admin.watchProfile(phone).listen((p) {
      _profile = p;
      _gotProfile = true;
      _update();
    }, onError: _fail));
    _listeners.add(_admin.watchLedger(phone).listen((l) {
      _ledger = l;
      _update();
    }, onError: _fail));
  }

  void _fail(Object e) {
    if (!isClosed) emit(const CustomerDetailState(loading: false, error: 'Could not load this customer. Check your connection.'));
  }

  void _update() {
    if (isClosed || !_gotProfile) return;
    emit(CustomerDetailState(loading: false, profile: _profile, ledger: _ledger));
  }

  /// [amount] is positive for a credit and negative for a debit.
  Future<void> adjustWallet(int amount, String reason) => _admin.adjustWallet(phone, amount, reason);

  @override
  Future<void> close() {
    for (final l in _listeners) {
      l.cancel();
    }
    return super.close();
  }
}
