// entry/src/main/ets/viewModels/DeviceInfoViewModel.ets
import { DeviceUtil, AppUtil, DisplayUtil, toast } from '@sigmob/common';
import { ZPRowConfig, ZPRowMode, ZPSessionConfig } from '../tools/from/ZPForm';
import { pasteboard } from '@kit.BasicServicesKit';

export class DeviceInfoViewModel {

  // ==================== 复制到剪贴板 ====================

  private copyToClipboard(label: string, value: string): void {
    try {
      const pasteData = pasteboard.createData(pasteboard.MIMETYPE_TEXT_PLAIN, value);
      const systemPasteboard = pasteboard.getSystemPasteboard();
      systemPasteboard.setData(pasteData);
      toast(`${label}已复制`);
    } catch (e) {
      toast('复制失败');
    }
  }

  // ==================== 设备基本信息 ====================

  buildBasicInfoSection(): ZPSessionConfig {
    const section = new ZPSessionConfig();
    section.header = '设备基本信息';
    section.configs = [
      new ZPRowConfig().title('品牌').mode(ZPRowMode.Text).value(DeviceUtil.brand),
      new ZPRowConfig().title('厂商').mode(ZPRowMode.Text).value(DeviceUtil.manufacture),
      new ZPRowConfig().title('产品系列').mode(ZPRowMode.Text).value(DeviceUtil.productSeries),
      new ZPRowConfig().title('外部名称').mode(ZPRowMode.Text).value(DeviceUtil.marketName),
      new ZPRowConfig().title('认证型号').mode(ZPRowMode.Text).value(DeviceUtil.productModel),
      new ZPRowConfig().title('软件型号').mode(ZPRowMode.Text).value(DeviceUtil.softwareModel),
      new ZPRowConfig().title('硬件版本').mode(ZPRowMode.Text).value(DeviceUtil.hardwareModel),
      new ZPRowConfig().title('设备类型').mode(ZPRowMode.Text).value(DeviceUtil.getDeviceTypeStr()),
      new ZPRowConfig().title('模拟器').mode(ZPRowMode.Text).value(DeviceUtil.isEmulator() ? '是' : '否'),
    ];
    return section;
  }

  // ==================== 系统信息 ====================

  buildSystemSection(): ZPSessionConfig {
    const section = new ZPSessionConfig();
    section.header = '系统信息';
    section.configs = [
      new ZPRowConfig().title('系统全名').mode(ZPRowMode.Text).value(DeviceUtil.osFullName),
      new ZPRowConfig().title('产品版本').mode(ZPRowMode.Text).value(DeviceUtil.displayVersion),
      new ZPRowConfig().title('发布类型').mode(ZPRowMode.Text).value(DeviceUtil.osReleaseType),
      new ZPRowConfig().title('版本号').mode(ZPRowMode.Text).value(DeviceUtil.osVersionString()),
      new ZPRowConfig()
        .title('API 版本')
        .mode(ZPRowMode.Text)
        .value(`${DeviceUtil.sdkApiVersion}`),
      new ZPRowConfig()
        .title('主版本')
        .mode(ZPRowMode.Text)
        .value(`${DeviceUtil.majorVersion}`),
      new ZPRowConfig()
        .title('次版本')
        .mode(ZPRowMode.Text)
        .value(`${DeviceUtil.seniorVersion}`),
      new ZPRowConfig()
        .title('Feature 版本')
        .mode(ZPRowMode.Text)
        .value(`${DeviceUtil.featureVersion}`),
      new ZPRowConfig()
        .title('Build 版本')
        .mode(ZPRowMode.Text)
        .value(`${DeviceUtil.buildVersion}`),
    ];
    return section;
  }

  // ==================== 屏幕与显示 ====================

  buildDisplaySection(): ZPSessionConfig {
    const section = new ZPSessionConfig();
    section.header = '屏幕与显示';
    section.configs = [
      new ZPRowConfig()
        .title('分辨率(px)')
        .mode(ZPRowMode.Text)
        .value(`${DisplayUtil.width()} × ${DisplayUtil.height()}`),
      new ZPRowConfig()
        .title('分辨率(vp)')
        .mode(ZPRowMode.Text)
        .value(`${DisplayUtil.cwidth()} × ${DisplayUtil.cheight()}`),
      new ZPRowConfig()
        .title('屏幕密度 DPI')
        .mode(ZPRowMode.Text)
        .value(`${DisplayUtil.densityDPI()}`),
      new ZPRowConfig()
        .title('逻辑密度')
        .mode(ZPRowMode.Text)
        .value(`${DisplayUtil.densityPixels()}`),
      new ZPRowConfig()
        .title('字体缩放')
        .mode(ZPRowMode.Text)
        .value(`${DisplayUtil.scaledDensity()}`),
      new ZPRowConfig()
        .title('刷新率')
        .mode(ZPRowMode.Text)
        .value(`${DisplayUtil.refreshRate()} Hz`),
      new ZPRowConfig().title('显示设备名').mode(ZPRowMode.Text).value(DisplayUtil.displayName()),
      new ZPRowConfig().title('可折叠').mode(ZPRowMode.Text).value(DisplayUtil.isFoldable() ? '是' : '否'),
    ];
    return section;
  }

  // ==================== 标识符 ====================

  async buildIdentifierSection(): Promise<ZPSessionConfig> {
    const section = new ZPSessionConfig();
    section.header = '设备标识符（点击复制）';
    let oaid: string = '—';
    try {
      oaid = await DeviceUtil.getOAID();
    } catch (e) {
      oaid = '获取失败';
    }
    section.configs = [
      new ZPRowConfig()
        .title('ODID').mode(ZPRowMode.Text).value(DeviceUtil.ODID || '—')
        .onClick(() => this.copyToClipboard('ODID', DeviceUtil.ODID || '—')),
      new ZPRowConfig()
        .title('OAID').mode(ZPRowMode.Text).value(oaid)
        .onClick(() => this.copyToClipboard('OAID', oaid)),
      new ZPRowConfig()
        .title('设备 ID').mode(ZPRowMode.Text).value(DeviceUtil.getDeviceId())
        .onClick(() => this.copyToClipboard('设备 ID', DeviceUtil.getDeviceId())),
      new ZPRowConfig()
        .title('MFID').mode(ZPRowMode.Text).value(DeviceUtil.getMFID())
        .onClick(() => this.copyToClipboard('MFID', DeviceUtil.getMFID())),
    ];
    return section;
  }

  // ==================== 应用信息 ====================

  buildAppSection(): ZPSessionConfig {
    const section = new ZPSessionConfig();
    section.header = '应用信息';
    section.configs = [
      new ZPRowConfig().title('包名').mode(ZPRowMode.Text).value(AppUtil.bundleName()),
      new ZPRowConfig()
        .title('版本号')
        .mode(ZPRowMode.Text)
        .value(`${AppUtil.versionCode()}`),
      new ZPRowConfig().title('版本名').mode(ZPRowMode.Text).value(AppUtil.versionName()),
      new ZPRowConfig().title('目标 SDK').mode(ZPRowMode.Text).value(`${AppUtil.getTargetVersion()}`),
      new ZPRowConfig().title('供应商').mode(ZPRowMode.Text).value(AppUtil.vendor()),
      new ZPRowConfig().title('会话 ID').mode(ZPRowMode.Text).value(AppUtil.sessionId),
    ];
    return section;
  }

  // ==================== 运行时状态 ====================

  buildRuntimeSection(): ZPSessionConfig {
    const chargingStatusMap: Record<number, string> = {
      0: '未知', 1: '放电中', 2: '充电中', 3: '已充满',
    };
    const chargingStr = chargingStatusMap[DeviceUtil.batteryChargingStatus()] ?? '未知';

    const totalMemGB = (DeviceUtil.getSystemTotalMem() / (1024 * 1024 * 1024)).toFixed(2);
    const freeSizeGB = (DeviceUtil.getFreeSizeSync('/data') / (1024 * 1024 * 1024)).toFixed(2);
    const totalSizeGB = (DeviceUtil.getTotalSizeSync('/data') / (1024 * 1024 * 1024)).toFixed(2);

    const section = new ZPSessionConfig();
    section.header = '运行时状态';
    section.configs = [
      new ZPRowConfig()
        .title('电池电量')
        .mode(ZPRowMode.Text)
        .value(`${DeviceUtil.batterySOC}%`),
      new ZPRowConfig().title('充电状态').mode(ZPRowMode.Text).value(chargingStr),
      new ZPRowConfig().title('低电量').mode(ZPRowMode.Text).value(DeviceUtil.batteryLevelLow() ? '是' : '否'),
      new ZPRowConfig()
        .title('总内存')
        .mode(ZPRowMode.Text)
        .value(`${totalMemGB} GB`),
      new ZPRowConfig()
        .title('存储空间')
        .mode(ZPRowMode.Text)
        .value(`总共 ${totalSizeGB} GB / 可用 ${freeSizeGB} GB`),
      new ZPRowConfig().title('系统语言').mode(ZPRowMode.Text).value(DeviceUtil.systemLanguage()),
      new ZPRowConfig().title('系统地区').mode(ZPRowMode.Text).value(DeviceUtil.systemRegin()),
      new ZPRowConfig().title('时区').mode(ZPRowMode.Text).value(DeviceUtil.getTimezone()),
      new ZPRowConfig()
        .title('UTC 偏移(秒)')
        .mode(ZPRowMode.Text)
        .value(`${DeviceUtil.systemTimeZoneRawOffset()}`),
      new ZPRowConfig()
        .title('SIM 卡槽')
        .mode(ZPRowMode.Text)
        .value(`${DeviceUtil.getPrimarySlotIdSync()}`),
      new ZPRowConfig().title('运营商').mode(ZPRowMode.Text).value(DeviceUtil.getOperatorName() || '—'),
      new ZPRowConfig().title('SIM PLMN').mode(ZPRowMode.Text).value(DeviceUtil.simPLMN() || '—'),
    ];
    return section;
  }

  // ==================== 构建全部 Section ====================

  async buildAllSections(): Promise<ZPSessionConfig[]> {
    return [
      this.buildBasicInfoSection(),
      this.buildSystemSection(),
      this.buildDisplaySection(),
      await this.buildIdentifierSection(),
      this.buildAppSection(),
      this.buildRuntimeSection(),
    ];
  }
}
