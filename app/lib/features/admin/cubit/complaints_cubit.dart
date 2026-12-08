import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../models/delivery.dart';
import '../../../repositories/admin_repository.dart';

class ComplaintsState extends Equatable {
  final bool loading;
  final String? error;
  final List<Complaint> open;
  final List<Complaint> resolved;

  const ComplaintsState({this.loading = true, this.error, this.open = const [], this.resolved = const []});

  @override
  List<Object?> get props => [loading, error, open, resolved];
}

/// Controller for the complaint queue.
class ComplaintsCubit extends Cubit<ComplaintsState> {
  final AdminRepository _admin;
  late final StreamSubscription<List<Complaint>> _sub;

  ComplaintsCubit(this._admin) : super(const ComplaintsState()) {
    _sub = _admin.watchComplaints().listen(
          (list) => emit(ComplaintsState(
            loading: false,
            open: list.where((c) => !c.resolved).toList(),
            resolved: list.where((c) => c.resolved).toList(),
          )),
          onError: (Object e) => emit(const ComplaintsState(loading: false, error: 'Could not load complaints. Check your connection.')),
        );
  }

  /// Marks it resolved. A [refund] above 0 is also credited to the wallet.
  Future<void> resolve(Complaint c, {int refund = 0}) => _admin.resolveComplaint(c, refund: refund);

  @override
  Future<void> close() {
    _sub.cancel();
    return super.close();
  }
}
