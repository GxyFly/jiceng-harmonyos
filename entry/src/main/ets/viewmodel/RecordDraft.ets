@ObservedV2
export class RecordDraft {
  @Trace id: string = '';
  @Trace kind: string = 'monthly';
  @Trace year: string = '';
  @Trace month: string = '';
  @Trace gross: string = '';
  @Trace net: string = '';
  @Trace tax: string = '';
  @Trace social: string = '';
  @Trace base: string = '';
  @Trace overtime: string = '';
  @Trace performance: string = '';
  @Trace date: string = '';
  @Trace title: string = '';
  @Trace note: string = '';
  @Trace location: string = '';
  @Trace endDate: string = '';
  @Trace photo: string = '';
  @Trace pickedPhoto: string = '';

  constructor(source?: RecordDraft) {
    if (!source) {
      return;
    }
    this.id = source.id;
    this.kind = source.kind;
    this.year = source.year;
    this.month = source.month;
    this.gross = source.gross;
    this.net = source.net;
    this.tax = source.tax;
    this.social = source.social;
    this.base = source.base;
    this.overtime = source.overtime;
    this.performance = source.performance;
    this.date = source.date;
    this.title = source.title;
    this.note = source.note;
    this.location = source.location;
    this.endDate = source.endDate;
    this.photo = source.photo;
    this.pickedPhoto = source.pickedPhoto;
  }
}
