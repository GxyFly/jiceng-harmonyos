import { TravelEntry } from '../domain/Travel';

export class ModuleOption {
  id: string;
  label: string;

  constructor(id: string, label: string) {
    this.id = id;
    this.label = label;
  }
}

export class HomeOption {
  id: string;
  module: string;
  kind: string;
  label: string;
  moduleName: string;
  enabled: boolean;

  constructor(id: string, module: string, kind: string, label: string, moduleName: string, enabled: boolean) {
    this.id = id;
    this.module = module;
    this.kind = kind;
    this.label = label;
    this.moduleName = moduleName;
    this.enabled = enabled;
  }
}

export class CardDisplay {
  id: string;
  module: string;
  kind: string;
  title: string;
  badge: string;
  period: string;
  amount: string;
  secondary: string;
  comparison: string;

  constructor(id: string, module: string, kind: string, title: string,
    badge: string = '', period: string = '', amount: string = '', secondary: string = '', comparison: string = '') {
    this.id = id;
    this.module = module;
    this.kind = kind;
    this.title = title;
    this.badge = badge;
    this.period = period;
    this.amount = amount;
    this.secondary = secondary;
    this.comparison = comparison;
  }
}

export class RecordItem {
  id: string;
  title: string;
  subtitle: string;
  amount: string;

  constructor(id: string, title: string, subtitle: string, amount: string = '') {
    this.id = id;
    this.title = title;
    this.subtitle = subtitle;
    this.amount = amount;
  }
}

export class CompositionItem {
  key: string;
  label: string;
  value: string;
  weight: number;

  constructor(key: string, label: string, value: string, weight: number) {
    this.key = key;
    this.label = label;
    this.value = value;
    this.weight = weight;
  }
}

export class CompositionDisplay {
  gross: string;
  segments: CompositionItem[];

  constructor(gross: string, segments: CompositionItem[]) {
    this.gross = gross;
    this.segments = segments;
  }
}

export class MetricItem {
  label: string;
  value: string;

  constructor(label: string, value: string) {
    this.label = label;
    this.value = value;
  }
}

export class PeriodSelection {
  year: number;
  month: number;

  constructor(year: number, month: number) {
    this.year = year;
    this.month = month;
  }
}

export function formatMoney(cents: number): string {
  const units = (cents / 100).toFixed(2).split('.');
  return `¥${units[0].replace(/\B(?=(\d{3})+(?!\d))/g, ',')}.${units[1]}`;
}

export function formatDate(date: Date): string {
  return `${date.getFullYear()}-${String(date.getMonth() + 1).padStart(2, '0')}-${String(date.getDate()).padStart(2, '0')}`;
}

export function travelSubtitle(entry: TravelEntry): string {
  const start = entry.date.replace(/-/g, '.');
  const range = entry.endDate && entry.endDate !== entry.date ? start + '–' + entry.endDate.replace(/-/g, '.') : start;
  return entry.location + ' · ' + range;
}

export function growth(current: number, previous: number, period: string): string {
  if (previous <= 0) {
    return `暂无${period}对比数据`;
  }
  const value = (current / previous - 1) * 100;
  return `${value > 0 ? '+' : ''}${value.toFixed(1)}% 较${period}`;
}
