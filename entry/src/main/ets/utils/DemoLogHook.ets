import util from '@ohos.util';
import { Logger } from '@sigmob/common';
import { DemoLogManager } from './DemoLogManager';

/**
 * Demo 专用日志采集（临时方案）。
 *
 * 说明：
 * - @sigmob/common Logger 仅提供 debug/info/warn/error/fatal/print，无 verbose。
 * - util.Aspect 对静态方法的拦截在不同 ArkTS 版本下行为可能不稳定，且无法覆盖 Ability 启动前的日志。
 * - 长期方案应在 Logger 侧提供可选 sink 注入；当前仅用于 Demo 调试。
 */
export class DemoLogHook {
  private static installed: boolean = false;

  static install(): void {
    if (DemoLogHook.installed) {
      return;
    }
    DemoLogHook.installed = true;
    util.Aspect.addAfter(Logger, 'debug', true, DemoLogHook.onDebug);
    util.Aspect.addAfter(Logger, 'info', true, DemoLogHook.onInfo);
    util.Aspect.addAfter(Logger, 'warn', true, DemoLogHook.onWarn);
    util.Aspect.addAfter(Logger, 'error', true, DemoLogHook.onError);
    util.Aspect.addAfter(Logger, 'fatal', true, DemoLogHook.onFatal);
    util.Aspect.addAfter(Logger, 'print', true, DemoLogHook.onPrint);
  }

  private static onDebug(_target: Object, ...invokeArgs: Object[]): void {
    DemoLogHook.appendByArgs('DEBUG', invokeArgs);
  }

  private static onInfo(_target: Object, ...invokeArgs: Object[]): void {
    DemoLogHook.appendByArgs('INFO', invokeArgs);
  }

  private static onWarn(_target: Object, ...invokeArgs: Object[]): void {
    DemoLogHook.appendByArgs('WARNING', invokeArgs);
  }

  private static onError(_target: Object, ...invokeArgs: Object[]): void {
    DemoLogHook.appendByArgs('ERROR', invokeArgs);
  }

  private static onFatal(_target: Object, ...invokeArgs: Object[]): void {
    DemoLogHook.appendByArgs('ERROR', invokeArgs);
  }

  private static onPrint(_target: Object, ...invokeArgs: Object[]): void {
    // addAfter 回调：第 1 个参数是返回值，原方法参数从第 2 个开始
    if (!invokeArgs || invokeArgs.length < 2) {
      return;
    }
    const messages: Object[] = [];
    for (let i = 1; i < invokeArgs.length; i++) {
      messages.push(invokeArgs[i]);
    }
    DemoLogManager.getInstance().append('DEBUG', '[ToBid] | [Object]', messages);
  }

  private static appendByArgs(level: 'DEBUG' | 'INFO' | 'WARNING' | 'ERROR', invokeArgs: Object[]): void {
    // addAfter 回调：第 1 个参数是返回值，原方法参数从第 2 个开始
    if (!invokeArgs || invokeArgs.length < 2) {
      return;
    }
    const tag = `${invokeArgs[1]}`;
    const messages: Object[] = [];
    for (let i = 2; i < invokeArgs.length; i++) {
      messages.push(invokeArgs[i]);
    }
    DemoLogManager.getInstance().append(level, tag, messages);
  }
}
