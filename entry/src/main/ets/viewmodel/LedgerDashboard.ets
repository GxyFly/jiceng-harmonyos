import { LedgerEntry, SalaryRecord, Workspace } from '../domain/Workspace';
import { salaryPeriodId } from '../domain/SalaryRules';
import { TravelEntry } from '../domain/Travel';
import { CardDisplay, CompositionDisplay, CompositionItem, formatMoney, growth, MetricItem, PeriodSelection,
  RecordItem } from './LedgerPresentation';
import { TrendPoint } from './TrendPoint';

export function monthOptions(data: Workspace, module: string, chosen: PeriodSelection): PeriodSelection[] {
  const periods = new Map<number, PeriodSelection>();
  const now = new Date();
  periods.set(now.getFullYear() * 100 + now.getMonth() + 1, new PeriodSelection(now.getFullYear(), now.getMonth() + 1));
  periods.set(chosen.year * 100 + chosen.month, chosen);
  if (module === 'salary') {
    for (const row of data.salary) {
      if (row.month > 0) {
        periods.set(row.year * 100 + row.month, new PeriodSelection(row.year, row.month));
      }
    }
  } else {
    for (const row of data.entries) {
      if (row.module === module) {
        const year = Number(row.date.slice(0, 4));
        const month = Number(row.date.slice(5, 7));
        periods.set(year * 100 + month, new PeriodSelection(year, month));
      }
    }
  }
  return Array.from(periods.values()).sort((left: PeriodSelection, right: PeriodSelection) =>
    right.year - left.year || right.month - left.month);
}

export function availableYears(data: Workspace, module: string, selectedYear: number): number[] {
  const years = new Set<number>();
  years.add(new Date().getFullYear());
  years.add(selectedYear);
  if (module === 'salary') {
    for (const row of data.salary) {
      years.add(row.year);
    }
  } else {
    for (const row of data.entries) {
      if (row.module === module) {
        years.add(Number(row.date.slice(0, 4)));
      }
    }
  }
  return Array.from(years).sort((left: number, right: number) => right - left);
}

export function cardTitle(module: string, kind: string): string {
  if (kind === 'gallery') {
    return '旅行画廊';
  }
  if (kind === 'monthly') {
    return module === 'salary' ? '月度实发' : '本月记录';
  }
  if (kind === 'annual') {
    return '年度汇总';
  }
  if (kind === 'composition') {
    return '工资构成';
  }
  if (kind === 'recent') {
    return '最近记录';
  }
  if (kind === 'bonus') {
    return '年终奖';
  }
  return module === 'salary' ? (kind === 'line' ? '实发折线趋势' : '月度实发柱状图') :
    (kind === 'line' ? '记录折线趋势' : '月度记录柱状图');
}

function salaryFor(data: Workspace, year: number, month: number): SalaryRecord | undefined {
  return data.salary.find((row: SalaryRecord) => row.year === year && row.month === month);
}

function entryCount(data: Workspace, module: string, prefix: string): number {
  return data.entries.filter((row: LedgerEntry) => row.module === module && row.date.startsWith(prefix)).length;
}

function monthlySummary(data: Workspace, card: CardDisplay, period: PeriodSelection): void {
  card.period = `${period.year} 年 ${period.month} 月`;
  if (card.module !== 'salary') {
    const count = entryCount(data, card.module, salaryPeriodId(period.year, period.month));
    card.amount = `${count} 条`;
    card.comparison = count === 0 ? '本月暂无记录' : '';
    return;
  }

  const row = salaryFor(data, period.year, period.month);
  if (!row) {
    card.amount = '—';
    card.comparison = '本月暂无工资记录';
    return;
  }
  const prior = new Date(period.year, period.month - 2, 1);
  const previous = salaryFor(data, prior.getFullYear(), prior.getMonth() + 1)?.net ?? 0;
  card.amount = formatMoney(row.net);
  card.secondary = `税前收入 ${formatMoney(row.gross)}`;
  card.comparison = previous > 0 ? growth(row.net, previous, '上月') : '暂无可比较的上月记录';
}

function annualSummary(data: Workspace, card: CardDisplay, year: number): void {
  card.period = `${year} 年`;
  if (card.module !== 'salary') {
    const current = entryCount(data, card.module, String(year));
    const previous = entryCount(data, card.module, String(year - 1));
    card.amount = `${current} 条`;
    card.comparison = current && previous ? growth(current, previous, '上年') : '暂无上年可比数据';
    return;
  }

  const current = data.salary.filter((row: SalaryRecord) => row.year === year);
  const net = current.reduce((sum: number, row: SalaryRecord) => sum + row.net, 0);
  const gross = current.reduce((sum: number, row: SalaryRecord) => sum + row.gross, 0);
  const previous = data.salary.filter((row: SalaryRecord) => row.year === year - 1)
    .reduce((sum: number, row: SalaryRecord) => sum + row.net, 0);
  card.amount = current.length ? formatMoney(net) : '—';
  card.secondary = current.length ? `税前收入 ${formatMoney(gross)} · 含年终奖` : '税前收入 —';
  card.comparison = current.length && previous > 0 ? growth(net, previous, '上年') : '暂无上年可比数据';
}

export function makeCard(data: Workspace, module: string, kind: string, badge: string, period: PeriodSelection): CardDisplay {
  const card = new CardDisplay(`${module}:${kind}`, module, kind, cardTitle(module, kind), badge);
  if (kind === 'monthly') {
    monthlySummary(data, card, period);
  } else if (kind === 'annual') {
    annualSummary(data, card, period.year);
  } else if (kind === 'line' || kind === 'bars') {
    card.period = `${period.year} 年`;
  }
  return card;
}

export function salaryComposition(data: Workspace, period: PeriodSelection): CompositionDisplay {
  const row = salaryFor(data, period.year, period.month);
  const other = row ? Math.max(0, row.gross - row.net - row.tax - row.social) : 0;
  const segments: CompositionItem[] = [
    new CompositionItem('net', '实发收入', row ? formatMoney(row.net) : '—', row?.net ?? 0),
    new CompositionItem('social', '社保', row ? formatMoney(row.social) : '—', row?.social ?? 0),
    new CompositionItem('tax', '个人所得税', row ? formatMoney(row.tax) : '—', row?.tax ?? 0)
  ];
  if (other > 0) {
    segments.push(new CompositionItem('other', '其他扣减', formatMoney(other), other));
  }
  return new CompositionDisplay(row ? formatMoney(row.gross) : '—', segments);
}

export function bonusMetrics(data: Workspace, year: number): MetricItem[] {
  const row = salaryFor(data, year, 0);
  return [
    new MetricItem('税前奖金', row ? formatMoney(row.gross) : '—'),
    new MetricItem('年终奖个税', row ? formatMoney(row.tax) : '—'),
    new MetricItem('税后奖金', row ? formatMoney(row.net) : '—')
  ];
}

function presentSalaryRecord(row: SalaryRecord): RecordItem {
  return new RecordItem(row.id, row.month ? row.month + ' 月工资' : '年终奖',
    row.month ? row.year + ' 年 ' + row.month + ' 月' : row.year + ' 年', formatMoney(row.net));
}

export function bonusRecord(data: Workspace, year: number): RecordItem | undefined {
  const row = salaryFor(data, year, 0);
  return row ? presentSalaryRecord(row) : undefined;
}

export function chartPoints(data: Workspace, module: string, year: number): TrendPoint[] {
  const values = new Map<string, number>();
  const salary = module === 'salary';
  if (salary) {
    for (const row of data.salary) {
      if (row.year === year && row.month > 0) {
        const key = salaryPeriodId(year, row.month);
        if (!values.has(key)) {
          values.set(key, row.net);
        }
      }
    }
  } else {
    const prefix = year + '-';
    for (const row of data.entries) {
      if (row.module === module && row.date.startsWith(prefix)) {
        const key = row.date.slice(0, 7);
        values.set(key, (values.get(key) ?? 0) + 1);
      }
    }
  }

  const points: TrendPoint[] = [];
  for (let month = 1; month <= 12; month++) {
    const value = values.get(salaryPeriodId(year, month)) ?? (salary ? null : 0);
    const label = value === null ? '无记录' : salary ? formatMoney(value) : `${value} 条`;
    points.push(new TrendPoint(month, value, label));
  }
  return points;
}

export function travelEntries(data: Workspace): TravelEntry[] {
  const trips = data.entries.filter((row: LedgerEntry) => row.module === 'travel') as TravelEntry[];
  return trips.sort((left: TravelEntry, right: TravelEntry) => right.date.localeCompare(left.date));
}

export function records(data: Workspace, module: string, filter: string, limit: number): RecordItem[] {
  let items: RecordItem[];
  if (module === 'salary') {
    items = data.salary.filter((row: SalaryRecord) => filter === 'all' || row.kind === filter)
      .sort((left: SalaryRecord, right: SalaryRecord) =>
        right.year - left.year || (right.month || 13) - (left.month || 13))
      .map((row: SalaryRecord) => presentSalaryRecord(row));
  } else if (module === 'travel') {
    items = travelEntries(data).filter((row: TravelEntry) => filter === 'all' || row.date.startsWith(filter + '-'))
      .map((row: TravelEntry) => {
        const start = row.date.replace(/-/g, '.');
        const range = row.endDate && row.endDate !== row.date ? start + '–' + row.endDate.replace(/-/g, '.') : start;
        return new RecordItem(row.id, row.title, row.location + ' · ' + range);
      });
  } else {
    items = data.entries.filter((row: LedgerEntry) => row.module === module)
      .sort((left: LedgerEntry, right: LedgerEntry) => right.date.localeCompare(left.date))
      .map((row: LedgerEntry) => new RecordItem(row.id, row.title, row.date));
  }
  return limit > 0 ? items.slice(0, limit) : items;
}
