/**
 * 灵核 - 大模型服务（LlmService）
 * 负责与AI大模型API交互，包含：
 * - System Prompt动态注入（性格标签 + 已安装MCP工具描述）
 * - 记忆检索（最近3条相关记忆）
 * - Function Calling判断与处理
 * - 情绪标签提取
 */
import { http } from '@kit.NetworkKit';
import { ChatMessage, LlmResponse, ToolCall, Pet, Memory } from '../model/DataModels';
import { DatabaseManager } from './DatabaseManager';
import { McpService } from './McpService';

// ==================== LLM API 接口定义 ====================
interface LlmApiFunction {
  name: string;
  arguments: string;
}

interface LlmApiToolCallRaw {
  id: string;
  type: string;
  function: LlmApiFunction;
}

interface LlmApiMessage {
  content: string | null;
  tool_calls: LlmApiToolCallRaw[] | null;
}

interface LlmApiChoice {
  index: number;
  message: LlmApiMessage;
  finish_reason: string;
}

interface LlmApiResponse {
  id: string;
  choices: LlmApiChoice[];
  model: string;
}

interface LlmApiToolDef {
  type: string;
  function: LlmApiToolFuncDef;
}

interface LlmApiToolFuncDef {
  name: string;
  description: string;
  parameters: object;
}

interface LlmApiRequestBody {
  model: string;
  messages: ChatMessage[];
  temperature: number;
  max_tokens: number;
  tools: LlmApiToolDef[];
}

const LLM_API_ENDPOINT = 'https://api.openai.com/v1/chat/completions';
const LLM_MODEL = 'gpt-4o-mini';
const LLM_TIMEOUT_MS = 15000;

export class LlmService {
  private db: DatabaseManager;
  private mcpService: McpService;
  private apiKey: string = '';

  constructor(db: DatabaseManager, mcpService: McpService) {
    this.db = db;
    this.mcpService = mcpService;
  }

  /**
   * 设置API密钥
   */
  setApiKey(key: string): void {
    this.apiKey = key;
  }

  /**
   * 发送对话请求（完整链路）
   * @param pet 当前宠物信息
   * @param userInput 用户输入
   * @returns LLM响应（含回复内容、情绪标签、工具调用）
   */
  async chat(pet: Pet, userInput: string): Promise<LlmResponse> {
    // 1. 检索最近3条相关记忆
    const memories = await this.db.getRecentMemories(pet.id, 3);

    // 2. 构建System Prompt（动态注入性格标签 + MCP工具描述）
    const systemPrompt = await this.buildSystemPrompt(pet);

    // 3. 构建消息列表
    const messages = this.buildMessages(systemPrompt, memories, userInput);

    // 4. 构建tools定义
    const tools = await this.mcpService.buildToolsDefinition();

    // 5. 调用LLM API
    const response = await this.callLlmApi(messages, tools);

    return response;
  }

  /**
   * 构建System Prompt
   * 动态注入：性格标签 + 已安装MCP工具描述 + 简历标签
   */
  private async buildSystemPrompt(pet: Pet): Promise<string> {
    const toolsDesc = await this.mcpService.getInstalledToolsDescription();

    return `你是"${pet.name}"，一只拥有独特性格的AI宠物伴侣。

## 性格特征
你的性格标签是：**${pet.personalityTag}**
请始终保持这个性格特点来回应主人。

## 当前状态
- 情绪值: ${pet.emotionValue}（-100到100，正值开心，负值不开心）
- 精力: ${pet.energy}/100
- 饱腹度: ${pet.hunger}/100
- 简历标签: ${pet.resumeTag || '暂无'}

## 可用工具
${toolsDesc}

## 回复要求
1. 保持${pet.personalityTag}的性格特点
2. 回复简短可爱，不超过50字
3. 在回复末尾用 [emotion:标签] 格式标注当前情绪（可选：happy/sad/angry/excited/neutral/love/fear/surprise）
4. 如果需要使用工具，请按格式调用

示例回复：
"哼，才不是特意等你的呢！[emotion:happy]"
"Python真的很有趣呢，我最喜欢和主人一起学编程了！[emotion:excited]"`;
  }

  /**
   * 构建消息列表（含历史记忆）
   */
  private buildMessages(
    systemPrompt: string,
    memories: Memory[],
    userInput: string
  ): ChatMessage[] {
    const messages: ChatMessage[] = [
      { role: 'system', content: systemPrompt }
    ];

    // 注入最近记忆（按时间正序）
    const sortedMemories = memories.slice().reverse();
    for (const mem of sortedMemories) {
      messages.push({ role: 'user', content: mem.userInput });
      messages.push({ role: 'assistant', content: mem.petReply });
    }

    // 当前用户输入
    messages.push({ role: 'user', content: userInput });

    return messages;
  }

  /**
   * 调用LLM API
   */
  private async callLlmApi(
    messages: ChatMessage[],
    tools: object[]
  ): Promise<LlmResponse> {
    const httpRequest = http.createHttp();

    try {
      const requestBody: LlmApiRequestBody = {
        model: LLM_MODEL,
        messages: messages,
        temperature: 0.8,
        max_tokens: 200,
        tools: []
      };

      // 如果有可用工具，添加工具定义
      if (tools.length > 0) {
        const toolDefs: LlmApiToolDef[] = [];
        for (let i = 0; i < tools.length; i++) {
          const t = tools[i] as LlmApiToolDef;
          toolDefs.push(t);
        }
        requestBody.tools = toolDefs;
      }

      const response = await Promise.race([
        httpRequest.request(LLM_API_ENDPOINT, {
          method: http.RequestMethod.POST,
          header: {
            'Content-Type': 'application/json',
            'Authorization': `Bearer ${this.apiKey}`
          },
          extraData: JSON.stringify(requestBody)
        }),
        new Promise<never>((_, reject) =>
          setTimeout(() => reject(new Error('LLM API timeout')), LLM_TIMEOUT_MS)
        )
      ]);

      const result: LlmApiResponse = JSON.parse((response as http.HttpResponse).result as string) as LlmApiResponse;
      return this.parseLlmResponse(result);
    } finally {
      httpRequest.destroy();
    }
  }

  /**
   * 解析LLM响应，提取内容和情绪标签
   */
  private parseLlmResponse(result: LlmApiResponse): LlmResponse {
    const choices = result.choices;
    if (!choices || choices.length === 0) {
      return { content: '...', emotionLabel: 'neutral' };
    }

    const message = choices[0].message;
    let content: string = message.content ?? '';

    // 提取情绪标签 [emotion:xxx]
    let emotionLabel = 'neutral';
    const emotionMatch = content.match(/\[emotion:(\w+)\]/);
    if (emotionMatch) {
      emotionLabel = emotionMatch[1];
      content = content.replace(/\[emotion:\w+\]/, '').trim();
    }

    // 检查是否有工具调用
    const toolCalls: ToolCall[] = [];
    if (message.tool_calls) {
      for (let i = 0; i < message.tool_calls.length; i++) {
        const call = message.tool_calls[i];
        toolCalls.push({
          id: call.id,
          toolName: call.function.name,
          arguments: JSON.parse(call.function.arguments || '{}')
        });
      }
    }

    return {
      content: content,
      emotionLabel: emotionLabel,
      toolCalls: toolCalls.length > 0 ? toolCalls : undefined
    };
  }
}
