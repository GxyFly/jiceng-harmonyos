@ComponentV2
export struct LedgerCardBadge {
  @Param label: string = '';
  @Event onOpen: () => void = () => {};

  build() {
    Button({ type: ButtonType.Normal }) {
      Row({ space: 4 }) {
        Text(this.label)
          .fontSize(11)
          .fontWeight(FontWeight.Medium)
          .fontColor('#394757')
          .maxLines(1)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
          .constraintSize({ maxWidth: 84 })
        Text('↗')
          .fontSize(10)
          .fontWeight(FontWeight.Medium)
          .fontColor('#394757')
          .accessibilityLevel('no')
      }
    }
    .height(30)
    .padding({ left: 9, right: 9 })
    .backgroundColor('#E9EDF4')
    .borderRadius(15)
    .accessibilityText('打开' + this.label + '模块')
    .onClick(() => this.onOpen())
  }
}
