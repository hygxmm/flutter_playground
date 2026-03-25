import 'dart:io';

import 'package:flutter/services.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:url_launcher/url_launcher_string.dart';

import '../entities/update_device_context.dart';

class DownloadedApk {
  const DownloadedApk({required this.path, required this.fileName});

  final String path;
  final String fileName;
}

abstract class PlatformUpdateBridge {
  Future<UpdateDeviceContext> getDeviceContext();
  Future<bool> launchStore(String url);
  Future<bool> launchExternalUrl(String url);
  Future<DownloadedApk> downloadApk(String url);
  Future<bool> canInstallApk();
  Future<bool> openInstallSettings();
  Future<bool> installApk(String path);
}

class MethodChannelPlatformUpdateBridge implements PlatformUpdateBridge {
  MethodChannelPlatformUpdateBridge({
    MethodChannel? channel,
    PackageInfo? packageInfo,
  }) : _channel = channel ?? const MethodChannel(_channelName),
       _packageInfo = packageInfo;

  static const String _channelName = 'flash_im_playground/app_update';

  final MethodChannel _channel;
  final PackageInfo? _packageInfo;

  @override
  Future<bool> canInstallApk() async {
    if (Platform.isIOS) {
      return false;
    }

    final result = await _channel.invokeMethod<bool>('canInstallApk');
    return result ?? false;
  }

  @override
  Future<DownloadedApk> downloadApk(String url) async {
    if (Platform.isIOS) {
      throw UnsupportedError('iOS 不支持 APK 下载。');
    }

    final result = await _channel.invokeMapMethod<String, dynamic>(
      'downloadApk',
      {'url': url},
    );
    if (result == null) {
      throw PlatformException(
        code: 'download_failed',
        message: 'APK 下载未返回文件信息。',
      );
    }

    return DownloadedApk(
      path: result['path'] as String? ?? '',
      fileName: result['fileName'] as String? ?? '',
    );
  }

  @override
  Future<UpdateDeviceContext> getDeviceContext() async {
    final packageInfo = _packageInfo ?? await PackageInfo.fromPlatform();

    if (Platform.isIOS) {
      return UpdateDeviceContext(
        platform: UpdatePlatform.ios,
        brand: DeviceBrand.apple,
        currentVersion: packageInfo.version,
        buildNumber: packageInfo.buildNumber,
      );
    }

    final result = await _channel.invokeMapMethod<String, dynamic>(
      'getDeviceInfo',
    );
    final brand = DeviceBrand.fromRaw(result?['brand'] as String? ?? 'other');
    final isHarmonyOs = result?['isHarmonyOs'] as bool? ?? false;

    return UpdateDeviceContext(
      platform: isHarmonyOs ? UpdatePlatform.harmonyos : UpdatePlatform.android,
      brand: brand,
      currentVersion: packageInfo.version,
      buildNumber: packageInfo.buildNumber,
    );
  }

  @override
  Future<bool> installApk(String path) async {
    if (Platform.isIOS) {
      return false;
    }

    final result = await _channel.invokeMethod<bool>('installApk', {
      'path': path,
    });
    return result ?? false;
  }

  @override
  Future<bool> launchExternalUrl(String url) async {
    if (Platform.isIOS) {
      return launchUrlString(url, mode: LaunchMode.externalApplication);
    }

    final result = await _channel.invokeMethod<bool>('launchExternalUrl', {
      'url': url,
    });
    return result ?? false;
  }

  @override
  Future<bool> launchStore(String url) async {
    if (Platform.isIOS) {
      return launchUrlString(url, mode: LaunchMode.externalApplication);
    }

    final result = await _channel.invokeMethod<bool>('launchStore', {
      'url': url,
    });
    return result ?? false;
  }

  @override
  Future<bool> openInstallSettings() async {
    if (Platform.isIOS) {
      return false;
    }

    final result = await _channel.invokeMethod<bool>('openInstallSettings');
    return result ?? false;
  }
}
