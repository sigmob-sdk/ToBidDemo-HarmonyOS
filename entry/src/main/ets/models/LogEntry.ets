export type DemoLogLevel = 'DEBUG' | 'INFO' | 'WARNING' | 'ERROR';

export class LogEntry {
  readonly timestamp: number;
  readonly time: string;
  readonly level: DemoLogLevel;
  readonly category: string;
  readonly subCategory: string;
  readonly message: string;

  constructor(timestamp: number, level: DemoLogLevel, category: string, subCategory: string, message: string) {
    this.timestamp = timestamp;
    this.time = LogEntry.formatTime(timestamp);
    this.level = level;
    this.category = category;
    this.subCategory = subCategory;
    this.message = message;
  }

  toDisplayLine(): string {
    if (this.subCategory.length > 0) {
      return `${this.time} | ${this.level} | ${this.category} | ${this.subCategory} | ${this.message}`;
    }
    return `${this.time} | ${this.level} | ${this.category} | ${this.message}`;
  }

  /**
   * 判断关键字是否匹配该日志条目
   *
   * 搜索范围包括：显示行、category、subCategory、message，以及带中括号的原始 tag 形式。
   * 这样用户输入 `[entry]`、`[ToBid]`、`[StrategyCache]` 或具体日志内容都能搜到。
   *
   * @param keyword 小写后的搜索关键字
   * @returns 是否匹配
   */
  matchesKeyword(keyword: string): boolean {
    if (keyword.length === 0) {
      return true;
    }
    const rawTag = this.subCategory.length > 0
      ? `[${this.category}] | ${this.subCategory}`
      : `[${this.category}]`;
    const sources = [
      this.toDisplayLine(),
      rawTag,
      this.category,
      this.subCategory,
      this.message,
    ];
    return sources.some((source) => source.toLowerCase().includes(keyword));
  }

  private static formatTime(timestamp: number): string {
    const date = new Date(timestamp);
    const pad = (value: number, length: number = 2): string => value.toString().padStart(length, '0');
    return `${pad(date.getHours())}:${pad(date.getMinutes())}:${pad(date.getSeconds())}:${pad(date.getMilliseconds(), 3)}`;
  }
}

export class LogLevelFilter {
  /** 显示全部级别 */
  static readonly ALL: number = 0;
  static readonly DEBUG: number = 1;
  static readonly INFO: number = 2;
  static readonly WARNING: number = 3;
  static readonly ERROR: number = 4;

  static orderOf(level: DemoLogLevel): number {
    switch (level) {
      case 'DEBUG':
        return LogLevelFilter.DEBUG;
      case 'INFO':
        return LogLevelFilter.INFO;
      case 'WARNING':
        return LogLevelFilter.WARNING;
      case 'ERROR':
        return LogLevelFilter.ERROR;
      default:
        return LogLevelFilter.DEBUG;
    }
  }

  static matches(level: DemoLogLevel, minLevel: number): boolean {
    if (minLevel === LogLevelFilter.ALL) {
      return true;
    }
    return LogLevelFilter.orderOf(level) >= minLevel;
  }
}
