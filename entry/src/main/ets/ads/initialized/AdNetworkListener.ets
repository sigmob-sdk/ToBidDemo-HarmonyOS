import { AdNetworkInitListener } from "@tobid/adsdk";
import { BusinessError } from "@kit.BasicServicesKit"
import { Logger } from "@sigmob/common";
import { Constants } from "../../constants/Constants";

/**
 * 广告网络初始化监听器
 * 
 * 功能说明：
 * - 监听各广告渠道（ADN）的初始化状态
 * - 提供初始化前、初始化成功、初始化失败的回调通知
 * - 用于调试和监控广告 SDK 的初始化过程
 * 
 * 回调时机：
 * - onNetworkInitBefore: 每个广告渠道初始化之前触发
 * - onNetworkInitSuccess: 广告渠道初始化成功后触发
 * - onNetworkInitFailed: 广告渠道初始化失败后触发
 */
export class AdNetworkListener implements AdNetworkInitListener {
  /**
   * 广告渠道初始化前回调
   * @param channelId - 广告渠道 ID（如：穿山甲、优量汇等）
   * @param instance - 可选的实例对象，某些渠道可能传递额外的初始化上下文
   */
  onNetworkInitBefore(channelId: number, instance?: Object | undefined): void {
    Logger.debug(Constants.TAG, `onNetworkInitBefore: ${channelId}`)
  }

  /**
   * 广告渠道初始化成功回调
   * @param channelId - 广告渠道 ID
   */
  onNetworkInitSuccess(channelId: number): void {
    Logger.debug(Constants.TAG, `onNetworkInitSuccess: ${channelId}`)
  }

  /**
   * 广告渠道初始化失败回调
   * @param channelId - 广告渠道 ID
   * @param error - 错误信息，包含错误码和错误描述
   */
  onNetworkInitFailed(channelId: number, error: BusinessError<void>): void {
    Logger.debug(Constants.TAG, `onNetworkInitFailed: ${channelId}, error: ${JSON.stringify(error)}`)
  }
}