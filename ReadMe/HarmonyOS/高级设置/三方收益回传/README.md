# 三方收益回传

在展示回调中读取 `TBAdInfo` 的价格字段，再按三方归因 / 分析平台要求上报。不要在加载成功瞬间把价格当作最终展示收益。

## 取值

```typescript
ad.interactionListener = {
  onAdShow: (adInfo: TBAdInfo) => {
    const ecpmFen = adInfo.eCPM
    const currency = adInfo.currency
    // 回传到自有服务或三方平台
  }
}
```

| 字段 | 说明 |
|------|------|
| `eCPM` | 千次展示价格，**单位：分** |
| `currency` | `TBType.Currency`（如 CNY） |

单次曝光预估收益（元）可按 `eCPM / 100000` 估算（分 → 元，且 eCPM 为千次价）。具体换算以对接平台文档为准。

完整字段见 [广告对象](../广告对象/README.md)。
