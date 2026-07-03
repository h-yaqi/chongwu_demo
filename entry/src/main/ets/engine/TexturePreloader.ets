/**
 * 灵核 - 纹理预加载器（TexturePreloader）
 * 双缓冲策略：防止骨架换皮时纹理闪烁
 * 预加载新纹理到非活跃缓冲区，切换时原子交换
 */

/**
 * Spine纹理抽象（实际实现由NAPI桥接层提供）
 */
export interface ISpineTexture {
  getId(): string;
  isValid(): boolean;
  release(): void;
}

/**
 * 纹理加载器接口（由NAPI桥接实现）
 */
export interface ITextureLoader {
  loadTexture(url: string): Promise<ISpineTexture>;
}

export class TexturePreloader {
  private bufferA: ISpineTexture | null = null;
  private bufferB: ISpineTexture | null = null;
  private activeBuffer: 'A' | 'B' = 'A';
  private textureLoader: ITextureLoader | null = null;
  private isLoading: boolean = false;

  /**
   * 绑定纹理加载器（NAPI桥接实现）
   */
  setTextureLoader(loader: ITextureLoader): void {
    this.textureLoader = loader;
  }

  /**
   * 初始化：加载默认纹理到缓冲区A
   */
  async init(defaultTextureUrl: string): Promise<void> {
    if (!this.textureLoader) {
      console.warn('[TexturePreloader] No texture loader set, using fallback');
      return;
    }
    this.bufferA = await this.textureLoader.loadTexture(defaultTextureUrl);
    this.activeBuffer = 'A';
  }

  /**
   * 预加载新纹理到非活跃缓冲区
   * @param textureUrl 新纹理URL
   */
  async preload(textureUrl: string): Promise<void> {
    if (!this.textureLoader) {
      console.warn('[TexturePreloader] No texture loader set');
      return;
    }

    if (this.isLoading) {
      console.warn('[TexturePreloader] Already loading, skip');
      return;
    }

    this.isLoading = true;
    try {
      const targetBuffer = this.activeBuffer === 'A' ? 'B' : 'A';
      const texture = await this.textureLoader.loadTexture(textureUrl);

      // 释放旧的非活跃缓冲区纹理
      const oldTexture = targetBuffer === 'B' ? this.bufferB : this.bufferA;
      if (oldTexture && oldTexture.isValid()) {
        oldTexture.release();
      }

      // 写入目标缓冲区
      if (targetBuffer === 'B') {
        this.bufferB = texture;
      } else {
        this.bufferA = texture;
      }
    } catch (e) {
      console.error(`[TexturePreloader] Preload failed: ${e}`);
    } finally {
      this.isLoading = false;
    }
  }

  /**
   * 原子切换纹理缓冲区（无闪烁）
   * @returns 切换后的活跃纹理
   */
  switchTexture(): ISpineTexture | null {
    const targetBuffer = this.activeBuffer === 'A' ? 'B' : 'A';
    const targetTexture = targetBuffer === 'B' ? this.bufferB : this.bufferA;

    if (!targetTexture || !targetTexture.isValid()) {
      console.warn('[TexturePreloader] Target buffer not ready');
      return this.getActiveTexture();
    }

    this.activeBuffer = targetBuffer;
    return targetTexture;
  }

  /**
   * 获取当前活跃纹理
   */
  getActiveTexture(): ISpineTexture | null {
    return this.activeBuffer === 'A' ? this.bufferA : this.bufferB;
  }

  /**
   * 检查预加载器是否就绪
   */
  isReady(): boolean {
    const active = this.getActiveTexture();
    return active !== null && active.isValid();
  }

  /**
   * 释放所有资源
   */
  dispose(): void {
    if (this.bufferA?.isValid()) {
      this.bufferA.release();
    }
    if (this.bufferB?.isValid()) {
      this.bufferB.release();
    }
    this.bufferA = null;
    this.bufferB = null;
  }
}
