import { MqttService } from '../service/MqttService';

@Component
export struct SubscribeTab {
  @Consume mqttService: MqttService;

  build() {
    Column() {
      Text('订阅')
        .fontSize(22)
        .fontWeight(FontWeight.Bold)
        .fontColor('#1A1A1A')
        .padding({ left: 16, top: 48, bottom: 8 })
        .width('100%')

      Column() {
        Text('暂无订阅')
          .fontSize(14)
          .fontColor('#99000000')
      }
      .width('100%')
      .layoutWeight(1)
      .justifyContent(FlexAlign.Center)
      .alignItems(HorizontalAlign.Center)
    }
    .width('100%')
    .height('100%')
    .backgroundColor('#F1F3F5')
    .expandSafeArea([SafeAreaType.SYSTEM], [SafeAreaEdge.TOP])
  }
}
