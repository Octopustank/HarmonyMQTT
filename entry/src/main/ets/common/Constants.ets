export class Constants {
  static readonly DEFAULT_BROKER: string = 'broker.emqx.io';
  static readonly DEFAULT_PORT: number = 1883;
  static readonly DEFAULT_TOPIC: string = 'harmonyos/mqtt/demo';
  static readonly DEFAULT_QOS: number = 1;
  static readonly MAX_MESSAGES: number = 500;
  static readonly RECONNECT_DELAY_MS: number = 3000;
  static readonly MAX_RECONNECT_DELAY_MS: number = 30000;
  static readonly CONNECT_TIMEOUT_MS: number = 10000;

  // Persistence keys
  static readonly PREF_KEY_HOST: string = 'mqtt_host';
  static readonly PREF_KEY_PORT: string = 'mqtt_port';
  static readonly PREF_KEY_SUBSCRIPTIONS: string = 'mqtt_subscriptions';
  static readonly PREF_NAME: string = 'mqtt_settings';
}
