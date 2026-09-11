import { DemoLogLevel, LogEntry } from '../models/LogEntry';

const MAX_LOG_COUNT = 3000;

class ParsedTag {
  category: string = '';
  subCategory: string = '';
}

export class DemoLogManager {
  private static instance: DemoLogManager;
  private readonly entries: LogEntry[] = [];
  private readonly listeners: Array<() => void> = [];

  static getInstance(): DemoLogManager {
    if (!DemoLogManager.instance) {
      DemoLogManager.instance = new DemoLogManager();
    }
    return DemoLogManager.instance;
  }

  append(level: DemoLogLevel, tag: string, messages: Object[]): void {
    const parsed = DemoLogManager.parseTag(tag);
    const message = DemoLogManager.formatMessages(messages);
    const entry = new LogEntry(Date.now(), level, parsed.category, parsed.subCategory, message);
    this.entries.unshift(entry);
    if (this.entries.length > MAX_LOG_COUNT) {
      this.entries.length = MAX_LOG_COUNT;
    }
    this.notifyListeners();
  }

  getEntries(): LogEntry[] {
    return this.entries.slice();
  }

  clear(): void {
    this.entries.length = 0;
    this.notifyListeners();
  }

  exportText(): string {
    return this.entries.map((entry: LogEntry) => entry.toDisplayLine()).join('\n');
  }

  subscribe(listener: () => void): () => void {
    this.listeners.push(listener);
    return () => {
      const index = this.listeners.indexOf(listener);
      if (index >= 0) {
        this.listeners.splice(index, 1);
      }
    };
  }

  private notifyListeners(): void {
    this.listeners.forEach((listener: () => void) => listener());
  }

  private static parseTag(tag: string): ParsedTag {
    const result = new ParsedTag();
    const normalized = tag.trim();
    const nestedMatch = normalized.match(/^\[(.*?)\]\s*\|\s*\[(.*?)\](.*)$/);
    if (nestedMatch) {
      result.category = nestedMatch[1].trim();
      const sub = nestedMatch[2].trim();
      result.subCategory = sub.length > 0 ? `[${sub}]` : '';
      return result;
    }
    const singleMatch = normalized.match(/^\[(.*?)\]$/);
    if (singleMatch) {
      result.category = singleMatch[1].trim();
      result.subCategory = '';
      return result;
    }
    result.category = normalized;
    result.subCategory = '';
    return result;
  }

  private static formatMessages(messages: Object[]): string {
    if (messages.length === 0) {
      return '';
    }
    return messages.map((msg: Object) => {
      if (typeof msg === 'string') {
        return msg;
      }
      if (DemoLogManager.isErrorLike(msg)) {
        const errorObj = msg as Error;
        return JSON.stringify({
          name: errorObj.name,
          message: errorObj.message,
          stack: errorObj.stack ?? '',
        });
      }
      try {
        return JSON.stringify(msg);
      } catch {
        return `${msg}`;
      }
    }).join(' ');
  }

  private static isErrorLike(msg: Object): boolean {
    const candidate = msg as Error;
    return typeof candidate.name === 'string' && typeof candidate.message === 'string';
  }
}
