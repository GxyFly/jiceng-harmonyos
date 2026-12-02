const TAB_INK: string = '#565E69';
const TAB_SELECTED_INK: string = '#374355';
const TAB_SELECTED_SURFACE: string = '#E8EBF1';
const ICON_SIZE: number = 17;
const TAB_TITLES: string[] = ['首页', '总览', '明细', '统计'];

@ComponentV2
struct LedgerTabIcon {
  @Param index: number = 0;
  @Param ink: string = TAB_INK;
  private context: CanvasRenderingContext2D = new CanvasRenderingContext2D(new RenderingContextSettings(true));
  private ready: boolean = false;

  @Monitor('ink')
  private refresh(): void {
    if (this.ready) {
      this.draw();
    }
  }

  private draw(): void {
    const ctx = this.context;
    ctx.clearRect(0, 0, ICON_SIZE, ICON_SIZE);
    ctx.strokeStyle = this.ink;
    ctx.fillStyle = this.ink;
    ctx.lineJoin = 'round';

    if (this.index === 0) {
      ctx.lineWidth = 1.35;
      ctx.beginPath();
      ctx.moveTo(3.3, 14.2);
      ctx.lineTo(3.3, 6.7);
      ctx.lineTo(8.5, 2.6);
      ctx.lineTo(13.7, 6.7);
      ctx.lineTo(13.7, 14.2);
      ctx.closePath();
      ctx.stroke();
    } else if (this.index === 2) {
      for (let row = 0; row < 3; row++) {
        ctx.fillRect(3.1, 3.7 + row * 3.9, 3.8, 1.1);
        ctx.fillRect(9.7, 3.7 + row * 3.9, 4.2, 1.1);
      }
    } else {
      ctx.lineWidth = 0.75;
      ctx.strokeRect(2.1, 2.1, 12.8, 12.8);
      ctx.beginPath();
      for (let line = 1; line <= 3; line++) {
        const position = 2.1 + line * 3.2;
        ctx.moveTo(position, 2.1);
        ctx.lineTo(position, 14.9);
        if (this.index === 1) {
          ctx.moveTo(2.1, position);
          ctx.lineTo(14.9, position);
        }
      }
      ctx.stroke();
    }
  }

  build() {
    Canvas(this.context)
      .width(ICON_SIZE)
      .height(ICON_SIZE)
      .accessibilityLevel('no')
      .onReady(() => {
        this.ready = true;
        this.draw();
      })
  }
}

@ComponentV2
export struct LedgerTabBar {
  @Param selected: number = 0;
  @Event onSelect: (index: number) => void = () => {};

  build() {
    Row({ space: 2 }) {
      ForEach(TAB_TITLES, (title: string, index: number) => {
        Button({ type: ButtonType.Normal, stateEffect: false }) {
          Column({ space: 3 }) {
            LedgerTabIcon({ index: index, ink: this.selected === index ? TAB_SELECTED_INK : TAB_INK })
            Text(title)
              .fontSize(11)
              .maxFontScale(1.3)
              .lineHeight(15)
              .maxLines(1)
              .fontWeight(this.selected === index ? FontWeight.Bold : FontWeight.Regular)
              .fontColor(this.selected === index ? TAB_SELECTED_INK : TAB_INK)
              .accessibilityLevel('no')
          }
          .justifyContent(FlexAlign.Center)
          .height('100%')
        }
        .layoutWeight(1)
        .height(48)
        .padding(0)
        .borderRadius(12)
        .backgroundColor(this.selected === index ? TAB_SELECTED_SURFACE : Color.Transparent)
        .accessibilityText(title)
        .accessibilitySelected(this.selected === index)
        .onClick(() => this.onSelect(index))
      }, (title: string) => title)
    }
    .width('100%')
    .height(60)
    .padding({ left: 12, right: 12, top: 5, bottom: 6 })
    .backgroundColor('#FDFDFF')
    .border({ width: { top: 1 }, color: '#DCE0E8' })
    .accessibilityRole(AccessibilityRoleType.TAB_BAR)
  }
}
