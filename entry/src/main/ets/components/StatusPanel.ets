/**
 * 宠物状态面板组件
 * 显示宠物的各项状态值
 */
@Component
export struct StatusPanel {
  @Prop hunger: number = 80
  @Prop happiness: number = 90
  @Prop health: number = 100
  @Prop energy: number = 70
  
  build() {
    Column() {
      Text('宠物状态')
        .fontSize(18)
        .fontWeight(FontWeight.Bold)
        .margin({ bottom: 15 })
      
      // 饥饿度
      this.StatusItem('🍖 饱食度', this.hunger, '#4CAF50')
      
      // 心情
      this.StatusItem('😊 心情', this.happiness, '#FFC107')
      
      // 健康值
      this.StatusItem('❤️ 健康', this.health, '#F44336')
      
      // 精力
      this.StatusItem('⚡ 精力', this.energy, '#2196F3')
    }
    .width('100%')
    .padding(15)
    .backgroundColor('#FFFFFF')
    .borderRadius(15)
    .shadow({ radius: 8, color: '#30000000', offsetX: 0, offsetY: 2 })
  }
  
  @Builder
  StatusItem(label: string, value: number, color: string) {
    Row() {
      Text(label)
        .fontSize(14)
        .width(80)
      
      Stack({ alignContent: Alignment.Start }) {
        // 背景条
        Row()
          .width('100%')
          .height(12)
          .backgroundColor('#E0E0E0')
          .borderRadius(6)
        
        // 进度条
        Row()
          .width(`${value}%`)
          .height(12)
          .backgroundColor(color)
          .borderRadius(6)
          .animation({
            duration: 500,
            curve: Curve.EaseOut
          })
      }
      .width('100%')
      .layoutWeight(1)
      
      Text(`${value}`)
        .fontSize(14)
        .fontColor(color)
        .width(35)
        .textAlign(TextAlign.End)
    }
    .width('100%')
    .margin({ bottom: 10 })
    .alignItems(VerticalAlign.Center)
  }
}
