/**
 * 灵核 - 聊天输入组件（ChatInput）
 * 底部文字输入框 + 发送按钮 + 工具箱入口
 */

@Component
export struct ChatInput {
  @Link inputText: string;
  @State isSending: boolean = false;
  onSend?: (text: string) => void;
  onToolboxOpen?: () => void;

  build() {
    Column() {
      // 输入区域
      Row() {
        // 工具箱按钮
        Column() {
          Text('🧰')
            .fontSize(22)
        }
        .width(40)
        .height(40)
        .backgroundColor('#F0F0F0')
        .borderRadius(20)
        .justifyContent(FlexAlign.Center)
        .onClick(() => {
          if (this.onToolboxOpen) {
            this.onToolboxOpen();
          }
        })

        Blank().width(10)

        // 文字输入框
        TextInput({ text: this.inputText, placeholder: '和宠物说点什么...' })
          .layoutWeight(1)
          .height(40)
          .fontSize(14)
          .backgroundColor('#F5F5F5')
          .borderRadius(20)
          .padding({ left: 16, right: 16 })
          .onChange((value: string) => {
            this.inputText = value;
          })
          .onSubmit(() => {
            this.handleSend();
          })

        Blank().width(10)

        // 发送按钮
        Column() {
          if (this.isSending) {
            // 加载中状态
            Text('...')
              .fontSize(16)
              .fontColor('#FFFFFF')
          } else {
            Text('➤')
              .fontSize(18)
              .fontColor('#FFFFFF')
          }
        }
        .width(40)
        .height(40)
        .backgroundColor(this.canSend() ? '#1976D2' : '#BDBDBD')
        .borderRadius(20)
        .justifyContent(FlexAlign.Center)
        .onClick(() => {
          this.handleSend();
        })
        .animation({ duration: 200, curve: Curve.EaseOut })
      }
      .width('100%')
      .padding({ left: 16, right: 16 })
    }
    .width('100%')
    .padding({ top: 10, bottom: 10 })
    .backgroundColor('#FFFFFF')
    .shadow({ radius: 4, color: '#20000000', offsetX: 0, offsetY: -2 })
  }

  private canSend(): boolean {
    return this.inputText.trim().length > 0 && !this.isSending;
  }

  private handleSend(): void {
    if (!this.canSend()) return;

    const text = this.inputText.trim();
    this.isSending = true;

    if (this.onSend) {
      this.onSend(text);
    }

    // 清空输入
    this.inputText = '';

    // 延迟恢复发送状态（等待AI回复）
    setTimeout(() => {
      this.isSending = false;
    }, 3000);
  }
}
