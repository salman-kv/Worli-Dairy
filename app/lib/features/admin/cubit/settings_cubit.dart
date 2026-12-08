import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter/material.dart' show TimeOfDay;
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/order_rules.dart';
import '../../../repositories/catalog_repository.dart';

class SettingsState extends Equatable {
  final bool loading;
  final String? error;
  final int cutoffHour;
  final int cutoffMinute;
  final int lockoutHour;
  final int lockoutMinute;
  final int graceMinutes;
  final bool changed; // edited but not saved yet

  const SettingsState({
    this.loading = true,
    this.error,
    this.cutoffHour = 20,
    this.cutoffMinute = 0,
    this.lockoutHour = 7,
    this.lockoutMinute = 0,
    this.graceMinutes = 60,
    this.changed = false,
  });

  SettingsState copyWith({int? cutoffHour, int? cutoffMinute, int? lockoutHour, int? lockoutMinute, int? graceMinutes}) =>
      SettingsState(
        loading: false,
        cutoffHour: cutoffHour ?? this.cutoffHour,
        cutoffMinute: cutoffMinute ?? this.cutoffMinute,
        lockoutHour: lockoutHour ?? this.lockoutHour,
        lockoutMinute: lockoutMinute ?? this.lockoutMinute,
        graceMinutes: graceMinutes ?? this.graceMinutes,
        changed: true,
      );

  DairySettings toSettings() => DairySettings(
        cutoffHour: cutoffHour,
        cutoffMinute: cutoffMinute,
        lockoutHour: lockoutHour,
        lockoutMinute: lockoutMinute,
        offlineGraceMinutes: graceMinutes,
      );

  @override
  List<Object?> get props => [loading, error, cutoffHour, cutoffMinute, lockoutHour, lockoutMinute, graceMinutes, changed];
}

/// Controller for the settings form. Edits stay on screen until saved.
class SettingsCubit extends Cubit<SettingsState> {
  final CatalogRepository _catalog;
  late final StreamSubscription<DairySettings> _sub;

  SettingsCubit(this._catalog) : super(const SettingsState()) {
    _sub = _catalog.watchSettings().listen((s) {
      if (state.changed) return; // do not overwrite what the admin is typing
      emit(SettingsState(
        loading: false,
        cutoffHour: s.cutoffHour,
        cutoffMinute: s.cutoffMinute,
        lockoutHour: s.lockoutHour,
        lockoutMinute: s.lockoutMinute,
        graceMinutes: s.offlineGraceMinutes,
      ));
    }, onError: (Object e) => emit(const SettingsState(loading: false, error: 'Could not load settings. Check your connection.')));
  }

  void setCutoff(TimeOfDay t) => emit(state.copyWith(cutoffHour: t.hour, cutoffMinute: t.minute));

  void setLockout(TimeOfDay t) => emit(state.copyWith(lockoutHour: t.hour, lockoutMinute: t.minute));

  void setGrace(int minutes) => emit(state.copyWith(graceMinutes: minutes));

  Future<void> save() async {
    await _catalog.saveSettings(state.toSettings());
    emit(SettingsState(
      loading: false,
      cutoffHour: state.cutoffHour,
      cutoffMinute: state.cutoffMinute,
      lockoutHour: state.lockoutHour,
      lockoutMinute: state.lockoutMinute,
      graceMinutes: state.graceMinutes,
    ));
  }

  @override
  Future<void> close() {
    _sub.cancel();
    return super.close();
  }
}
