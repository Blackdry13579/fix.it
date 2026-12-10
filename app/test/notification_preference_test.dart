import 'package:flutter_test/flutter_test.dart';
import 'package:fixit_app/core/error/failure.dart';
import 'package:fixit_app/core/result/result.dart';
import 'package:fixit_app/features/profile/domain/notification_preference_repository.dart';
import 'package:fixit_app/features/profile/presentation/cubit/notification_preference_cubit.dart';

class FakePreferences implements NotificationPreferenceRepository {
  bool enabled = true;
  bool fail = false;
  @override
  Future<Result<bool>> load() async =>
      fail ? const Err(NetworkFailure()) : Ok(enabled);
  @override
  Future<Result<bool>> save(bool value) async {
    if (fail) return const Err(NetworkFailure());
    enabled = value;
    return Ok(enabled);
  }
}

void main() {
  test('charge et sauvegarde la préférence', () async {
    final repo = FakePreferences();
    final cubit = NotificationPreferenceCubit(repo);
    await cubit.load();
    expect(cubit.state.enabled, isTrue);
    await cubit.toggle();
    expect(cubit.state.enabled, isFalse);
    expect(repo.enabled, isFalse);
    await cubit.close();
  });
  test('en cas d’échec conserve la valeur et expose une erreur', () async {
    final repo = FakePreferences();
    final cubit = NotificationPreferenceCubit(repo);
    await cubit.load();
    repo.fail = true;
    await cubit.toggle();
    expect(cubit.state.enabled, isTrue);
    expect(cubit.state.error, isNotNull);
    expect(repo.enabled, isTrue);
    await cubit.close();
  });
}
