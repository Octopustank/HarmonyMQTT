import { MqttAsync, MqttClient, MqttClientOptions, MqttConnectOptions, MqttSubscribeOptions, MqttPublishOptions, MqttResponse, MqttMessage } from '@ohos/mqtt';
import { ChatMessage } from '../model/MqttMessage';
import { Constants } from '../common/Constants';
import { connection } from '@kit.NetworkKit';

type MessageCallback = (msg: ChatMessage) => void;
type StateCallback = (connected: boolean) => void;

export class MqttService {
  private client: MqttClient | null = null;
  private isConnected: boolean = false;
  private messageCallbacks: MessageCallback[] = [];
  private stateCallbacks: StateCallback[] = [];
  private subscribedTopics: string[] = [];
  private reconnectTimer: number | null = null;
  private reconnectAttempts: number = 0;
  private currentHost: string = '';
  private currentPort: number = 0;
  private currentClientId: string = '';
  private shouldReconnect: boolean = false;
  private netMonitorInited: boolean = false;

  onMessage(callback: MessageCallback): void {
    const idx = this.messageCallbacks.indexOf(callback);
    if (idx < 0) {
      this.messageCallbacks.push(callback);
    }
  }

  offMessage(callback: MessageCallback): void {
    const idx = this.messageCallbacks.indexOf(callback);
    if (idx >= 0) {
      this.messageCallbacks.splice(idx, 1);
    }
  }

  onStateChange(callback: StateCallback): void {
    const idx = this.stateCallbacks.indexOf(callback);
    if (idx < 0) {
      this.stateCallbacks.push(callback);
    }
  }

  offStateChange(callback: StateCallback): void {
    const idx = this.stateCallbacks.indexOf(callback);
    if (idx >= 0) {
      this.stateCallbacks.splice(idx, 1);
    }
  }

  getIsConnected(): boolean {
    return this.isConnected;
  }

  getSubscribedTopics(): string[] {
    const topics: string[] = [];
    for (const t of this.subscribedTopics) {
      topics.push(t);
    }
    return topics;
  }

  async connect(host: string, port: number, clientId?: string): Promise<void> {
    this.lazyInitNetMonitor();

    if (this.isConnected) {
      await this.disconnect();
    }

    this.currentHost = host;
    this.currentPort = port;
    this.currentClientId = clientId ? clientId : `hm_mqtt_${Date.now()}`;
    this.shouldReconnect = true;

    const url = `tcp://${host}:${port}`;

    const clientOptions: MqttClientOptions = {
      url: url,
      clientId: this.currentClientId,
      persistenceType: 1
    };

    this.client = MqttAsync.createMqtt(clientOptions);

    const connectOptions: MqttConnectOptions = {
      cleanSession: true,
      connectTimeout: 10,
      keepAliveInterval: 60,
      userName: '',
      password: ''
    };

    this.client.connectLost((err: Error, _response: MqttResponse) => {
      const errMsg = err ? err.message : 'unknown';
      console.error(`MQTT connection lost: ${errMsg}`);
      this.isConnected = false;
      this.notifyStateChange(false);

      if (this.shouldReconnect) {
        this.scheduleReconnect();
      }
    });

    try {
      const response: MqttResponse = await this.client.connect(connectOptions);
      if (response.code !== 0) {
        throw new Error(response.message);
      }
      this.isConnected = true;
      this.reconnectAttempts = 0;
      this.notifyStateChange(true);

      this.client.messageArrived((err: Error, data: MqttMessage) => {
        if (err) {
          console.error(`MQTT message error: ${err.message}`);
          return;
        }
        if (!data) {
          return;
        }
        const chatMsg = new ChatMessage(data.topic, data.payload, false);
        this.notifyMessage(chatMsg);
      });
    } catch (err) {
      this.isConnected = false;
      this.notifyStateChange(false);
      const errorMsg = err instanceof Error ? err.message : String(err);
      throw new Error(`MQTT connect failed: ${errorMsg}`);
    }
  }

  async disconnect(): Promise<void> {
    this.shouldReconnect = false;
    this.cancelReconnect();

    if (this.client && this.isConnected) {
      try {
        for (const topic of this.subscribedTopics) {
          await this.client.unsubscribe({ topic: topic, qos: 1 as MqttQos });
        }
        this.subscribedTopics = [];
        await this.client.disconnect();
      } catch (err) {
        console.error(`MQTT disconnect error: ${err instanceof Error ? err.message : String(err)}`);
      }
    }

    this.client = null;
    this.isConnected = false;
    this.notifyStateChange(false);
  }

  async subscribe(topic: string, qos: number = Constants.DEFAULT_QOS): Promise<void> {
    if (!this.client || !this.isConnected) {
      throw new Error('Not connected to MQTT broker');
    }
    const qosVal: MqttQos = qos as MqttQos;
    await this.client.subscribe({ topic: topic, qos: qosVal });

    if (this.subscribedTopics.indexOf(topic) < 0) {
      this.subscribedTopics.push(topic);
    }
  }

  async unsubscribe(topic: string): Promise<void> {
    if (!this.client) {
      return;
    }
    await this.client.unsubscribe({ topic: topic, qos: 1 as MqttQos });

    const idx = this.subscribedTopics.indexOf(topic);
    if (idx >= 0) {
      this.subscribedTopics.splice(idx, 1);
    }
  }

  async publish(topic: string, payload: string, qos: number = Constants.DEFAULT_QOS): Promise<void> {
    if (!this.client || !this.isConnected) {
      throw new Error('Not connected to MQTT broker');
    }
    const qosVal: MqttQos = qos as MqttQos;
    await this.client.publish({
      topic: topic,
      payload: payload,
      qos: qosVal,
      retained: false
    });

    const msg = new ChatMessage(topic, payload, true);
    this.notifyMessage(msg);
  }

  private notifyMessage(msg: ChatMessage): void {
    for (const cb of this.messageCallbacks) {
      try {
        cb(msg);
      } catch (e) {
        console.error(`Message callback error: ${e instanceof Error ? e.message : String(e)}`);
      }
    }
  }

  private notifyStateChange(connected: boolean): void {
    for (const cb of this.stateCallbacks) {
      try {
        cb(connected);
      } catch (e) {
        console.error(`State callback error: ${e instanceof Error ? e.message : String(e)}`);
      }
    }
  }

  private scheduleReconnect(): void {
    this.cancelReconnect();
    const delay = Math.min(
      Constants.RECONNECT_DELAY_MS * Math.pow(2, this.reconnectAttempts),
      Constants.MAX_RECONNECT_DELAY_MS
    );
    this.reconnectAttempts++;
    console.info(`MQTT reconnecting in ${delay}ms (attempt ${this.reconnectAttempts})`);

    this.reconnectTimer = setTimeout(() => {
      if (!this.shouldReconnect) {
        return;
      }
      this.connect(this.currentHost, this.currentPort, this.currentClientId)
        .catch((err: Error) => {
          console.error(`MQTT reconnect failed: ${err.message}`);
        });
    }, delay);
  }

  private cancelReconnect(): void {
    if (this.reconnectTimer !== null) {
      clearTimeout(this.reconnectTimer);
      this.reconnectTimer = null;
    }
  }

  private lazyInitNetMonitor(): void {
    if (this.netMonitorInited) {
      return;
    }
    this.netMonitorInited = true;
    try {
      const netCon = connection.createNetConnection();
      netCon.on('netAvailable', () => {
        if (this.shouldReconnect && !this.isConnected && this.currentHost !== '') {
          this.reconnectAttempts = 0;
          this.connect(this.currentHost, this.currentPort, this.currentClientId)
            .catch((err: Error) => {
              console.error(`MQTT reconnect on network restore failed: ${err.message}`);
            });
        }
      });
      netCon.register(() => {});
    } catch (e) {
      console.error(`Network monitor init failed: ${e instanceof Error ? e.message : String(e)}`);
    }
  }
}

// Import MqttQos type for casts
type MqttQos = 0 | 1 | 2;
