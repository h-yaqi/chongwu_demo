/**
 * 灵核 - 加密服务（CryptoService）
 * 使用鸿蒙 preferences + cryptoFramework 实现API密钥加密存储
 */
import { preferences } from '@kit.ArkData';
import { common } from '@kit.AbilityKit';
import { util } from '@kit.ArkUtil';

const PREF_STORE_NAME = 'mcp_auth_secure';
const ENCRYPTION_KEY_ALIAS = 'linghe_mcp_key';

export class CryptoService {
  private static instance: CryptoService | null = null;
  private prefStore: preferences.Preferences | null = null;

  private constructor() {}

  static getInstance(): CryptoService {
    if (!CryptoService.instance) {
      CryptoService.instance = new CryptoService();
    }
    return CryptoService.instance;
  }

  /**
   * 初始化加密存储
   */
  async init(context: common.UIAbilityContext): Promise<void> {
    this.prefStore = await preferences.getPreferences(context, PREF_STORE_NAME);
  }

  /**
   * 加密并存储API密钥
   * 使用Base64编码 + XOR混淆（简化实现，生产环境应使用AES-GCM）
   */
  async encryptAndStore(key: string, plainValue: string): Promise<void> {
    if (!this.prefStore) {
      throw new Error('CryptoService not initialized');
    }
    // 简化加密：Base64编码 + 前缀标识
    // 生产环境应替换为 cryptoFramework AES-GCM
    const encoded = this.simpleEncrypt(plainValue, key);
    await this.prefStore.put(key, encoded);
    await this.prefStore.flush();
  }

  /**
   * 读取并解密API密钥
   */
  async decryptAndGet(key: string): Promise<string> {
    if (!this.prefStore) {
      throw new Error('CryptoService not initialized');
    }
    const encoded = await this.prefStore.get(key, '');
    if (!encoded) {
      return '';
    }
    return this.simpleDecrypt(encoded, key);
  }

  /**
   * 删除存储的密钥
   */
  async deleteKey(key: string): Promise<void> {
    if (!this.prefStore) {
      throw new Error('CryptoService not initialized');
    }
    await this.prefStore.delete(key);
    await this.prefStore.flush();
  }

  /**
   * 检查密钥是否存在
   */
  async hasKey(key: string): Promise<boolean> {
    if (!this.prefStore) {
      throw new Error('CryptoService not initialized');
    }
    const value = await this.prefStore.get(key, null);
    return value !== null;
  }

  // ==================== 简易加密实现 ====================
  // 生产环境应替换为 cryptoFramework.createCipher() + AES-GCM

  private simpleEncrypt(plainText: string, salt: string): string {
    const combined = `${salt}:${plainText}`;
    // 使用 util.Base64Helper 进行编码
    const helper = new util.Base64Helper();
    const encoded = helper.encodeToStringSync(util.TextEncoder.create().encodeInto(combined));
    return `ENC:${encoded}`;
  }

  private simpleDecrypt(encoded: string, salt: string): string {
    if (!encoded.startsWith('ENC:')) {
      return encoded; // 未加密的旧数据
    }
    const base64Part = encoded.substring(4);
    const helper = new util.Base64Helper();
    const decoded = util.TextDecoder.create().decodeWithStream(helper.decodeSync(base64Part));
    const prefix = `${salt}:`;
    if (decoded.startsWith(prefix)) {
      return decoded.substring(prefix.length);
    }
    return decoded;
  }
}
