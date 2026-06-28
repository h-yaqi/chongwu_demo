/**
 * 操作面板组件
 * 提供与宠物交互的各种功能按钮
 */
@Component
export struct ActionPanel {
  @Link hunger: number
  @Link happiness: number
  @Link health: number
  @Link energy: number
  @Link isEating: boolean
  @Link isPlaying: boolean
  @Link message: string
  
  build() {
    Column() {
      Text('互动操作')
        .fontSize(18)
        .fontWeight(FontWeight.Bold)
        .margin({ bottom: 15 })
      
      Row() {
        // 喂食按钮
        this.ActionButton('🍖 喂食', '#4CAF50', () => {
          this.feedPet()
        })
        
        Blank().width(10)
        
        // 玩耍按钮
        this.ActionButton('🎾 玩耍', '#FFC107', () => {
          this.playWithPet()
        })
      }
      .width('100%')
      .margin({ bottom: 10 })
      
      Row() {
        // 休息按钮
        this.ActionButton('😴 休息', '#9C27B0', () => {
          this.restPet()
        })
        
        Blank().width(10)
        
        // 治疗按钮
        this.ActionButton('💊 治疗', '#F44336', () => {
          this.healPet()
        })
      }
      .width('100%')
      
      // 消息提示
      if (this.message) {
        Text(this.message)
          .fontSize(14)
          .fontColor('#666666')
          .margin({ top: 15 })
          .padding(10)
          .backgroundColor('#F5F5F5')
          .borderRadius(8)
          .width('100%')
          .textAlign(TextAlign.Center)
      }
    }
    .width('100%')
    .padding(15)
    .backgroundColor('#FFFFFF')
    .borderRadius(15)
    .shadow({ radius: 8, color: '#30000000', offsetX: 0, offsetY: 2 })
  }
  
  @Builder
  ActionButton(text: string, color: string, action: () => void) {
    Button(text)
      .width('100%')
      .height(45)
      .fontSize(16)
      .fontColor('#FFFFFF')
      .backgroundColor(color)
      .borderRadius(10)
      .onClick(action)
      .gesture(
        LongPressGesture({ repeat: false })
          .onAction(() => {
            action()
          })
      )
  }
  
  // 喂食
  private feedPet() {
    if (this.hunger >= 100) {
      this.message = '宠物已经很饱了！'
      return
    }
    
    this.isEating = true
    this.hunger = Math.min(100, this.hunger + 20)
    this.happiness = Math.min(100, this.happiness + 5)
    this.message = '宠物吃得很开心！饱食度 +20'
    
    setTimeout(() => {
      this.isEating = false
    }, 1500)
    
    this.clearMessage()
  }
  
  // 玩耍
  private playWithPet() {
    if (this.energy < 20) {
      this.message = '宠物太累了，需要休息！'
      return
    }
    
    this.isPlaying = true
    this.happiness = Math.min(100, this.happiness + 15)
    this.energy = Math.max(0, this.energy - 15)
    this.hunger = Math.max(0, this.hunger - 5)
    this.message = '玩耍真开心！心情 +15，精力 -15'
    
    setTimeout(() => {
      this.isPlaying = false
    }, 2000)
    
    this.clearMessage()
  }
  
  // 休息
  private restPet() {
    if (this.energy >= 100) {
      this.message = '宠物精力充沛，不需要休息！'
      return
    }
    
    this.energy = Math.min(100, this.energy + 30)
    this.health = Math.min(100, this.health + 5)
    this.message = '好好休息！精力 +30，健康 +5'
    
    this.clearMessage()
  }
  
  // 治疗
  private healPet() {
    if (this.health >= 100) {
      this.message = '宠物很健康，不需要治疗！'
      return
    }
    
    this.health = Math.min(100, this.health + 25)
    this.happiness = Math.max(0, this.happiness - 5)
    this.message = '治疗完成！健康 +25'
    
    this.clearMessage()
  }
  
  // 清除消息
  private clearMessage() {
    setTimeout(() => {
      this.message = ''
    }, 3000)
  }
}
