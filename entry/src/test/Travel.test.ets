import { describe, expect, it } from '@ohos/hypium';
import { makeTravelEntry, TravelInput } from '../main/ets/domain/Travel';

function trip(date: string, endDate: string): TravelInput {
  return {
    id: 'trip-1', title: '  湖畔  ', location: '  杭州  ', date: date, endDate: endDate,
    note: '  西湖日出  ', photo: 'cover-1'
  };
}

export default function travelTests(): void {
  describe('Travel', () => {
    it('normalizesFieldsWhilePreservingIdentityAndCover', 0, () => {
      const record = makeTravelEntry(trip(' 2024-02-29 ', ' 2024-03-01 '));
      expect(record.id).assertEqual('trip-1');
      expect(record.module).assertEqual('travel');
      expect(record.photo).assertEqual('cover-1');
      expect(record.title).assertEqual('湖畔');
      expect(record.location).assertEqual('杭州');
      expect(record.date).assertEqual('2024-02-29');
      expect(record.endDate).assertEqual('2024-03-01');
      expect(record.note).assertEqual('西湖日出');
    });

    it('allowsAnOpenEndedTrip', 0, () => {
      const record = makeTravelEntry(trip('2025-12-31', ''));
      expect(record.endDate).assertEqual('');
    });

    it('rejectsANonexistentLeapDay', 0, () => {
      expect(() => makeTravelEntry(trip('2025-02-29', ''))).assertThrowError('有效日期');
    });

    it('rejectsAnEndDateBeforeDeparture', 0, () => {
      expect(() => makeTravelEntry(trip('2026-01-01', '2025-12-31'))).assertThrowError('结束日期不能早于开始日期');
    });
  });
}
