# SDK过滤说明

## 1. 语义（务必先看）

过滤器描述的是**要排除的广告源**，不是要保留的广告源：

> **条件命中 = 该广告源被剔除**，不参与本次加载与展示。

因此 `equalTo(channelId, TBType.Adn.gdt)` 的含义是「**屏蔽**优量汇」，而不是「只要优量汇」。写反会导致把想要的渠道全部滤掉，表现为无填充。

### 1.1 条件组与 and / or

内部以「条件组」组织，规则如下：

| 写法 | 实际行为 |
|------|----------|
| 连续写多个条件 | 落在**同一组**内，组内条件为 **AND** 关系（必须全部满足才算命中） |
| `.or()` | **开启一个新条件组**（当前组为空时不新建）。组与组之间为 **OR** 关系 |
| `.and()` | **空操作**，仅为可读性提供的链式糖，不会新建组。可写可不写 |

只要**任意一个条件组**整体命中，该广告源即被剔除。

```typescript
// 组1：channelId == gdt 且 ecpm < 100
// 组2：channelId == kuaishou
// 含义：屏蔽（优量汇且低于 100 分）的广告源，或者屏蔽所有快手广告源
new WaterfallFilter('your_placement_id')
  .equalTo(TBType.FilterKey.channelId, TBType.Adn.gdt)
  .lessThan(TBType.FilterKey.ecpm, 100)
  .or()
  .equalTo(TBType.FilterKey.channelId, TBType.Adn.kuaishou);
```

## 2. 代码示例

```typescript
import { ToBidAdSDK, TBRewardVideoAd, WaterfallFilter, TBType } from '@tobid/adsdk';

// —— 全局过滤器：进程内长期有效，只对构造时传入的 placementId 生效 ——
const filter = new WaterfallFilter('your_placement_id')
  .lessThan(TBType.FilterKey.ecpm, 100);   // 屏蔽 eCPM 低于 100 分的广告源

ToBidAdSDK.addFilter(filter);

// 移除指定广告位的全局过滤器
ToBidAdSDK.removeFilterWithPlacementId('your_placement_id');
// 清空所有全局过滤器
ToBidAdSDK.removeFilter();

// —— 实例级过滤器：只对该广告对象本次加载有效 ——
const ad = new TBRewardVideoAd({ placementId: 'your_placement_id' });
ad.addFilter(new WaterfallFilter('your_placement_id')
  .in(TBType.FilterKey.channelId, [TBType.Adn.csj, TBType.Adn.kuaishou])); // 屏蔽穿山甲与快手
ad.removeFilter();   // 清空该实例的所有过滤器
```

> `WaterfallFilter` 构造函数的 `placementId` 是**生效范围**：只有当前正在加载的聚合广告位与之相同时，过滤条件才会被评估；不匹配则该过滤器直接跳过。即使是实例级过滤器也必须传入与广告对象一致的 `placementId`，否则不会生效。

## 3. FilterKey

| Key | 取值来源 | 说明 |
|-----|----------|------|
| `channelId` | `TBType.Adn` | 渠道 ID，如 `csj=13` / `gdt=16` / `kuaishou=19` / `gromore=22` / `huawei=25` |
| `placementId` | 聚合广告位 ID | 即 ToBid 广告位 |
| `adnId` | 渠道广告位 ID | 渠道后台的代码位 ID |
| `bidType` | `TBType.BidType` | `normal=0`（固价）/ `s2s=1` / `c2s=2`。由 `bid_type` 与 `hb` 组合推导 |
| `ecpm` | 数字 | 单位**分**。固价源为策略价，C2S 源在竞价返回后才有真实价 |
| `subAdType` | `TBType.AdType` | 混出类型（该渠道实际请求的广告类型）；策略未下发时回落为当前广告类型 |
| `renderType` | 数字 | 渲染类型，`1` 表示原转 |

## 4. 操作符

| 操作符 | 说明 |
|--------|------|
| `equalTo(key, value)` | 相等。数字与数字字符串可互比（`16` 与 `'16'` 等价） |
| `greaterThan` / `lessThan` | 大于 / 小于，仅对可转为数字的值有效 |
| `greaterThanOrEqualTo` / `lessThanOrEqualTo` | 大于等于 / 小于等于 |
| `in(key, value[])` | 值命中数组中任意一项 |
| `or()` | 新建条件组（组间 OR） |
| `and()` | 空操作，见 1.1 |

字段取不到值（`undefined`）时，该条件**不命中**，即不会误剔除广告源。

## 5. eCPM 过滤的特殊规则（重要）

**`ecpm` 字段值为 0 时，涉及 `ecpm` 的条件一律判定为不命中。**

原因：C2S 客户端竞价源在竞价返回前 `ecpm` 为 0，若按「`ecpm < 底价`」直接剔除，会导致 C2S 源在第一阶段就被滤掉、根本没有机会参与竞价。因此 0 价被视为「价格未知」而非「价格很低」。

由此推论：**`lessThan(ecpm, x)` 无法用来屏蔽 0 价广告源**。C2S 源真正的价格过滤发生在竞价返回之后（`onDispatchDidLoad` 阶段仍会再次执行过滤）。

## 6. 生效阶段与优先级

过滤链在多个阶段被执行，任一阶段命中都会剔除该广告源：

| 阶段 | 说明 |
|------|------|
| load 前（渠道分发） | 与汇率过滤、频次过滤一同执行，被过滤的渠道不发起请求 |
| load 完成回调 | 竞价返回后按真实 ecpm 再过滤一次；竞价源被过滤时会上报 load 失败并置 `tag = 1` |
| show 阶段 | `isReady` / 展示前再校验一次，被过滤的渠道不参与展示 |
| 总超时兜底 | 挑选兜底广告源时同样排除被过滤的渠道 |

优先级：**实例级过滤器先执行，随后执行全局过滤器**。二者是**叠加**关系而不是覆盖关系 —— 实例级没命中还会继续走全局过滤器，只要任一命中即被剔除。

## 7. 注意

1. 过滤器必须在 `loadAd` **之前**配置。过滤器列表在加载过程中按引用读取，加载中途新增不保证生效。
2. 全局过滤器（`ToBidAdSDK.addFilter`）在进程内持续有效，且 `addFilter` 是**追加**语义，重复调用会累积多份，请配合 `removeFilterWithPlacementId` / `removeFilter` 管理，避免条件越积越多导致无填充。
3. 所有广告源都被过滤掉时，加载会失败并返回错误码 **`800150`**（渠道广告被过滤），错误 message 中会带上命中的条件组，可据此定位是哪条规则生效。
4. 过滤规则会通过 `show_filter` 等埋点上报，便于后台核对客户端实际生效的规则。
5. 客户端过滤只能"减法"，不能新增后台未配置的广告源；能用后台策略解决的诉求优先在后台配置。
