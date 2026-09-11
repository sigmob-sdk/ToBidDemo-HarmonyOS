import { common } from '@kit.AbilityKit';
import { Constants } from '../constants/Constants';

export class GlobalContext {

  private constructor() {}

  private static instance: GlobalContext;

  private _objects = new Map<string, Object>();

  public static getContext(): GlobalContext {
    if (!GlobalContext.instance) {
      GlobalContext.instance = new GlobalContext();
    }
    return GlobalContext.instance;
  }

  getObject(value: string): Object | undefined {
    return this._objects.get(value);
  }

  setObject(key: string, objectClass: Object): void {
    this._objects.set(key, objectClass);
  }

  public get<T>(key: string): T {
    return this._objects.get(key) as T;
  }

  context(): common.UIAbilityContext {
    return this.getObject(Constants.CONTEXT) as common.UIAbilityContext;
  }
}
