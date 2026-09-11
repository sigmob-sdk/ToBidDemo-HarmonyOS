# AdInfo 回调信息说明



## 1. 字段说明

回调 `onAdShow` / `onAdClick` / `onAdClose` / `onRewardArrived` 等中的 `adInfo`：

| 字段 | 类型 | 说明 |
|------|------|------|
| `placementId` | string | 聚合广告位 ID |
| `networkId` | `TBType.Adn` | 渠道 ID |
| `networkName` | string | 渠道名 |
| `networkPlacementId` | string | 渠道广告位 ID |
| `networkAdtype` | `TBType.AdType` | 渠道侧广告类型 |
| `adType` | `TBType.AdType` | 当前聚合广告类型 |
| `eCPM` | number | 价格，**单位：分** |
| `currency` | `TBType.Currency` | CNY/USD/EUR 等 |
| `isHeaderBidding` | boolean | 是否竞价源 |
| `bidType` | number | 竞价类型 |
| `loadId` | string | 本次加载 ID，便于排查 |
| `groupId` | string | 策略分组 ID |
| `ruleId` | string | 定向包 ID |
| `abFlag` | number | AB 标记 |
| `scene` | string | 场景 |
| `userId` | string? | 开发者用户 ID |
| `aggrWaterfallId` | string | 广告源 ID |
| `pecm` | string? | 加密价（如百度） |
| `rewardTiming` | number | 混出激励发放时机 |
| `networkOptions` | Record? | 渠道透传 |

## 2. Network Firm ID（Adn）

| Adn | ID |
|:----|----|
| 穿山甲 CSJ | 13 |
| 优量汇 GDT | 16 |
| 快手 | 19 |
| GroMore | 22 |
| 华为 | 25 |

## 3. 使用建议

1. 收益上报请使用曝光回调中的 `eCPM` + `currency`。  
2. `eCPM` 单位为分，回传三方平台时注意换算。  
3. 不要在加载成功瞬间依赖最终展示价（以展示回调为准）。
