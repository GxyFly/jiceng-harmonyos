import { SalaryRecord } from '../domain/Workspace';
import { FIRST_YEAR, LAST_YEAR, MAX_SALARY_CENTS, salaryPeriodId } from '../domain/SalaryRules';

const COLUMNS: string[] = [
  'Year', 'Month', 'Gross Salary', 'Net Salary', 'Tax', 'Social Insurance', 'Base Salary',
  'Overtime Pay', 'Performance Bonus', 'Annual Bonus', 'Annual Bonus Tax'
];
const NUMBER_PATTERN: RegExp = /^(?:\d+(?:\.\d*)?|\.\d+)(?:e[+-]?\d+)?$/i;

export class SalaryCsv {
  static parse(text: string): SalaryRecord[] {
    const lines: string[] = text.replace(/^\uFEFF/, '').trim().split(/\r\n|\n|\r/);
    const header: string[] = SalaryCsv.cells(lines[0]);
    const positions: number[] = COLUMNS.map((column: string): number => header.indexOf(column));
    if (header.length !== COLUMNS.length || positions.includes(-1)) {
      throw new Error('CSV 表头不符合 Salary.csv 格式');
    }
    const records: SalaryRecord[] = [];
    const seen: Set<string> = new Set<string>();
    for (let index: number = 1; index < lines.length; index++) {
      const line: string = lines[index];
      if (line.trim().length > 0) {
        const record: SalaryRecord = SalaryCsv.parseRow(line, positions, index + 1);
        if (seen.has(record.id)) {
          throw new Error('第 ' + (index + 1) + ' 行的工资期间与文件中其他记录重复');
        }
        seen.add(record.id);
        records.push(record);
      }
    }
    if (records.length === 0) {
      throw new Error('CSV 中没有工资记录');
    }
    return records;
  }

  static serialize(rows: SalaryRecord[]): string {
    const lines: string[] = [COLUMNS.join(',')];
    for (const row of rows) {
      const amounts: number[] = row.month === 0
        ? [0, 0, 0, 0, 0, 0, 0, row.gross, row.tax]
        : [row.gross, row.net, row.tax, row.social, row.base, row.overtime, row.performance, 0, 0];
      const cells: string[] = amounts.map((cents: number): string => (cents / 100).toFixed(2));
      lines.push(row.year.toString() + ',' + row.month.toString() + ',' + cells.join(','));
    }
    return '\uFEFF' + lines.join('\r\n');
  }

  private static cells(line: string): string[] {
    return line.split(',').map((raw: string): string => {
      const value: string = raw.trim();
      if (value.length >= 2 && value.startsWith('"') && value.endsWith('"')) {
        return value.slice(1, -1).trim();
      }
      return value;
    });
  }

  private static parseRow(line: string, positions: number[], lineNumber: number): SalaryRecord {
    const cells: string[] = SalaryCsv.cells(line);
    if (cells.length !== COLUMNS.length) {
      throw new Error('第 ' + lineNumber + ' 行的列数不正确');
    }
    const values: number[] = positions.map((position: number, column: number): number => {
      const value: string = cells[position];
      if (!NUMBER_PATTERN.test(value) || !Number.isFinite(Number(value))) {
        throw new Error('第 ' + lineNumber + ' 行的 ' + COLUMNS[column] + ' 不是有效数字');
      }
      return Number(value);
    });
    const year: number = values[0];
    const month: number = values[1];
    if (!Number.isInteger(year) || year < FIRST_YEAR || year > LAST_YEAR || !Number.isInteger(month) || month < 0 || month > 12) {
      throw new Error('第 ' + lineNumber + ' 行的年份或月份超出范围');
    }
    const amounts: number[] = values.slice(2).map((amount: number): number => Math.round(amount * 100));
    if (amounts.some((value: number): boolean => !Number.isSafeInteger(value) || value > MAX_SALARY_CENTS)) {
      throw new Error('第 ' + lineNumber + ' 行的金额超出范围');
    }
    if (month === 0) {
      const gross: number = amounts[7];
      const tax: number = amounts[8];
      if (tax > gross || amounts.slice(0, 7).some((amount: number): boolean => amount !== 0)) {
        throw new Error('第 ' + lineNumber + ' 行的年终奖金额或月工资列不符合记录规则');
      }
      return {
        id: salaryPeriodId(year, month), kind: 'bonus', year: year, month: 0, gross: gross,
        net: gross - tax, tax: tax, social: 0, base: 0, overtime: 0, performance: 0
      };
    }
    const gross: number = amounts[0];
    const net: number = amounts[1];
    const tax: number = amounts[2];
    const social: number = amounts[3];
    if (net > gross || net + tax + social > gross + 2 || amounts[7] !== 0 || amounts[8] !== 0) {
      throw new Error('第 ' + lineNumber + ' 行的月工资金额或年终奖列不符合记录规则');
    }
    return {
      id: salaryPeriodId(year, month), kind: 'monthly', year: year, month: month,
      gross: gross, net: net, tax: tax, social: social, base: amounts[4], overtime: amounts[5], performance: amounts[6]
    };
  }
}
