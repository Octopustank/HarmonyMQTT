# HarmonyOS NEXT 开发要点（Skill 之外 / Agent 必知）

## 1. oh-package.json5 必须声明依赖，否则 native .so 不打包

**现象**：`ohpm install` 成功，编译通过，但 APP 打开闪退。HAP 里没有 `.so` 文件。

**原因**：hvigor 只在 `oh-package.json5` 的 `dependencies` 中声明的 HAR 才会合并其 native libs。只安装不声明 = native 库被忽略。

**正确做法**：
```json5
// entry/oh-package.json5
"dependencies": {
  "@ohos/mqtt": "2.0.18"   // ← 必须有，不能留空
}
```

---

## 2. hvigor 依赖的三个对齐

### modelVersion（hvigor-config.json5 与根 oh-package.json5 必须一致）

**错误**：`The project structure and configuration need to be upgraded`

**修复**：两者都设为 `"6.0.0"`（API 24 SDK 推荐值，而非 `"6.1.1"`）

```json5
// hvigor/hvigor-config.json5
{ "modelVersion": "6.0.0", ... }

// oh-package.json5 (根)
{ "modelVersion": "6.0.0", ... }
```

### compileSdkVersion 格式

**错误**：`API version 6 does not support the Stage model`（把 `"6.1.1"` 只读了第一个数字段）

**正确**：`"6.1.1(24)"` — 必须包含括号内的 API 版本

### runtimeOS 必须显式声明

不加 `"runtimeOS": "HarmonyOS"` 可能导致 SDK 组件初始化不完整。

```json5
// build-profile.json5 products[0]
{ "compileSdkVersion": "6.1.1(24)", "runtimeOS": "HarmonyOS", ... }

// entry/build-profile.json5 targets[0]
{ "name": "default", "runtimeOS": "HarmonyOS" }
```

---

## 3. API 24+ 项目必须同时有 package.json 和 oh-package.json5

**错误**：`File is not exist: package.json`

hvigor 6.x 要求项目根同时存在两个文件：`package.json`（npm 元数据）+ `oh-package.json5`（ohpm 元数据）。

---

## 4. CLI 工具无法下载 @ohos 域 npm 包

**现象**：hvigor 启动时 pnpm 报 `ERR_PNPM_FETCH_404 @ohos/hvigor-ohos-plugin`

**原因**：`@ohos` 域在华为私有 npm registry，CLI 无认证无法访问。

**绕过**：创建 `~/.local/share/hmos-deps/node_modules/@ohos/`，symlink 到 CLI tools 安装目录下的对应包：

```bash
# 一次性初始化
CACHE="$HOME/.local/share/hmos-deps/node_modules/@ohos"
CLI="/home/.../harmony-cli-tools/command-line-tools/hvigor"
mkdir -p "$CACHE"
ln -sf "$CLI/hvigor-ohos-plugin" "$CACHE/"
ln -sf "$CLI/hvigor" "$CACHE/"
ln -sf "$CLI/hvigor-ohos-plugin/node_modules/@ohos/"* "$CACHE/"
```

配合 `.zshrc` wrapper 自动链接（见附录）。

---

## 5. @ohos/mqtt 库的实际 API（与文档的差异）

| 你的预期（Paho 文档） | 实际 API |
|---|---|
| `MqttAsync.createMqtt()` 返回 `MqttAsync` 实例 | 返回 `MqttClient` |
| `client.connectionLost(cb)` | `client.connectLost(cb)` |
| `client.publish(topic, payload, opts)` | `client.publish({ topic, payload, qos, retained })` |
| `client.unsubscribe(topic)` | `client.unsubscribe({ topic, qos })` |
| `connect()` 返回 void | 返回 `Promise<MqttResponse>`，需检查 `response.code` |
| 库导出 `MqttMessage` 接口 | 与用户自定义类型冲突，**重命名你的模型** |

---

## 6. sys.symbol 图标名限制

**不是所有名字都存在**。已验证可用：`bell`, `plus`, `minus`, `checkmark`, `chevron_right/left`, `star`, `clock`, `trash`, `pencil`, `camera`, `person`。

**不存在**的常见错误名：`paperplane`, `photo`, `sparkles`, `image`, `doc_richtext`。

---

## 7. 项目路径不能含中文

**错误**：`Invalid project path. Current path does not match`

hvigor 只允许 `[a-zA-Z0-9\-_.() @]` 字符。软链接也不行（hvigor 不解引用）。

---

## 8. build-profile.json5 的 SDK version 位置

**错误**：`property name must be valid`

`compileSdkVersion` 等必须在 `products[0]` 内部，**不能**放在 `app` 的直接子属性下。

```json5
// ❌
{ "app": { "compileSdkVersion": "...", "products": [...] } }

// ✅
{ "app": { "products": [{ "compileSdkVersion": "..." }] } }
```

---

## 9. buildModeSet 必填

API 24 的 build-profile.json5 需要显式声明构建模式：

```json5
"buildModeSet": [
  { "name": "debug" },
  { "name": "release" }
]
```

---

## 10. EntryAbility.getMainWindowSync() 可能抛异常

**编译警告**：`Function may throw exceptions. Special handling is required`

**修复**：try-catch 包裹：

```ts
try {
  const mainWindow = windowStage.getMainWindowSync();
  if (mainWindow) mainWindow.getUIContext().setKeyboardAvoidMode(...);
} catch (e) { /* graceful degradation */ }
```

---

## 11. @ohos/mqtt 的 MqttQos 类型使用

`MqttQos` 从 `.so` 导出，ArkTS 无法直接引用为值。需在代码中声明本地类型别名：

```ts
type MqttQos = 0 | 1 | 2;
// 然后强制转换: qos as MqttQos
```

---

## 附录 — .zshrc wrapper（自动链接 hvigor 依赖）

```bash
_hmos_link_deps() {
  local CACHE="$HOME/.local/share/hmos-deps/node_modules/@ohos"
  [ -d "$CACHE" ] || return 0
  for ws in ~/.hvigor/project_caches/*/workspace; do
    [ -d "$ws" ] || continue
    [ -f "$ws/../.hmos_deps_linked" ] && continue
    mkdir -p "$ws/node_modules/@ohos"
    for pkg in "$CACHE"/*; do
      [ -d "$pkg" ] || continue
      ln -sf "$(readlink -f "$pkg")" "$ws/node_modules/@ohos/${pkg##*/}" 2>/dev/null
    done
    touch "$ws/../.hmos_deps_linked"
  done
}

hvigorw() { _hmos_link_deps; command hvigorw "$@"; }
```
