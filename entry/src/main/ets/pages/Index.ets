import { MqttService } from '../service/MqttService';
import { ConnectTab } from '../components/ConnectTab';
import { PublishTab } from '../components/PublishTab';
import { HdsTabs, HdsTabsController, hdsMaterial } from '@kit.UIDesignKit';

@Entry
@Component
struct Index {
  @State currentIndex: number = 0;
  @Provide mqttService: MqttService = new MqttService();
  private tabsController: HdsTabsController = new HdsTabsController();

  @Builder
  tabBuilder(index: number, title: string, icon: Resource, activeIcon: Resource) {
    Column() {
      SymbolGlyph(this.currentIndex === index ? activeIcon : icon)
        .fontSize(24)
        .fontColor([this.currentIndex === index ? '#007DFF' : '#99000000'])
      Text(title)
        .fontSize(11)
        .fontWeight(this.currentIndex === index ? FontWeight.Medium : FontWeight.Normal)
        .fontColor(this.currentIndex === index ? '#007DFF' : '#99000000')
        .margin({ top: 4 })
    }
    .justifyContent(FlexAlign.Center).alignItems(HorizontalAlign.Center)
    .width('100%').height('100%')
  }

  build() {
    HdsTabs({ barPosition: BarPosition.End, controller: this.tabsController, index: this.currentIndex }) {
      TabContent() {
        ConnectTab()
      }
      .tabBar(this.tabBuilder(0, '连接', $r('sys.symbol.star'), $r('sys.symbol.star_fill')))

      TabContent() {
        PublishTab()
      }
      .tabBar(this.tabBuilder(1, '消息', $r('sys.symbol.bell'), $r('sys.symbol.bell_fill')))
    }
    .barHeight(56).barOverlap(true).scrollable(false)
    .barFloatingStyle({
      barSideMargin: '10%', barBottomMargin: 24,
      gradientMask: { maskColor: '#66F1F3F5', maskHeight: 92 },
      systemMaterialEffect: {
        materialType: hdsMaterial.MaterialType.IMMERSIVE,
        materialLevel: hdsMaterial.MaterialLevel.ADAPTIVE
      }
    })
    .onChange((index: number) => { this.currentIndex = index; })
    .width('100%').height('100%').backgroundColor('#F1F3F5')
    .expandSafeArea([SafeAreaType.SYSTEM], [SafeAreaEdge.TOP, SafeAreaEdge.BOTTOM])
  }
}
