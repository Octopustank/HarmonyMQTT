@Observed
export class ChatMessage {
  id: string;
  topic: string;
  payload: string;
  timestamp: number;
  isSelf: boolean;

  constructor(topic: string, payload: string, isSelf: boolean) {
    this.id = `${Date.now()}_${this.randomSuffix()}`;
    this.topic = topic;
    this.payload = payload;
    this.timestamp = Date.now();
    this.isSelf = isSelf;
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
