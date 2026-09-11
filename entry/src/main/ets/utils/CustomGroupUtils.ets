import { HashMap } from '@kit.ArkTS';

/** 仅当前进程有效，重启后清空 */
const appGroup: HashMap<string, string> = new HashMap();
const slotGroup: HashMap<string, HashMap<string, string>> = new HashMap();
const instanceGroup: HashMap<string, HashMap<string, string>> = new HashMap();

export function getAppCustomGroup(): Record<string, string> {
  return hashMapToRecord(appGroup);
}

export function putAppCustomGroup(key: string, value: string): void {
  appGroup.set(key, value);
}

export function removeAppCustomGroup(key: string): void {
  if (appGroup.hasKey(key)) {
    appGroup.remove(key);
  }
}

export function getSlotCustomGroupMap(): Record<string, Record<string, string>> {
  const out: Record<string, Record<string, string>> = {};
  slotGroup.forEach((value: HashMap<string, string>, placementId: string) => {
    out[placementId] = hashMapToRecord(value);
  });
  return out;
}

export function getSlotCustomGroup(placementId: string): Record<string, string> {
  if (!slotGroup.hasKey(placementId)) {
    return {};
  }
  const group = slotGroup.get(placementId);
  if (!group) {
    return {};
  }
  return hashMapToRecord(group);
}

export function putSlotCustomGroup(placementId: string, key: string, value: string): void {
  let group: HashMap<string, string> | undefined = undefined;
  if (slotGroup.hasKey(placementId)) {
    group = slotGroup.get(placementId);
  }
  if (!group) {
    group = new HashMap();
    slotGroup.set(placementId, group);
  }
  group.set(key, value);
}

export function removeSlotCustomGroup(placementId: string, key: string): void {
  if (!slotGroup.hasKey(placementId)) {
    return;
  }
  const group = slotGroup.get(placementId);
  if (!group) {
    return;
  }
  if (group.hasKey(key)) {
    group.remove(key);
  }
}

export function getInstanceCustomGroup(placementId: string): Record<string, string> {
  if (!instanceGroup.hasKey(placementId)) {
    return {};
  }
  const group = instanceGroup.get(placementId);
  if (!group) {
    return {};
  }
  return hashMapToRecord(group);
}

export function putInstanceCustomGroup(placementId: string, key: string, value: string): void {
  let group: HashMap<string, string> | undefined = undefined;
  if (instanceGroup.hasKey(placementId)) {
    group = instanceGroup.get(placementId);
  }
  if (!group) {
    group = new HashMap();
    instanceGroup.set(placementId, group);
  }
  group.set(key, value);
}

export function removeInstanceCustomGroup(placementId: string, key: string): void {
  if (!instanceGroup.hasKey(placementId)) {
    return;
  }
  const group = instanceGroup.get(placementId);
  if (!group) {
    return;
  }
  if (group.hasKey(key)) {
    group.remove(key);
  }
}

function hashMapToRecord(map: HashMap<string, string>): Record<string, string> {
  const out: Record<string, string> = {};
  map.forEach((val: string, key: string) => {
    out[key] = val;
  });
  return out;
}
