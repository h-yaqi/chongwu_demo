/**
 * 灵核 - 数据库管理器
 * 基于 relationalStore 实现4张表的建表与CRUD操作
 */
import { relationalStore } from '@kit.ArkData';
import { common } from '@kit.AbilityKit';
import { Pet, Memory, ActionRule, McpTool, TriggerType, CreatePetInput, CreateMemoryInput, CreateMcpToolInput } from '../model/DataModels';

const DB_NAME = 'linghe.db';
const DB_VERSION = 1;

// ==================== SQL建表语句 ====================
const SQL_CREATE_PETS = `CREATE TABLE IF NOT EXISTS pets (
  id            INTEGER PRIMARY KEY AUTOINCREMENT,
  name          TEXT    NOT NULL DEFAULT '小灵',
  skeleton_id   TEXT    NOT NULL DEFAULT 'penguin_v1',
  texture_url   TEXT    NOT NULL DEFAULT '',
  personality_tag TEXT  NOT NULL DEFAULT '傲娇',
  emotion_value INTEGER NOT NULL DEFAULT 0,
  energy        INTEGER NOT NULL DEFAULT 70,
  hunger        INTEGER NOT NULL DEFAULT 80,
  skills        TEXT    NOT NULL DEFAULT '{}',
  resume_tag    TEXT    NOT NULL DEFAULT ''
)`;

const SQL_CREATE_MEMORIES = `CREATE TABLE IF NOT EXISTS memories (
  id                  INTEGER PRIMARY KEY AUTOINCREMENT,
  pet_id              INTEGER NOT NULL,
  user_input          TEXT    NOT NULL,
  pet_reply           TEXT    NOT NULL,
  emotion_label       TEXT    NOT NULL DEFAULT 'neutral',
  extracted_entities  TEXT    NOT NULL DEFAULT '[]',
  timestamp           INTEGER NOT NULL,
  FOREIGN KEY (pet_id) REFERENCES pets(id)
)`;

const SQL_CREATE_ACTION_RULES = `CREATE TABLE IF NOT EXISTS action_rules (
  id            INTEGER PRIMARY KEY AUTOINCREMENT,
  trigger_type  TEXT NOT NULL,
  trigger_value TEXT NOT NULL,
  action_name   TEXT NOT NULL,
  priority      INTEGER NOT NULL DEFAULT 99
)`;

const SQL_CREATE_MCP_TOOLS = `CREATE TABLE IF NOT EXISTS mcp_tools (
  id                  INTEGER PRIMARY KEY AUTOINCREMENT,
  tool_name           TEXT    NOT NULL,
  description         TEXT    NOT NULL DEFAULT '',
  api_endpoint        TEXT    NOT NULL,
  input_schema        TEXT    NOT NULL DEFAULT '{}',
  auth_key_encrypted  TEXT    NOT NULL DEFAULT '',
  is_installed        INTEGER NOT NULL DEFAULT 0
)`;

// 预置动作规则
const DEFAULT_ACTION_RULES = [
  { trigger_type: 'emotion', trigger_value: 'happy', action_name: 'celebrate', priority: 1 },
  { trigger_type: 'emotion', trigger_value: 'excited', action_name: 'jump_joy', priority: 1 },
  { trigger_type: 'emotion', trigger_value: 'love', action_name: 'heart_eyes', priority: 1 },
  { trigger_type: 'emotion', trigger_value: 'sad', action_name: 'comfort_self', priority: 1 },
  { trigger_type: 'emotion', trigger_value: 'angry', action_name: 'rage', priority: 1 },
  { trigger_type: 'emotion', trigger_value: 'fear', action_name: 'tremble', priority: 1 },
  { trigger_type: 'skill', trigger_value: 'Python', action_name: 'skill_unlock', priority: 2 },
  { trigger_type: 'skill', trigger_value: 'achievement', action_name: 'achievement', priority: 2 },
  { trigger_type: 'click', trigger_value: 'head_tap', action_name: 'head_pat', priority: 3 },
  { trigger_type: 'click', trigger_value: 'body_tap', action_name: 'body_shake', priority: 3 },
  { trigger_type: 'click', trigger_value: 'hand_tap', action_name: 'wave_hand', priority: 3 },
  { trigger_type: 'idle', trigger_value: 'default', action_name: 'idle_breathe', priority: 4 }
];

export class DatabaseManager {
  private rdbStore: relationalStore.RdbStore | null = null;
  private static instance: DatabaseManager | null = null;

  static getInstance(): DatabaseManager {
    if (!DatabaseManager.instance) {
      DatabaseManager.instance = new DatabaseManager();
    }
    return DatabaseManager.instance;
  }

  // ==================== 初始化 ====================
  async init(context: common.UIAbilityContext): Promise<void> {
    const config: relationalStore.StoreConfig = {
      name: DB_NAME,
      securityLevel: relationalStore.SecurityLevel.S1
    };
    this.rdbStore = await relationalStore.getRdbStore(context, config);
    await this.createTables();
    await this.seedDefaultRules();
  }

  private async createTables(): Promise<void> {
    const store = this.getStore();
    await store.executeSql(SQL_CREATE_PETS);
    await store.executeSql(SQL_CREATE_MEMORIES);
    await store.executeSql(SQL_CREATE_ACTION_RULES);
    await store.executeSql(SQL_CREATE_MCP_TOOLS);
  }

  private async seedDefaultRules(): Promise<void> {
    const store = this.getStore();
    // 检查是否已有规则
    const resultSet = await store.querySql('SELECT COUNT(*) as cnt FROM action_rules');
    let count = 0;
    if (resultSet.goToFirstRow()) {
      count = resultSet.getLong(0);
    }
    resultSet.close();

    if (count === 0) {
      for (const rule of DEFAULT_ACTION_RULES) {
        await store.executeSql(
          `INSERT INTO action_rules (trigger_type, trigger_value, action_name, priority) VALUES (?, ?, ?, ?)`,
          [rule.trigger_type, rule.trigger_value, rule.action_name, rule.priority]
        );
      }
    }
  }

  private getStore(): relationalStore.RdbStore {
    if (!this.rdbStore) {
      throw new Error('DatabaseManager not initialized. Call init() first.');
    }
    return this.rdbStore;
  }

  // ==================== Pets CRUD ====================
  async createPet(pet: CreatePetInput): Promise<number> {
    const store = this.getStore();
    const bucket: relationalStore.ValuesBucket = {
      'name': pet.name,
      'skeleton_id': pet.skeletonId,
      'texture_url': pet.textureUrl,
      'personality_tag': pet.personalityTag,
      'emotion_value': pet.emotionValue,
      'energy': pet.energy,
      'hunger': pet.hunger,
      'skills': JSON.stringify(pet.skills),
      'resume_tag': pet.resumeTag
    };
    return await store.insert('pets', bucket);
  }

  async getPet(id: number): Promise<Pet | null> {
    const store = this.getStore();
    const predicates = new relationalStore.RdbPredicates('pets');
    predicates.equalTo('id', id);
    const resultSet = await store.query(predicates);
    let pet: Pet | null = null;
    if (resultSet.goToFirstRow()) {
      pet = this.rowToPet(resultSet);
    }
    resultSet.close();
    return pet;
  }

  async getDefaultPet(): Promise<Pet | null> {
    const store = this.getStore();
    const predicates = new relationalStore.RdbPredicates('pets');
    predicates.orderByAsc('id');
    predicates.limitAs(1);
    const resultSet = await store.query(predicates);
    let pet: Pet | null = null;
    if (resultSet.goToFirstRow()) {
      pet = this.rowToPet(resultSet);
    }
    resultSet.close();
    return pet;
  }

  async updatePetEmotion(id: number, emotionValue: number): Promise<void> {
    const store = this.getStore();
    const clamped = Math.max(-100, Math.min(100, emotionValue));
    const bucket: relationalStore.ValuesBucket = { 'emotion_value': clamped };
    const predicates = new relationalStore.RdbPredicates('pets');
    predicates.equalTo('id', id);
    await store.update(bucket, predicates);
  }

  async updatePetSkills(id: number, skills: Record<string, number>): Promise<void> {
    const store = this.getStore();
    const bucket: relationalStore.ValuesBucket = { 'skills': JSON.stringify(skills) };
    const predicates = new relationalStore.RdbPredicates('pets');
    predicates.equalTo('id', id);
    await store.update(bucket, predicates);
  }

  async updatePetResumeTag(id: number, resumeTag: string): Promise<void> {
    const store = this.getStore();
    const bucket: relationalStore.ValuesBucket = { 'resume_tag': resumeTag };
    const predicates = new relationalStore.RdbPredicates('pets');
    predicates.equalTo('id', id);
    await store.update(bucket, predicates);
  }

  async updatePetStatus(id: number, energy: number, hunger: number): Promise<void> {
    const store = this.getStore();
    const bucket: relationalStore.ValuesBucket = {
      'energy': Math.max(0, Math.min(100, energy)),
      'hunger': Math.max(0, Math.min(100, hunger))
    };
    const predicates = new relationalStore.RdbPredicates('pets');
    predicates.equalTo('id', id);
    await store.update(bucket, predicates);
  }

  private rowToPet(rs: relationalStore.ResultSet): Pet {
    return {
      id: rs.getLong(rs.getColumnIndex('id')),
      name: rs.getString(rs.getColumnIndex('name')),
      skeletonId: rs.getString(rs.getColumnIndex('skeleton_id')),
      textureUrl: rs.getString(rs.getColumnIndex('texture_url')),
      personalityTag: rs.getString(rs.getColumnIndex('personality_tag')),
      emotionValue: rs.getLong(rs.getColumnIndex('emotion_value')),
      energy: rs.getLong(rs.getColumnIndex('energy')),
      hunger: rs.getLong(rs.getColumnIndex('hunger')),
      skills: JSON.parse(rs.getString(rs.getColumnIndex('skills'))) as Record<string, number>,
      resumeTag: rs.getString(rs.getColumnIndex('resume_tag'))
    };
  }

  // ==================== Memories CRUD ====================
  async insertMemory(mem: CreateMemoryInput): Promise<number> {
    const store = this.getStore();
    const bucket: relationalStore.ValuesBucket = {
      'pet_id': mem.petId,
      'user_input': mem.userInput,
      'pet_reply': mem.petReply,
      'emotion_label': mem.emotionLabel,
      'extracted_entities': JSON.stringify(mem.extractedEntities),
      'timestamp': mem.timestamp
    };
    return await store.insert('memories', bucket);
  }

  async getRecentMemories(petId: number, limit: number = 3): Promise<Memory[]> {
    const store = this.getStore();
    const predicates = new relationalStore.RdbPredicates('memories');
    predicates.equalTo('pet_id', petId);
    predicates.orderByDesc('timestamp');
    predicates.limitAs(limit);
    const resultSet = await store.query(predicates);
    const memories: Memory[] = [];
    while (resultSet.goToNextRow()) {
      memories.push({
        id: resultSet.getLong(resultSet.getColumnIndex('id')),
        petId: resultSet.getLong(resultSet.getColumnIndex('pet_id')),
        userInput: resultSet.getString(resultSet.getColumnIndex('user_input')),
        petReply: resultSet.getString(resultSet.getColumnIndex('pet_reply')),
        emotionLabel: resultSet.getString(resultSet.getColumnIndex('emotion_label')),
        extractedEntities: JSON.parse(resultSet.getString(resultSet.getColumnIndex('extracted_entities'))) as string[],
        timestamp: resultSet.getLong(resultSet.getColumnIndex('timestamp'))
      });
    }
    resultSet.close();
    return memories;
  }

  // ==================== ActionRules 查询 ====================
  async matchActionRule(triggerType: string, triggerValue: string): Promise<ActionRule | null> {
    const store = this.getStore();
    // 按priority ASC排序，取最高优先级匹配项
    const sql = `SELECT * FROM action_rules
                 WHERE trigger_type = ? AND trigger_value = ?
                 ORDER BY priority ASC LIMIT 1`;
    const resultSet = await store.querySql(sql, [triggerType, triggerValue]);
    let rule: ActionRule | null = null;
    if (resultSet.goToFirstRow()) {
      rule = {
        id: resultSet.getLong(resultSet.getColumnIndex('id')),
        triggerType: resultSet.getString(resultSet.getColumnIndex('trigger_type')) as TriggerType,
        triggerValue: resultSet.getString(resultSet.getColumnIndex('trigger_value')),
        actionName: resultSet.getString(resultSet.getColumnIndex('action_name')),
        priority: resultSet.getLong(resultSet.getColumnIndex('priority'))
      };
    }
    resultSet.close();
    return rule;
  }

  async getAllActionRules(): Promise<ActionRule[]> {
    const store = this.getStore();
    const predicates = new relationalStore.RdbPredicates('action_rules');
    predicates.orderByAsc('priority');
    const resultSet = await store.query(predicates);
    const rules: ActionRule[] = [];
    while (resultSet.goToNextRow()) {
      rules.push({
        id: resultSet.getLong(resultSet.getColumnIndex('id')),
        triggerType: resultSet.getString(resultSet.getColumnIndex('trigger_type')) as TriggerType,
        triggerValue: resultSet.getString(resultSet.getColumnIndex('trigger_value')),
        actionName: resultSet.getString(resultSet.getColumnIndex('action_name')),
        priority: resultSet.getLong(resultSet.getColumnIndex('priority'))
      });
    }
    resultSet.close();
    return rules;
  }

  // ==================== McpTools CRUD ====================
  async insertMcpTool(tool: CreateMcpToolInput): Promise<number> {
    const store = this.getStore();
    const bucket: relationalStore.ValuesBucket = {
      'tool_name': tool.toolName,
      'description': tool.description,
      'api_endpoint': tool.apiEndpoint,
      'input_schema': JSON.stringify(tool.inputSchema),
      'auth_key_encrypted': tool.authKeyEncrypted,
      'is_installed': tool.isInstalled ? 1 : 0
    };
    return await store.insert('mcp_tools', bucket);
  }

  async getInstalledMcpTools(): Promise<McpTool[]> {
    const store = this.getStore();
    const predicates = new relationalStore.RdbPredicates('mcp_tools');
    predicates.equalTo('is_installed', 1);
    const resultSet = await store.query(predicates);
    const tools: McpTool[] = [];
    while (resultSet.goToNextRow()) {
      tools.push(this.rowToMcpTool(resultSet));
    }
    resultSet.close();
    return tools;
  }

  async getAllMcpTools(): Promise<McpTool[]> {
    const store = this.getStore();
    const predicates = new relationalStore.RdbPredicates('mcp_tools');
    const resultSet = await store.query(predicates);
    const tools: McpTool[] = [];
    while (resultSet.goToNextRow()) {
      tools.push(this.rowToMcpTool(resultSet));
    }
    resultSet.close();
    return tools;
  }

  async updateMcpToolAuthKey(id: number, encryptedKey: string): Promise<void> {
    const store = this.getStore();
    const bucket: relationalStore.ValuesBucket = { 'auth_key_encrypted': encryptedKey };
    const predicates = new relationalStore.RdbPredicates('mcp_tools');
    predicates.equalTo('id', id);
    await store.update(bucket, predicates);
  }

  private rowToMcpTool(rs: relationalStore.ResultSet): McpTool {
    return {
      id: rs.getLong(rs.getColumnIndex('id')),
      toolName: rs.getString(rs.getColumnIndex('tool_name')),
      description: rs.getString(rs.getColumnIndex('description')),
      apiEndpoint: rs.getString(rs.getColumnIndex('api_endpoint')),
      inputSchema: JSON.parse(rs.getString(rs.getColumnIndex('input_schema'))) as object,
      authKeyEncrypted: rs.getString(rs.getColumnIndex('auth_key_encrypted')),
      isInstalled: rs.getLong(rs.getColumnIndex('is_installed')) === 1
    };
  }
}
