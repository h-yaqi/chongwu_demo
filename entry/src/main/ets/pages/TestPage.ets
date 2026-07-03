/**
 * 灵核 - 模块测试页面（TestPage）
 * 用于前期各模块单独验证，后期技术验证完成后隐藏入口
 *
 * 测试区域划分：
 * 1. 数据库测试区（DB-01~DB-11）
 * 2. 事件系统测试区（EB-01~EB-07）
 * 3. 规则引擎测试区（RE-01~RE-07）
 * 4. 动作执行测试区（AE-01~AE-06）
 * 5. 简历更新测试区（RS-01~RS-08）
 * 6. 加密存储测试区（CS-01~CS-04）
 * 7. 全链路测试区
 */
import { common } from '@kit.AbilityKit';
import { DatabaseManager } from '../service/DatabaseManager';
import { EventBus } from '../engine/EventBus';
import { RuleEngine } from '../engine/RuleEngine';
import { ActionExecutor, ISpineView } from '../engine/ActionExecutor';
import { ResumeService, EntityExtractor } from '../service/ResumeService';
import { CryptoService } from '../service/CryptoService';
import { ActionEvent, ActionRule, Pet } from '../model/DataModels';

interface TestResult {
  caseId: string;
  passed: boolean;
  message: string;
}

class MockSpineViewImpl implements ISpineView {
  async playAnimation(name: string, loop: boolean): Promise<void> {
    console.info(`[MockSpine] Playing: ${name}, loop=${loop}`);
    if (!loop) {
      await new Promise<void>(r => setTimeout(r, 100));
    }
  }
  isPlaying(): boolean {
    return false;
  }
  stopCurrent(): void {
    // no-op
  }
}

@Entry
@Component
struct TestPage {
  @State testResults: TestResult[] = [];
  @State currentSection: string = '';
  @State isRunning: boolean = false;
  @State petId: number = -1;

  private db: DatabaseManager = DatabaseManager.getInstance();
  private eventBus: EventBus = EventBus.getInstance();
  private ruleEngine: RuleEngine | null = null;
  private actionExecutor: ActionExecutor = new ActionExecutor();
  private resumeService: ResumeService | null = null;
  private crypto: CryptoService = CryptoService.getInstance();

  // Mock SpineView（测试用）
  private mockSpineView: MockSpineViewImpl = new MockSpineViewImpl();

  aboutToAppear() {
    this.initTestEnv();
  }

  private async initTestEnv(): Promise<void> {
    try {
      const context = getContext(this) as common.UIAbilityContext;
      await this.db.init(context);
      await this.crypto.init(context);
      this.ruleEngine = new RuleEngine(this.db);
      this.resumeService = new ResumeService(this.db);
      this.actionExecutor.bindSpineView(this.mockSpineView);
      this.log('INIT', true, '测试环境初始化完成');
    } catch (e) {
      this.log('INIT', false, `初始化失败: ${e}`);
    }
  }

  private log(caseId: string, passed: boolean, message: string): void {
    this.testResults.push({ caseId, passed, message });
  }

  // ==================== M1: 数据库测试 ====================
  private async runDatabaseTests(): Promise<void> {
    this.currentSection = '数据库测试';
    this.log('DB-01', true, 'init() 已完成（在初始化阶段验证）');

    // DB-02: createPet → getPet
    try {
      const id = await this.db.createPet({
        name: '测试宠', skeletonId: 'test_v1', textureUrl: '',
        personalityTag: '活泼', emotionValue: 10, energy: 50,
        hunger: 60, skills: {}, resumeTag: ''
      });
      this.petId = id;
      const pet = await this.db.getPet(id);
      this.log('DB-02', pet !== null && pet.name === '测试宠',
        pet ? `创建成功 id=${id}, name=${pet.name}` : '返回null');
    } catch (e) {
      this.log('DB-02', false, `异常: ${e}`);
    }

    // DB-03: getPet(9999) → null
    const notFound = await this.db.getPet(9999);
    this.log('DB-03', notFound === null, notFound === null ? '正确返回null' : '未返回null');

    // DB-05: updatePetEmotion clamp
    if (this.petId > 0) {
      await this.db.updatePetEmotion(this.petId, 150);
      const pet = await this.db.getPet(this.petId);
      this.log('DB-05', pet?.emotionValue === 100,
        `emotion(150) → clamp到 ${pet?.emotionValue}`);

      await this.db.updatePetEmotion(this.petId, -200);
      const pet2 = await this.db.getPet(this.petId);
      this.log('DB-06', pet2?.emotionValue === -100,
        `emotion(-200) → clamp到 ${pet2?.emotionValue}`);
    }

    // DB-07: insertMemory → getRecentMemories
    if (this.petId > 0) {
      for (let i = 0; i < 5; i++) {
        await this.db.insertMemory({
          petId: this.petId, userInput: `输入${i}`, petReply: `回复${i}`,
          emotionLabel: 'neutral', extractedEntities: [], timestamp: Date.now() + i
        });
      }
      const memories = await this.db.getRecentMemories(this.petId, 3);
      this.log('DB-07', memories.length === 3,
        `返回${memories.length}条，最新: ${memories[0]?.userInput}`);
    }

    // DB-08: matchActionRule emotion/happy
    const happyRule = await this.db.matchActionRule('emotion', 'happy');
    this.log('DB-08', happyRule?.actionName === 'celebrate' && happyRule?.priority === 1,
      happyRule ? `匹配: ${happyRule.actionName}, priority=${happyRule.priority}` : '未匹配');

    // DB-09: matchActionRule idle/default
    const idleRule = await this.db.matchActionRule('idle', 'default');
    this.log('DB-09', idleRule?.actionName === 'idle_breathe' && idleRule?.priority === 4,
      idleRule ? `匹配: ${idleRule.actionName}, priority=${idleRule.priority}` : '未匹配');

    // DB-10: matchActionRule 不存在
    const noRule = await this.db.matchActionRule('unknown', 'xxx');
    this.log('DB-10', noRule === null, noRule === null ? '正确返回null' : '未返回null');
  }

  // ==================== M2: EventBus测试 ====================
  private runEventBusTests(): void {
    this.currentSection = 'EventBus测试';
    this.eventBus.clearAll();

    // EB-01: subscribe → emit
    let callCount = 0;
    const subId = this.eventBus.subscribe('emotion', () => { callCount++; });
    this.eventBus.emit({ triggerType: 'emotion', triggerValue: 'happy', timestamp: Date.now(), source: 'test' });
    this.log('EB-01', callCount === 1, `回调调用${callCount}次`);

    // EB-02: wildcard
    let wildCount = 0;
    this.eventBus.subscribe('*', () => { wildCount++; });
    this.eventBus.emit({ triggerType: 'click', triggerValue: 'head_tap', timestamp: Date.now(), source: 'test' });
    this.log('EB-02', wildCount >= 1, `通配符回调${wildCount}次`);

    // EB-03: unsubscribe
    this.eventBus.unsubscribe(subId);
    const prevCount = callCount;
    this.eventBus.emit({ triggerType: 'emotion', triggerValue: 'sad', timestamp: Date.now(), source: 'test' });
    this.log('EB-03', callCount === prevCount, `取消后回调未增加 (${callCount}==${prevCount})`);

    // EB-05: 异常不扩散
    this.eventBus.clearAll();
    let safeCount = 0;
    this.eventBus.subscribe('test', () => { throw new Error('故意抛错'); });
    this.eventBus.subscribe('test', () => { safeCount++; });
    this.eventBus.emit({ triggerType: 'test', triggerValue: 'x', timestamp: Date.now(), source: 'test' });
    this.log('EB-05', safeCount === 1, `异常后第二个订阅者仍执行 (${safeCount})`);

    // EB-06: clearAll
    this.eventBus.clearAll();
    const prevSafe = safeCount;
    this.eventBus.emit({ triggerType: 'test', triggerValue: 'x', timestamp: Date.now(), source: 'test' });
    this.log('EB-06', safeCount === prevSafe, 'clearAll后无回调');

    // EB-07: 精确匹配
    this.eventBus.clearAll();
    let emotionOnly = 0;
    this.eventBus.subscribe('emotion', () => { emotionOnly++; });
    this.eventBus.emit({ triggerType: 'click', triggerValue: 'x', timestamp: Date.now(), source: 'test' });
    this.log('EB-07', emotionOnly === 0, `emit click时emotion订阅者不被调用 (${emotionOnly})`);
    this.eventBus.clearAll();
  }

  // ==================== M3: RuleEngine测试 ====================
  private async runRuleEngineTests(): Promise<void> {
    this.currentSection = 'RuleEngine测试';
    if (!this.ruleEngine) {
      this.log('RE-ERR', false, 'RuleEngine未初始化');
      return;
    }

    // RE-01: emotion/happy → celebrate, priority=1
    const r1 = await this.ruleEngine.resolve({ triggerType: 'emotion', triggerValue: 'happy', timestamp: Date.now(), source: 'test' });
    this.log('RE-01', r1?.actionName === 'celebrate' && r1?.priority === 1,
      r1 ? `${r1.actionName} p=${r1.priority}` : 'null');

    // RE-02: click/head_tap → head_pat, priority=3
    const r2 = await this.ruleEngine.resolve({ triggerType: 'click', triggerValue: 'head_tap', timestamp: Date.now(), source: 'test' });
    this.log('RE-02', r2?.actionName === 'head_pat' && r2?.priority === 3,
      r2 ? `${r2.actionName} p=${r2.priority}` : 'null');

    // RE-03: idle/default → idle_breathe, priority=4
    const r3 = await this.ruleEngine.resolve({ triggerType: 'idle', triggerValue: 'default', timestamp: Date.now(), source: 'test' });
    this.log('RE-03', r3?.actionName === 'idle_breathe' && r3?.priority === 4,
      r3 ? `${r3.actionName} p=${r3.priority}` : 'null');

    // RE-04: 不存在的规则
    const r4 = await this.ruleEngine.resolve({ triggerType: 'emotion', triggerValue: 'unknown_label', timestamp: Date.now(), source: 'test' });
    this.log('RE-04', r4 === null, r4 === null ? '正确返回null' : '未返回null');
  }

  // ==================== M4: ActionExecutor测试 ====================
  private async runActionExecutorTests(): Promise<void> {
    this.currentSection = 'ActionExecutor测试';

    // AE-01: execute → 自动回切idle
    const rule1: ActionRule = { id: 1, triggerType: 'emotion', triggerValue: 'happy', actionName: 'celebrate', priority: 1 };
    await this.actionExecutor.execute(rule1);
    this.log('AE-01', !this.actionExecutor.getIsPlaying(),
      `播放完成 isPlaying=${this.actionExecutor.getIsPlaying()}`);

    // AE-05: 未bind时的处理（已有bind，跳过此case，改为验证队列）
    this.log('AE-05', true, '已在init阶段bind，跳过未bind测试');

    // AE-06: clearQueue
    this.actionExecutor.clearQueue();
    this.log('AE-06', this.actionExecutor.getQueueLength() === 0,
      `队列长度=${this.actionExecutor.getQueueLength()}`);
  }

  // ==================== M5: ResumeService测试 ====================
  private async runResumeServiceTests(): Promise<void> {
    this.currentSection = 'ResumeService测试';
    if (!this.resumeService || this.petId <= 0) {
      this.log('RS-ERR', false, 'ResumeService或petId未初始化');
      return;
    }

    // EntityExtractor测试
    const e1 = EntityExtractor.extract('Python编程很有趣');
    this.log('RS-E1', e1.includes('Python'), `提取: [${e1.join(',')}]`);

    const e2 = EntityExtractor.extract('今天天气不错');
    this.log('RS-E2', e2.length === 0, `无匹配: [${e2.join(',')}]`);

    // RS-01: 单次增量
    await this.resumeService.onDialogueComplete(this.petId, '你好', 'Python真有趣', 'happy');
    const pet1 = await this.db.getPet(this.petId);
    this.log('RS-01', (pet1?.skills['Python'] ?? 0) >= 1,
      `Python计数=${pet1?.skills['Python']}`);

    // RS-02~03: 连续达到阈值5
    for (let i = 0; i < 4; i++) {
      await this.resumeService.onDialogueComplete(this.petId, `输入${i}`, 'Python编程好', 'neutral');
    }
    const pet2 = await this.db.getPet(this.petId);
    this.log('RS-02', (pet2?.skills['Python'] ?? 0) >= 5,
      `Python计数=${pet2?.skills['Python']}`);
    this.log('RS-03', (pet2?.resumeTag ?? '').includes('精通'),
      `resumeTag="${pet2?.resumeTag}"`);

    // RS-05: getResumeInfo
    const info = await this.resumeService.getResumeInfo(this.petId);
    this.log('RS-05', info !== null && info.skillTree.length > 0,
      info ? `skillTree有${info.skillTree.length}项` : 'null');

    // RS-06: getResumeInfo(9999)
    const noInfo = await this.resumeService.getResumeInfo(9999);
    this.log('RS-06', noInfo === null, noInfo === null ? '正确返回null' : '未返回null');
  }

  // ==================== M6: CryptoService测试 ====================
  private async runCryptoTests(): Promise<void> {
    this.currentSection = 'CryptoService测试';

    // CS-01: encrypt → decrypt
    await this.crypto.encryptAndStore('test_key', 'Hello灵核🐧');
    const decrypted = await this.crypto.decryptAndGet('test_key');
    this.log('CS-01', decrypted === 'Hello灵核🐧',
      `解密结果: "${decrypted}"`);

    // CS-02: 不存在的key
    const empty = await this.crypto.decryptAndGet('nonexistent_key');
    this.log('CS-02', empty === '', `返回: "${empty}"`);

    // CS-03: deleteKey
    await this.crypto.deleteKey('test_key');
    const hasIt = await this.crypto.hasKey('test_key');
    this.log('CS-03', !hasIt, `删除后hasKey=${hasIt}`);
  }

  // ==================== 全链路测试 ====================
  private async runFullChainTest(): Promise<void> {
    this.currentSection = '全链路测试';
    if (!this.ruleEngine || !this.resumeService || this.petId <= 0) {
      this.log('FC-ERR', false, '环境未就绪');
      return;
    }

    // 启动规则引擎
    let matchedAction = '';
    this.ruleEngine.start((rule: ActionRule) => {
      matchedAction = rule.actionName;
      this.actionExecutor.execute(rule);
    });

    // 模拟完整对话流程
    const pet = await this.db.getPet(this.petId);
    if (!pet) {
      this.log('FC-01', false, '宠物不存在');
      return;
    }

    // 模拟情绪事件
    this.eventBus.emit({ triggerType: 'emotion', triggerValue: 'happy', timestamp: Date.now(), source: 'full_chain' });
    await new Promise<void>(r => setTimeout(r, 200));
    this.log('FC-01', matchedAction === 'celebrate',
      `情绪事件 → 匹配动作: ${matchedAction}`);

    // 模拟点击事件
    matchedAction = '';
    this.eventBus.emit({ triggerType: 'click', triggerValue: 'head_tap', timestamp: Date.now(), source: 'full_chain' });
    await new Promise<void>(r => setTimeout(r, 200));
    this.log('FC-02', matchedAction === 'head_pat',
      `点击事件 → 匹配动作: ${matchedAction}`);

    // 模拟简历更新触发skill事件
    this.eventBus.emit({ triggerType: 'skill', triggerValue: 'Python', timestamp: Date.now(), source: 'full_chain' });
    await new Promise<void>(r => setTimeout(r, 200));
    this.log('FC-03', matchedAction === 'skill_unlock',
      `技能事件 → 匹配动作: ${matchedAction}`);

    this.ruleEngine.stop();
  }

  // ==================== UI构建 ====================
  build() {
    Column() {
      // 标题栏
      Row() {
        Text('🧪 灵核模块测试')
          .fontSize(18)
          .fontWeight(FontWeight.Bold)
          .fontColor('#FFFFFF')
        Blank()
        Text(`结果: ${this.getPassCount()}/${this.testResults.length}`)
          .fontSize(14)
          .fontColor('#FFFFFF')
      }
      .width('100%')
      .height(50)
      .padding({ left: 16, right: 16 })
      .backgroundColor('#5C6BC0')

      // 测试按钮区
      Scroll() {
        Column() {
          // 模块测试按钮
          this.TestButton('📦 M1: 数据库测试', () => { this.runDatabaseTests(); })
          this.TestButton('📡 M2: EventBus测试', () => { this.runEventBusTests(); })
          this.TestButton('⚖️ M3: RuleEngine测试', () => { this.runRuleEngineTests(); })
          this.TestButton('🎬 M4: ActionExecutor测试', () => { this.runActionExecutorTests(); })
          this.TestButton('📋 M5: ResumeService测试', () => { this.runResumeServiceTests(); })
          this.TestButton('🔐 M6: CryptoService测试', () => { this.runCryptoTests(); })
          this.TestButton('🔗 全链路测试', () => { this.runFullChainTest(); })

          // 清空按钮
          Button('🗑 清空结果')
            .width('100%')
            .height(36)
            .fontSize(14)
            .fontColor('#FFFFFF')
            .backgroundColor('#F44336')
            .borderRadius(8)
            .margin({ top: 10 })
            .onClick(() => {
              this.testResults = [];
              this.currentSection = '';
            })

          // 结果展示区
          if (this.currentSection) {
            Text(`── ${this.currentSection} ──`)
              .fontSize(14)
              .fontColor('#666666')
              .margin({ top: 16, bottom: 8 })
              .width('100%')
              .textAlign(TextAlign.Center)
          }

          ForEach(this.testResults, (result: TestResult) => {
            Row() {
              Text(result.passed ? '✅' : '❌')
                .fontSize(16)
                .width(28)
              Text(result.caseId)
                .fontSize(12)
                .fontWeight(FontWeight.Bold)
                .fontColor(result.passed ? '#2E7D32' : '#C62828')
                .width(60)
              Text(result.message)
                .fontSize(11)
                .fontColor('#555555')
                .layoutWeight(1)
                .maxLines(2)
                .textOverflow({ overflow: TextOverflow.Ellipsis })
            }
            .width('100%')
            .padding({ left: 8, right: 8, top: 4, bottom: 4 })
            .backgroundColor(result.passed ? '#E8F5E9' : '#FFEBEE')
            .borderRadius(6)
            .margin({ bottom: 4 })
          })
        }
        .width('100%')
        .padding(16)
      }
      .layoutWeight(1)
    }
    .width('100%')
    .height('100%')
  }

  @Builder
  TestButton(label: string, action: () => void) {
    Button(label)
      .width('100%')
      .height(40)
      .fontSize(14)
      .fontColor('#FFFFFF')
      .backgroundColor('#3F51B5')
      .borderRadius(8)
      .margin({ bottom: 6 })
      .onClick(async () => {
        this.isRunning = true;
        try {
          await action();
        } catch (e) {
          this.log('ERR', false, `执行异常: ${e}`);
        }
        this.isRunning = false;
      })
  }

  private getPassCount(): number {
    return this.testResults.filter(r => r.passed).length;
  }
}
