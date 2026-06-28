import { PenguinPet } from '../components/PenguinPet'
import { StatusPanel } from '../components/StatusPanel'
import { ActionPanel } from '../components/ActionPanel'

/**
 * 宠物游乐场页面
 * 提供更丰富的宠物互动体验
 */
@Entry
@Component
struct PetPlayground {
  // 宠物状态
  @State hunger: number = 80
  @State happiness: number = 90
  @State health: number = 100
  @State energy: number = 70
  
  // 宠物位置
  @State petX: number = 180
  @State petY: number = 200
  
  // 交互状态
  @State isEating: boolean = false
  @State isPlaying: boolean = false
  @State isJumping: boolean = false
  @State isHappy: boolean = false
  @State message: string = ''
  
  // 游乐场道具
  @State showBall: boolean = false
  @State ballX: number = 0
  @State ballY: number = 0
  
  // 背景场景
  @State currentScene: number = 0
  private scenes: string[] = ['草地', '海滩', '雪山', '星空']
  private sceneColors: string[][] = [
    ['#81C784', '#66BB6A', '#4CAF50'],
    ['#4FC3F7', '#29B6F6', '#03A9F4'],
    ['#E0E0E0', '#BDBDBD', '#9E9E9E'],
    ['#1A237E', '#283593', '#303F9F']
  ]
  
  build() {
    Column() {
      // 顶部导航栏
      this.NavigationBar()
      
      // 主场景区域
      Stack() {
        // 场景背景
        Column()
          .width('100%')
          .height('100%')
          .linearGradient({
            direction: GradientDirection.Bottom,
            colors: [
              [this.sceneColors[this.currentScene][0], 0],
              [this.sceneColors[this.currentScene][1], 0.5],
              [this.sceneColors[this.currentScene][2], 1]
            ]
          })
        
        // 场景装饰
        this.SceneDecoration()
        
        // 宠物和道具
        Column() {
          Stack() {
            // 球道具
            if (this.showBall) {
              Column()
                .width(30)
                .height(30)
                .backgroundColor('#FF5722')
                .borderRadius(15)
                .position({ x: this.ballX, y: this.ballY })
                .shadow({ radius: 5, color: '#40000000', offsetX: 2, offsetY: 2 })
            }
            
            // 宠物阴影
            Column()
              .width(60)
              .height(15)
              .backgroundColor('#30000000')
              .borderRadius(30)
              .margin({ top: 130 })
            
            // 企鹅宠物
            PenguinPet({
              petX: this.petX,
              petY: this.petY,
              isJumping: this.isJumping,
              isHappy: this.isHappy,
              isEating: this.isEating
            })
          }
          .width('100%')
          .height(200)
          .margin({ top: 50 })
          .gesture(
            GestureGroup(GestureMode.Exclusive,
              TapGesture({ count: 1 })
                .onAction(() => {
                  this.onPetTap()
                }),
              PanGesture({ direction: PanDirection.All })
                .onActionUpdate((event: GestureEvent) => {
                  this.petX += event.offsetX
                  this.petY += event.offsetY
                })
            )
          )
          
          Blank().layoutWeight(1)
          
          // 底部控制区
          this.BottomControls()
        }
        .width('100%')
        .height('100%')
      }
      .layoutWeight(1)
    }
    .width('100%')
    .height('100%')
  }
  
  @Builder
  NavigationBar() {
    Row() {
      Text('🎮 宠物游乐场')
        .fontSize(20)
        .fontWeight(FontWeight.Bold)
        .fontColor('#FFFFFF')
      
      Blank()
      
      // 场景切换按钮
      Button(this.scenes[this.currentScene])
        .fontSize(14)
        .fontColor('#FFFFFF')
        .backgroundColor('#40000000')
        .borderRadius(15)
        .height(30)
        .padding({ left: 15, right: 15 })
        .onClick(() => {
          this.currentScene = (this.currentScene + 1) % this.scenes.length
        })
    }
    .width('100%')
    .height(50)
    .padding({ left: 20, right: 20 })
    .backgroundColor('#2196F3')
  }
  
  @Builder
  SceneDecoration() {
    // 根据不同场景添加装饰元素
    if (this.currentScene === 0) {
      // 草地场景 - 添加花朵
      Row() {
        this.Flower()
        Blank().width(50)
        this.Flower()
        Blank().width(80)
        this.Flower()
      }
      .margin({ top: 100 })
    } else if (this.currentScene === 1) {
      // 海滩场景 - 添加波浪
      Row() {
        Text('🌊')
          .fontSize(40)
        Text('🌊')
          .fontSize(40)
          .margin({ left: 20 })
      }
      .margin({ top: 450 })
    } else if (this.currentScene === 3) {
      // 星空场景 - 添加星星
      Column() {
        Row() {
          Text('⭐').fontSize(20)
          Blank().width(80)
          Text('⭐').fontSize(15)
          Blank().width(60)
          Text('⭐').fontSize(25)
        }
        .margin({ top: 30 })
        
        Row() {
          Blank().width(40)
          Text('⭐').fontSize(18)
          Blank().width(100)
          Text('⭐').fontSize(22)
        }
        .margin({ top: 20 })
      }
    }
  }
  
  @Builder
  Flower() {
    Column() {
      Text('🌸')
        .fontSize(25)
    }
  }
  
  @Builder
  BottomControls() {
    Column() {
      // 快捷操作按钮
      Row() {
        Button('🎾 扔球')
          .fontSize(14)
          .backgroundColor('#FF9800')
          .fontColor('#FFFFFF')
          .borderRadius(20)
          .height(35)
          .layoutWeight(1)
          .onClick(() => {
            this.throwBall()
          })
        
        Blank().width(10)
        
        Button('🎵 唱歌')
          .fontSize(14)
          .backgroundColor('#9C27B0')
          .fontColor('#FFFFFF')
          .borderRadius(20)
          .height(35)
          .layoutWeight(1)
          .onClick(() => {
            this.sing()
          })
        
        Blank().width(10)
        
        Button('💃 跳舞')
          .fontSize(14)
          .backgroundColor('#E91E63')
          .fontColor('#FFFFFF')
          .borderRadius(20)
          .height(35)
          .layoutWeight(1)
          .onClick(() => {
            this.dance()
          })
      }
      .width('100%')
      .padding({ left: 20, right: 20 })
      .margin({ bottom: 10 })
      
      // 状态和操作面板
      Column() {
        StatusPanel({
          hunger: this.hunger,
          happiness: this.happiness,
          health: this.health,
          energy: this.energy
        })
        
        Blank().height(10)
        
        ActionPanel({
          hunger: $hunger,
          happiness: $happiness,
          health: $health,
          energy: $energy,
          isEating: $isEating,
          isPlaying: $isPlaying,
          message: $message
        })
      }
      .width('100%')
      .padding({ left: 20, right: 20, bottom: 20 })
    }
  }
  
  // 点击宠物
  private onPetTap() {
    this.isJumping = true
    setTimeout(() => {
      this.isJumping = false
    }, 300)
    
    this.happiness = Math.min(100, this.happiness + 3)
    this.message = '嘿嘿，被摸了一下~'
    setTimeout(() => {
      this.message = ''
    }, 2000)
  }
  
  // 扔球
  private throwBall() {
    if (this.energy < 10) {
      this.message = '宠物太累了，玩不动球了！'
      return
    }
    
    this.showBall = true
    this.ballX = 100
    this.ballY = 100
    
    // 球的运动动画
    let progress = 0
    const ballTimer = setInterval(() => {
      progress += 0.1
      this.ballX = 100 + Math.sin(progress * Math.PI) * 150
      this.ballY = 100 + Math.abs(Math.sin(progress * Math.PI * 2)) * 100
      
      if (progress >= 2) {
        clearInterval(ballTimer)
        this.showBall = false
        this.happiness = Math.min(100, this.happiness + 10)
        this.energy = Math.max(0, this.energy - 10)
        this.message = '追球真好玩！心情 +10'
        setTimeout(() => {
          this.message = ''
        }, 2000)
      }
    }, 50)
  }
  
  // 唱歌
  private sing() {
    this.message = '♪～ 啦啦啦 ～♪'
    this.happiness = Math.min(100, this.happiness + 8)
    
    setTimeout(() => {
      this.message = ''
    }, 3000)
  }
  
  // 跳舞
  private dance() {
    if (this.energy < 15) {
      this.message = '宠物太累了，跳不动舞了！'
      return
    }
    
    this.isPlaying = true
    this.message = '💃 跳舞真开心！'
    this.happiness = Math.min(100, this.happiness + 12)
    this.energy = Math.max(0, this.energy - 15)
    
    // 跳舞动画
    let danceCount = 0
    const danceTimer = setInterval(() => {
      this.isJumping = !this.isJumping
      danceCount++
      
      if (danceCount >= 6) {
        clearInterval(danceTimer)
        this.isPlaying = false
        this.isJumping = false
        this.message = ''
      }
    }, 300)
  }
}
