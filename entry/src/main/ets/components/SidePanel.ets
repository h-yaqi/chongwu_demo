/**
 * 灵核 - 侧滑面板（SidePanel）
 * 显示宠物简历（技能树进度条）和已安装MCP工具列表
 */
import { McpTool } from '../model/DataModels';

interface SkillTreeItem {
  name: string;
  count: number;
  level: string;
  progress: number;
}

@Component
export struct SidePanel {
  @Prop resumeTag: string = '';
  @Prop petName: string = '小灵';
  @Prop personalityTag: string = '傲娇';
  @Prop emotionValue: number = 0;
  skillTree: SkillTreeItem[] = [];
  mcpTools: McpTool[] = [];
  onToolToggle?: (toolId: number, install: boolean) => void;

  @State private activeTab: number = 0;

  build() {
    Column() {
      // 宠物信息头部
      this.PetHeader()

      // Tab切换
      this.TabBar()

      // 内容区域
      if (this.activeTab === 0) {
        this.ResumeContent()
      } else {
        this.ToolsContent()
      }
    }
    .width('100%')
    .height('100%')
    .backgroundColor('#F8F9FA')
  }

  @Builder
  PetHeader() {
    Column() {
      Row() {
        // 宠物头像占位
        Column() {
          Text('🐧')
            .fontSize(30)
        }
        .width(50)
        .height(50)
        .backgroundColor('#E3F2FD')
        .borderRadius(25)
        .justifyContent(FlexAlign.Center)

        Column() {
          Text(this.petName)
            .fontSize(18)
            .fontWeight(FontWeight.Bold)
            .fontColor('#333333')

          Text(`性格: ${this.personalityTag}`)
            .fontSize(12)
            .fontColor('#666666')
            .margin({ top: 4 })
        }
        .margin({ left: 12 })
        .alignItems(HorizontalAlign.Start)

        Blank()

        // 情绪指示
        Text(this.getEmotionEmoji())
          .fontSize(24)
      }
      .width('100%')

      // 简历标签
      if (this.resumeTag) {
        Text(this.resumeTag)
          .fontSize(13)
          .fontColor('#1976D2')
          .backgroundColor('#E3F2FD')
          .borderRadius(12)
          .padding({ left: 12, right: 12, top: 4, bottom: 4 })
          .margin({ top: 10 })
      }
    }
    .width('100%')
    .padding(16)
    .backgroundColor('#FFFFFF')
    .borderRadius({ bottomLeft: 16, bottomRight: 16 })
    .shadow({ radius: 4, color: '#20000000', offsetX: 0, offsetY: 2 })
  }

  @Builder
  TabBar() {
    Row() {
      this.TabItem('📋 宠物简历', 0)
      Blank().width(10)
      this.TabItem('🔧 MCP工具', 1)
    }
    .width('100%')
    .padding({ left: 16, right: 16, top: 12, bottom: 8 })
  }

  @Builder
  TabItem(label: string, index: number) {
    Text(label)
      .fontSize(14)
      .fontWeight(this.activeTab === index ? FontWeight.Bold : FontWeight.Normal)
      .fontColor(this.activeTab === index ? '#1976D2' : '#666666')
      .backgroundColor(this.activeTab === index ? '#E3F2FD' : '#00000000')
      .borderRadius(16)
      .padding({ left: 14, right: 14, top: 6, bottom: 6 })
      .layoutWeight(1)
      .textAlign(TextAlign.Center)
      .onClick(() => { this.activeTab = index; })
  }

  @Builder
  ResumeContent() {
    Scroll() {
      Column() {
        Text('技能树')
          .fontSize(16)
          .fontWeight(FontWeight.Bold)
          .fontColor('#333333')
          .width('100%')
          .margin({ bottom: 12 })

        if (this.skillTree.length === 0) {
          // 空状态
          Column() {
            Text('🌱')
              .fontSize(40)
              .margin({ bottom: 8 })
            Text('还没有习得任何技能')
              .fontSize(14)
              .fontColor('#999999')
            Text('和宠物多聊聊天吧~')
              .fontSize(12)
              .fontColor('#BBBBBB')
              .margin({ top: 4 })
          }
          .width('100%')
          .padding(30)
          .justifyContent(FlexAlign.Center)
        } else {
          // 技能列表
          ForEach(this.skillTree, (item: SkillTreeItem) => {
            this.SkillItem(item)
          })
        }
      }
      .width('100%')
      .padding(16)
    }
    .layoutWeight(1)
  }

  @Builder
  SkillItem(item: SkillTreeItem) {
    Column() {
      Row() {
        Text(item.name)
          .fontSize(14)
          .fontWeight(FontWeight.Medium)
          .fontColor('#333333')

        Blank()

        Text(item.level)
          .fontSize(12)
          .fontColor(this.getLevelColor(item.level))
          .backgroundColor(this.getLevelBgColor(item.level))
          .borderRadius(8)
          .padding({ left: 8, right: 8, top: 2, bottom: 2 })
      }
      .width('100%')

      // 进度条
      Stack({ alignContent: Alignment.Start }) {
        Row()
          .width('100%')
          .height(8)
          .backgroundColor('#E0E0E0')
          .borderRadius(4)

        Row()
          .width(`${item.progress}%`)
          .height(8)
          .backgroundColor(this.getLevelColor(item.level))
          .borderRadius(4)
          .animation({ duration: 500, curve: Curve.EaseOut })
      }
      .width('100%')
      .margin({ top: 6 })

      Text(`累计提及 ${item.count} 次`)
        .fontSize(11)
        .fontColor('#999999')
        .margin({ top: 4 })
    }
    .width('100%')
    .padding(12)
    .backgroundColor('#FFFFFF')
    .borderRadius(12)
    .margin({ bottom: 8 })
    .shadow({ radius: 2, color: '#10000000', offsetX: 0, offsetY: 1 })
  }

  @Builder
  ToolsContent() {
    Scroll() {
      Column() {
        Text('已安装MCP工具')
          .fontSize(16)
          .fontWeight(FontWeight.Bold)
          .fontColor('#333333')
          .width('100%')
          .margin({ bottom: 12 })

        if (this.mcpTools.length === 0) {
          Column() {
            Text('🔧')
              .fontSize(40)
              .margin({ bottom: 8 })
            Text('暂无已安装工具')
              .fontSize(14)
              .fontColor('#999999')
          }
          .width('100%')
          .padding(30)
          .justifyContent(FlexAlign.Center)
        } else {
          ForEach(this.mcpTools, (tool: McpTool) => {
            this.ToolItem(tool)
          })
        }
      }
      .width('100%')
      .padding(16)
    }
    .layoutWeight(1)
  }

  @Builder
  ToolItem(tool: McpTool) {
    Row() {
      Text(tool.isInstalled ? '✅' : '❌')
        .fontSize(20)
        .margin({ right: 10 })

      Column() {
        Text(tool.toolName)
          .fontSize(14)
          .fontWeight(FontWeight.Medium)
          .fontColor('#333333')

        Text(tool.description)
          .fontSize(12)
          .fontColor('#666666')
          .margin({ top: 4 })
          .maxLines(2)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
      }
      .alignItems(HorizontalAlign.Start)
      .layoutWeight(1)

      // 安装/卸载按钮
      Button(tool.isInstalled ? '卸载' : '安装')
        .fontSize(12)
        .height(28)
        .fontColor('#FFFFFF')
        .backgroundColor(tool.isInstalled ? '#F44336' : '#4CAF50')
        .borderRadius(14)
        .onClick(() => {
          if (this.onToolToggle) {
            this.onToolToggle(tool.id, !tool.isInstalled);
          }
        })
    }
    .width('100%')
    .padding(12)
    .backgroundColor('#FFFFFF')
    .borderRadius(12)
    .margin({ bottom: 8 })
    .shadow({ radius: 2, color: '#10000000', offsetX: 0, offsetY: 1 })
  }

  private getEmotionEmoji(): string {
    if (this.emotionValue >= 60) return '😄';
    if (this.emotionValue >= 20) return '😊';
    if (this.emotionValue >= -20) return '😐';
    if (this.emotionValue >= -60) return '😢';
    return '😭';
  }

  private getLevelColor(level: string): string {
    switch (level) {
      case '大师': return '#FF6F00';
      case '资深': return '#7B1FA2';
      case '精通': return '#1976D2';
      default: return '#757575';
    }
  }

  private getLevelBgColor(level: string): string {
    switch (level) {
      case '大师': return '#FFF3E0';
      case '资深': return '#F3E5F5';
      case '精通': return '#E3F2FD';
      default: return '#F5F5F5';
    }
  }
}
