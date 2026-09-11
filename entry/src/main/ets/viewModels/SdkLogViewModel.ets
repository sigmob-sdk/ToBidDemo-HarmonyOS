import { pasteboard } from '@kit.BasicServicesKit';
import { toast } from '@sigmob/common';
import { LogEntry, LogLevelFilter } from '../models/LogEntry';
import { DemoLogManager } from '../utils/DemoLogManager';

export class SdkLogViewModel {
  getFilteredLogs(keyword: string, minLevel: number): string[] {
    const normalizedKeyword = keyword.trim().toLowerCase();
    return DemoLogManager.getInstance().getEntries()
      .filter((entry: LogEntry) => LogLevelFilter.matches(entry.level, minLevel))
      .filter((entry: LogEntry) => entry.matchesKeyword(normalizedKeyword))
      .map((entry: LogEntry) => entry.toDisplayLine());
  }

  clearLogs(): void {
    DemoLogManager.getInstance().clear();
    toast('日志已清除');
  }

  copyLogs(): void {
    const content = DemoLogManager.getInstance().exportText();
    if (content.length === 0) {
      toast('暂无日志可复制');
      return;
    }
    try {
      const pasteData = pasteboard.createData(pasteboard.MIMETYPE_TEXT_PLAIN, content);
      const systemPasteboard = pasteboard.getSystemPasteboard();
      systemPasteboard.setData(pasteData);
      toast('日志已复制到剪贴板');
    } catch {
      toast('复制失败');
    }
  }
}
