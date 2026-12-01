import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/kos_settings_model.dart';
import 'auth_provider.dart';

final kosSettingsStreamProvider = StreamProvider<KosSettingsModel>((ref) {
  final user = ref.watch(currentUserProfileProvider).asData?.value;
  if (user == null) {
    return Stream<KosSettingsModel>.value(KosSettingsModel.empty);
  }
  return ref.watch(firestoreServiceProvider).watchKosSettings();
});

class KosSettingsController extends AsyncNotifier<void> {
  @override
  FutureOr<void> build() {}

  Future<bool> saveSettings(KosSettingsModel settings) async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(() async {
      await ref.read(firestoreServiceProvider).saveKosSettings(settings);
    });
    return !state.hasError;
  }
}

final kosSettingsControllerProvider =
    AsyncNotifierProvider<KosSettingsController, void>(
  KosSettingsController.new,
);
