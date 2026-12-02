import { describe, expect, it } from '@ohos/hypium';
import { SalaryCsv } from '../main/ets/data/SalaryCsv';

const HEADER: string = 'Year,Month,Gross Salary,Net Salary,Tax,Social Insurance,Base Salary,' +
  'Overtime Pay,Performance Bonus,Annual Bonus,Annual Bonus Tax';
const MONTHLY: string = '2025,12,1200.55,1000.05,100,100.50,1100.55,50,50,0,0';
const BONUS: string = '2025,0,0,0,0,0,0,0,0,500.25,15.01';

export default function salaryCsvTests(): void {
  describe('SalaryCsv', () => {
    it('importsMonthlySalaryAndBonusForTheSameYear', 0, () => {
      const rows = SalaryCsv.parse([HEADER, MONTHLY, BONUS].join('\r\n'));
      expect(rows.length).assertEqual(2);
      expect(rows[0].id).assertEqual('2025-12');
      expect(rows[0].kind).assertEqual('monthly');
      expect(rows[0].net).assertEqual(100005);
      expect(rows[1].id).assertEqual('2025-bonus');
      expect(rows[1].kind).assertEqual('bonus');
      expect(rows[1].net).assertEqual(48524);
      expect(SalaryCsv.parse(SalaryCsv.serialize(rows))).assertDeepEquals(rows);
    });

    it('rejectsRepeatedMonthsInOneImport', 0, () => {
      const csv = [HEADER, MONTHLY, MONTHLY].join('\n');
      expect(() => SalaryCsv.parse(csv)).assertThrowError('工资期间与文件中其他记录重复');
    });
  });
}
