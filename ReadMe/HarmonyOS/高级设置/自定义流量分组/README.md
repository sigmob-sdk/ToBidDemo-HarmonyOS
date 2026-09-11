# 自定义分组规则说明



## 1. 三个级别是两条独立链路（重要）

三个 API 并不是简单的"优先级覆盖"关系，而是分别写入请求的**不同字段**：

| 级别 | API | 写入请求字段 | 打点字段 | 覆盖关系 |
|------|-----|--------------|----------|----------|
| 应用级 | `ToBidAdSDK.initCustomGroup(kv)` | `bidRequest.ext_options` | `custom_info` | 独立命名空间，**不会**被广告位级/实例级覆盖 |
| 广告位级 | `ToBidAdSDK.initCustomGroupWithPlacementId(kv, placementId)` | `slot_group` | `ad_position_custom_info` | 作为 `slot_group` 基础值 |
| 实例级（Load 级） | `ad.setCustomGroup(kv)` | 合并进 `slot_group` | `ad_position_custom_info` | 与广告位级**合并**，同名 key 由实例级覆盖 |

要点：

- **应用级与另外两级互不影响**：应用级走 `ext_options`，广告位级/实例级走 `slot_group`。设置了实例级分组不会屏蔽应用级分组。
- **只有广告位级与实例级之间存在覆盖**：先取广告位级，再用实例级同名 key 覆盖，两者合并后作为该次请求的 `slot_group`。
- 后台配置分组规则时，需明确规则匹配的是应用级字段还是广告位级字段，两者不通用。

## 2. API

```typescript
import { ToBidAdSDK, TBRewardVideoAd } from '@tobid/adsdk';

// 应用级（全局）：覆盖语义，每次调用会先清空再写入
ToBidAdSDK.initCustomGroup({
  user_source: 'organic',
  channel: 'huawei'
});

// 广告位级：按 placementId 独立存储，同一 placementId 重复调用为覆盖语义
ToBidAdSDK.initCustomGroupWithPlacementId(
  { experiment: 'group_a' },
  'your_placement_id'
);

// 实例级（Load 级）：只影响该广告对象的本次加载
const ad = new TBRewardVideoAd({ placementId: 'your_placement_id' });
ad.setCustomGroup({ vip: 'true', source: 'game_over' });
```

### 2.1 覆盖与清空语义

| 行为 | 结果 |
|------|------|
| `initCustomGroup(kv)` 重复调用 | **整体替换**（内部先 clear 再写入），不是追加 |
| `initCustomGroup({})` | 传空对象即清空应用级分组 |
| `initCustomGroupWithPlacementId(kv, id)` 重复调用同一 id | 该广告位分组**整体替换** |
| `ad.setCustomGroup(kv)` 重复调用 | **整体替换**该实例的 Load 级分组 |

Key 会被 `trim`，空 Key 会被丢弃；Value 统一转为字符串。

## 3. 生效时机

| 级别 | 时机要求 |
|------|----------|
| 应用级 | 建议在 `ToBidAdSDK.start()` 完成后、首次广告请求前设置。中途修改会影响**之后**的请求与打点，已在途的请求不受影响 |
| 广告位级 | 该广告位下一次策略请求前设置即生效，可按业务反复更新 |
| 实例级 | 必须在该实例 `loadAd` **之前**设置。实例级分组在策略响应时被快照到各广告源上，加载中途修改不生效 |

## 4. 注意

1. **必须在广告请求前调用**，否则本次请求不带分组信息，后台分组规则不会命中。
2. 标准分组字段（如 `user_source` / `channel` / `sub_channel`）请与后台约定保持一致，不要随意改 Key 或大小写。
3. 自定义 Key/Value 需与 ToBid 后台分组规则配置完全匹配；后台配置多条件时需同时满足才进组。
4. Value 只支持字符串。布尔/数字请自行转成字符串（如 `'true'` / `'18'`），后台按字符串比对。
5. 分组信息会在 `custom_info`（应用级）与 `ad_position_custom_info`（广告位级 + 实例级）两个埋点字段上报，排查未进组问题时可对照这两个字段确认客户端实际带上了什么。
