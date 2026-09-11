import { TBType } from '@tobid/adsdk';

/**
 * 构建原生广告请求。只有宽高同时为正数时才应用自定义尺寸。
 */
export function buildNativeAdRequest(
  placementId: string,
  width?: number,
  height?: number
): TBType.AdRequest {
  const request: TBType.AdRequest = {
    placementId: placementId
  };
  if (width !== undefined && height !== undefined && width > 0 && height > 0) {
    request.adWidth = width;
    request.adHeight = height;
  }
  return request;
}
