import 'package:customer/router/app_router.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  /// A fresh container, as a cold start would build one.
  ProviderContainer restart(SharedPreferences preferences) {
    final container = ProviderContainer(
      overrides: [
        hasSeenOnboardingProvider.overrideWith(
          () => HasSeenOnboarding(preferences),
        ),
      ],
    );
    addTearDown(container.dispose);
    return container;
  }

  test('the carousel does not come back after it has been seen', () async {
    // It did, on every cold start, because the flag lived only in memory.
    // Three times in a row is not an onboarding, it is a wall.
    SharedPreferences.setMockInitialValues({});
    final preferences = await SharedPreferences.getInstance();

    final first = restart(preferences);
    expect(first.read(hasSeenOnboardingProvider), isFalse);
    await first.read(hasSeenOnboardingProvider.notifier).markSeen();
    expect(first.read(hasSeenOnboardingProvider), isTrue);

    expect(restart(preferences).read(hasSeenOnboardingProvider), isTrue);
  });

  test('a first launch starts on the carousel', () async {
    SharedPreferences.setMockInitialValues({});
    final preferences = await SharedPreferences.getInstance();

    expect(restart(preferences).read(hasSeenOnboardingProvider), isFalse);
  });

  test('the flag is readable before the first frame', () async {
    // The router redirects on whatever this reads at startup. A value that
    // arrives asynchronously shows a returning customer the carousel and then
    // takes it away, which is the flicker the router exists to prevent.
    SharedPreferences.setMockInitialValues({
      HasSeenOnboarding.key: true,
    });
    final preferences = await SharedPreferences.getInstance();

    expect(
      restart(preferences).read(hasSeenOnboardingProvider),
      isTrue,
      reason: 'read synchronously on build, not awaited',
    );
  });

  test('no storage means a working app, not a crash', () {
    // getInstance can fail on a locked or full device. The carousel repeating
    // is a smaller failure than refusing to launch.
    final container = ProviderContainer(
      overrides: [
        hasSeenOnboardingProvider.overrideWith(HasSeenOnboarding.new),
      ],
    );
    addTearDown(container.dispose);

    expect(container.read(hasSeenOnboardingProvider), isFalse);
    expect(
      container.read(hasSeenOnboardingProvider.notifier).markSeen(),
      completes,
    );
  });
}
