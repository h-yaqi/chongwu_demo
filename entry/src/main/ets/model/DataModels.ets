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

// ==================== 创建输入接口（替代Omit） ====================
export interface CreatePetInput {
  name: string;
  skeletonId: string;
  textureUrl: string;
  personalityTag: string;
  emotionValue: number;
  energy: number;
  hunger: number;
  skills: Record<string, number>;
  resumeTag: string;
}

export interface CreateMemoryInput {
  petId: number;
  userInput: string;
  petReply: string;
  emotionLabel: string;
  extractedEntities: string[];
  timestamp: number;
}

export interface CreateMcpToolInput {
  toolName: string;
  description: string;
  apiEndpoint: string;
  inputSchema: object;
  authKeyEncrypted: string;
  isInstalled: boolean;
}

// ==================== 动作优先级枚举 ====================
export enum ActionPriority {
  EMOTION = 1,
  SKILL = 2,
  CLICK = 3,
  IDLE = 4
}

// ==================== 简历阈值枚举 ====================
export enum ResumeThreshold {
  MASTERY = 5,
  EXPERT = 10,
  MASTER = 20
}

// ==================== 简历前缀映射 ====================
export const RESUME_PREFIX_MASTERY: string = '精通';
export const RESUME_PREFIX_EXPERT: string = '资深';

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

export const BODY_PART_HEAD: string = 'head_tap';
export const BODY_PART_BODY: string = 'body_tap';
export const BODY_PART_HAND: string = 'hand_tap';
