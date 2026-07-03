/**
 * 灵核 - MCP工具服务（McpService）
 * 负责调用第三方MCP工具，包含：
 * - 5秒超时 + 1次重试机制
 * - API密钥解密调用
 * - 工具调用结果返回
 */
import { http } from '@kit.NetworkKit';
import { McpTool, ToolCall } from '../model/DataModels';
import { CryptoService } from './CryptoService';
import { DatabaseManager } from './DatabaseManager';

const TIMEOUT_MS = 5000;
const MAX_RETRIES = 1;

export class McpService {
  private db: DatabaseManager;
  private crypto: CryptoService;

  constructor(db: DatabaseManager) {
    this.db = db;
    this.crypto = CryptoService.getInstance();
  }

  /**
   * 调用MCP工具
   * @param tool MCP工具定义
   * @param params 调用参数
   * @returns 工具返回结果
   */
  async callTool(tool: McpTool, params: object): Promise<object> {
    // 解密API密钥
    const apiKey = await this.crypto.decryptAndGet(`tool_${tool.id}_key`);

    let lastError: Error | null = null;

    for (let attempt = 0; attempt <= MAX_RETRIES; attempt++) {
      try {
        const result = await this.executeRequest(tool, apiKey, params);
        return result;
      } catch (e) {
        lastError = e as Error;
        console.warn(`[McpService] Attempt ${attempt + 1} failed: ${lastError.message}`);

        if (attempt < MAX_RETRIES) {
          // 等待500ms后重试
          await this.delay(500);
        }
      }
    }

    throw lastError ?? new Error('MCP tool call failed after retries');
  }

  /**
   * 执行HTTP请求（带超时控制）
   */
  private async executeRequest(tool: McpTool, apiKey: string, params: object): Promise<object> {
    const httpRequest = http.createHttp();

    try {
      // Promise.race 实现超时控制
      const result = await Promise.race([
        this.doHttpRequest(httpRequest, tool, apiKey, params),
        this.timeoutPromise()
      ]);

      return result as object;
    } finally {
      httpRequest.destroy();
    }
  }

  private async doHttpRequest(
    httpRequest: http.HttpRequest,
    tool: McpTool,
    apiKey: string,
    params: object
  ): Promise<object> {
    const headers: Record<string, string> = {
      'Content-Type': 'application/json'
    };
    if (apiKey.length > 0) {
      headers['Authorization'] = `Bearer ${apiKey}`;
    }

    const response = await httpRequest.request(tool.apiEndpoint, {
      method: http.RequestMethod.POST,
      header: headers,
      extraData: JSON.stringify(params)
    });

    if (response.responseCode === http.ResponseCode.OK) {
      return JSON.parse(response.result as string);
    } else {
      throw new Error(`HTTP ${response.responseCode}: ${response.result}`);
    }
  }

  private timeoutPromise(): Promise<never> {
    return new Promise((_, reject) => {
      setTimeout(() => reject(new Error('TIMEOUT')), TIMEOUT_MS);
    });
  }

  private delay(ms: number): Promise<void> {
    return new Promise(resolve => setTimeout(resolve, ms));
  }

  /**
   * 获取已安装工具列表（用于System Prompt注入）
   */
  async getInstalledToolsDescription(): Promise<string> {
    const tools = await this.db.getInstalledMcpTools();
    if (tools.length === 0) return '暂无已安装工具';

    return tools.map(t => `- ${t.toolName}: ${t.description}`).join('\n');
  }

  /**
   * 构建Function Calling的tools定义（OpenAI格式）
   */
  async buildToolsDefinition(): Promise<object[]> {
    const tools = await this.db.getInstalledMcpTools();
    return tools.map(t => ({
      type: 'function',
      function: {
        name: t.toolName,
        description: t.description,
        parameters: t.inputSchema
      }
    }));
  }

  /**
   * 根据工具名查找工具
   */
  async findToolByName(toolName: string): Promise<McpTool | null> {
    const tools = await this.db.getInstalledMcpTools();
    return tools.find(t => t.toolName === toolName) ?? null;
  }
}
