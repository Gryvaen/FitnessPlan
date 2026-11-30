import 'package:audioplayers/audioplayers.dart';
import 'package:diet/data/pet/pet_clips.dart';
import 'package:diet/data/repositories/data_backup_repository.dart';
import 'package:diet/providers/app_providers.dart';
import 'package:diet/ui/pet/balance_scale.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FakeSound implements PetSoundBackend {
  final calls = <String>[];

  String _name(Source s) => switch (s) {
    AssetSource(:final path) => path,
    DeviceFileSource(:final path) => path,
    _ => '$s',
  };

  @override
  Future<void> playEffect(Source source, double volume) async =>
      calls.add('effect ${_name(source)}');

  @override
  Future<void> setClip(Source? source) async {}

  @override
  Future<void> startLoop(Source source, double volume) async =>
      calls.add('loop ${_name(source)}');

  @override
  Future<void> stopLoop() async => calls.add('stopLoop');

  @override
  Future<void> stopAll() async => calls.add('stopAll');
}

Future<(ProviderContainer, _FakeSound, SharedPreferences)> _container([
  Map<String, Object> prefs = const {},
]) async {
  SharedPreferences.setMockInitialValues(prefs);
  final p = await SharedPreferences.getInstance();
  final backend = _FakeSound();
  final c = ProviderContainer(
    overrides: [
      sharedPreferencesProvider.overrideWithValue(p),
      petSoundBackendProvider.overrideWithValue(backend),
    ],
  );
  addTearDown(c.dispose);
  return (c, backend, p);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('sound is off by default and nothing plays', () async {
    final (c, backend, _) = await _container();
    expect(c.read(petSoundEnabledProvider), isFalse);
    final sound = c.read(petSoundProvider);
    sound.asset(kPetLevelUpSound);
    sound.file('/x/poke.m4a');
    sound.loop('assets/goals/picker_hall.m4a');
    await Future<void>.delayed(Duration.zero);
    expect(backend.calls, isEmpty);
  });

  test('turning it on plays; turning it off stops everything', () async {
    final (c, backend, prefs) = await _container();
    final sound = c.read(petSoundProvider);
    await c.read(petSoundEnabledProvider.notifier).toggle();
    expect(prefs.getBool(PetSoundEnabled.key), isTrue);

    sound.asset(kPetLevelUpSound);
    sound.file('/x/poke.m4a');
    sound.loop('assets/goals/picker_hall.m4a');
    await Future<void>.delayed(Duration.zero);
    // AssetSource paths are relative to assets/.
    expect(backend.calls, [
      'effect pet/level_up.m4a',
      'effect /x/poke.m4a',
      'loop goals/picker_hall.m4a',
    ]);

    await c.read(petSoundEnabledProvider.notifier).toggle();
    await Future<void>.delayed(Duration.zero);
    expect(backend.calls.last, 'stopAll');
    expect(prefs.getBool(PetSoundEnabled.key), isFalse);
  });

  test('the choice survives a restart, is reset with the data and stays '
      'out of backups', () async {
    final (c, _, prefs) = await _container({PetSoundEnabled.key: true});
    expect(c.read(petSoundEnabledProvider), isTrue);
    await prefs.remove(PetSoundEnabled.key);
    reloadPrefsBackedState(c.read);
    expect(c.read(petSoundEnabledProvider), isFalse);
    expect(
      DataBackupRepository.isDeviceLocalPrefKey(PetSoundEnabled.key),
      isTrue,
    );
  });

  test('every sound the app plays ships in the bundle', () async {
    final manifest = await AssetManifest.loadFromAssetBundle(rootBundle);
    final assets = manifest.listAssets().toSet();
    for (final a in [
      kPetLevelUpSound,
      kPetHallSound,
      kBalanceHallSound,
      kBalanceCrackSound,
      'assets/goals/picker_tap.m4a',
      'assets/goals/picker_hall.m4a',
      for (final g in ['maintain', 'cut', 'bulk'])
        'assets/goals/picker_unroll_$g.m4a',
    ]) {
      expect(assets, contains(a), reason: a);
    }
  });
}
