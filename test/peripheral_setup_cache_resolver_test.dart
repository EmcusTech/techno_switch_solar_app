import 'package:flutter_test/flutter_test.dart';
import 'package:Technoswitch/utils/peripherals/peripheral_setup_cache_resolver.dart';

void main() {
  test('tries the canonical panel ID before the BLE device ID', () {
    final candidates = PeripheralSetupCacheResolver.cacheDeviceIdCandidates(
      primaryDeviceId: 'AA:BB:CC:DD',
      canonicalPanelId: 'panel-1',
      bleName: 'TECHNOSWITCH_panel-1',
    );

    expect(candidates, ['panel-1', 'AA:BB:CC:DD']);
  });

  test('keeps the transport device ID as fallback without a panel ID', () {
    final candidates = PeripheralSetupCacheResolver.cacheDeviceIdCandidates(
      primaryDeviceId: 'AA:BB:CC:DD',
      bleName: 'unknown-panel',
    );

    expect(candidates.first, 'AA:BB:CC:DD');
  });
}
