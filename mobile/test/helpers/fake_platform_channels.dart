// test/helpers/fake_platform_channels.dart

import 'dart:io';

import 'package:path_provider_platform_interface/path_provider_platform_interface.dart';
import 'package:plugin_platform_interface/plugin_platform_interface.dart';
import 'package:share_plus_platform_interface/share_plus_platform_interface.dart';

class FakePathProviderPlatform extends PathProviderPlatform
    with MockPlatformInterfaceMixin {
  @override
  Future<String?> getTemporaryPath() async {
    return Directory.systemTemp.createTempSync('fintrack_test_').path;
  }
}

class FakeSharePlatform extends SharePlatform with MockPlatformInterfaceMixin {
  @override
  Future<ShareResult> share(ShareParams params) async {
    return const ShareResult('ok', ShareResultStatus.success);
  }
}

void installFakePlatformChannels() {
  PathProviderPlatform.instance = FakePathProviderPlatform();
  SharePlatform.instance = FakeSharePlatform();
}
