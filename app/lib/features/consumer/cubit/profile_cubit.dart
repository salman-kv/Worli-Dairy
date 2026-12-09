import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:rxdart/rxdart.dart';

import '../../../core/geo.dart';
import '../../../core/ist_time.dart';
import '../../../core/streak_rules.dart';
import '../../../models/delivery.dart';
import '../../../models/profile.dart';
import '../../../repositories/auth_repository.dart';
import '../../../repositories/customer_repository.dart';
import 'actions.dart';

/// The customer's details and their complaints.
class ProfileState extends Equatable {
  final Profile profile;
  final List<Complaint> complaints; // newest first
  final List<Delivery> deliveries; // newest first, for the stats row
  final String? error;

  const ProfileState({required this.profile, this.complaints = const [], this.deliveries = const [], this.error});

  int get streak => StreakRules.current(deliveries);
  int get totalDeliveries => deliveries.where((d) => d.status == DeliveryStatus.delivered).length;

  @override
  List<Object?> get props => [profile, complaints, deliveries, error];
}

/// Controller for the Profile tab: details, delivery instructions, complaints.
class ProfileCubit extends Cubit<ProfileState> {
  final AuthRepository _auth;
  final CustomerRepository _customer;
  StreamSubscription<ProfileState>? _sub;

  ProfileCubit({required AuthRepository auth, required CustomerRepository customer, required Profile initial})
      : _auth = auth,
        _customer = customer,
        super(ProfileState(profile: initial)) {
    _sub = Rx.combineLatest3(
      auth.watchProfile(initial.phone),
      customer.watchComplaints(initial.phone),
      customer.watchDeliveries(initial.phone),
      (Profile p, List<Complaint> c, List<Delivery> d) => ProfileState(profile: p, complaints: c, deliveries: d),
    ).listen(
      emit,
      onError: (_) => emit(ProfileState(
        profile: state.profile,
        complaints: state.complaints,
        deliveries: state.deliveries,
        error: 'Could not refresh. Check your connection.',
      )),
    );
  }

  Future<String?> saveDetails({required String name}) =>
      guard(() => _auth.updateDetails(state.profile.phone, name: name));

  /// Saves the delivery address together with the point the customer pinned.
  Future<String?> saveLocation(Place place) => guard(
      () => _auth.updateDetails(state.profile.phone, address: place.address, lat: place.lat, lng: place.lng));

  Future<String?> saveInstructions(String text) =>
      guard(() => _auth.updateDetails(state.profile.phone, instructions: text));

  /// [day] is the delivery day the complaint is about. [photo] is a small base64 image.
  Future<String?> raiseComplaint({
    required ComplaintType type,
    required String day,
    required String note,
    String? photo,
  }) =>
      guard(() => _customer.raiseComplaint(Complaint(
            id: '',
            customerId: state.profile.phone,
            customerName: state.profile.name,
            day: day,
            type: type,
            note: note,
            photo: photo,
          )));

  /// The last 7 days, newest first, for the complaint day picker.
  static List<String> recentDays(DateTime now) {
    final today = IstTime.dayOf(now);
    return [for (var i = 0; i < 7; i++) IstTime.dayId(IstTime.addDays(today, -i))];
  }

  @override
  Future<void> close() {
    _sub?.cancel();
    return super.close();
  }
}
