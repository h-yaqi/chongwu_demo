/**
 * 灵核 - 规则引擎（RuleEngine）
 * 三层解耦架构 - Layer 2: 规则引擎层
 * 监听事件，根据 action_rules 表匹配动作，按 priority ASC（1最高）取最高优先级匹配项
 * 预留 IActionGenerator 扩展接口（V2版本可根据骨架JSON和情绪向量生成新关键帧）
 */
import { ActionEvent, ActionRule } from '../model/DataModels';
import { DatabaseManager } from '../service/DatabaseManager';
import { EventBus } from './EventBus';

/**
 * V2扩展接口：可根据骨架JSON和情绪向量生成新关键帧
 * 未来版本实现
 */
export interface IActionGenerator {
  generateAction(skeletonJson: object, emotionVector: number[]): string;
}

export class RuleEngine {
  private db: DatabaseManager;
  private actionGenerator: IActionGenerator | null = null; // V2预留
  private eventSubId: string = '';

  constructor(db: DatabaseManager) {
    this.db = db;
  }

  /**
   * 注册V2扩展生成器
   */
  registerActionGenerator(gen: IActionGenerator): void {
    this.actionGenerator = gen;
  }

  /**
   * 启动规则引擎，监听EventBus事件
   * @param onMatched 匹配到规则后的回调，传递ActionRule给ActionExecutor
   */
  start(onMatched: (rule: ActionRule) => void): void {
    const eventBus = EventBus.getInstance();
    this.eventSubId = eventBus.subscribe('*', async (event: ActionEvent) => {
      const rule = await this.resolve(event);
      if (rule) {
        onMatched(rule);
      }
    });
  }

  /**
   * 停止规则引擎
   */
  stop(): void {
    if (this.eventSubId) {
      EventBus.getInstance().unsubscribe(this.eventSubId);
      this.eventSubId = '';
    }
  }

  /**
   * 核心裁决逻辑：根据事件匹配最高优先级规则
   * 按 priority ASC 排序（值越小优先级越高），取第一个匹配项
   */
  async resolve(event: ActionEvent): Promise<ActionRule | null> {
    // 1. 精确匹配
    const rule = await this.db.matchActionRule(event.triggerType, event.triggerValue);
    if (rule) {
      return rule;
    }

    // 2. 若无精确匹配，尝试V2扩展生成器
    if (this.actionGenerator) {
      try {
        const generatedAction = this.actionGenerator.generateAction({}, []);
        if (generatedAction) {
          return {
            id: -1,
            triggerType: event.triggerType as 'emotion' | 'skill' | 'click' | 'idle',
            triggerValue: event.triggerValue,
            actionName: generatedAction,
            priority: 99
          };
        }
      } catch (e) {
        console.error(`[RuleEngine] IActionGenerator error: ${e}`);
      }
    }

    // 3. 无匹配
    return null;
  }

  /**
   * 批量解析：当事件可能匹配多条规则时，返回所有匹配项（按priority排序）
   * 用于调试或日志
   */
  async resolveAll(event: ActionEvent): Promise<ActionRule[]> {
    const allRules = await this.db.getAllActionRules();
    return allRules.filter(r =>
      r.triggerType === event.triggerType && r.triggerValue === event.triggerValue
    );
  }
}
