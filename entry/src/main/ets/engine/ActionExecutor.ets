/**
 * 灵核 - 动作执行器（ActionExecutor）
 * 三层解耦架构 - Layer 3: 执行层
 * 调用Spine运行时接口播放对应动画，动画结束后自动切回idle
 * 管理动画队列，防止冲突
 */
import { ActionRule } from '../model/DataModels';

/**
 * Spine视图接口 - 由SpinePetView组件实现
 */
export interface ISpineView {
  playAnimation(actionName: string, loop?: boolean): Promise<void>;
  isPlaying(): boolean;
  stopCurrent(): void;
}

export class ActionExecutor {
  private spineView: ISpineView | null = null;
  private isPlaying: boolean = false;
  private actionQueue: ActionRule[] = [];
  private currentAction: string = '';

  /**
   * 绑定Spine视图
   */
  bindSpineView(view: ISpineView): void {
    this.spineView = view;
  }

  /**
   * 执行动作规则
   * 若当前正在播放动画，则入队列等待
   */
  async execute(rule: ActionRule): Promise<void> {
    if (!this.spineView) {
      console.error('[ActionExecutor] SpineView not bound');
      return;
    }

    if (this.isPlaying) {
      // 当前正在播放，入队列（高优先级插队）
      this.enqueue(rule);
      return;
    }

    await this.playAction(rule);
  }

  /**
   * 播放动作并自动回切idle
   */
  private async playAction(rule: ActionRule): Promise<void> {
    if (!this.spineView) return;

    this.isPlaying = true;
    this.currentAction = rule.actionName;

    try {
      // 播放指定动画（非循环）
      await this.spineView.playAnimation(rule.actionName, false);

      // 动画播放完成，切回idle
      await this.spineView.playAnimation('idle', true);
      this.currentAction = '';
    } catch (e) {
      console.error(`[ActionExecutor] Animation error for ${rule.actionName}: ${e}`);
      this.currentAction = '';
    } finally {
      this.isPlaying = false;
      // 处理队列中下一个
      this.processNext();
    }
  }

  /**
   * 入队（按优先级排序）
   */
  private enqueue(rule: ActionRule): void {
    // 按priority ASC插入，保持队列优先级顺序
    let inserted = false;
    for (let i = 0; i < this.actionQueue.length; i++) {
      if (rule.priority < this.actionQueue[i].priority) {
        this.actionQueue.splice(i, 0, rule);
        inserted = true;
        break;
      }
    }
    if (!inserted) {
      this.actionQueue.push(rule);
    }
  }

  /**
   * 处理队列中下一个动作
   */
  private async processNext(): Promise<void> {
    if (this.actionQueue.length === 0) return;
    const next = this.actionQueue.shift()!;
    await this.playAction(next);
  }

  /**
   * 获取当前播放状态
   */
  getIsPlaying(): boolean {
    return this.isPlaying;
  }

  /**
   * 获取当前播放的动作名
   */
  getCurrentAction(): string {
    return this.currentAction;
  }

  /**
   * 获取队列长度
   */
  getQueueLength(): number {
    return this.actionQueue.length;
  }

  /**
   * 清空队列
   */
  clearQueue(): void {
    this.actionQueue = [];
  }
}
