/**
 * 灵核 - 简历服务（ResumeService）
 * 实现增量能力值更新算法：
 * 每次对话后仅提取本轮回复中的实体关键词进行计数累加
 * 达到阈值则更新简历标签并触发skill_unlock事件
 */
import { DatabaseManager } from './DatabaseManager';
import { EventBus } from '../engine/EventBus';
import { RESUME_THRESHOLDS, RESUME_PREFIX } from '../model/DataModels';

/**
 * 实体提取结果
 * 实际项目中可接入NER模型或关键词提取API
 */
export interface EntityExtractionResult {
  entities: string[];
}

/**
 * 简易实体提取器（占位实现）
 * 生产环境应替换为NLP模型调用
 */
export class EntityExtractor {
  // 已知技能词库（可扩展）
  private static readonly KNOWN_SKILLS: Set<string> = new Set([
    'Python', 'JavaScript', 'TypeScript', 'Java', 'C++', 'Go', 'Rust',
    'React', 'Vue', 'Angular', 'Node.js', 'Django', 'Flask',
    '机器学习', '深度学习', '自然语言处理', '计算机视觉',
    '数据分析', '大数据', '云计算', 'Docker', 'Kubernetes',
    '美食', '烹饪', '烘焙', '摄影', '绘画', '音乐', '编程',
    '写作', '翻译', '设计', 'UI设计', '产品设计',
    'pandas', 'numpy', 'TensorFlow', 'PyTorch',
    'SQL', 'MongoDB', 'Redis', 'PostgreSQL'
  ]);

  /**
   * 从文本中提取实体关键词
   * 简易实现：基于已知词库匹配
   */
  static extract(text: string): string[] {
    const found: string[] = [];
    for (const skill of EntityExtractor.KNOWN_SKILLS) {
      if (text.includes(skill)) {
        found.push(skill);
      }
    }
    return found;
  }
}

export class ResumeService {
  private db: DatabaseManager;
  private eventBus: EventBus;

  constructor(db: DatabaseManager) {
    this.db = db;
    this.eventBus = EventBus.getInstance();
  }

  /**
   * 对话完成后的增量更新主流程
   * @param petId 宠物ID
   * @param userInput 用户输入
   * @param petReply 宠物回复
   * @param emotionLabel 情绪标签
   */
  async onDialogueComplete(
    petId: number,
    userInput: string,
    petReply: string,
    emotionLabel: string
  ): Promise<void> {
    // Step 1: 提取本轮回复中的实体关键词
    const entities = EntityExtractor.extract(petReply);

    // Step 2: 查询当前宠物的skills
    const pet = await this.db.getPet(petId);
    if (!pet) {
      console.error(`[ResumeService] Pet not found: ${petId}`);
      return;
    }

    const currentSkills: Record<string, number> = { ...pet.skills };
    const triggeredSkills: string[] = [];

    // Step 3: 增量更新（仅处理本轮entities）
    for (const entity of entities) {
      if (currentSkills[entity] !== undefined) {
        currentSkills[entity] += 1;
      } else {
        currentSkills[entity] = 1;
      }

      // Step 4: 检查是否达到阈值
      if (currentSkills[entity] === RESUME_THRESHOLDS.MASTERY) {
        triggeredSkills.push(entity);
      }
    }

    // 持久化skills变化
    if (entities.length > 0) {
      await this.db.updatePetSkills(petId, currentSkills);
    }

    // Step 5: 达到阈值 → 更新简历标签
    for (const skill of triggeredSkills) {
      const tag = this.buildResumeTag(skill, currentSkills[skill]);
      await this.db.updatePetResumeTag(petId, tag);

      // 触发skill_unlock事件 → 播放庆祝动画
      this.eventBus.emit({
        triggerType: 'skill',
        triggerValue: skill,
        timestamp: Date.now(),
        source: 'resume_update'
      });
    }

    // Step 6: 存储记忆
    await this.db.insertMemory({
      petId: petId,
      userInput: userInput,
      petReply: petReply,
      emotionLabel: emotionLabel,
      extractedEntities: entities,
      timestamp: Date.now()
    });
  }

  /**
   * 根据技能计数构建简历标签
   */
  private buildResumeTag(skill: string, count: number): string {
    if (count >= RESUME_THRESHOLDS.MASTER) {
      return `${skill}大师`;
    } else if (count >= RESUME_THRESHOLDS.EXPERT) {
      return `${RESUME_PREFIX.EXPERT}${skill}开发者`;
    } else if (count >= RESUME_THRESHOLDS.MASTERY) {
      return `${RESUME_PREFIX.MASTERY}${skill}`;
    }
    return '';
  }

  /**
   * 获取宠物完整简历信息（供侧滑面板展示）
   */
  async getResumeInfo(petId: number): Promise<{
    resumeTag: string;
    skills: Record<string, number>;
    skillTree: Array<{ name: string; count: number; level: string; progress: number }>;
  } | null> {
    const pet = await this.db.getPet(petId);
    if (!pet) return null;

    const skillTree = Object.entries(pet.skills).map(([name, count]) => {
      let level = '入门';
      let progress = Math.min(100, (count / RESUME_THRESHOLDS.MASTER) * 100);
      if (count >= RESUME_THRESHOLDS.MASTER) {
        level = '大师';
      } else if (count >= RESUME_THRESHOLDS.EXPERT) {
        level = '资深';
      } else if (count >= RESUME_THRESHOLDS.MASTERY) {
        level = '精通';
      }
      return { name, count, level, progress };
    });

    // 按计数降序排列
    skillTree.sort((a, b) => b.count - a.count);

    return {
      resumeTag: pet.resumeTag,
      skills: pet.skills,
      skillTree
    };
  }
}
