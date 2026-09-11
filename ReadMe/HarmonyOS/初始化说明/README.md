# SDK初始化说明



## 1. SDK 初始化

请在应用启动尽早调用（推荐 `UIAbility.onWindowStageCreate` 或初始化页，保证已有 `UIAbilityContext`）。

```typescript
import { UIAbility, AbilityConstant, Want } from '@kit.AbilityKit';
import { window } from '@kit.ArkUI';
import { ToBidAdSDK, SDKConfigBuilder, TBType } from '@tobid/adsdk';
// 渠道 Adapter 只需在 oh-package.json5 + build-profile.json5(runtimeOnly) 中声明，无需在此 import

export default class EntryAbility extends UIAbility {
  onWindowStageCreate(windowStage: window.WindowStage): void {
    windowStage.loadContent('pages/Index', async (err) => {
      if (err.code) {
        return;
      }
      const config = new SDKConfigBuilder()
        .appId('你的_ToBid_AppId')
        .debug(true) // 上线改为 false
        .build();
      try {
        await ToBidAdSDK.init(this.context, config);
        console.info('ToBid SDK 初始化成功');
      } catch (e) {
        console.error(`ToBid SDK 初始化失败: ${JSON.stringify(e)}`);
      }
    });
  }
}
```

## 2. 版本与状态查询

```typescript
import { ToBidAdSDK, TBType } from '@tobid/adsdk';

const version = ToBidAdSDK.sdkVersion();
const state = ToBidAdSDK.getInitState();
// TBType.InitState: none / initializing / complete / error

if (state === TBType.InitState.complete) {
  // 可以开始 loadAd
}

```

## 3. 接口说明

### 3.1 ToBidAdSDK

| 方法 | 说明 |
|------|------|
| `static async init(context: UIAbilityContext, config: SDKConfig): Promise<void>` | 初始化 SDK |
| `static sdkVersion(): string` | SDK 版本 |
| `static getInitState(): TBType.InitState` | 初始化状态 |
| `static setUserId(value: string): void` | 设置用户 ID |
| `static getUid(): string \| undefined` | 平台唯一 ID |
| `static setUserAge(age: number): void` | 设置年龄 |
| `static setAdult(state: TBType.Age): void` | 成年/儿童 |
| `static setPersonalizedAdvertising(state: TBType.PersonalizedAdvertising): void` | 个性化推荐 |
| `static setProgrammaticRecommend(value: boolean): void` | 程序化推荐 |
| `static openPrivacyView(): void` | 打开隐私查询页（需 init complete） |
| `static addFilter(filter): void` | 添加全局过滤器 |
| `static removeFilterWithPlacementId(placementId: string): void` | 按广告位移除过滤器 |
| `static removeFilter(): void` | 清空全局过滤器 |
| `static initCustomGroup(value): void` | 应用级流量分组 |
| `static initCustomGroupWithPlacementId(value, placementId): void` | 广告位级流量分组 |
| `static setPresetPlacementConfigPath(path: string): void` | 预置策略路径 |
| `static sceneExpose(sceneId: string, sceneName: string): void` | 场景曝光 |

### 3.2 SDKConfigBuilder

```typescript
new SDKConfigBuilder()
  .appId(string)                                   // 必填
  .debug(boolean)                                  // 调试日志
  .customController(ToBidCustomPrivacyController)  // 隐私控制器
  .adNetworkListener(AdNetworkInitListener)        // 渠道 init 监听
  .preInitConfigures(TBSDKConfigure[])             // 渠道前置初始化
  .build(): SDKConfig
```

### 3.3 AdNetworkInitListener（渠道初始化监听）

```typescript
import { AdNetworkInitListener } from '@tobid/adsdk';
import { BusinessError } from '@kit.BasicServicesKit';

class MyInitListener implements AdNetworkInitListener {
  onNetworkInitBefore(channelId: number, config?: Object): void {}
  onNetworkInitSuccess(channelId: number): void {}
  onNetworkInitFailed(channelId: number, error: BusinessError): void {}
}
```

通过 `SDKConfigBuilder.adNetworkListener(...)` 注入。

## 4. 广告请求公共类型

### TBType.AdRequest

| 字段 | 类型 | 必填 | 说明 |
|------|------|------|------|
| `placementId` | string | 是 | 聚合广告位 ID |
| `userId` | string | 否 | 用户 ID |
| `adCount` | number | 否 | 批量数量（原生） |
| `options` | Record\<string, string\> | 否 | 透传参数（如 S2S 奖励校验） |
| `adWidth` | number | 否 | 期望宽（vp） |
| `adHeight` | number | 否 | 期望高（vp）； |

### TBType.AdDisplayOptions

| 字段 | 类型 | 说明 |
|------|------|------|
| `sceneId` | string | 场景 ID（平台配置） |
| `sceneDesc` | string | 场景描述 |
| `options` | Record\<string, string\> | 透传 |

## 5. 注意事项

1. `init` 失败后请勿直接 load；可根据 `getInitState()` 重试。
2. Debug 仅用于联调，正式包关闭。
3. 隐私控制器、前置初始化请在 `init` 的 `SDKConfig` 中一次性传入（见高级设置相关文档）。
