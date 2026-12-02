import { LedgerEntry } from './Workspace';

export interface TravelEntry extends LedgerEntry {
  location: string;
  endDate: string;
  photo: string;
}

export interface TravelInput {
  id: string;
  title: string;
  location: string;
  date: string;
  endDate: string;
  note: string;
  photo: string;
}

function validTripDate(date: string): boolean {
  if (!/^(20\d\d|2100)-\d\d-\d\d$/.test(date)) {
    return false;
  }
  const timestamp = new Date(date);
  return Number.isFinite(timestamp.getTime()) && timestamp.toISOString().slice(0, 10) === date;
}

export function makeTravelEntry(input: TravelInput): TravelEntry {
  const title = input.title.trim();
  const location = input.location.trim();
  const date = input.date.trim();
  const endDate = input.endDate.trim();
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
  if (input.note.length > 1000) {
    throw new Error('备注最多 1000 个字符。');
  }
  return {
    id: input.id, module: 'travel', title: title, date: date,
    location: location, endDate: endDate, note: input.note.trim(), photo: input.photo
  };
}
