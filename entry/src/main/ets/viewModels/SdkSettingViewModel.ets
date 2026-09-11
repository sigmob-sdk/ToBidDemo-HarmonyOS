// entry/src/main/ets/viewModels/SdkSettingViewModel.ets
import { App } from '../models/App';
import { ZPRowConfig, ZPRowMode, ZPSessionConfig } from '../tools/from/ZPForm';
import { ModeType } from '../tools/from/SelectorList';
import { SDK } from '../ads/initialized/Index';
import { ToBidAdSDK } from '@tobid/adsdk';

export class SdkSettingViewModel {
  app: App;

  constructor() {
    this.app = App.load();
  }

  /** 保存当前 app 状态 */
  save(): void {
    this.app.save();
  }

  // ── 分组1：基础行为 ────────────────────────────────────────────────

  buildBasicSection(): ZPSessionConfig {
    const session = new ZPSessionConfig();
    session.header = '基础行为';

    // userId
    session.configs.push(
      new ZPRowConfig()
        .title('用户ID (userId)')
        .mode(ZPRowMode.TextInput)
        .placeholder('可空')
        .value(this.app.other.userId ?? '')
        .onValueChanged((v) => {
          this.app.other.userId = v as string || undefined;
        })
    );

    // adult
    session.configs.push(
      new ZPRowConfig()
        .title('成年人标识 (adult)')
        .titleWidth('50%')
        .mode(ZPRowMode.Selector)
        .datas(this.adultOptions())
        .value(this.app.other.adult !== undefined ? this.app.other.adult : -1)
        .onValueChanged((v) => {
          const id = (v as ModeType).id;
          this.app.other.adult = id === -1 ? undefined : id;
        })
    );

    // personalized
    session.configs.push(
      new ZPRowConfig()
        .title('个性化广告 (personalized)')
        .titleWidth('50%')
        .mode(ZPRowMode.Selector)
        .datas(this.personalizedOptions())
        .value(this.app.other.personalized !== undefined ? this.app.other.personalized : -1)
        .onValueChanged((v) => {
          const id = (v as ModeType).id;
          this.app.other.personalized = id === -1 ? undefined : id;
        })
    );

    // userAge
    session.configs.push(
      new ZPRowConfig()
        .title('用户年龄 (userAge)')
        .mode(ZPRowMode.TextInput)
        .placeholder('可空，输入数字')
        .value(this.app.other.userAge !== undefined ? `${this.app.other.userAge}` : '')
        .onValueChanged((v) => {
          const num = Number(v as string);
          this.app.other.userAge = isNaN(num) || (v as string) === '' ? undefined : num;
        })
    );

    // 对齐 iOS SDKParamsToolViewController：是否允许推荐程序化广告
    session.configs.push(
      new ZPRowConfig()
        .title('允许推荐程序化广告')
        .mode(ZPRowMode.Switch)
        .value((this.app.other.programmaticRecommend ?? true) as boolean)
        .onValueChanged((v) => {
          const enabled = v as boolean;
          this.app.other.programmaticRecommend = enabled;
          ToBidAdSDK.setProgrammaticRecommend(enabled);
        })
    );

    return session;
  }

  // ── 分组2：隐私与权限 ─────────────────────────────────────────────

  buildPrivacySection(onRebuild: () => void): ZPSessionConfig {
    const session = new ZPSessionConfig();
    session.header = '隐私与权限';

    // isCanUseOaid
    session.configs.push(
      new ZPRowConfig()
        .title('允许获取系统OAID')
        .mode(ZPRowMode.Switch)
        .value(this.app.other.isCanUseOaid ?? true)
        .onValueChanged((v) => {
          const enabled = v as boolean;
          if ((this.app.other.isCanUseOaid ?? true) === enabled) {
            return;
          }
          this.app.other.isCanUseOaid = enabled;
          onRebuild();
        })
    );

    // customOaid（当 isCanUseOaid=false 时激活）
    const oaidEnabled = this.app.other.isCanUseOaid ?? true;
    session.configs.push(
      new ZPRowConfig()
        .title('↳ 自定义OAID')
        .mode(ZPRowMode.TextInput)
        .placeholder(oaidEnabled ? '关闭系统OAID，然后填写' : '填写自定义OAID')
        .value(this.app.other.customOaid ?? '')
        .onValueChanged((v) => {
          this.app.other.customOaid = (v as string) || undefined;
        })
    );

    // isCanUseLocation
    session.configs.push(
      new ZPRowConfig()
        .title('允许获取系统位置')
        .mode(ZPRowMode.Switch)
        .value(this.app.other.isCanUseLocation ?? true)
        .onValueChanged((v) => {
          const enabled = v as boolean;
          if ((this.app.other.isCanUseLocation ?? true) === enabled) {
            return;
          }
          this.app.other.isCanUseLocation = enabled;
          onRebuild();
        })
    );

    // customLatitude
    const isCanUseLocation = this.app.other.isCanUseLocation ?? true;
    session.configs.push(
      new ZPRowConfig()
        .title('↳ 自定义纬度 (lat)')
        .mode(ZPRowMode.TextInput)
        .placeholder(isCanUseLocation ? '关闭系统位置，然后填写' : '填写自定义纬度')
        .value(this.app.other.customLatitude !== undefined ? `${this.app.other.customLatitude}` : '')
        .onValueChanged((v) => {
          const num = parseFloat(v as string);
          this.app.other.customLatitude = isNaN(num) ? undefined : num;
        })
    );

    // customLongitude
    session.configs.push(
      new ZPRowConfig()
        .title('↳ 自定义经度 (lon)')
        .mode(ZPRowMode.TextInput)
        .placeholder(isCanUseLocation ? '关闭系统位置，然后填写' : '填写自定义经度')
        .value(this.app.other.customLongitude !== undefined ? `${this.app.other.customLongitude}` : '')
        .onValueChanged((v) => {
          const num = parseFloat(v as string);
          this.app.other.customLongitude = isNaN(num) ? undefined : num;
        })
    );

    // isCanUseSensor
    session.configs.push(
      new ZPRowConfig()
        .title('允许使用传感器')
        .mode(ZPRowMode.Switch)
        .value(this.app.other.isCanUseSensor ?? true)
        .onValueChanged((v) => {
          this.app.other.isCanUseSensor = v as boolean;
        })
    );

    // 对齐 iOS PrivacyToolViewController
    session.configs.push(
      new ZPRowConfig()
        .title('打开个人信息查询与删除页面')
        .mode(ZPRowMode.None)
        .detail('需 SDK 初始化成功后')
        .onClick(() => {
          ToBidAdSDK.openPrivacyView();
        })
    );

    return session;
  }

  // ── 分组3：广告加载行为 ───────────────────────────────────────────

  buildLoadSection(): ZPSessionConfig {
    const session = new ZPSessionConfig();
    session.header = '广告加载行为';
    session.footer = '原转自定义模板开关在广告加载时生效，变更后需重新加载广告';

    session.configs.push(
      new ZPRowConfig()
        .title('播放中自动加载 (playingLoad)')
        .mode(ZPRowMode.Switch)
        .value(this.app.other.playingLoad ?? false)
        .onValueChanged((v) => {
          this.app.other.playingLoad = v as boolean;
        })
    );

    // 原转广告（原生转激励/插屏/开屏/Banner）使用开发者自定义模板
    session.configs.push(
      new ZPRowConfig()
        .title('原转使用开发者自定义模板')
        .mode(ZPRowMode.Switch)
        .value(this.app.other.useCustomNativeTemplate ?? false)
        .onValueChanged((v) => {
          this.app.other.useCustomNativeTemplate = v as boolean;
        })
    );

    session.configs.push(
      new ZPRowConfig()
        .title('加载数量 (loadCount)')
        .mode(ZPRowMode.TextInput)
        .placeholder('默认 1')
        .value(this.app.other.loadCount !== undefined ? `${this.app.other.loadCount}` : '')
        .onValueChanged((v) => {
          const num = Number(v as string);
          this.app.other.loadCount = isNaN(num) || (v as string) === '' ? undefined : num;
        })
    );

    session.configs.push(
      new ZPRowConfig()
        .title('场景ID (sceneId)')
        .mode(ZPRowMode.TextInput)
        .placeholder('可空')
        .value(this.app.other.sceneId ?? '')
        .onValueChanged((v) => {
          this.app.other.sceneId = (v as string) || undefined;
        })
    );

    session.configs.push(
      new ZPRowConfig()
        .title('场景描述 (sceneDesc)')
        .mode(ZPRowMode.TextInput)
        .placeholder('可空')
        .value(this.app.other.sceneDesc ?? '')
        .onValueChanged((v) => {
          this.app.other.sceneDesc = (v as string) || undefined;
        })
    );

    return session;
  }

  // ── 分组4：高级设置 ───────────────────────────────────────────────

  buildAdvancedSection(
    onPreInitEdit: () => void,
    onFilterEdit: () => void,
    onRemoveFilterByPlacementId: () => void,
    onRemoveAllFilters: () => void,
    onAppGroupEdit: () => void,
    onSlotGroupEdit: () => void,
    onRebuild: () => void
  ): ZPSessionConfig {
    const session = new ZPSessionConfig();
    session.header = '高级设置';
    session.footer = '自定义分组仅本次进程有效；应用级/广告位级需点「应用 Group」，Load 级在各广告页配置';

    // 预初始化 - 开关
    const preInitEnabled = this.app.other.enablePreInitSdk ?? false;
    session.configs.push(
      new ZPRowConfig()
        .title('启用渠道预初始化')
        .mode(ZPRowMode.Switch)
        .value(preInitEnabled)
        .onValueChanged((v) => {
          this.app.other.enablePreInitSdk = v as boolean;
          this.app.save();
          onRebuild();
        })
    );

    // 预初始化 - 仅开关开启时展示渠道配置入口
    if (preInitEnabled) {
      const preInitCount = this.countPreInitSdks();
      session.configs.push(
        new ZPRowConfig()
          .title('渠道配置')
          .mode(ZPRowMode.None)
          .detail(preInitCount > 0 ? `${preInitCount} 个渠道` : '未配置')
          .onClick(() => onPreInitEdit())
      );
    }

    // 过滤器 - 开关
    session.configs.push(
      new ZPRowConfig()
        .title('启用广告源过滤')
        .mode(ZPRowMode.Switch)
        .value(this.app.other.enableFilter ?? false)
        .onValueChanged((v) => {
          this.app.other.enableFilter = v as boolean;
          this.app.save();
          // 开关变更后立即同步到 SDK，无需重启
          SDK.getShared().syncFilters();
          onRebuild();
        })
    );

    // 过滤器 - 编辑跳转
    const filterEnabled = this.app.other.enableFilter ?? false;
    const filterCount = this.countFilterRules();
    session.configs.push(
      new ZPRowConfig()
        .title('过滤规则（广告位级）')
        .mode(ZPRowMode.None)
        .detail(filterEnabled ? (filterCount > 0 ? `${filterCount} 个条件组` : '未配置') : '（请先开启上方开关）')
        .onClick(() => onFilterEdit())
    );

    // 过滤器 - 按广告位 ID 移除（仅开启过滤后展示）
    if (filterEnabled) {
      session.configs.push(
        new ZPRowConfig()
          .title('移除指定广告位过滤')
          .mode(ZPRowMode.None)
          .detail('输入 placementId 后移除')
          .onClick(() => onRemoveFilterByPlacementId())
      );
    }

    // 过滤器 - 移除全部（广告位级本地配置 + SDK 全局过滤 + 对象级本地配置）
    session.configs.push(
      new ZPRowConfig()
        .title('移除所有过滤条件')
        .mode(ZPRowMode.None)
        .detail(this.hasAnyFilterConfig() ? '清空本地与 SDK 过滤' : '当前无配置')
        .onClick(() => onRemoveAllFilters())
    );

    session.configs.push(
      new ZPRowConfig()
        .title('应用级自定义分组')
        .mode(ZPRowMode.None)
        .onClick(() => onAppGroupEdit())
    );
    session.configs.push(
      new ZPRowConfig()
        .title('广告位级自定义分组')
        .mode(ZPRowMode.None)
        .onClick(() => onSlotGroupEdit())
    );


    return session;
  }

  /** 清空广告位级 / 对象级本地过滤配置，并清除 SDK 全局过滤器 */
  removeAllFilters(): void {
    this.app.other.filterDatas = undefined;
    this.app.other.instanceFilterDatas = undefined;
    this.app.save();
    SDK.getShared().syncFilters();
  }

  private hasAnyFilterConfig(): boolean {
    return this.countFilterRules() > 0 || this.countInstanceFilterRules() > 0;
  }

  private countInstanceFilterRules(): number {
    if (!this.app.other.instanceFilterDatas) {
      return 0;
    }
    try {
      return (JSON.parse(this.app.other.instanceFilterDatas) as object[]).length;
    } catch {
      return 0;
    }
  }

  // ── 辅助数据 ──────────────────────────────────────────────────────

  private adultOptions(): ModeType[] {
    return [
      { id: -1, name: '未使用 (unuse)' },
      { id: 0, name: '成年人 (adult)' },
      { id: 1, name: '儿童 (child)' },
    ];
  }

  private personalizedOptions(): ModeType[] {
    return [
      { id: -1, name: '未使用 (unuse)' },
      { id: 0, name: '开启个性化推荐 (on)' },
      { id: 1, name: '关闭个性化推荐 (off)' },
    ];
  }

  private countPreInitSdks(): number {
    if (!this.app.other.preInitSdkDatas) {
      return 0;
    }
    try {
      return (JSON.parse(this.app.other.preInitSdkDatas) as object[]).length;
    } catch {
      return 0;
    }
  }

  private countFilterRules(): number {
    if (!this.app.other.filterDatas) {
      return 0;
    }
    try {
      return (JSON.parse(this.app.other.filterDatas) as object[]).length;
    } catch {
      return 0;
    }
  }
}
