import { describe, beforeAll, beforeEach, afterEach, afterAll, it, expect } from '@ohos/hypium';
import { TBType } from '@tobid/adsdk';
import {
  deserializeFilterGroups,
  FilterGroupRule,
  serializeFilterGroups
} from '../main/ets/models/FilterRule';
import { buildNativeAdRequest } from '../main/ets/ads/nativeAd/model/NativeAdRequest';

export default function localUnitTest() {
  describe('localUnitTest', () => {
    // Defines a test suite. Two parameters are supported: test suite name and test suite function.
    beforeAll(() => {
      // Presets an action, which is performed only once before all test cases of the test suite start.
      // This API supports only one parameter: preset action function.
    });
    beforeEach(() => {
      // Presets an action, which is performed before each unit test case starts.
      // The number of execution times is the same as the number of test cases defined by **it**.
      // This API supports only one parameter: preset action function.
    });
    afterEach(() => {
      // Presets a clear action, which is performed after each unit test case ends.
      // The number of execution times is the same as the number of test cases defined by **it**.
      // This API supports only one parameter: clear action function.
    });
    afterAll(() => {
      // Presets a clear action, which is performed after all test cases of the test suite end.
      // This API supports only one parameter: clear action function.
    });
    it('assertContain', 0, () => {
      // Defines a test case. This API supports three parameters: test case name, filter parameter, and test case function.
      let a = 'abc';
      let b = 'b';
      // Defines a variety of assertion methods, which are used to declare expected boolean conditions.
      expect(a).assertContain(b);
      expect(a).assertEqual(a);
    });

    it('keepsConditionsInSameFilterGroup', 0, () => {
      const groups: FilterGroupRule[] = [{
        id: 'group-1',
        placementId: 'banner-slot',
        conditions: [
          { field: TBType.FilterKey.channelId, operator: '=', value: '13' },
          { field: TBType.FilterKey.ecpm, operator: '>', value: '100' }
        ]
      }];

      const restored = deserializeFilterGroups(serializeFilterGroups(groups));

      expect(restored.length).assertEqual(1);
      expect(restored[0].conditions.length).assertEqual(2);
      expect(restored[0].placementId).assertEqual('banner-slot');
    });

    it('migratesLegacyRulesAsIndependentGroups', 0, () => {
      const legacy = JSON.stringify([
        { placementId: 'slot-1', field: 'channelId', operator: '=', value: '13' },
        { placementId: 'slot-1', field: 'ecpm', operator: '>', value: '100' }
      ]);

      const restored = deserializeFilterGroups(legacy);

      expect(restored.length).assertEqual(2);
      expect(restored[0].conditions.length).assertEqual(1);
      expect(restored[1].conditions.length).assertEqual(1);
    });

    it('buildsNativeAdRequestWithValidCustomSize', 0, () => {
      const request = buildNativeAdRequest('native-slot', 320, 180);

      expect(request.placementId).assertEqual('native-slot');
      expect(request.adWidth).assertEqual(320);
      expect(request.adHeight).assertEqual(180);
    });

    it('ignoresIncompleteNativeAdCustomSize', 0, () => {
      const request = buildNativeAdRequest('native-slot', 320, undefined);

      expect(request.placementId).assertEqual('native-slot');
      expect(request.adWidth).assertUndefined();
      expect(request.adHeight).assertUndefined();
    });

  });
}