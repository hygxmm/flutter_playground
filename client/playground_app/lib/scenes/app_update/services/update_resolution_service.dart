import '../entities/update_device_context.dart';
import '../entities/update_info.dart';
import '../entities/update_store_config.dart';
import 'version_comparator.dart';

enum UpdateAvailability { upToDate, optional, required }

enum UpdateLaunchMode { store, apk, browser }

class UpdateLaunchPlan {
  const UpdateLaunchPlan._({
    required this.mode,
    this.store,
    this.apkUrl,
    this.fallbackUrl,
  });

  const UpdateLaunchPlan.store({required UpdateStoreLink store})
    : this._(mode: UpdateLaunchMode.store, store: store);

  const UpdateLaunchPlan.apk({
    required String apkUrl,
    required String fallbackUrl,
  }) : this._(
         mode: UpdateLaunchMode.apk,
         apkUrl: apkUrl,
         fallbackUrl: fallbackUrl,
       );

  const UpdateLaunchPlan.browser({required String fallbackUrl})
    : this._(mode: UpdateLaunchMode.browser, fallbackUrl: fallbackUrl);

  final UpdateLaunchMode mode;
  final UpdateStoreLink? store;
  final String? apkUrl;
  final String? fallbackUrl;
}

class UpdateResolutionService {
  const UpdateResolutionService({required this.comparator});

  final VersionComparator comparator;

  UpdateAvailability resolveAvailability({
    required String currentVersion,
    required UpdateInfo update,
  }) {
    if (!update.hasUpdate ||
        comparator.isAtLeast(currentVersion, update.latestVersion)) {
      return UpdateAvailability.upToDate;
    }

    if (update.forceUpdate ||
        comparator.isBelow(currentVersion, update.minimumSupportedVersion)) {
      return UpdateAvailability.required;
    }

    return UpdateAvailability.optional;
  }

  UpdateLaunchPlan resolveAction({
    required UpdateDeviceContext device,
    required UpdateInfo update,
  }) {
    final store = _resolveStore(device, update);
    if (store != null && store.url.isNotEmpty) {
      return UpdateLaunchPlan.store(store: store);
    }

    if (update.apkUrl.isNotEmpty) {
      return UpdateLaunchPlan.apk(
        apkUrl: update.apkUrl,
        fallbackUrl: update.fallbackUrl,
      );
    }

    return UpdateLaunchPlan.browser(fallbackUrl: update.fallbackUrl);
  }

  UpdateStoreLink? _resolveStore(
    UpdateDeviceContext device,
    UpdateInfo update,
  ) {
    return switch (device.platform) {
      UpdatePlatform.ios => update.stores.ios['appStore'],
      UpdatePlatform.android => update.stores.android[device.brand.key],
      UpdatePlatform.harmonyos => update.stores.harmonyos['huawei'],
    };
  }
}
