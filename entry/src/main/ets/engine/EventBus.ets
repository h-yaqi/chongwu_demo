/**
 * 灵核 - 事件总线（EventBus）
 * 三层解耦架构 - Layer 1: 事件发射层
 * 任何交互（对话结束、情绪变化、点击）均广播 ActionEvent
 */
import { ActionEvent } from '../model/DataModels';

type EventCallback = (event: ActionEvent) => void;

interface Subscription {
  id: string;
  triggerType: string;       // 监听的triggerType，'*' 表示监听所有
  callback: EventCallback;
}

export class EventBus {
  private static instance: EventBus | null = null;
  private listeners: Map<string, Subscription[]> = new Map();
  private idCounter: number = 0;

  private constructor() {}

  static getInstance(): EventBus {
    if (!EventBus.instance) {
      EventBus.instance = new EventBus();
    }
    return EventBus.instance!;
  }

  /**
   * 订阅事件
   * @param triggerType 事件类型：'emotion' | 'skill' | 'click' | 'idle' | '*'
   * @param callback 回调函数
   * @returns subscriptionId 用于取消订阅
   */
  subscribe(triggerType: string, callback: EventCallback): string {
    const id = `sub_${++this.idCounter}`;
    const subscription: Subscription = { id, triggerType, callback };

    if (!this.listeners.has(triggerType)) {
      this.listeners.set(triggerType, []);
    }
    this.listeners.get(triggerType)!.push(subscription);
    return id;
  }

  /**
   * 广播事件到所有匹配的监听器
   * 同时通知精确匹配和通配符 '*' 监听器
   */
  emit(event: ActionEvent): void {
    // 1. 精确匹配的监听器
    const exactListeners = this.listeners.get(event.triggerType) ?? [];
    for (const sub of exactListeners) {
      try {
        sub.callback(event);
      } catch (e) {
        console.error(`[EventBus] Listener error for ${event.triggerType}: ${e}`);
      }
    }

    // 2. 通配符监听器
    const wildcardListeners = this.listeners.get('*') ?? [];
    for (const sub of wildcardListeners) {
      try {
        sub.callback(event);
      } catch (e) {
        console.error(`[EventBus] Wildcard listener error: ${e}`);
      }
    }
  }

  /**
   * 取消订阅
   */
  unsubscribe(subscriptionId: string): void {
    this.listeners.forEach((subs: Subscription[], key: string) => {
      const filtered = subs.filter((s: Subscription) => s.id !== subscriptionId);
      if (filtered.length !== subs.length) {
        this.listeners.set(key, filtered);
      }
    });
  }

  /**
   * 清除所有订阅（用于测试或重置）
   */
  clearAll(): void {
    this.listeners.clear();
    this.idCounter = 0;
  }

  /**
   * 获取当前订阅数（调试用）
   */
  getSubscriptionCount(): number {
    let count = 0;
    const keys = Array.from(this.listeners.keys());
    for (let i = 0; i < keys.length; i++) {
      const subs = this.listeners.get(keys[i]);
      if (subs) {
        count += subs.length;
      }
    }
    return count;
  }
}
