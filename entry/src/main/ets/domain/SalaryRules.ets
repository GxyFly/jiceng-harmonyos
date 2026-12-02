import { SalaryRecord } from './Workspace';

export const FIRST_YEAR: number = 2000;
export const LAST_YEAR: number = 2100;
const MAX_AMOUNT: number = 99999999;
export const MAX_SALARY_CENTS: number = MAX_AMOUNT * 100;

export function salaryPeriodId(year: number, month: number): string {
  return month === 0 ? `${year}-bonus` : `${year}-${String(month).padStart(2, '0')}`;
}

export function parseCents(input: string, label: string, required: boolean = false): number {
  const value = input.trim();
  if (!value && !required) {
    return 0;
  }
  if (!/^\d+(\.\d{1,2})?$/.test(value) || Number(value) > MAX_AMOUNT) {
    throw new Error(`${label}请输入 0–99,999,999 元，最多两位小数。`);
  }
  const parts = value.split('.');
  return Number(parts[0]) * 100 + Number((parts[1] ?? '').padEnd(2, '0'));
}

export function requireSalaryPeriod(year: number, month: number, bonus: boolean): void {
  if (!Number.isInteger(year) || year < FIRST_YEAR || year > LAST_YEAR) {
    throw new Error('请输入 2000–2100 年之间的年份。');
  }
  if (!bonus && (!Number.isInteger(month) || month < 1 || month > 12)) {
    throw new Error('月份必须在 1–12 之间。');
  }
}

export function requireSalaryAmounts(record: SalaryRecord): void {
  if (record.net < 0 || record.net > record.gross || record.net + record.tax + record.social > record.gross + 2) {
    throw new Error(record.month === 0 ? '年终奖个税不能超过奖金。' : '实发、个税和社保之和不能超过税前收入。');
  }
}
