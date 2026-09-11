# 第三方渠道 SDK 前置初始化

## 1. 说明

通过 `SDKConfigBuilder.preInitConfigures` 在聚合 init 时提前初始化渠道 SDK，有助于降低首广告等待。

参数必须与 ToBid 后台该应用下的渠道 AppId/AppKey **一致**，否则该渠道可能全部失败。

未做前置初始化的渠道并不会不可用：SDK 会在瀑布流首次命中该渠道时**按需初始化**，只是首次加载会多一段渠道 SDK 启动耗时。

## 2. 示例

```typescript
import { SDKConfigBuilder, TBSDKConfigure, TBType, ToBidAdSDK } from '@tobid/adsdk';

const configures: TBSDKConfigure[] = [
  { adnId: TBType.Adn.huawei, appId: 'huawei_app_id' },
  { adnId: TBType.Adn.csj, appId: 'csj_app_id', appKey: 'csj_app_key' },
  { adnId: TBType.Adn.gdt, appId: 'gdt_app_id' },
  { adnId: TBType.Adn.kuaishou, appId: 'ks_app_id', appKey: 'ks_app_key' }
];

const config = new SDKConfigBuilder()
  .appId('tobid_app_id')
  .preInitConfigures(configures)
  .adNetworkListener(new MyAdNetworkInitListener())   // 可选，见第 4 节
  .build();

await ToBidAdSDK.init(context, config);
```

## 3. TBSDKConfigure

| 字段 | 必填 | 说明 |
|------|------|------|
| `adnId` | 是 | 渠道 ID，取值见 `TBType.Adn` |
| `appId` | 是 | 渠道应用 ID |
| `appKey` | 否 | 部分渠道需要 |

`TBType.Adn` 取值：

```typescript
enum Adn {
  sigmob = 9,
  csj = 13,        // 穿山甲
  gdt = 16,        // 腾讯优量汇
  kuaishou = 19,   // 快手
  baidu = 21,      // 百度联盟
  gromore = 22,    // GroMore 聚合
  huawei = 25,     // 华为
  tobidAdx = 999,
}
```

> **CSJ 与 GroMore 共用同一套 `CSJAdSdk`**。若两者都配置了前置初始化，SDK 只会实际初始化 GroMore，CSJ 直接复用其结果（不会重复 start）。

## 4. AdNetworkInitListener（渠道初始化监听）

用于观察每个渠道 SDK 的初始化过程与结果，常用于：排查某渠道无填充是否源于 init 失败、统计各渠道初始化耗时、在渠道 init 前读取/微调其初始化配置。

### 4.1 接口定义

```typescript
export interface AdNetworkInitListener {
  /**
   * 渠道初始化前的回调
   * @param channelId 渠道 Id
   * @param instance 渠道对应的配置类实例，请根据三方渠道文档转换为对应的 Class 类型
   */
  onNetworkInitBefore(channelId: number, instance?: Object): void

  /**
   * 渠道初始化成功
   * @param channelId 渠道 Id
   */
  onNetworkInitSuccess(channelId: number): void

  /**
   * 渠道初始化失败
   * @param channelId 渠道 Id
   * @param error 错误信息
   */
  onNetworkInitFailed(channelId: number, error: BusinessError): void
}
```

三个方法都**必须实现**（接口无默认实现），不关心的回调留空即可。

### 4.2 注册方式

监听器挂在 SDK 全局配置上，**与是否配置前置初始化无关**：无论是前置初始化的渠道，还是瀑布流命中后按需初始化的渠道，都会走同一套回调。

```typescript
const config = new SDKConfigBuilder()
  .appId('tobid_app_id')
  .adNetworkListener(new MyAdNetworkInitListener())
  .build();

await ToBidAdSDK.init(context, config);
```

只能设置一个实例；重复调用 `adNetworkListener()` 后者覆盖前者。必须在 `ToBidAdSDK.init` **之前**设置，init 之后再设置无效。

### 4.3 回调时机

单个渠道的正常时序：

```
聚合 init / 瀑布流命中该渠道
        │
        ├── SDK 创建该渠道的 ConfigAdapter
        ├── 适配器 adPrivacyUpdate(privacy)      ← 隐私配置先落地
        │
        ├── onNetworkInitBefore(channelId, instance)   ← 渠道 SDK 的 init 尚未调用
        │
        ├── 渠道 SDK init / start
        │
        └── onNetworkInitSuccess(channelId)
            或 onNetworkInitFailed(channelId, error)
```

要点：

1. `onNetworkInitBefore` 在渠道 SDK 的 `init` 被调用**之前**触发，此时配置对象已构造完成但还未生效。
2. 每个渠道**只在首次初始化时**触发这一组回调；后续广告加载复用已初始化的渠道，不会再触发。
3. 初始化失败的渠道在下一次瀑布流命中时会**重新走一遍**初始化流程，因此可能再次收到 `onNetworkInitBefore` 与失败回调。
4. 回调在 SDK 初始化所在线程同步触发，**请勿做耗时操作**。
5. 部分渠道可能不触发 `onNetworkInitBefore`（适配器未上报配置对象时）；请勿把业务逻辑依赖在「一定会先收到 before」上。

### 4.4 instance 参数

`instance` 是**该渠道自己的初始化配置对象**，由渠道适配器在调用渠道 SDK init 前透传上来。由于传的是同一个对象引用，在回调中读取到的就是即将生效的配置。

各渠道实际类型（以当前仓库适配器实现为准）：

| 渠道 | `instance` 实际类型 | 来源包 |
|---|---|---|
| CSJ（13） | `SDKConfigBuilder`（穿山甲的 builder，**尚未 `build()`**） | `@csj/openadsdk` |
| GroMore（22） | `SDKConfigBuilder`（同上，与 CSJ 共用） | `@csj/openadsdk` |
| 优量汇（16） | `GDTAdSDKConfig` | `@gdt/gdt-union-sdk` |
| 快手（19） | `KSAdSDKInitConfig` | `ksadsdk` |
| 华为（25） | `undefined`（华为广告为系统内置能力，无需显式 init） | — |
| 自定义渠道 | 由自定义 `ConfigAdapter` 调用 `initializeAdapterBefore(this, config)` 时决定 | — |

使用时需按渠道文档做类型断言：

```typescript
import { SDKConfigBuilder as CSJConfigBuilder } from '@csj/openadsdk';

onNetworkInitBefore(channelId: number, instance?: Object): void {
  if (channelId === TBType.Adn.csj && instance) {
    const builder: CSJConfigBuilder = instance as CSJConfigBuilder;
    // 在渠道 init 生效前读取/补充渠道自有配置
  }
}
```

> **注意**：穿山甲的 `SDKConfigBuilder` 与 ToBid 的 `SDKConfigBuilder` 同名，同时使用时需用 `as` 起别名。

> **谨慎修改**：`instance` 是即将传给渠道 SDK 的对象，在回调里改动会真实生效。请只在确有必要（如补充渠道私有开关）时修改，且不要覆盖 ToBid 已设置的 appId 与隐私相关字段，否则会与后台配置不一致导致该渠道全量失败。

### 4.5 error 参数

`onNetworkInitFailed` 收到的是**渠道适配器上报的原始错误**，不是聚合包装后的错误码：

| 失败场景 | error 内容 |
|---|---|
| 渠道 SDK 返回失败 | 渠道自己的 code / message（如穿山甲 `result.code` + `result.msg`） |
| 系统版本不满足渠道要求 | `800040`「未找到对应渠道的适配器」 |
| 初始化过程抛异常 | `code = -1`，`message = 'init crash'` |

而广告加载链路上收到的初始化失败错误码是 `800011`（渠道初始化失败），其 `message` 里会带上上面的原始 code 与 message。排查时两边可以对照看。

### 4.6 CSJ / GroMore 的特殊行为

因为两者共用同一套 `CSJAdSdk`，实际只会执行一次初始化，但回调会**同时广播给两个 channelId**：

- 初始化成功：`onNetworkInitSuccess(13)` 与 `onNetworkInitSuccess(22)` 都会收到。
- 初始化失败：`onNetworkInitFailed(13, error)` 与 `onNetworkInitFailed(22, error)` 都会收到。
- 但 `onNetworkInitBefore` 只会收到**实际执行 init 的那一个** channelId。

广播是无条件的：即使只配置了 CSJ、完全没用 GroMore，CSJ 初始化成功时也会收到 `onNetworkInitSuccess(22)`。统计渠道初始化情况时需要把这一点考进去，否则会多出一个实际未使用的渠道。

另外 SDK 内部还有一条「复用已初始化 sibling 时补发成功回调」的兜底分支，当前实现下不会与上面的广播重复触发。

> 尽管如此，仍**建议把回调实现成幂等的**：不要在 `onNetworkInitSuccess` 里做「累加计数」「只能执行一次的业务动作」这类非幂等操作，需要去重时自行维护已处理的 channelId 集合。

### 4.7 完整示例

```typescript
import { AdNetworkInitListener, TBType } from '@tobid/adsdk';
import { BusinessError } from '@kit.BasicServicesKit';

export class MyAdNetworkInitListener implements AdNetworkInitListener {
  /** 记录已上报成功的渠道，保证幂等 */
  private inited: Set<number> = new Set();
  /** 记录 init 开始时间，用于统计耗时 */
  private startAt: Map<number, number> = new Map();

  onNetworkInitBefore(channelId: number, instance?: Object): void {
    this.startAt.set(channelId, Date.now());
    console.info(`[ADN] init before, channelId=${channelId}, hasConfig=${instance !== undefined}`);
  }

  onNetworkInitSuccess(channelId: number): void {
    const cost: number = Date.now() - (this.startAt.get(channelId) ?? Date.now());
    if (this.inited.has(channelId)) {
      // 幂等保护：已处理过则跳过
      return;
    }
    this.inited.add(channelId);
    console.info(`[ADN] init success, channelId=${channelId}, cost=${cost}ms`);
  }

  onNetworkInitFailed(channelId: number, error: BusinessError): void {
    console.error(`[ADN] init failed, channelId=${channelId}, ` +
      `code=${error.code}, msg=${error.message}`);
  }
}
```

Demo 中的实现可参考 `entry/src/main/ets/ads/initialized/AdNetworkListener.ets`，注册位置见 `entry/src/main/ets/ads/initialized/Index.ets`。

### 4.8 常见问题

| 现象 | 排查方向 |
|---|---|
| 完全收不到任何回调 | `adNetworkListener()` 是否在 `ToBidAdSDK.init` 之前设置；聚合初始化本身是否成功；后台是否已配置渠道 |
| 只收到 before，收不到成功/失败 | 渠道 SDK 的 init/start 回调未触发（多为渠道 AppId 错误或渠道 SDK 版本不匹配）；对照日志中该渠道的 `initializeAdapterBefore` 之后是否有 `initializeSuccessed` / `initializeFailed` |
| 某渠道从未触发回调 | 该渠道既没配前置初始化，瀑布流也从未命中它（被过滤器滤掉、后台未配置、或未参与本次瀑布流） |
| 成功回调收到两次 | CSJ/GroMore 共用 SDK 的广播与补发行为，属预期，回调需实现为幂等 |
| 收到 `800040` | 该渠道适配器未引入或系统版本低于渠道要求，参见 [错误码](../../错误码/README.md) |

## 5. 注意

1. 有本地缓存策略参数时，渠道侧可能优先用缓存。
2. 前置初始化只影响「什么时候初始化」，不影响「能否使用」；渠道能否参与竞价仍由后台瀑布流配置决定。
3. 隐私配置（`customController` / `setPersonalizedAdvertising` 等）应在 `ToBidAdSDK.init` 之前设置完毕，SDK 会在每个渠道 init 前先把隐私配置下发给该渠道适配器。
