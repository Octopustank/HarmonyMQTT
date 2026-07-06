# HarmonyMQTT Demo

基于 HarmonyOS NEXT (API 24) + ArkTS 的 MQTT 客户端 Demo。

## 预览

<table>
  <tr>
    <td align="center"><img src="pics/MQTT_Connect.jpg" width="280" alt="连接页面"></td>
    <td align="center"><img src="pics/MQTT_Msg.jpg" width="280" alt="消息页面"></td>
  </tr>
  <tr>
    <td align="center"><strong>连接管理</strong><br>MQTT 连接/断开、订阅管理</td>
    <td align="center"><strong>消息收发</strong><br>实时消息气泡、发布/订阅</td>
  </tr>
</table>

## 功能
- MQTT 连接/断开管理
- 发布/订阅消息
- 消息气泡列表
- 智感握姿 FAB（单手适配）
- 持久化连接参数与订阅列表

## 构建依赖
- [Command Line Tools for HMOS](https://developer.huawei.com/consumer/en/download/command-line-tools-for-hmos) — 包含 hvigor 等构建工具链
- DevEco Studio（可选，推荐用于 UI 开发和调试）

## 技术栈
- HarmonyOS 6.1.1 (API 24)
- ArkTS / ArkUI (Stage 模型)
- MQTT.js (ohos 移植)
- HDS (HarmonyOS Design System)
