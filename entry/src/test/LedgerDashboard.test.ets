import { describe, expect, it } from '@ohos/hypium';
import { createWorkspace, SalaryRecord } from '../main/ets/domain/Workspace';
import { chartPoints, makeCard } from '../main/ets/viewmodel/LedgerDashboard';
import { PeriodSelection } from '../main/ets/viewmodel/LedgerPresentation';

export default function ledgerDashboardTests(): void {
  describe('LedgerDashboard', () => {
    it('includesTheBonusInAnnualIncomeAndKeepsMissingMonthsEmpty', 0, () => {
      const data = createWorkspace();
      const salary: SalaryRecord = {
        id: '2025-12', kind: 'monthly', year: 2025, month: 12, gross: 12000, net: 10000,
        tax: 1000, social: 1000, base: 12000, overtime: 0, performance: 0
      };
      const bonus: SalaryRecord = {
        id: '2025-bonus', kind: 'bonus', year: 2025, month: 0, gross: 3000, net: 2500,
        tax: 500, social: 0, base: 0, overtime: 0, performance: 0
      };
      data.salary = [salary, bonus];
      const points = chartPoints(data, 'salary', 2025);
      expect(points.length).assertEqual(12);
      expect(points[0].value).assertNull();
      expect(points[11].value).assertEqual(10000);
      expect(makeCard(data, 'salary', 'annual', '', new PeriodSelection(2025, 12)).amount).assertEqual('¥125.00');
    });

    it('countsTripsByDepartureMonthWithinTheSelectedYearAndModule', 0, () => {
      const data = createWorkspace();
      data.entries = [
        { id: 'a', module: 'travel', title: '杭州', date: '2025-02-02', note: '' },
        { id: 'b', module: 'travel', title: '杭州', date: '2024-02-02', note: '' },
        { id: 'c', module: 'books', title: '读书', date: '2025-02-02', note: '' }
      ];
      const points = chartPoints(data, 'travel', 2025);
      expect(points[0].value).assertEqual(0);
      expect(points[1].value).assertEqual(1);
    });
  });
}
