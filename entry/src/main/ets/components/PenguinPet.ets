/**
 * 企鹅宠物组件
 * 实现可爱的企鹅形象，包含动画和交互
 */
@Component
export struct PenguinPet {
  @Prop petX: number = 0
  @Prop petY: number = 0
  @State isJumping: boolean = false
  @State isBlinking: boolean = false
  @State breathScale: number = 1.0
  @State isHappy: boolean = false
  @State isEating: boolean = false
  
  private breathTimer: number = -1
  private blinkTimer: number = -1
  
  aboutToAppear() {
    this.startBreathAnimation()
    this.startBlinkAnimation()
  }
  
  aboutToDisappear() {
    if (this.breathTimer !== -1) {
      clearInterval(this.breathTimer)
    }
    if (this.blinkTimer !== -1) {
      clearInterval(this.blinkTimer)
    }
  }
  
  // 呼吸动画
  private startBreathAnimation() {
    this.breathTimer = setInterval(() => {
      this.breathScale = this.breathScale === 1.0 ? 1.05 : 1.0
    }, 1500)
  }
  
  // 眨眼动画
  private startBlinkAnimation() {
    this.blinkTimer = setInterval(() => {
      this.isBlinking = true
      setTimeout(() => {
        this.isBlinking = false
      }, 200)
    }, 3000)
  }
  
  build() {
    Stack() {
      // 企鹅主体
      Column() {
        // 企鹅身体
        Stack() {
          // 身体（椭圆形）
          Column()
            .width(80)
            .height(100)
            .backgroundColor('#2C2C2C')
            .borderRadius(40)
            .shadow({ radius: 10, color: '#40000000', offsetX: 2, offsetY: 4 })
          
          // 肚子（白色）
          Column()
            .width(50)
            .height(70)
            .backgroundColor('#FFFFFF')
            .borderRadius(25)
            .margin({ top: 20 })
          
          // 眼睛
          Row() {
            // 左眼
            Stack() {
              Column()
                .width(12)
                .height(this.isBlinking ? 2 : 12)
                .backgroundColor('#000000')
                .borderRadius(6)
              if (!this.isBlinking) {
                Column()
                  .width(4)
                  .height(4)
                  .backgroundColor('#FFFFFF')
                  .borderRadius(2)
                  .margin({ left: 2, top: 2 })
              }
            }
            .width(12)
            .height(12)
            
            Blank().width(20)
            
            // 右眼
            Stack() {
              Column()
                .width(12)
                .height(this.isBlinking ? 2 : 12)
                .backgroundColor('#000000')
                .borderRadius(6)
              if (!this.isBlinking) {
                Column()
                  .width(4)
                  .height(4)
                  .backgroundColor('#FFFFFF')
                  .borderRadius(2)
                  .margin({ left: 2, top: 2 })
              }
            }
            .width(12)
            .height(12)
          }
          .margin({ top: -30 })
          
          // 嘴巴
          Column() {
            if (this.isHappy) {
              // 开心的表情
              Row() {
                Text('▽')
                  .fontSize(16)
                  .fontColor('#FFA500')
              }
            } else if (this.isEating) {
              // 吃东西的表情
              Text('○')
                .fontSize(12)
                .fontColor('#FFA500')
            } else {
              // 正常表情
              Column()
                .width(15)
                .height(10)
                .backgroundColor('#FFA500')
                .borderRadius(3)
            }
          }
          .margin({ top: -8 })
          
          // 腮红
          Row() {
            Column()
              .width(10)
              .height(6)
              .backgroundColor('#FFB6C1')
              .borderRadius(3)
              .opacity(0.6)
            
            Blank().width(60)
            
            Column()
              .width(10)
              .height(6)
              .backgroundColor('#FFB6C1')
              .borderRadius(3)
              .opacity(0.6)
          }
          .margin({ top: -5 })
        }
        .width(80)
        .height(100)
        .scale({ x: this.breathScale, y: this.breathScale })
        .animation({
          duration: 800,
          curve: Curve.EaseInOut
        })
        
        // 脚
        Row() {
          Column()
            .width(15)
            .height(8)
            .backgroundColor('#FFA500')
            .borderRadius(4)
          
          Blank().width(30)
          
          Column()
            .width(15)
            .height(8)
            .backgroundColor('#FFA500')
            .borderRadius(4)
        }
        .margin({ top: -5 })
      }
      .translate({ y: this.isJumping ? -30 : 0 })
      .animation({
        duration: 300,
        curve: Curve.EaseOut,
        playMode: PlayMode.Alternate
      })
    }
    .width(120)
    .height(140)
  }
}
