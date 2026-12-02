@ComponentV2
export struct LedgerMenuSelect {
  @Param label: string = '';
  @Param value: string = '';
  @Param options: string[] = [];
  @Param controlWidth: number = 94;
  @Param controlHeight: number = 44;
  @Param radius: number = 12;
  @Param textSize: number = 13;
  @Param surface: string = '#FFFFFF';
  @Param ink: string = '#22252B';
  @Event onSelect: (index: number) => void = () => {};

  private menu(): MenuElement[] {
    return this.options.map((value: string, index: number): MenuElement => ({
      value: value,
      action: () => this.onSelect(index)
    }));
  }

  build() {
    Button({ type: ButtonType.Normal }) {
      Row({ space: 4 }) {
        Text(this.value)
          .layoutWeight(1)
          .fontSize(this.textSize)
          .fontWeight(FontWeight.Bold)
          .fontColor(this.ink)
          .maxLines(1)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
        SymbolGlyph($r('sys.symbol.chevron_down'))
          .fontSize(10)
          .fontColor([this.ink])
          .accessibilityLevel('no')
      }
      .width('100%')
      .padding({ left: 9, right: 8 })
    }
    .width(this.controlWidth)
    .flexShrink(1)
    .height(this.controlHeight)
    .padding(0)
    .border({ width: 1, color: '#DCE1EA', radius: this.radius })
    .borderRadius(this.radius)
    .backgroundColor(this.surface)
    .accessibilityText(this.label + '，当前' + this.value)
    .bindMenu(this.menu(), { placement: Placement.BottomLeft })
  }
}
