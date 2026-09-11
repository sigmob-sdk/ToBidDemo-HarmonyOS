import { App, SlotId } from '../models/App';
import { ModeType } from '../tools/from/SelectorList';

export interface GroupKv {
  key: string;
  value: string;
}

export function placementOptions(): ModeType[] {
  const seen = new Set<string>();
  const options: ModeType[] = [];
  let idx = 0;
  const slots: SlotId[] = App.load().slotIds;
  for (const slot of slots) {
    if (!seen.has(slot.adSlotId)) {
      seen.add(slot.adSlotId);
      options.push({
        id: idx++,
        name: slot.displayName() + ' (' + adTypeName(slot.adType) + ')',
        value: slot.adSlotId,
      });
    }
  }
  return options;
}

function adTypeName(adType: number): string {
  switch (adType) {
    case 1: return '激励视频';
    case 2: return '开屏';
    case 4:
    case 6: return '插屏';
    case 5: return '原生';
    case 7: return 'Banner';
    default: return '未知';
  }
}
