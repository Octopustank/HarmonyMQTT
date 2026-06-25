@Observed
export class SubscriptionItem {
  id: string;
  topic: string;
  enabled: boolean;

  constructor(topic: string, enabled: boolean) {
    this.id = `${Date.now()}_${this.randomSuffix()}`;
    this.topic = topic;
    this.enabled = enabled;
  }

  private randomSuffix(): string {
    const chars = 'abcdefghijklmnopqrstuvwxyz0123456789';
    let result = '';
    for (let i = 0; i < 8; i++) {
      result += chars.charAt(Math.floor(Math.random() * chars.length));
    }
    return result;
  }
}
