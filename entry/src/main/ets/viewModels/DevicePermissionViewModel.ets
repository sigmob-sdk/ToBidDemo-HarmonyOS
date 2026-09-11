// entry/src/main/ets/viewModels/DevicePermissionViewModel.ets
import { abilityAccessCtrl, bundleManager, Permissions, common } from '@kit.AbilityKit';
import { ZPRowConfig, ZPRowMode, ZPSessionConfig } from '../tools/from/ZPForm';

interface PermissionItem {
  permission: Permissions;
  label: string;
  isUserGrant: boolean;
}

export class DevicePermissionViewModel {
  private permissions: PermissionItem[] = [
    { permission: 'ohos.permission.APP_TRACKING_CONSENT', label: '应用追踪', isUserGrant: true },
    { permission: 'ohos.permission.APPROXIMATELY_LOCATION', label: '粗略位置', isUserGrant: true },
    { permission: 'ohos.permission.INTERNET', label: '网络访问', isUserGrant: false },
    { permission: 'ohos.permission.ACCELEROMETER', label: '加速度传感器', isUserGrant: false },
    { permission: 'ohos.permission.VIBRATE', label: '振动', isUserGrant: false },
    { permission: 'ohos.permission.GET_WIFI_INFO', label: 'WiFi信息', isUserGrant: false },
    { permission: 'ohos.permission.GET_NETWORK_INFO', label: '网络信息', isUserGrant: false },
    { permission: 'ohos.permission.STORE_PERSISTENT_DATA', label: '持久化存储', isUserGrant: false },
  ];

  private checkPermission(permission: Permissions): boolean {
    try {
      const bundleInfo = bundleManager.getBundleInfoForSelfSync(
        bundleManager.BundleFlag.GET_BUNDLE_INFO_WITH_APPLICATION
      );
      const tokenId = bundleInfo.appInfo.accessTokenId;
      const atManager = abilityAccessCtrl.createAtManager();
      const status = atManager.checkAccessTokenSync(tokenId, permission);
      return status === abilityAccessCtrl.GrantStatus.PERMISSION_GRANTED;
    } catch {
      return false;
    }
  }

  async requestPermission(context: common.UIAbilityContext, permission: Permissions): Promise<boolean> {
    try {
      const atManager = abilityAccessCtrl.createAtManager();
      const result = await atManager.requestPermissionsFromUser(context, [permission]);
      return result.authResults[0] === 0;
    } catch {
      return false;
    }
  }

  buildUserGrantSection(onRequestPermission: (permission: Permissions) => void): ZPSessionConfig {
    const section = new ZPSessionConfig();
    section.header = '用户授权权限（点击可申请）';
    const userGrants = this.permissions.filter(p => p.isUserGrant);
    for (const item of userGrants) {
      const granted = this.checkPermission(item.permission);
      section.configs.push(
        new ZPRowConfig()
          .title(item.label)
          .mode(ZPRowMode.None)
          .detail(granted ? '已授权' : '已拒绝')
          .onClick(() => {
            onRequestPermission(item.permission);
          })
      );
    }
    return section;
  }

  buildSystemGrantSection(): ZPSessionConfig {
    const section = new ZPSessionConfig();
    section.header = '系统授权权限';
    const systemGrants = this.permissions.filter(p => !p.isUserGrant);
    for (const item of systemGrants) {
      const granted = this.checkPermission(item.permission);
      section.configs.push(
        new ZPRowConfig()
          .title(item.label)
          .mode(ZPRowMode.Text)
          .value(granted ? '已授权' : '未授权')
      );
    }
    return section;
  }

  getUserGrantPermissions(): PermissionItem[] {
    return this.permissions.filter(p => p.isUserGrant);
  }
}
