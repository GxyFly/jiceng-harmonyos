import { RecordDraft } from '../viewmodel/RecordDraft';
import { formatDate, formatMoney } from '../viewmodel/LedgerPresentation';
import { common } from '@kit.AbilityKit';
import { fileUri } from '@kit.CoreFileKit';
import { TravelPhotos } from '../data/TravelPhotos';

const INK: string = '#22252B';
const SLATE: string = '#565E69';
const ACCENT: string = '#323844';
const BORDER: string = '#DCE0E7';
const SURFACE: string = '#FAFBFD';

@ComponentV2
struct EditorInput {
  @Param label: string = '';
  @Param value: string = '';
  @Param hint: string = '';
  @Param inputType: InputType = InputType.Normal;
  @Param limit: number = 100;
  @Event onValue: (value: string) => void = () => {};

  build() {
    Column({ space: 5 }) {
      Text(this.label)
        .fontSize(12)
        .fontWeight(FontWeight.Medium)
        .fontColor(INK)
      TextInput({ text: this.value, placeholder: this.hint })
        .accessibilityText(this.label)
        .type(this.inputType)
        .maxLength(this.limit)
        .fontSize(16)
        .fontColor(INK)
        .width('100%')
        .height(43)
        .backgroundColor('#FFFFFF')
        .border({ width: 1, color: BORDER, radius: 11 })
        .borderRadius(11)
        .onChange((value: string) => {
          this.onValue(value);
        })
    }
    .alignItems(HorizontalAlign.Start)
    .width('100%')
  }
}

@ComponentV2
export struct RecordEditor {
  @Param draft: RecordDraft = new RecordDraft();
  @Param moduleName: string = '';
  @Param saving: boolean = false;
  @Param error: string = '';
  @Event onSubmit: (draft: RecordDraft) => void = () => {};
  @Event onClose: () => void = () => {};
  @Event onDelete: () => void = () => {};
  @Local private form: RecordDraft = new RecordDraft();
  @Local private showComposition: boolean = false;
  @Local private photoError: string = '';

  aboutToAppear(): void {
    this.form = new RecordDraft(this.draft);
  }

  private pickDate(end: boolean): void {
    const value = (end ? this.form.endDate || this.form.date : this.form.date).split('-');
    const selected = new Date(Number(value[0]), Number(value[1]) - 1, Number(value[2]));
    this.getUIContext().showDatePickerDialog({
      start: new Date(2000, 0, 1), end: new Date(2100, 11, 31), selected: selected,
      onDateAccept: (date: Date) => {
        if (end) {
          this.form.endDate = formatDate(date);
        } else {
          this.form.date = formatDate(date);
        }
      }
    });
  }

  private async pickPhoto(): Promise<void> {
    this.photoError = '';
    try {
      const uri = await TravelPhotos.pick();
      if (uri) {
        this.form.pickedPhoto = uri;
      }
    } catch (_) {
      this.photoError = '无法打开相册，请重试。';
    }
  }

  private coverUri(): string {
    if (this.form.pickedPhoto || !this.form.photo) {
      return this.form.pickedPhoto;
    }
    const context = this.getUIContext().getHostContext() as common.UIAbilityContext;
    return fileUri.getUriFromPath(TravelPhotos.path(context, this.form.photo));
  }

  private preview(): string {
    if (!this.form.gross.trim() || !this.form.tax.trim()) {
      return '—';
    }
    const monthly = this.form.kind === 'monthly';
    const gross = Math.round(Number(this.form.gross) * 100);
    const tax = Math.round(Number(this.form.tax) * 100);
    const social = monthly ? Math.round(Number(this.form.social) * 100) : 0;
    const net = monthly && this.form.net.trim()
      ? Math.round(Number(this.form.net) * 100) : gross - tax - social;
    return Number.isFinite(net) && net >= 0 ? formatMoney(net) : '—';
  }

  @Builder
  private kindOption(label: string, kind: string) {
    Button(label, { type: ButtonType.Normal })
      .height(37)
      .layoutWeight(1)
      .fontSize(13)
      .fontWeight(this.form.kind === kind ? FontWeight.Bold : FontWeight.Medium)
      .fontColor(this.form.kind === kind ? INK : SLATE)
      .backgroundColor(this.form.kind === kind ? '#FFFFFF' : Color.Transparent)
      .borderRadius(8)
      .accessibilitySelected(this.form.kind === kind)
      .onClick(() => {
        if (!this.form.id) {
          this.form.kind = kind;
        }
      })
  }

  @Builder
  private yearField() {
    EditorInput({
      label: '所属年份', hint: 'YYYY', value: this.form.year,
      inputType: InputType.Number, limit: 4,
      onValue: (value: string) => { this.form.year = value; }
    })
    .layoutWeight(1)
  }

  @Builder
  private grossField() {
    EditorInput({
      label: this.form.kind === 'bonus' ? '年终奖金额' : '税前收入',
      hint: '0.00', value: this.form.gross, inputType: InputType.NUMBER_DECIMAL, limit: 11,
      onValue: (value: string) => { this.form.gross = value; }
    })
    .layoutWeight(1)
  }

  @Builder
  private taxField() {
    EditorInput({
      label: this.form.kind === 'bonus' ? '年终奖个税' : '个人所得税',
      hint: '0.00', value: this.form.tax, inputType: InputType.NUMBER_DECIMAL, limit: 11,
      onValue: (value: string) => { this.form.tax = value; }
    })
    .layoutWeight(1)
  }

  @Builder
  private salaryInputs() {
    Row({ space: 4 }) {
      this.kindOption('月度工资', 'monthly')
      this.kindOption('年终奖', 'bonus')
    }
    .width('100%')
    .padding(4)
    .backgroundColor('#EDEFF3')
    .borderRadius(11)

    Row({ space: 10 }) {
      this.yearField()
      if (this.form.kind === 'monthly') {
        EditorInput({
          label: '所属月份', hint: '1–12', value: this.form.month,
          inputType: InputType.Number, limit: 2,
          onValue: (value: string) => { this.form.month = value; }
        })
        .layoutWeight(1)
      } else {
        this.grossField()
      }
    }
    .width('100%')

    if (this.form.kind === 'monthly') {
      Row({ space: 10 }) {
        this.grossField()
        this.taxField()
      }
      .width('100%')
      Row({ space: 10 }) {
        EditorInput({
          label: '社保', hint: '0.00', value: this.form.social,
          inputType: InputType.NUMBER_DECIMAL, limit: 11,
          onValue: (value: string) => { this.form.social = value; }
        })
        .layoutWeight(1)
        Blank().layoutWeight(1)
      }
      .width('100%')
      Column({ space: 8 }) {
        Row({ space: 6 }) {
          Text(this.showComposition ? '▾' : '▸').fontSize(13).fontColor(INK).accessibilityLevel('no')
          Text('工资组成与实发调整').fontSize(13).fontWeight(FontWeight.Medium).fontColor(INK)
        }
        .width('100%')
        .height(40)
        .accessibilityText(this.showComposition ? '收起工资组成与实发调整' : '展开工资组成与实发调整')
        .onClick(() => { this.showComposition = !this.showComposition; })
        if (this.showComposition) {
          this.compositionInputs()
        }
      }
      .width('100%')
      .padding({ left: 11, right: 11, bottom: this.showComposition ? 10 : 0 })
      .borderRadius(11)
      .backgroundColor('#EDF0F5')
    } else {
      Row({ space: 10 }) {
        this.taxField()
        Blank().layoutWeight(1)
      }
      .width('100%')
    }

    Row({ space: 8 }) {
      Text('税后实发预览').fontSize(13).fontWeight(FontWeight.Medium).fontColor(INK).layoutWeight(1)
      Text(this.preview()).fontSize(21).fontWeight(FontWeight.Bold).fontColor(INK)
    }
    .width('100%')
    .padding({ left: 12, right: 12, top: 10, bottom: 10 })
    .borderRadius(11)
    .backgroundColor('#E8ECF3')
  }

  @Builder
  private compositionInputs() {
    Row({ space: 10 }) {
      EditorInput({
        label: '基本工资', hint: '0.00', value: this.form.base,
        inputType: InputType.NUMBER_DECIMAL, limit: 11,
        onValue: (value: string) => { this.form.base = value; }
      })
      .layoutWeight(1)
      EditorInput({
        label: '绩效奖金', hint: '0.00', value: this.form.performance,
        inputType: InputType.NUMBER_DECIMAL, limit: 11,
        onValue: (value: string) => { this.form.performance = value; }
      })
      .layoutWeight(1)
    }
    .width('100%')
    Row({ space: 10 }) {
      EditorInput({
        label: '加班工资', hint: '0.00', value: this.form.overtime,
        inputType: InputType.NUMBER_DECIMAL, limit: 11,
        onValue: (value: string) => { this.form.overtime = value; }
      })
      .layoutWeight(1)
      EditorInput({
        label: '实发调整（可选）', hint: '留空自动计算', value: this.form.net,
        inputType: InputType.NUMBER_DECIMAL, limit: 11,
        onValue: (value: string) => { this.form.net = value; }
      })
      .layoutWeight(1)
    }
    .width('100%')
  }

  @Builder
  private customInputs() {
    Row({ space: 10 }) {
      EditorInput({
        label: '日期', hint: 'YYYY-MM-DD', value: this.form.date, limit: 10,
        onValue: (value: string) => { this.form.date = value; }
      })
      .layoutWeight(1)
      EditorInput({
        label: '标题', hint: '输入记录标题', value: this.form.title,
        onValue: (value: string) => { this.form.title = value; }
      })
      .layoutWeight(1)
    }
    .width('100%')
    this.noteField()
  }

  @Builder
  private noteField() {
    Column({ space: 5 }) {
      Text('备注（可选）').fontSize(12).fontWeight(FontWeight.Medium).fontColor(INK)
      TextArea({ text: this.form.note, placeholder: '输入备注' })
        .accessibilityText('备注')
        .maxLength(1000)
        .fontSize(16)
        .fontColor(INK)
        .width('100%')
        .height(100)
        .backgroundColor('#FFFFFF')
        .border({ width: 1, color: BORDER, radius: 11 })
        .borderRadius(11)
        .onChange((value: string) => { this.form.note = value; })
    }
    .width('100%')
    .alignItems(HorizontalAlign.Start)
  }

  @Builder
  private travelDateField(end: boolean) {
    Column({ space: 5 }) {
      Text(end ? '结束日期（可选）' : '开始日期').fontSize(12).fontWeight(FontWeight.Medium).fontColor(INK)
      Button(end ? this.form.endDate || '选择日期' : this.form.date, { type: ButtonType.Normal })
        .width('100%').height(43).borderRadius(11).fontSize(15)
        .fontColor(end && !this.form.endDate ? SLATE : INK).backgroundColor('#FFFFFF')
        .border({ width: 1, color: BORDER, radius: 11 })
        .accessibilityText((end ? '结束日期 ' : '开始日期 ') + (end ? this.form.endDate || '未选择' : this.form.date))
        .onClick(() => this.pickDate(end))
    }
    .layoutWeight(1)
    .alignItems(HorizontalAlign.Start)
  }

  @Builder
  private travelInputs() {
    EditorInput({
      label: '旅行名称', hint: '输入旅行名称', value: this.form.title,
      onValue: (value: string) => { this.form.title = value; }
    })
    EditorInput({
      label: '旅行地点', hint: '城市、地区或景点', value: this.form.location, limit: 120,
      onValue: (value: string) => { this.form.location = value; }
    })
    Row({ space: 10 }) {
      this.travelDateField(false)
      this.travelDateField(true)
      if (this.form.endDate) {
        Button('×', { type: ButtonType.Normal })
          .width(38).height(43).fontSize(18).borderRadius(11).backgroundColor('#EDF0F5').fontColor(SLATE)
          .accessibilityText('清除结束日期')
          .onClick(() => { this.form.endDate = ''; })
      }
    }
    .width('100%')
    .alignItems(VerticalAlign.Bottom)
    Column({ space: 5 }) {
      Text('封面照片（可选）').fontSize(12).fontWeight(FontWeight.Medium).fontColor(INK)
      if (this.form.photo || this.form.pickedPhoto) {
        Image(this.coverUri()).width('100%').height(122).objectFit(ImageFit.Cover).borderRadius(11)
          .accessibilityText('当前封面照片')
      }
      Button(this.form.photo || this.form.pickedPhoto ? '更换照片' : '选择照片', { type: ButtonType.Normal })
        .width('100%').height(43).fontSize(15).borderRadius(11).fontColor(INK)
        .backgroundColor('#FFFFFF').border({ width: 1, color: BORDER, radius: 11 })
        .onClick(() => { this.pickPhoto(); })
      if (this.photoError) {
        Text(this.photoError).fontSize(13).fontColor('#8E2827')
      }
    }
    .alignItems(HorizontalAlign.Start)
    .width('100%')
    this.noteField()
  }

  build() {
    Column() {
      Row({ space: 8 }) {
        Column({ space: 4 }) {
          if (this.moduleName) {
            Text(this.moduleName).fontSize(12).fontWeight(FontWeight.Bold).fontColor('#444D5A')
          }
          Text(this.form.id ? '编辑记录' : '记一笔')
            .fontSize(21)
            .fontWeight(FontWeight.Bold)
            .fontColor(INK)
        }
        .alignItems(HorizontalAlign.Start)
        .layoutWeight(1)
        Button('×', { type: ButtonType.Normal })
          .width(44).height(44).padding(0).borderRadius(12)
          .fontSize(20).fontColor(INK).backgroundColor('#FFFFFF')
          .border({ width: 1, color: BORDER, radius: 12 })
          .enabled(!this.saving)
          .accessibilityText('关闭编辑')
          .onClick(() => this.onClose())
      }
      .width('100%')
      .padding({ left: 16, right: 16, top: 15, bottom: 8 })

      Scroll() {
        Column({ space: 9 }) {
          if (this.form.kind === 'travel') {
            this.travelInputs()
          } else if (this.form.kind === 'custom') {
            this.customInputs()
          } else {
            this.salaryInputs()
          }
        }
        .alignItems(HorizontalAlign.Start)
        .width('100%')
        .padding({ left: 16, right: 16, top: 2, bottom: 8 })
      }
      .width('100%')
      .layoutWeight(1)
      .align(Alignment.Top)
      .scrollBar(BarState.Auto)
      .enabled(!this.saving)

      Column({ space: 7 }) {
        if (this.error) {
          Text(this.error)
            .width('100%')
            .fontSize(13)
            .fontColor('#8E2827')
            .accessibilityDescription('保存失败')
        }
        Row({ space: 8 }) {
          if (this.form.id) {
            Button('删除', { type: ButtonType.Normal })
              .height(44).fontSize(13).fontColor('#923431').borderRadius(12)
              .backgroundColor('#FFFFFF').border({ width: 1, color: BORDER, radius: 12 })
              .enabled(!this.saving)
              .onClick(() => this.onDelete())
          }
          Button(this.saving ? '正在保存…' : '保存记录', { type: ButtonType.Normal })
            .layoutWeight(1).height(44).fontSize(14).fontWeight(FontWeight.Medium)
            .fontColor('#FFFFFF').backgroundColor(ACCENT).borderRadius(12)
            .enabled(!this.saving)
            .onClick(() => { this.onSubmit(new RecordDraft(this.form)); })
        }
        .width('100%')
      }
      .width('100%')
      .padding({ left: 16, right: 16, top: 8, bottom: 12 })
      .backgroundColor(SURFACE)
    }
    .width('100%')
    .height('100%')
    .backgroundColor(SURFACE)
  }
}
