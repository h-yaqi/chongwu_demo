/**
 * 灵核 - 核心数据模型定义
 * 对应 relationalStore 4张表：pets / memories / action_rules / mcp_tools
 */

// ==================== 宠物表 ====================
export interface Pet {
  id: number;
  name: string;
  skeletonId: string;        // 骨架ID，如 'penguin_v1'
  textureUrl: string;        // 当前皮肤纹理URL
  personalityTag: string;    // 性格标签，如 '傲娇'
  emotionValue: number;      // 情绪值 -100 ~ 100
  energy: number;            // 精力值 0 ~ 100
  hunger: number;            // 饱腹度 0 ~ 100
  skills: Record<string, number>;  // 技能JSON，如 {"Python": 5, "美食": 3}
  resumeTag: string;         // 简历标签，如 '精通Python'
}

// ==================== 记忆表 ====================
export interface Memory {
  id: number;
  petId: number;
  userInput: string;
  petReply: string;
  emotionLabel: string;      // 回复时的情绪标签，如 'happy'/'sad'/'neutral'
  extractedEntities: string[]; // 本轮提取的技能关键词
  timestamp: number;
}

// ==================== 动作规则表 ====================
export type TriggerType = 'emotion' | 'skill' | 'click' | 'idle';

export interface ActionRule {
  id: number;
  triggerType: TriggerType;
  triggerValue: string;      // 如 "happy", "Python", "head_tap"
  actionName: string;        // 对应Spine动画名
  priority: number;          // 1最高
}

// ==================== MCP工具表 ====================
export interface McpTool {
  id: number;
  toolName: string;
  description: string;
  apiEndpoint: string;
  inputSchema: object;       // JSON Schema
  authKeyEncrypted: string;  // 密文（preferences加密存储）
  isInstalled: boolean;
}

// ==================== 事件系统 ====================
export interface ActionEvent {
  triggerType: string;
  triggerValue: string;
  timestamp: number;
  source: string;            // 事件来源标识
}

// ==================== 动作优先级常量 ====================
export const ACTION_PRIORITY = {
  EMOTION: 1,     // 情绪变化（最高）
  SKILL: 2,       // 技能解锁/成就事件
  CLICK: 3,       // UI点击交互
  IDLE: 4         // 默认待机动画（最低）
} as const;

// ==================== 简历阈值常量 ====================
export const RESUME_THRESHOLDS = {
  MASTERY: 5,     // 精通
  EXPERT: 10,     // 资深
  MASTER: 20      // 大师
} as const;

export const RESUME_PREFIX = {
  MASTERY: '精通',
  EXPERT: '资深',
  MASTER: ''
} as const;

// ==================== 情绪标签映射 ====================
export const EMOTION_LABEL_MAP: Record<string, number> = {
  'happy': 20,
  'excited': 30,
  'love': 25,
  'neutral': 0,
  'sad': -15,
  'angry': -25,
  'fear': -20,
  'surprise': 10
};

// ==================== LLM对话相关 ====================
export interface ChatMessage {
  role: 'system' | 'user' | 'assistant' | 'tool';
  content: string;
  toolCallId?: string;
  name?: string;
}

export interface LlmResponse {
  content: string;
  emotionLabel: string;
  toolCalls?: ToolCall[];
}

export interface ToolCall {
  id: string;
  toolName: string;
  arguments: object;
}

// ==================== 点击部位枚举 ====================
export type PetBodyPart = 'head' | 'body' | 'hand';

export const BODY_PART_CLICK_EVENT: Record<PetBodyPart, string> = {
  'head': 'head_tap',
  'body': 'body_tap',
  'hand': 'hand_tap'
};
