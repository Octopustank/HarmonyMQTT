import { MqttService } from '../service/MqttService';
import { ChatMessage } from '../model/MqttMessage';
import { MessageItem } from './MessageItem';
import { Constants } from '../common/Constants';
import { motion } from '@kit.MultimodalAwarenessKit';
import { BusinessError } from '@kit.BasicServicesKit';
import { MultiNavPathStack } from '@kit.ArkUI';
import { HdsNavigation, ScrollEffectType, hdsMaterial, HdsNavigationTitleMode } from '@kit.UIDesignKit';

@Component
export struct PublishTab {
  @Consume mqttService: MqttService;
  @State publishTopic: string = Constants.DEFAULT_TOPIC;
  @State publishContent: string = '';
  @State isConnected: boolean = false;
  @State isShowSheet: boolean = false;
  @State messages: ChatMessage[] = [];
  @State fabOnRight: boolean = true;
  @State isAtBottom: boolean = true;
  private scroller: Scroller = new Scroller();
  private navPath: MultiNavPathStack = new MultiNavPathStack();

  private messageCallback = (msg: ChatMessage): void => {
    const updated = [...this.messages, msg];
    this.messages = updated.length > Constants.MAX_MESSAGES
      ? updated.slice(-Constants.MAX_MESSAGES) : updated;
    if (this.isAtBottom) this.scroller.scrollEdge(Edge.Bottom);
  };

  private stateCallback = (connected: boolean): void => { this.isConnected = connected; };

  private holdingCallback: Callback<motion.HoldingHandStatus> = (_data: motion.HoldingHandStatus) => {
    animateTo({ duration: 300, curve: Curve.EaseInOut }, () => {
      if (_data === motion.HoldingHandStatus.LEFT_HAND_HELD) this.fabOnRight = false;
      else if (_data === motion.HoldingHandStatus.RIGHT_HAND_HELD) this.fabOnRight = true;
    });
  };

  aboutToAppear(): void {
    this.mqttService.onMessage(this.messageCallback);
    this.mqttService.onStateChange(this.stateCallback);
    this.isConnected = this.mqttService.getIsConnected();
    try { motion.on('holdingHandChanged', this.holdingCallback); }
    catch (err) { if ((err as BusinessError).code === 801) {} }
  }

  aboutToDisappear(): void {
    this.mqttService.offMessage(this.messageCallback);
    this.mqttService.offStateChange(this.stateCallback);
    try { motion.off('holdingHandChanged', this.holdingCallback); } catch (_e) {}
  }

  async handleSheetPublish(): Promise<void> {
    const topic = this.publishTopic.trim();
    const content = this.publishContent.trim();
    if (topic === '' || content === '') { this.showToast('请输入主题和消息内容'); return; }
    try {
      await this.mqttService.publish(topic, content);
      this.publishContent = ''; this.isShowSheet = false; this.showToast('发送成功');
    } catch (err) {
      this.showToast('发送失败: ' + (err instanceof Error ? err.message : String(err)));
    }
  }

  private showToast(message: string): void {
    try { this.getUIContext().getPromptAction().showToast({ message, duration: 2000 }); } catch (_e) {}
  }

  @Builder
  sheetBuilder() {
    Column() {
      Row() {
        Text('发布消息').fontSize(18).fontWeight(FontWeight.Bold).fontColor('#1A1A1A')
        Blank()
        Button() {
          SymbolGlyph($r('sys.symbol.chevron_right')).fontSize(20).fontColor([Color.White])
        }.width(32).height(32).borderRadius(16).backgroundColor('#007DFF')
        .onClick(() => { this.handleSheetPublish(); })
      }.width('100%').padding({ left: 16, right: 16, top: 16, bottom: 12 })
      Column({ space: 12 }) {
        TextInput({ placeholder: '输入主题', text: $$this.publishTopic })
          .height(44).fontSize(14).borderRadius(22).backgroundColor('#F5F5F5').width('100%')
        TextArea({ placeholder: '输入消息内容', text: $$this.publishContent })
          .height(120).fontSize(14).borderRadius(12).backgroundColor('#F5F5F5').width('100%').maxLength(1000)
      }.width('100%').padding({ left: 16, right: 16, bottom: 24 })
    }
    .width('100%').backgroundColor(Color.White).borderRadius({ topLeft: 24, topRight: 24 })
  }

  build() {
    Stack({ alignContent: this.fabOnRight ? Alignment.BottomEnd : Alignment.BottomStart }) {
      Stack({ alignContent: Alignment.TopStart }) {
        HdsNavigation(this.navPath) {
        if (this.messages.length === 0) {
          Column() {
            Row().width('100%').height(120)
            SymbolGlyph($r('sys.symbol.plus')).fontSize(48)
              .fontColor([this.isConnected ? '#007DFF40' : '#99000000'])
            Text('暂无消息').fontSize(16).fontColor('#99000000').margin({ top: 12 })
            Text(this.isConnected ? '点击右下角按钮发布消息' : '请先连接到服务器')
              .fontSize(13).fontColor('#66000000').margin({ top: 6 })
          }
          .width('100%').height('100%').justifyContent(FlexAlign.Center).alignItems(HorizontalAlign.Center)
        } else {
          List({ scroller: this.scroller }) {
            ListItem() { Row().width('100%').height(80).backgroundColor(Color.Transparent) }
            ForEach(this.messages, (msg: ChatMessage) => {
              ListItem() { MessageItem({ message: msg }) }
            }, (msg: ChatMessage): string => msg.id)
            ListItem() { Row().width('100%').height(80).backgroundColor(Color.Transparent) }
          }
          .width('100%').height('100%').edgeEffect(EdgeEffect.Spring)
          .onScrollIndex((_first: number, last: number) => { this.isAtBottom = last >= this.messages.length; })
        }
      }
      .titleBar({
        style: {
          scrollEffectOpts: {
            enableScrollEffect: true,
            scrollEffectType: ScrollEffectType.IMMERSIVE_GRADIENT_BLUR,
          },
          systemMaterialEffect: {
            materialType: hdsMaterial.MaterialType.ADAPTIVE,
            materialLevel: hdsMaterial.MaterialLevel.ADAPTIVE,
          },
        },
      })
      .titleMode(HdsNavigationTitleMode.FREE)
      .width('100%').height('100%')
      .backgroundColor('#F1F3F5')
      .expandSafeArea([SafeAreaType.SYSTEM], [SafeAreaEdge.TOP])

      Column() {
        Row() {
          Text('消息').fontSize(22).fontWeight(FontWeight.Bold).fontColor('#1A1A1A')
        }.width('100%').padding({ left: 16, top: 48, bottom: 4 }).justifyContent(FlexAlign.Start)
        Row() {
          Circle({ width: 8, height: 8 }).fill(this.isConnected ? '#34C759' : '#FF3B30')
          Text(this.isConnected ? '已连接' : '未连接')
            .fontSize(12).fontColor(this.isConnected ? '#34C759' : '#FF3B30').margin({ left: 6 })
        }.width('100%').padding({ left: 16, right: 16, bottom: 8 })
      }
      .width('100%')
      .hitTestBehavior(HitTestMode.Transparent)
      }
      .width('100%').height('100%')

      Button() {
        SymbolGlyph($r('sys.symbol.plus')).fontSize(24).fontColor([Color.White])
      }
      .width(56).height(56).borderRadius(28).backgroundColor('#007DFF')
      .shadow({ radius: 12, color: '#33007DFF', offsetY: 4 })
      .margin({ left: 20, right: 20, bottom: 135 })
      .onClick(() => {
        if (!this.isConnected) { this.showToast('请先连接到服务器'); return; }
        this.isShowSheet = true;
      })
    }
    .width('100%').height('100%')
    .bindSheet($$this.isShowSheet, this.sheetBuilder(), {
      height: SheetSize.FIT_CONTENT, dragBar: true,
      backgroundColor: Color.White, showClose: false,
      keyboardAvoidMode: SheetKeyboardAvoidMode.TRANSLATE_AND_RESIZE
    })
  }
}
