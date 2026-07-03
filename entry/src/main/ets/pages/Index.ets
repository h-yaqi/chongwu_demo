/**
 * 灵核 - 主界面（Index）
 * 上部状态栏 + 中部Spine宠物容器(60%) + 底部功能区
 * 集成事件驱动架构、AI对话、MCP工具系统
 */
import { router } from '@kit.ArkUI';
import { common } from '@kit.AbilityKit';
import { SpinePetView } from '../components/SpinePetView';
import { SidePanel } from '../components/SidePanel';
import { ChatInput } from '../components/ChatInput';
import { DatabaseManager } from '../service/DatabaseManager';
import { CryptoService } from '../service/CryptoService';
import { McpService } from '../service/McpService';
import { LlmService } from '../service/LlmService';
import { ResumeService } from '../service/ResumeService';
import { EventBus } from '../engine/EventBus';
import { RuleEngine } from '../engine/RuleEngine';
import { ActionExecutor } from '../engine/ActionExecutor';
import { Pet, McpTool, ActionRule, EMOTION_LABEL_MAP, PetBodyPart } from '../model/DataModels';

@Entry
@Component
struct Index {
  // ==================== 宠物状态 ====================
  @State petName: string = '小灵';
  @State personalityTag: string = '傲娇';
  @State emotionValue: number = 0;
  @State energy: number = 70;
  @State hunger: number = 80;
  @State resumeTag: string = '';
  @State currentAction: string = 'idle';

  // ==================== 对话状态 ====================
  @State inputText: string = '';
  @State lastReply: string = '';
  @State isThinking: boolean = false;
  @State messageBubble: string = '';

  // ==================== 侧滑面板 ====================
  @State showSidePanel: boolean = false;
  @State skillTree: Array<{ name: string; count: number; level: string; progress: number }> = [];
  @State mcpTools: McpTool[] = [];

  // ==================== 时间相关 ====================
  @State currentTime: string = '';
  private statusTimer: number = -1;

  // ==================== 核心服务 ====================
  private db: DatabaseManager = DatabaseManager.getInstance();
  private eventBus: EventBus = EventBus.getInstance();
  private ruleEngine: RuleEngine | null = null;
  private actionExecutor: ActionExecutor = new ActionExecutor();
  private mcpService: McpService | null = null;
  private llmService: LlmService | null = null;
  private resumeService: ResumeService | null = null;
  private currentPet: Pet | null = null;

  aboutToAppear() {
    this.initServices();
    this.startStatusDecay();
    this.updateTime();
  }

  aboutToDisappear() {
    if (this.statusTimer !== -1) clearInterval(this.statusTimer);
    this.ruleEngine?.stop();
  }

  /**
   * 初始化所有核心服务
   */
  private async initServices(): Promise<void> {
    try {
      const context = getContext(this) as common.UIAbilityContext;

      // 1. 初始化数据库
      await this.db.init(context);

      // 2. 初始化加密服务
      await CryptoService.getInstance().init(context);

      // 3. 确保有默认宠物
      this.currentPet = await this.db.getDefaultPet();
      if (!this.currentPet) {
        const petId = await this.db.createPet({
          name: '小灵',
          skeletonId: 'penguin_v1',
          textureUrl: '',
          personalityTag: '傲娇',
          emotionValue: 0,
          energy: 70,
          hunger: 80,
          skills: {},
          resumeTag: ''
        });
        this.currentPet = await this.db.getPet(petId);
      }

      if (this.currentPet) {
        this.syncPetState(this.currentPet);
      }

      // 4. 初始化MCP服务
      this.mcpService = new McpService(this.db);

      // 5. 初始化LLM服务
      if (this.mcpService) {
        this.llmService = new LlmService(this.db, this.mcpService);
        // TODO: 从安全存储加载API Key
        // this.llmService.setApiKey(await CryptoService.getInstance().decryptAndGet('llm_api_key'));
      }

      // 6. 初始化简历服务
      this.resumeService = new ResumeService(this.db);

      // 7. 初始化规则引擎 + 动作执行器
      this.ruleEngine = new RuleEngine(this.db);
      this.ruleEngine.start((rule: ActionRule) => {
        this.actionExecutor.execute(rule);
        this.currentAction = rule.actionName;
      });

      // 8. 加载侧滑面板数据
      await this.loadSidePanelData();

      console.info('[Index] All services initialized');
    } catch (e) {
      console.error('[Index] Init error:', e);
    }
  }

  /**
   * 同步宠物状态到UI
   */
  private syncPetState(pet: Pet): void {
    this.petName = pet.name;
    this.personalityTag = pet.personalityTag;
    this.emotionValue = pet.emotionValue;
    this.energy = pet.energy;
    this.hunger = pet.hunger;
    this.resumeTag = pet.resumeTag;
  }

  /**
   * 加载侧滑面板数据
   */
  private async loadSidePanelData(): Promise<void> {
    if (!this.currentPet || !this.resumeService) return;

    const resumeInfo = await this.resumeService.getResumeInfo(this.currentPet.id);
    if (resumeInfo) {
      this.skillTree = resumeInfo.skillTree;
      this.resumeTag = resumeInfo.resumeTag;
    }

    if (this.mcpService) {
      this.mcpTools = await this.mcpService.getInstalledMcpTools();
    }
  }

  /**
   * 状态自然衰减
   */
  private startStatusDecay(): void {
    this.statusTimer = setInterval(async () => {
      this.hunger = Math.max(0, this.hunger - 1);
      if (this.hunger < 30) {
        this.emotionValue = Math.max(-100, this.emotionValue - 2);
      }
      this.energy = Math.min(100, this.energy + 0.5);

      // 持久化
      if (this.currentPet) {
        await this.db.updatePetStatus(this.currentPet.id, this.energy, this.hunger);
      }
    }, 10000);
  }

  private updateTime(): void {
    const now = new Date();
    this.currentTime = `${now.getHours().toString().padStart(2, '0')}:${now.getMinutes().toString().padStart(2, '0')}`;
  }

  /**
   * 处理用户发送消息
   */
  private async handleSendMessage(text: string): Promise<void> {
    if (!this.currentPet || !this.llmService) {
      this.messageBubble = '服务未就绪，请稍后再试~';
      return;
    }

    this.isThinking = true;
    this.messageBubble = '思考中...';

    try {
      // 调用LLM
      const response = await this.llmService.chat(this.currentPet, text);

      // 显示回复
      this.lastReply = response.content;
      this.messageBubble = response.content;

      // 更新情绪值
      const emotionDelta = EMOTION_LABEL_MAP[response.emotionLabel] ?? 0;
      this.emotionValue = Math.max(-100, Math.min(100, this.emotionValue + emotionDelta));
      await this.db.updatePetEmotion(this.currentPet.id, this.emotionValue);

      // 广播情绪事件（触发规则引擎 → 动作系统）
      this.eventBus.emit({
        triggerType: 'emotion',
        triggerValue: response.emotionLabel,
        timestamp: Date.now(),
        source: 'llm_response'
      });

      // 增量简历更新
      if (this.resumeService) {
        await this.resumeService.onDialogueComplete(
          this.currentPet.id,
          text,
          response.content,
          response.emotionLabel
        );
        // 刷新侧滑面板数据
        await this.loadSidePanelData();
      }

      // 处理Function Calling
      if (response.toolCalls && response.toolCalls.length > 0) {
        await this.handleToolCalls(response.toolCalls);
      }

    } catch (e) {
      console.error('[Index] Chat error:', e);
      this.messageBubble = '哎呀，出了点问题...';
    } finally {
      this.isThinking = false;
      // 3秒后隐藏消息气泡
      setTimeout(() => { this.messageBubble = ''; }, 5000);
    }
  }

  /**
   * 处理MCP工具调用（需AlertDialog二次确认）
   */
  private async handleToolCalls(toolCalls: Array<{ id: string; toolName: string; arguments: object }>): Promise<void> {
    // AlertDialog确认由UI层处理，此处记录日志
    for (const call of toolCalls) {
      console.info(`[Index] Tool call requested: ${call.toolName}`, JSON.stringify(call.arguments));
      // 实际调用需经过AlertDialog确认流程
    }
  }

  /**
   * 点击宠物部位回调
   */
  private onBodyPartClick(part: PetBodyPart): void {
    const partNames: Record<PetBodyPart, string> = {
      'head': '头',
      'body': '身体',
      'hand': '手'
    };
    this.messageBubble = `嘿嘿，被摸了${partNames[part]}~`;
    setTimeout(() => { this.messageBubble = ''; }, 2000);
  }

  build() {
    Column() {
      // ==================== 顶部状态栏 ====================
      this.TopStatusBar()

      // ==================== 主内容区域 ====================
      Stack() {
        // 背景渐变
        Column()
          .width('100%')
          .height('100%')
          .linearGradient({
            direction: GradientDirection.Bottom,
            colors: [['#E8F5E9', 0], ['#C8E6C9', 0.5], ['#A5D6A7', 1]]
          })

        Column() {
          // 中部Spine宠物容器（60%）
          this.PetContainer()

          // 消息气泡
          if (this.messageBubble) {
            Text(this.messageBubble)
              .fontSize(14)
              .fontColor('#333333')
              .backgroundColor('#FFFFFFE0')
              .borderRadius(16)
              .padding({ left: 16, right: 16, top: 8, bottom: 8 })
              .margin({ top: 10 })
              .maxWidth('80%')
              .textAlign(TextAlign.Center)
              .animation({ duration: 300, curve: Curve.EaseOut })
          }

          Blank().layoutWeight(1)

          // 底部功能区
          ChatInput({
            inputText: $inputText,
            onSend: (text: string) => { this.handleSendMessage(text); },
            onToolboxOpen: () => { this.showSidePanel = true; }
          })
        }
        .width('100%')
        .height('100%')

        // ==================== 侧滑面板 ====================
        if (this.showSidePanel) {
          this.SidePanelOverlay()
        }
      }
      .layoutWeight(1)
    }
    .width('100%')
    .height('100%')
  }

  @Builder
  TopStatusBar() {
    Row() {
      // 左侧：宠物名 + 性格
      Column() {
        Text(`🐧 ${this.petName}`)
          .fontSize(16)
          .fontWeight(FontWeight.Bold)
          .fontColor('#FFFFFF')
        Text(this.personalityTag)
          .fontSize(11)
          .fontColor('#FFFFFFB0')
      }
      .alignItems(HorizontalAlign.Start)

      Blank()

      // 中部：状态指示
      Row() {
        this.StatusIndicator('⚡', this.energy, '#FFC107')
        Blank().width(12)
        this.StatusIndicator('🍖', this.hunger, '#4CAF50')
        Blank().width(12)
        this.StatusIndicator(this.getEmotionEmoji(), this.emotionValue + 100, '#FF5722')
      }

      Blank()

      // 右侧：简历入口
      Column() {
        Text('📋')
          .fontSize(20)
      }
      .width(36)
      .height(36)
      .backgroundColor('#40000000')
      .borderRadius(18)
      .justifyContent(FlexAlign.Center)
      .onClick(() => { this.showSidePanel = !this.showSidePanel; })
    }
    .width('100%')
    .height(56)
    .padding({ left: 16, right: 16 })
    .backgroundColor('#43A047')
    .shadow({ radius: 4, color: '#40000000', offsetX: 0, offsetY: 2 })
  }

  @Builder
  StatusIndicator(emoji: string, value: number, color: string) {
    Column() {
      Text(emoji).fontSize(14)
      // 迷你进度条
      Stack({ alignContent: Alignment.Start }) {
        Row()
          .width(30)
          .height(3)
          .backgroundColor('#40000000')
          .borderRadius(2)
        Row()
          .width(`${Math.min(100, value)}%`)
          .height(3)
          .backgroundColor(color)
          .borderRadius(2)
      }
      .width(30)
      .margin({ top: 2 })
    }
  }

  @Builder
  PetContainer() {
    Column() {
      // 当前动作名
      if (this.currentAction !== 'idle' && this.currentAction !== 'idle_breathe') {
        Text(`✨ ${this.currentAction}`)
          .fontSize(12)
          .fontColor('#666666')
          .backgroundColor('#FFFFFFB0')
          .borderRadius(10)
          .padding({ left: 10, right: 10, top: 3, bottom: 3 })
          .margin({ bottom: 8 })
      }

      // Spine宠物视图
      Stack() {
        // 阴影
        Column()
          .width(70)
          .height(16)
          .backgroundColor('#20000000')
          .borderRadius(35)
          .margin({ top: 220 })

        SpinePetView({
          skeletonId: this.currentPet?.skeletonId ?? 'penguin_v1',
          textureUrl: this.currentPet?.textureUrl ?? '',
          emotionValue: this.emotionValue,
          currentAction: this.currentAction,
          onBodyPartClick: (part: PetBodyPart) => { this.onBodyPartClick(part); }
        })
      }
      .width('100%')
      .height(260)
    }
    .width('100%')
    .layoutWeight(6)  // 60%比例
    .justifyContent(FlexAlign.Center)
    .padding({ top: 10 })
  }

  @Builder
  SidePanelOverlay() {
    Stack() {
      // 遮罩
      Column()
        .width('100%')
        .height('100%')
        .backgroundColor('#60000000')
        .onClick(() => { this.showSidePanel = false; })

      // 面板内容
      Column() {
        SidePanel({
          resumeTag: this.resumeTag,
          petName: this.petName,
          personalityTag: this.personalityTag,
          emotionValue: this.emotionValue,
          skillTree: this.skillTree,
          mcpTools: this.mcpTools
        })
      }
      .width('75%')
      .height('100%')
      .position({ x: '25%' })
      .transition({
        translate: { x: this.showSidePanel ? 0 : '100%' },
        opacity: this.showSidePanel ? 1 : 0
      })
      .animation({ duration: 300, curve: Curve.EaseOut })
    }
    .width('100%')
    .height('100%')
  }

  private getEmotionEmoji(): string {
    if (this.emotionValue >= 60) return '😄';
    if (this.emotionValue >= 20) return '😊';
    if (this.emotionValue >= -20) return '😐';
    if (this.emotionValue >= -60) return '😢';
    return '😭';
  }
}
import { router } from '@kit.ArkUI'
import { PenguinPet } from '../components/PenguinPet'
import { StatusPanel } from '../components/StatusPanel'
import { ActionPanel } from '../components/ActionPanel'

/**
 * QQ宠物Demo主页面
 * 实现桌面宠物交互功能
 */
@Entry
@Component
struct Index {
  // 宠物状态
  @State hunger: number = 80
  @State happiness: number = 90
  @State health: number = 100
  @State energy: number = 70
  
  // 宠物位置（支持拖拽）
  @State petX: number = 150
  @State petY: number = 100
  
  // 交互状态
  @State isEating: boolean = false
  @State isPlaying: boolean = false
  @State isJumping: boolean = false
  @State isHappy: boolean = false
  @State message: string = ''
  
  // 时间相关
  @State currentTime: string = ''
  @State petAge: number = 0
  
  private statusTimer: number = -1
  private ageTimer: number = -1
  
  aboutToAppear() {
    this.updateTime()
    this.startStatusDecay()
    this.startAgeCounter()
  }
  
  aboutToDisappear() {
    if (this.statusTimer !== -1) {
      clearInterval(this.statusTimer)
    }
    if (this.ageTimer !== -1) {
      clearInterval(this.ageTimer)
    }
  }
  
  // 更新时间
  private updateTime() {
    const now = new Date()
    this.currentTime = `${now.getHours().toString().padStart(2, '0')}:${now.getMinutes().toString().padStart(2, '0')}`
    
    setInterval(() => {
      const now = new Date()
      this.currentTime = `${now.getHours().toString().padStart(2, '0')}:${now.getMinutes().toString().padStart(2, '0')}`
    }, 60000)
  }
  
  // 状态自然衰减
  private startStatusDecay() {
    this.statusTimer = setInterval(() => {
      // 饥饿度下降
      this.hunger = Math.max(0, this.hunger - 1)
      
      // 心情受饥饿影响
      if (this.hunger < 30) {
        this.happiness = Math.max(0, this.happiness - 2)
      }
      
      // 健康受饥饿和心情影响
      if (this.hunger < 20 || this.happiness < 20) {
        this.health = Math.max(0, this.health - 1)
      }
      
      // 精力自然恢复
      this.energy = Math.min(100, this.energy + 0.5)
      
      // 更新心情表情
      this.isHappy = this.happiness > 70
    }, 5000)
  }
  
  // 年龄计数器
  private startAgeCounter() {
    this.ageTimer = setInterval(() => {
      this.petAge++
    }, 60000)
  }
  
  build() {
    Column() {
      // 顶部信息栏
      this.TopBar()
      
      // 主内容区域
      Stack() {
        // 背景装饰
        Column()
          .width('100%')
          .height('100%')
          .linearGradient({
            direction: GradientDirection.Bottom,
            colors: [['#E3F2FD', 0], ['#BBDEFB', 0.5], ['#90CAF9', 1]]
          })
        
        Column() {
          // 宠物展示区域
          this.PetArea()
          
          Blank().layoutWeight(1)
          
          // 底部控制面板
          this.ControlPanel()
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
  TopBar() {
    Row() {
      Text('🐧 QQ宠物Demo')
        .fontSize(20)
        .fontWeight(FontWeight.Bold)
        .fontColor('#FFFFFF')
      
      Blank()
      
      Row() {
        Text(this.currentTime)
          .fontSize(14)
          .fontColor('#FFFFFF')
        
        Text(` | 年龄: ${this.petAge}分钟`)
          .fontSize(14)
          .fontColor('#FFFFFF')
          .margin({ right: 15 })
        
        // 游乐场入口按钮
        Button('🎮')
          .fontSize(18)
          .width(35)
          .height(35)
          .backgroundColor('#40000000')
          .borderRadius(18)
          .onClick(() => {
            // 跳转到游乐场页面
            router.pushUrl({
              url: 'pages/PetPlayground'
            })
          })
      }
    }
    .width('100%')
    .height(50)
    .padding({ left: 20, right: 20 })
    .backgroundColor('#2196F3')
    .shadow({ radius: 4, color: '#40000000', offsetX: 0, offsetY: 2 })
  }
  
  @Builder
  PetArea() {
    Column() {
      Stack() {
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
      .width(150)
      .height(160)
      .margin({ top: 20 })
      .gesture(
        // 组合手势：点击跳跃 + 长按拖拽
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
      
      // 宠物名字和心情
      Column() {
        Text('小企鹅')
          .fontSize(16)
          .fontWeight(FontWeight.Bold)
          .fontColor('#333333')
        
        Text(this.getMoodText())
          .fontSize(14)
          .fontColor('#666666')
          .margin({ top: 5 })
      }
      .margin({ top: 10 })
    }
    .width('100%')
    .margin({ top: 20 })
  }
  
  @Builder
  ControlPanel() {
    Column() {
      // 状态面板
      StatusPanel({
        hunger: this.hunger,
        happiness: this.happiness,
        health: this.health,
        energy: this.energy
      })
      
      Blank().height(15)
      
      // 操作面板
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
  
  // 点击宠物
  private onPetTap() {
    // 触发跳跃动画
    this.isJumping = true
    setTimeout(() => {
      this.isJumping = false
    }, 300)
    
    // 增加心情
    if (this.happiness < 100) {
      this.happiness = Math.min(100, this.happiness + 3)
    }
    
    // 显示心情文字
    this.message = '嘿嘿，被摸了一下~'
    setTimeout(() => {
      this.message = ''
    }, 2000)
  }
  
  // 获取心情文字
  private getMoodText(): string {
    if (this.happiness >= 80) {
      return '😊 开心极了！'
    } else if (this.happiness >= 60) {
      return '🙂 心情不错'
    } else if (this.happiness >= 40) {
      return '😐 还可以吧'
    } else if (this.happiness >= 20) {
      return '😢 有点难过'
    } else {
      return '😭 很不开心！'
    }
  }
}
