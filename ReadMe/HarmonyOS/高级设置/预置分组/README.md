# SDK预置策略使用说明



## 1. 介绍

将后台导出的预置策略文件随包放入 `rawfile` 目录，SDK 在**首次安装启动**时可直接使用本地策略发起广告请求，避免首启因策略请求耗时或弱网失败而丢量。

策略来源优先级（`requestType != 1` 的常规请求）：

```
预置分组(rawfile) → 本地策略缓存 → 服务端策略请求
```

任一步失败自动降级到下一步。异步刷新场景（内部 `requestType = 1`）只走服务端，不使用预置分组。

## 2. 接入

```typescript
import { ToBidAdSDK } from '@tobid/adsdk';

// 传 rawfile 下的相对目录名，不要带 rawfile/ 前缀，也不要带文件名
ToBidAdSDK.setPresetPlacementConfigPath('preGroup');
```

### 2.1 文件放置规则（必须严格遵守）

| 项 | 要求 |
|----|------|
| 根目录 | 必须在 `src/main/resources/rawfile/` 下 |
| 入参 | 传 `rawfile` 下的**相对目录**。如文件在 `rawfile/preGroup/` 则传 `'preGroup'` |
| 文件名 | 必须为 `{placementId}.json`，即每个聚合广告位一个文件，文件名与广告位 ID 完全一致 |
| 文件内容 | 后台导出的**明文** JSON（不加密）。根对象为 `Waterfall`；若导出文件外层带 `waterfall` 字段也可兼容 |

例：广告位 `102030` 的预置策略路径为 `src/main/resources/rawfile/preGroup/102030.json`，调用 `setPresetPlacementConfigPath('preGroup')`。

> 传入空字符串会被忽略（不会清除已设置的路径）。

### 2.2 调用时机

必须在**任何广告请求之前**调用，建议紧跟 `ToBidAdSDK.start()` 之后。广告位一旦已走过策略请求，本次进程内不会再回读预置文件。

## 3. 生效条件（同时满足才会读取文件）

1. 已通过 `setPresetPlacementConfigPath` 设置路径；
2. 本次为**首次安装后的首次启动**（非首启直接跳过，走缓存/网络）；
3. 该 `placementId` 在本次进程内**尚未使用过**预置分组（每个广告位只读一次）；
4. `rawfile/{path}/{placementId}.json` 存在且能解析出 `Waterfall`。

任一条不满足即静默降级，不会向业务侧抛错。

## 4. 排查

预置分组的命中与降级过程有完整日志，过滤策略缓存 TAG 可见：

| 日志关键字 | 含义 |
|-----------|------|
| `preGroup HIT` | 命中预置策略，含 `elementCount` |
| `preGroup SKIP ... reason=noPreGroupPath` | 未设置路径 |
| `preGroup SKIP ... reason=notFirstLaunch` | 非首次安装启动 |
| `preGroup SKIP ... reason=slotAlreadyUsed` | 该广告位本次进程已用过 |
| `preGroup MISS ... reason=fileNotFound` | 路径或文件名不对（最常见） |
| `preGroup MISS ... reason=parseFailed` | JSON 格式不符合 `Waterfall` 结构 |
| `FINAL_SOURCE=preGroup` | 本次请求最终使用了预置策略 |

## 5. 注意

1. 预置内容需与 ToBid 后台导出保持一致，后台调整策略后应同步替换随包文件。
2. 预置策略只影响首启首次请求，线上策略拉取成功后即以线上为准。
3. 不建议对正在 AB 实验的广告位长期依赖预置，以免干扰实验数据。
4. `MISS ... reason=fileNotFound` 绝大多数是目录参数写成了 `rawfile/preGroup` 或文件名与 `placementId` 不一致，优先核对这两点。
