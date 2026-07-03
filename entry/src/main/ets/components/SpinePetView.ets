/**
 * 灵核 - Spine宠物视图组件（SpinePetView）
 * 封装Spine运行时调用，实现ISpineView接口
 * 支持点击不同部位（头/身/手）触发不同事件
 * 当Spine未就绪时显示占位图形
 */
import { EventBus } from '../engine/EventBus';
import { ISpineView } from '../engine/ActionExecutor';
import { PetBodyPart, BODY_PART_HEAD, BODY_PART_BODY, BODY_PART_HAND, ActionEvent } from '../model/DataModels';
import { ClickEvent } from '@kit.ArkUI';

// Spine NAPI桥接模块（由C++层提供）
// import spineBridge from 'libentry.so';

/**
 * Spine动画状态
 */
interface SpineAnimationState {
  currentAnimation: string;
  isPlaying: boolean;
  resolveCallback: (() => void) | null;
}

@Component
export struct SpinePetView {
  @Prop skeletonId: string = 'penguin_v1';
  @Prop textureUrl: string = '';
  @Prop emotionValue: number = 0;
  @Prop currentAction: string = 'idle';
  onBodyPartClick?: (part: PetBodyPart) => void;

  @State private spineReady: boolean = false;
  @State private breathScale: number = 1.0;
  @State private isBlinking: boolean = false;
  @State private currentAnimName: string = 'idle_breathe';
  @State private emotionEmoji: string = '😊';

  private breathTimer: number = -1;
  private blinkTimer: number = -1;
  private animState: SpineAnimationState = {
    currentAnimation: 'idle_breathe',
    isPlaying: false,
    resolveCallback: null
  };

  aboutToAppear() {
    this.initSpine();
    this.startBreathAnimation();
    this.startBlinkAnimation();
    this.updateEmotionEmoji();
  }

  aboutToDisappear() {
    if (this.breathTimer !== -1) clearInterval(this.breathTimer);
    if (this.blinkTimer !== -1) clearInterval(this.blinkTimer);
  }

  /**
   * 初始化Spine运行时
   * 实际项目中通过NAPI调用libspine.so
   */
  private async initSpine(): Promise<void> {
    try {
      // TODO: 调用NAPI桥接层初始化Spine
      // await spineBridge.initSkeleton(this.skeletonId, this.textureUrl);
      // this.spineReady = true;
      // 占位模式：Spine未就绪时使用ArkTS图形
      this.spineReady = false;
      console.info('[SpinePetView] Init with skeleton:', this.skeletonId);
    } catch (e) {
      console.error('[SpinePetView] Init failed:', e);
      this.spineReady = false;
    }
  }

  /**
   * 呼吸动画
   */
  private startBreathAnimation(): void {
    this.breathTimer = setInterval(() => {
      this.breathScale = this.breathScale === 1.0 ? 1.03 : 1.0;
    }, 2000);
  }

  /**
   * 眨眼动画
   */
  private startBlinkAnimation(): void {
    this.blinkTimer = setInterval(() => {
      this.isBlinking = true;
      setTimeout(() => { this.isBlinking = false; }, 200);
    }, 3500);
  }

  /**
   * 根据情绪值更新表情
   */
  private updateEmotionEmoji(): void {
    if (this.emotionValue >= 60) this.emotionEmoji = '😄';
    else if (this.emotionValue >= 20) this.emotionEmoji = '😊';
    else if (this.emotionValue >= -20) this.emotionEmoji = '😐';
    else if (this.emotionValue >= -60) this.emotionEmoji = '😢';
    else this.emotionEmoji = '😭';
  }

  /**
   * 播放动画（ISpineView接口实现）
   */
  async playAnimation(actionName: string, loop: boolean = false): Promise<void> {
    this.currentAnimName = actionName;
    this.animState.currentAnimation = actionName;
    this.animState.isPlaying = true;

    if (this.spineReady) {
      // TODO: 调用NAPI播放Spine动画
      // await spineBridge.playAnimation(actionName, loop);
    }

    if (!loop) {
      // 非循环动画：模拟播放完成后resolve
      return new Promise<void>((resolve) => {
        this.animState.resolveCallback = resolve;
        // 模拟动画时长（实际由Spine回调）
        setTimeout(() => {
          this.animState.isPlaying = false;
          if (this.animState.resolveCallback) {
            this.animState.resolveCallback();
            this.animState.resolveCallback = null;
          }
        }, 1500);
      });
    }
  }

  /**
   * 点击部位识别
   * 根据点击Y坐标比例判断：上1/3=头，中1/3=身体，下1/3=手
   */
  private handleAreaClick(y: number, totalHeight: number): void {
    const ratio = y / totalHeight;
    let part: PetBodyPart;

    if (ratio < 0.33) {
      part = 'head';
    } else if (ratio < 0.66) {
      part = 'body';
    } else {
      part = 'hand';
    }

    // 根据点击部位获取触发值
    let triggerValue: string;
    if (part === 'head') {
      triggerValue = BODY_PART_HEAD;
    } else if (part === 'body') {
      triggerValue = BODY_PART_BODY;
    } else {
      triggerValue = BODY_PART_HAND;
    }
    EventBus.getInstance().emit({
      triggerType: 'click',
      triggerValue: triggerValue,
      timestamp: Date.now(),
      source: `spine_click_${part}`
    });

    // 回调通知
    if (this.onBodyPartClick) {
      this.onBodyPartClick(part);
    }
  }

  build() {
    Stack() {
      if (this.spineReady) {
        // Spine渲染区域（占位：实际为XComponent承载Spine画面）
        Column()
          .width('100%')
          .height('100%')
          .backgroundColor('#00000000')
      } else {
        // 占位图形模式（Spine未就绪时的降级显示）
        this.FallbackPetView()
      }

      // 当前动画名显示（调试用）
      Text(this.currentAnimName)
        .fontSize(10)
        .fontColor('#99999999')
        .position({ x: 5, y: 5 })
    }
    .width('100%')
    .height('100%')
    .onClick((event: ClickEvent) => {
      this.handleAreaClick(event.y, 300); // 300为容器高度估算
    })
  }

  /**
   * 占位宠物视图（Spine未就绪时使用）
   */
  @Builder
  FallbackPetView() {
    Column() {
      // 表情
      Text(this.emotionEmoji)
        .fontSize(40)
        .margin({ bottom: 10 })

      // 宠物身体
      Stack() {
        // 身体
        Column()
          .width(80)
          .height(100)
          .backgroundColor('#2C2C2C')
          .borderRadius(40)
          .shadow({ radius: 8, color: '#40000000', offsetX: 2, offsetY: 4 })

        // 肚子
        Column()
          .width(50)
          .height(65)
          .backgroundColor('#FFFFFF')
          .borderRadius(25)
          .margin({ top: 22 })

        // 眼睛
        Row() {
          Column()
            .width(10)
            .height(this.isBlinking ? 2 : 10)
            .backgroundColor('#000000')
            .borderRadius(5)
          Blank().width(20)
          Column()
            .width(10)
            .height(this.isBlinking ? 2 : 10)
            .backgroundColor('#000000')
            .borderRadius(5)
        }
        .margin({ top: -25 })

        // 嘴巴
        Text(this.emotionValue >= 20 ? '▽' : '△')
          .fontSize(14)
          .fontColor('#FFA500')
          .margin({ top: -5 })
      }
      .scale({ x: this.breathScale, y: this.breathScale })
      .animation({ duration: 800, curve: Curve.EaseInOut })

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

      // 部位提示
      Row() {
        Text('👆头').fontSize(9).fontColor('#AAAAAA')
        Blank().width(15)
        Text('👆身').fontSize(9).fontColor('#AAAAAA')
        Blank().width(15)
        Text('👆手').fontSize(9).fontColor('#AAAAAA')
      }
      .margin({ top: 10 })
    }
    .width('100%')
    .height('100%')
    .justifyContent(FlexAlign.Center)
  }
}

/**
 * SpinePetView 实现 ISpineView 接口的适配器
 * 通过回调函数与组件通信，避免直接访问@Component私有字段
 */
export class SpinePetViewAdapter implements ISpineView {
  private playCallback: ((actionName: string, loop: boolean) => Promise<void>) | null = null;
  private isPlayingCallback: (() => boolean) | null = null;
  private stopCallback: (() => void) | null = null;

  setCallbacks(
    playFn: (actionName: string, loop: boolean) => Promise<void>,
    isPlayingFn: () => boolean,
    stopFn: () => void
  ): void {
    this.playCallback = playFn;
    this.isPlayingCallback = isPlayingFn;
    this.stopCallback = stopFn;
  }

  async playAnimation(actionName: string, loop: boolean = false): Promise<void> {
    if (this.playCallback) {
      await this.playCallback(actionName, loop);
    }
  }

  isPlaying(): boolean {
    if (this.isPlayingCallback) {
      return this.isPlayingCallback();
    }
    return false;
  }

  stopCurrent(): void {
    if (this.stopCallback) {
      this.stopCallback();
    }
  }
}
