import { util } from '@kit.ArkTS';
import { LedgerEntry } from './Workspace';
import { RecordDraft } from '../viewmodel/RecordDraft';

export interface TravelEntry extends LedgerEntry {
  location: string;
  endDate: string;
  photo: string;
}

function validTripDate(date: string): boolean {
  if (!/^(20\d\d|2100)-\d\d-\d\d$/.test(date)) {
    return false;
  }
  const timestamp = new Date(date);
  return Number.isFinite(timestamp.getTime()) && timestamp.toISOString().slice(0, 10) === date;
}

export function makeTravelEntry(draft: RecordDraft): TravelEntry {
  const title = draft.title.trim();
  const location = draft.location.trim();
  const date = draft.date.trim();
  const endDate = draft.endDate.trim();
  if (!title || title.length > 100) {
    throw new Error('请输入 1–100 个字符的旅行名称。');
  }
  if (!location || location.length > 120) {
    throw new Error('请输入 1–120 个字符的旅行地点。');
  }
  if (!validTripDate(date) || (endDate && !validTripDate(endDate))) {
    throw new Error('请选择 2000–2100 年之间的有效日期。');
  }
  if (endDate && endDate < date) {
    throw new Error('结束日期不能早于开始日期。');
  }
  if (draft.note.length > 1000) {
    throw new Error('备注最多 1000 个字符。');
  }
  return {
    id: draft.id || util.generateRandomUUID(), module: 'travel', title: title, date: date,
    location: location, endDate: endDate, note: draft.note.trim(), photo: draft.photo
  };
}
