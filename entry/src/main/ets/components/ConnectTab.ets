import { MqttService } from '../service/MqttService';
import { SubscriptionItem } from '../model/SubscriptionItem';
import { Constants } from '../common/Constants';
import { preferences } from '@kit.ArkData';
import { MultiNavPathStack } from '@kit.ArkUI';
import { HdsNavigation, ScrollEffectType, hdsMaterial, HdsNavigationTitleMode } from '@kit.UIDesignKit';
import { MqttQos } from '@ohos/mqtt';

interface SubPrefItem { topic: string; enabled: boolean; }

@Component
export struct ConnectTab {
  @Consume mqttService: MqttService;
  @State host: string = Constants.DEFAULT_BROKER;
  @State port: string = Constants.DEFAULT_PORT.toString();
  @State clientId: string = 'HarmonyMQTT';
  @State isConnected: boolean = false;
  @State isConnecting: boolean = false;
  @State subscriptions: SubscriptionItem[] = [];
  private navPath: MultiNavPathStack = new MultiNavPathStack();

  private stateCallback = (connected: boolean): void => {
    this.isConnected = connected;
    if (!connected) {
      this.isConnecting = false;
    } else {
      this.isConnecting = false;
      this.saveSettings();
      this.autoSubscribeAll();
    }
  };

  aboutToAppear(): void {
    this.mqttService.onStateChange(this.stateCallback);
    this.isConnected = this.mqttService.getIsConnected();
    this.loadSettings();
  }
  aboutToDisappear(): void { this.mqttService.offStateChange(this.stateCallback); }

  async loadSettings(): Promise<void> {
    try {
      const store = await preferences.getPreferences(getContext(this), Constants.PREF_NAME);
      this.host = await store.get(Constants.PREF_KEY_HOST, Constants.DEFAULT_BROKER) as string;
      const p = await store.get(Constants.PREF_KEY_PORT, Constants.DEFAULT_PORT) as number;
      this.port = p.toString();
      const saved = await store.get(Constants.PREF_KEY_SUBSCRIPTIONS, '[]') as string;
      const parsed = JSON.parse(saved) as SubPrefItem[];
      if (Array.isArray(parsed)) {
        const loaded: SubscriptionItem[] = [];
        for (const item of parsed)
          if (item && typeof item.topic === 'string') loaded.push(new SubscriptionItem(item.topic, !!item.enabled));
        this.subscriptions = loaded;
      }
    } catch (_e) {}
  }

  async saveSettings(): Promise<void> {
    try {
      const store = await preferences.getPreferences(getContext(this), Constants.PREF_NAME);
      await store.put(Constants.PREF_KEY_HOST, this.host);
      const p = parseInt(this.port);
      if (!isNaN(p)) await store.put(Constants.PREF_KEY_PORT, p);
      await store.flush();
    } catch (_e) {}
  }

  async saveSubscriptions(): Promise<void> {
    try {
      const store = await preferences.getPreferences(getContext(this), Constants.PREF_NAME);
      const data: SubPrefItem[] = [];
      for (const sub of this.subscriptions) data.push({ topic: sub.topic, enabled: sub.enabled });
      await store.put(Constants.PREF_KEY_SUBSCRIPTIONS, JSON.stringify(data));
      await store.flush();
    } catch (_e) {}
  }

  handleConnect(): void {
    const portNum = parseInt(this.port);
    if (isNaN(portNum) || portNum <= 0 || portNum > 65535) {
      this.showToast('请输入有效的端口号'); return;
    }
    if (this.host.trim() === '') {
      this.showToast('请输入有效的 IP 地址'); return;
    }
    this.isConnecting = true;
    this.mqttService.connect(this.host.trim(), portNum, this.clientId.trim())
      .then(() => { this.showToast('连接成功'); })
      .catch((err: Error) => { this.showToast('连接失败: ' + err.message); });
  }

  handleCancelConnect(): void {
    this.isConnecting = false;
    this.mqttService.cancelConnect().catch(() => {});
  }

  async autoSubscribeAll(): Promise<void> {
    for (const sub of this.subscriptions) {
      if (sub.enabled && sub.topic.trim() !== '') {
        try {
          await this.mqttService.subscribe(sub.topic.trim(), Constants.DEFAULT_QOS as MqttQos);
        } catch (err) {
          console.error(`Auto-subscribe failed for ${sub.topic}: ${err instanceof Error ? err.message : String(err)}`);
        }
      }
    }
  }

  handleDisconnect(): void {
    this.mqttService.disconnect().catch(() => {});
  }

  handleAddSubscription(): void {
    this.subscriptions = [...this.subscriptions, new SubscriptionItem('', true)];
    this.saveSubscriptions();
  }
  handleDeleteSubscription(item: SubscriptionItem): void {
    if (item.enabled && this.isConnected && item.topic.trim() !== '')
      this.mqttService.unsubscribe(item.topic).catch(() => {});
    this.subscriptions = this.subscriptions.filter((s) => s !== item);
    this.saveSubscriptions();
  }
  handleToggleSubscription(item: SubscriptionItem, enabled: boolean): void {
    item.enabled = enabled; this.subscriptions = [...this.subscriptions];
    if (!this.isConnected) return;
    if (enabled && item.topic.trim() !== '')
      this.mqttService.subscribe(item.topic.trim()).catch((err: Error) => { this.showToast('订阅失败: ' + err.message); });
    else if (!enabled && item.topic.trim() !== '')
      this.mqttService.unsubscribe(item.topic).catch(() => {});
  }

  private showToast(message: string): void {
    try { this.getUIContext().getPromptAction().showToast({ message, duration: 2000 }); } catch (_e) {}
  }

  build() {
    Stack({ alignContent: Alignment.TopStart }) {
      HdsNavigation(this.navPath) {
        Scroll() {
          Column() {
            Row().width('100%').height(100)

            if (!this.isConnected) {
            Column() {
              Row() {
                Text('IP').fontSize(15).fontColor('#1A1A1A').width(48)
                TextInput({ placeholder: '请输入服务器地址', text: $$this.host })
                  .layoutWeight(1).height(44).fontSize(14).borderRadius(22).backgroundColor('#F5F5F5')
              }.width('100%').padding({ top: 4, bottom: 4 })
              Divider().height(0.5).color('#E5E5EA')
              Row() {
                Text('端口').fontSize(15).fontColor('#1A1A1A').width(48)
                TextInput({ placeholder: '请输入端口号', text: $$this.port })
                  .layoutWeight(1).height(44).fontSize(14).borderRadius(22)
                  .backgroundColor('#F5F5F5').type(InputType.Number)
              }.width('100%').padding({ top: 4, bottom: 4 })
              Divider().height(0.5).color('#E5E5EA')
              Row() {
                Text('设备').fontSize(15).fontColor('#1A1A1A').width(48)
                TextInput({ placeholder: '设备名称', text: $$this.clientId })
                  .layoutWeight(1).height(44).fontSize(14).borderRadius(22).backgroundColor('#F5F5F5')
              }.width('100%').padding({ top: 4, bottom: 4 })
            }
            .width('100%').padding({ left: 16, right: 16, top: 14, bottom: 14 })
            .backgroundColor('#FFFFFF').borderRadius(16)
            .margin({ left: 12, right: 12, top: 8, bottom: 4 })

            Row() {
              Button(this.isConnecting ? '取消' : '连接')
                .fontSize(15).fontWeight(FontWeight.Medium).height(44).borderRadius(22)
                .backgroundColor(this.isConnecting ? '#FF3B30' : '#007DFF').fontColor(Color.White)
                .padding({ left: 48, right: 48 })
                .onClick(() => {
                  if (this.isConnecting) { this.handleCancelConnect(); }
                  else { this.handleConnect(); }
                })
            }.width('100%').justifyContent(FlexAlign.Center).padding({ top: 16, bottom: 8 })
          }

          if (this.isConnected) {
            Column({ space: 12 }) {
              Row() {
                Circle({ width: 10, height: 10 }).fill('#34C759')
                Text('已连接').fontSize(16).fontWeight(FontWeight.Medium).fontColor('#1A1A1A').margin({ left: 8 })
              }.width('100%').justifyContent(FlexAlign.Center)
              Text(this.host + ':' + this.port).fontSize(13).fontColor('#99000000')
              Text('设备: ' + this.clientId).fontSize(13).fontColor('#99000000')
              Button('断开').fontSize(14).fontWeight(FontWeight.Medium)
                .height(40).borderRadius(20).backgroundColor('#FF3B30').fontColor(Color.White)
                .padding({ left: 36, right: 36 }).onClick(() => { this.handleDisconnect(); })
            }
            .width('100%').padding({ left: 16, right: 16, top: 20, bottom: 20 })
            .backgroundColor('#FFFFFF').borderRadius(16).margin({ left: 12, right: 12, top: 8 })

            Column() {
              Row() {
                Text('订阅管理').fontSize(16).fontWeight(FontWeight.Medium).fontColor('#1A1A1A')
                Blank()
                Button() {
                  SymbolGlyph($r('sys.symbol.plus')).fontSize(18).fontColor([Color.White])
                }.width(36).height(36).borderRadius(18).backgroundColor('#007DFF')
                .onClick(() => { this.handleAddSubscription(); })
              }.width('100%').padding({ left: 4, right: 4, bottom: 10 })

              if (this.subscriptions.length === 0) {
                Text('暂无订阅，点击 + 添加').fontSize(13).fontColor('#99000000')
                  .width('100%').textAlign(TextAlign.Center).padding({ top: 20, bottom: 20 })
              } else {
                List({ space: 6 }) {
                  ForEach(this.subscriptions, (item: SubscriptionItem, _index: number) => {
                    ListItem() {
                      Row({ space: 6 }) {
                        TextInput({ placeholder: '输入主题', text: item.topic })
                          .layoutWeight(1).height(38).fontSize(14).borderRadius(19).backgroundColor('#F5F5F5')
                          .onChange((value: string) => { item.topic = value; this.subscriptions = [...this.subscriptions]; this.saveSubscriptions(); })
                        Toggle({ type: ToggleType.Switch, isOn: item.enabled })
                          .selectedColor('#007DFF').width(48).height(28)
                          .onChange((value: boolean) => { this.handleToggleSubscription(item, value); })
                        Button() {
                          SymbolGlyph($r('sys.symbol.trash')).fontSize(18).fontColor([Color.White])
                        }.width(32).height(32).borderRadius(16).backgroundColor('#FF3B30')
                        .onClick(() => { this.handleDeleteSubscription(item); })
                      }.width('100%').padding({ top: 3, bottom: 3 })
                    }
                  }, (item: SubscriptionItem) => item.id)
                }.width('100%').layoutWeight(1).scrollBar(BarState.Auto)
              }
            }
            .width('100%').layoutWeight(1)
            .padding({ left: 16, right: 16, top: 14, bottom: 14 })
            .backgroundColor('#FFFFFF').borderRadius(16)
            .margin({ left: 12, right: 12, top: 8, bottom: 12 })
          }
        }.width('100%')
      }
      .scrollable(ScrollDirection.Vertical).edgeEffect(EdgeEffect.Spring)
      .align(Alignment.Top)
      .width('100%').height('100%')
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
          Text('连接').fontSize(22).fontWeight(FontWeight.Bold).fontColor('#1A1A1A')
          Circle({ width: 8, height: 8 }).fill(this.isConnected ? '#34C759' : '#FF3B30').margin({ left: 10 })
          Text(this.isConnected ? '已连接' : '未连接')
            .fontSize(12).fontColor(this.isConnected ? '#34C759' : '#FF3B30').margin({ left: 4 })
        }.width('100%').padding({ left: 16, top: 48, bottom: 8 }).justifyContent(FlexAlign.Start)
        .alignItems(VerticalAlign.Center)
      }
      .width('100%')
      .hitTestBehavior(HitTestMode.Transparent)
    }
    .width('100%').height('100%').backgroundColor('#F1F3F5')
  }
}
