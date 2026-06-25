import { ChatMessage } from '../model/MqttMessage';

@Component
export struct MessageItem {
  @ObjectLink message: ChatMessage;

  build() {
    Column() {
      Row() {
        Text(this.formatTime(this.message.timestamp))
          .fontSize(10)
          .fontColor('#99000000')
        Blank()
        Text(this.message.isSelf ? '已发送' : '已接收')
          .fontSize(10)
          .fontColor(this.message.isSelf ? '#007DFF' : '#34C759')
        Text('  ·  ')
          .fontSize(10)
          .fontColor('#99000000')
        Text(this.message.topic)
          .fontSize(10)
          .fontColor('#99000000')
          .maxLines(1)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
          .constraintSize({ maxWidth: 120 })
      }
      .width('100%')
      .padding({ left: 2, right: 2 })

      Row() {
        Text(this.message.payload)
          .fontSize(14)
          .fontColor('#1A1A1A')
          .padding({ left: 12, right: 12, top: 8, bottom: 8 })
          .borderRadius(12)
          .backgroundColor(this.message.isSelf ? '#E8F4FD' : '#FFFFFF')
          .constraintSize({ maxWidth: '75%' })
      }
      .width('100%')
      .justifyContent(this.message.isSelf ? FlexAlign.End : FlexAlign.Start)
      .margin({ top: 4 })
    }
    .width('100%')
    .padding({ top: 6, bottom: 6, left: 12, right: 12 })
  }

  private formatTime(timestamp: number): string {
    const date = new Date(timestamp);
    const hours = String(date.getHours()).padStart(2, '0');
    const minutes = String(date.getMinutes()).padStart(2, '0');
    const seconds = String(date.getSeconds()).padStart(2, '0');
    return `${hours}:${minutes}:${seconds}`;
  }
}
