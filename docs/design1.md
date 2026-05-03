# 五色令 · 技术设计文档 — 第一版

---

## 一、项目目录结构

```
wuseling/
├── project.godot                    # Godot 工程配置
├── default_env.tres                 # 默认环境
├── assets/
│   ├── fonts/
│   │   └── noto_sans_sc.ttf         # 中文字体
│   ├── images/
│   │   ├── hex_tiles/               # 六边形格子贴图（己方/敌方/中立/资源点/祭天坛）
│   │   ├── tokens/                  # 五色签（正面5色 + 背面1张）
│   │   ├── buildings/               # 建筑图标（6种）
│   │   ├── ui/                      # UI 组件（签筒、按钮、图标等）
│   │   └── characters/              # 武将/文臣头像（占位图）
│   ├── sounds/                      # 音效（可选）
│   └── themes/
│       └── default_theme.tres       # 全局 UI 主题
├── scenes/
│   ├── main/
│   │   └── main_scene.tscn          # 主场景容器
│   ├── ui/
│   │   ├── top_bar.tscn             # 顶部信息栏（资源+进度条）
│   │   ├── action_panel.tscn        # 左侧行动面板
│   │   ├── token_draw.tscn          # 抽签弹出层（签筒动画）
│   │   ├── hex_info_popup.tscn      # 格子信息弹出层
│   │   └── victory_screen.tscn      # 胜利结算画面
│   ├── map/
│   │   └── hex_map.tscn             # 六边形地图
│   └── ai/
│       └── ai_controller.tscn       # AI 控制器（非可视化）
├── scripts/
│   ├── autoload/
│   │   ├── game_state.gd            # 全局游戏状态（单例）
│   │   ├── event_bus.gd             # 全局信号总线（单例）
│   │   └── data_manager.gd          # 数据存取（单例）
│   ├── models/
│   │   ├── enums.gd                 # 枚举定义
│   │   ├── player.gd                # 玩家数据模型
│   │   ├── hex_tile.gd              # 格子数据模型
│   │   ├── building.gd              # 建筑数据模型
│   │   └── character.gd             # 武将/文臣数据模型
│   ├── controllers/
│   │   ├── turn_controller.gd       # 回合流程控制
│   │   ├── battle_controller.gd     # 战斗结算
│   │   ├── token_controller.gd      # 令签抽取与消耗
│   │   └── victory_controller.gd    # 胜利条件检查
│   ├── map/
│   │   ├── hex_map_manager.gd       # 地图生成与管理
│   │   ├── hex_cell.gd              # 单个六边形格子的节点行为
│   │   └── territory_spread.gd      # 领土扩散逻辑
│   ├── ui/
│   │   ├── top_bar.gd               # 顶部栏逻辑
│   │   ├── action_panel.gd          # 行动面板逻辑
│   │   ├── token_draw_anim.gd       # 抽签动画控制
│   │   ├── hex_info_popup.gd        # 格子信息弹窗
│   │   └── victory_screen.gd        # 胜利画面
│   └── ai/
│       ├── ai_brain.gd              # AI 决策核心
│       └── ai_weights.gd            # AI 权重配置
└── data/
    ├── buildings.json               # 建筑配置数据
    ├── actions.json                 # 行动配置数据
    ├── materials.json               # 材料配置
    └── ai_config.json               # AI 难度配置
```

---

## 二、核心数据结构

### 2.1 枚举定义（`enums.gd`）

```gdscript
# 五色令签
enum TokenColor {
    BLACK,   # 黑·兵祸
    GOLD,    # 金·建造
    RED,     # 赤·人心
    CYAN,    # 青·文化
    PURPLE   # 紫·天命
}

# 建筑类型
enum BuildingType {
    FORTRESS,    # 堡垒
    RESOURCE,    # 资源场
    BARRACKS,    # 兵营
    ACADEMY,     # 学院
    TAVERN,      # 酒馆
    WORKSHOP     # 工坊
}

# 材料类型
enum Material {
    STONE,   # 石材
    IRON,    # 铁材
    WOOD,    # 木材
    CLOTH    # 布料
}

# 格子类型
enum HexType {
    NORMAL,       # 普通格
    CAPITAL,      # 主城格
    RESOURCE,     # 资源点
    ALTAR         # 祭天坛
}

# 忠诚度档位（仅显示档位，不显示精确值）
enum LoyaltyTier {
    STABLE,     # 稳定 ≥ 60
    SHAKY,      # 动摇 30~59
    DANGER      # 危险 < 30
}

# 角色类型
enum CharacterRole {
    ADAPTABLE,   # 变通者
    STRATEGIST,  # 谋定者
    RESERVER     # 蓄势者
}

# 行动分类（用于 UI 组织）
enum ActionCategory {
    AVAILABLE_ALL,  # 全部可用行动
    BLACK_MILITARY, # 黑·兵祸
    GOLD_BUILD,     # 金·建造
    RED_PEOPLE,     # 赤·人心
    CYAN_CULTURE,   # 青·文化
    PURPLE_MANDATE  # 紫·天命
}

# 胜利路径
enum VictoryPath {
    DOMINANCE,  # 黑·霸业
    WEALTH,     # 金·富甲
    ALLEGIANCE, # 赤·归心
    CULTURE,    # 青·文治
    MANDATE     # 紫·天命
}
```

### 2.2 格子数据模型（`hex_tile.gd`）

```gdscript
class_name HexTileData
extends Resource

# 坐标
var axial_q: int          # 六边形轴向坐标 q
var axial_r: int          # 六边形轴向坐标 r

# 归属
var owner_id: int = -1    # 所属玩家 ID，-1 = 中立
var hex_type: HexType = HexType.NORMAL

# 驻军
var garrison: int = 0     # 驻守兵力
var training: float = 0.0 # 练兵加成（0.0 ~ 0.25）

# 建筑
var building: int = -1    # 建筑类型，-1 = 无建筑 (对应 BuildingType 枚举)

# 忠诚度（仅主城有意义）
var loyalty: int = 100    # 0~100

# 耐久（仅主城/堡垒有意义）
var durability: int = 0   # 主城初始 200，堡垒初始 100

# 屯田标记
var has_farm: bool = false
var farm_bonus: int = 0   # 额外粮草产出

# 玉玺标记
var has_jade_seal: bool = false
```

### 2.3 玩家数据模型（`player.gd`）

```gdscript
class_name PlayerData
extends Resource

var id: int
var name: String
var character_role: int  # CharacterRole 枚举

# 核心资源
var grain: int = 500      # 粮草
var silver: int = 300     # 银两
var troops: int = 600     # 总兵力

# 材料库存
var materials: Dictionary = {
    Material.STONE: 0,
    Material.IRON: 0,
    Material.WOOD: 0,
    Material.CLOTH: 0
}

# 属性（初始 10 点分配）
var physique: int = 3     # 根骨：影响兵力上限
var wisdom: int = 3       # 悟性：影响文化产出
var agility: int = 4      # 身法：影响暴击率

# 技能冷却
var skill_cooldown: int = 0

# 持有物
var held_token: int = -1       # 蓄势者保留的签（TokenColor, -1 无）
var has_jade_seal: bool = false
var jade_seal_progress: int = 0  # 祭天坛连续驻守回合数
var wonder_progress: int = 0     # 万国来朝建造进度 (0~5)
var wonder_pause: int = 0        # 建造暂停累计回合

# 武将/文臣列表
var generals: Array = []    # 武将数据数组
var scholars: Array = []    # 文臣/文士数据数组

# 已解锁科技
var techs: Array = []

# 已建造建筑列表（用于追踪金胜利）
var built_workshops_on_resources: int = 0

# 收入排名连续计数（白胜利用）
var income_rank_first_turns: int = 0
```

### 2.4 行动定义（`actions.json` 结构）

```json
{
  "id": "recruit_troops",
  "name": "征兵",
  "token_cost": { "color": "BLACK", "count": 1 },
  "resource_cost": { "grain": 100 },
  "category": "BLACK_MILITARY",
  "requires_map_target": false,
  "description": "主城新增 200 兵力"
}
```

### 2.5 全局游戏状态（`game_state.gd`）

```gdscript
# Autoload 单例
extends Node

var players: Array[PlayerData]       # 所有玩家数据
var current_player_index: int         # 当前行动玩家索引
var current_turn: int = 0            # 当前回合数
var hex_tiles: Dictionary            # { "q,r": HexTileData }

# 当前回合的签
var drawn_tokens: Array[int]         # 本回合抽到的签颜色数组 (TokenColor)
var remaining_tokens: Array[int]     # 尚未消耗的签
var selected_token_index: int = -1   # 当前选中的签索引

# 地图特殊格
var resource_hexes: Array[Vector2i]  # 8 个资源点的坐标
var altar_hex: Vector2i              # 祭天坛坐标
var jade_seal_hex: Vector2i          # 玉玺当前所在坐标

# 当前选中的行动 / 格子
var selected_action_id: String = ""
var selected_hex: Vector2i = Vector2i(-999, -999)
```

---

## 三、全局信号总线（`event_bus.gd`）

所有 UI 与逻辑层通过信号解耦：

```gdscript
# Autoload 单例
extends Node

# 回合流程
signal turn_started(turn: int, player_id: int)
signal tokens_drawn(tokens: Array)
signal token_consumed(color: int)
signal action_executed(action_id: String)
signal turn_ended(player_id: int)

# 地图交互
signal hex_clicked(q: int, r: int)
signal hex_highlight_request(coords: Array, highlight_color: Color)
signal hex_highlight_clear()

# 战斗
signal battle_started(attacker: int, defender: int)
signal battle_ended(winner: int, hex_q: int, hex_r: int)

# 胜利
signal victory_check()
signal victory_achieved(player_id: int, path: int)

# 资源变化（用于 UI 动画）
signal resources_changed(player_id: int)
signal progress_changed(player_id: int, path: int, value: float)
```

---

## 四、UI 节点树

### 4.1 主场景结构

```
MainScene (Control)
├── TopBar (PanelContainer)                          # 顶部信息栏
│   ├── HBoxContainer
│   │   ├── ResourcePanel (HBoxContainer)            # 左上：资源
│   │   │   ├── GrainLabel
│   │   │   ├── SilverLabel
│   │   │   └── TroopsLabel
│   │   ├── Spacer
│   │   └── ProgressPanel (HBoxContainer)            # 右上：五条进度条
│   │       ├── BlackProgress (TextureProgressBar)
│   │       ├── GoldProgress (TextureProgressBar)
│   │       ├── RedProgress (TextureProgressBar)
│   │       ├── CyanProgress (TextureProgressBar)
│   │       └── PurpleProgress (TextureProgressBar)
│   │
├── HBoxContainer                                    # 左右分区
│   ├── ActionPanel (PanelContainer)                 # 左侧：行动面板 ~30%
│   │   ├── VBoxContainer
│   │   │   ├── TokenBar (HBoxContainer)             # 签横栏
│   │   │   │   ├── TokenSlot1 (TextureButton)
│   │   │   │   ├── TokenSlot2 (TextureButton)
│   │   │   │   └── TokenSlot3 (TextureButton)
│   │   │   ├── Separator
│   │   │   └── ActionList (ScrollContainer)         # 行动分类列表
│   │   │       ├── AllActionsCategory (VBoxContainer)
│   │   │       │   ├── CategoryLabel: "▼ 可用行动"
│   │   │       │   └── ActionButtons...
│   │   │       ├── BlackCategory (VBoxContainer)
│   │   │       │   ├── CategoryLabel: "▼ 黑·兵祸"
│   │   │       │   └── ActionButtons...
│   │   │       ├── GoldCategory (VBoxContainer)
│   │   │       ├── RedCategory (VBoxContainer)
│   │   │       ├── CyanCategory (VBoxContainer)
│   │   │       └── PurpleCategory (VBoxContainer)
│   │
│   └── MapContainer (PanelContainer)                # 右侧：地图 ~70%
│       └── HexMap (TileMapLayer)                    # Godot 4.6 TileMap 六边形模式
│
├── TokenDrawOverlay (ColorRect + AnimationPlayer)   # 抽签弹出层（全屏半透明遮罩）
│   ├── DrawTube (TextureRect)                       # 签筒
│   ├── Token1 / Token2 / Token3 (TextureRect)       # 三支签（初始隐藏）
│   └── AnimationPlayer
│
├── HexInfoPopup (PopupPanel)                        # 格子信息弹出层
│   ├── HexInfoContent (VBoxContainer)
│   │   ├── HexNameLabel
│   │   ├── HexDetailGrid
│   │   └── HexActionsList                           # 该格子可执行的操作
│
└── VictoryScreen (ColorRect + Control)               # 胜利结算（初始隐藏）
    ├── VictoryLabel
    ├── PathDescriptionLabel
    └── RestartButton
```

### 4.2 行动分类折叠展开

```
┌─────────────────────────────┐
│  [签1:黑] [签2:赤] [签3:金] │  ← 横栏，点击签可多选
│─────────────────────────────│
│  ▼ 可用行动 (8)             │  ← 所有可用行动汇总，默认展开
│   征兵 · 行军 · 攻城 ····   │
│─────────────────────────────│
│  ▼ 黑 · 兵祸 (3/4 可用)     │  ← 黑色签可执行的操作，默认展开
│   征兵 ✓                    │     可用：白底黑字
│   行军 ✓                    │
│   攻城 ✓                    │
│   征粮 (灰色) ─ 缺粮草      │     不可用：灰色 + 原因
│─────────────────────────────│
│  ▶ 金 · 建造 (1/4 可用)     │  ← 折叠
│  ▶ 赤 · 人心 (2/7 可用)     │
│  ▶ 青 · 文化 (0/4 可用)     │  ← 全部不可用时也显示
│  ▶ 紫 · 天命 (1/4 可用)     │
└─────────────────────────────┘
```

### 4.3 签栏交互行为

| 操作 | 行为 |
|------|------|
| 未选行动时点签 | 该签高亮，对应颜色分类自动展开并滚动到可见位置 |
| 已选行动时 | 行动所属颜色的签高亮闪烁，提示消耗关系 |
| 行动执行后 | 消耗的签缩小消失，剩余签左移重新排列 |
| 悬停签上 | 显示该签颜色的简短描述 tooltip |

---

## 五、交互状态机

### 5.1 回合内状态流转

```
                    ┌────────────────────┐
                    │   IDLE              │
                    │   等待玩家操作      │
                    └───┬────┬────┬──────┘
                        │    │    │
          点击格子      │    │    │   点击行动按钮
                        ▼    │    ▼
              ┌──────────┐  │  ┌──────────────┐
              │ 查看格子  │  │  │ 行动已选中    │
              │ 信息弹窗  │  │  │ (无地图交互)  │
              └──────────┘  │  └──────┬───────┘
                            │         │
                     点弹窗内行动      │
                            │         │
                            ▼         ▼
                      ┌──────────────────────┐
                      │  目标选择              │
                      │  地图可交互格上浮亮起  │
                      │  当前选中行动闪烁      │
                      │  相关签高亮            │
                      └──────┬───────────────┘
                             │ 点击目标格
                             ▼
                      ┌──────────────────────┐
                      │  执行                 │
                      │  消耗签 → 结算效果    │
                      │  更新地图 + 更新资源  │
                      │  胜利条件检查          │
                      └──────┬───────────────┘
                             │
                    ┌────────▼────────┐
                    │ 还有签 + 行动？  │
                    └──┬─────────┬───┘
                   是  │         │ 否
                       ▼         ▼
                    IDLE      ┌──────────┐
                              │ 结束回合  │
                              └──────────┘
```

### 5.2 地图格子可交互判断

当玩家选中一个需要地图目标的行动时，遍历所有格子：

```gdscript
func get_valid_targets(action_id: String) -> Array[Vector2i]:
    match action_id:
        "march":        # 行军：己方有驻军的格相邻的己方/中立格
        "assault":      # 攻城：相邻的敌方格
        "build":        # 建造：己方无建筑的空格（非主城）
        "fortify":      # 加固：己方格
        "pacify":       # 安抚：己方格
        "farm":         # 屯田：己方格
        "road":         # 修路：己方相邻两格
        # ...
```

亮起颜色约定：
- 绿色上浮 = 可执行（正常操作）
- 橙色上浮 = 可执行但有风险（如攻城战力相近）
- 红色上浮 = 不可执行/不合法的格子

---

## 六、抽签动画时序

```
回合开始
  │
  ▼
┌────────────────────────────────────────────────┐
│ 1. TokenDrawOverlay 显示（全屏半透明遮罩）     │
│ 2. 签筒从上方滑入屏幕中央                      │
│ 3. 播放"摇晃"动画（0.3s × 2 次）              │
│ 4. 第一支签弹出 → 落位 → 震动                  │
│ 5. 第二支签弹出 → 落位 → 震动（延迟 0.2s）     │
│ 6. 第三支签弹出 → 落位 → 震动（延迟 0.2s）     │
│ 7. 停顿 0.3s，从左到右依次翻面：               │
│    - Token1 翻转 → 显示颜色 → 对应区域发光     │
│    - Token2 翻转 → 显示颜色 → 对应区域发光     │
│    - Token3 翻转 → 显示颜色 → 对应区域发光     │
│ 8. 签筒收起，遮罩淡出                          │
│ 9. 三枚签移至 TokenBar 横栏排列                │
│ 10. ActionPanel 刷新可用行动列表               │
└────────────────────────────────────────────────┘
```

---

## 七、行动配置数据（`actions.json` 片段）

```json
[
  {
    "id": "recruit_troops",
    "name": "征兵",
    "token_color": "BLACK",
    "token_count": 1,
    "cost": { "grain": 100 },
    "effect": { "troops": 200 },
    "category": "BLACK_MILITARY",
    "requires_map_target": false,
    "conditions": { "grain_min": 100 }
  },
  {
    "id": "march",
    "name": "行军",
    "token_color": "BLACK",
    "token_count": 1,
    "cost": {},
    "category": "BLACK_MILITARY",
    "requires_map_target": true,
    "target_filter": "adjacent_owned_or_neutral",
    "conditions": {}
  },
  {
    "id": "assault",
    "name": "攻城",
    "token_color": "BLACK",
    "token_count": 1,
    "cost": { "grain": 100 },
    "category": "BLACK_MILITARY",
    "requires_map_target": true,
    "target_filter": "adjacent_enemy",
    "conditions": { "grain_min": 100 }
  },
  {
    "id": "build",
    "name": "建造",
    "token_color": "GOLD",
    "token_count": 1,
    "cost": {},
    "category": "GOLD_BUILD",
    "requires_map_target": true,
    "target_filter": "owned_empty_non_capital",
    "conditions": {},
    "sub_actions": ["build_fortress", "build_resource", "build_barracks", "build_academy", "build_tavern", "build_workshop"]
  },
  {
    "id": "trade",
    "name": "贸易",
    "token_color": "RED",
    "token_count": 1,
    "cost": { "grain": 50 },
    "effect": { "silver": 200 },
    "category": "RED_PEOPLE",
    "requires_map_target": false,
    "conditions": { "grain_min": 50 }
  }
]
```

---

## 八、AI 决策架构

### 8.1 简单权重决策树（v1）

```gdscript
# ai_brain.gd 核心逻辑

func decide_action() -> Dictionary:
    var tokens = game_state.remaining_tokens.duplicate()
    var context = _gather_context()  # 当前状态快照

    # 为每枚签的所有可能行动打分
    var scored_actions = []
    for token in tokens:
        var actions = _get_available_actions(token)
        for action in actions:
            var score = _score_action(action, token, context)
            scored_actions.append({
                "action": action,
                "token": token,
                "score": score
            })

    # 选最高分
    scored_actions.sort_custom(func(a, b): return a.score > b.score)
    return scored_actions[0]
```

### 8.2 打分维度

| 维度 | 权重 | 说明 |
|------|------|------|
| 推进胜利 | ×2.0 | 当前主推进度 + 最大 |
| 资源优势 | ×1.5 | 缺粮草→优先征粮/屯田，缺银两→优先贸易 |
| 威胁响应 | ×1.8 | 敌方接近主城→优先征兵/加固；敌方建造万国来朝→优先进攻 |
| 防守巩固 | ×1.2 | 边界格有无堡垒、驻军是否充足 |
| 随机扰动 | ×0.3 | ±30% 随机偏移，防止 AI 行为完全可预测 |

### 8.3 AI 难度区别

| 难度 | 决策方式 |
|------|---------|
| 简单 | 单签贪心：逐枚签独立打分，不规划多签顺序 |
| 普通 | 两签前瞻：考虑第一枚签用完后剩余签的组合 |
| 困难 | 三签全规划 + 读取对手当前资源模拟反制 |

---

## 九、存档结构（JSON）

```json
{
  "version": "1.0",
  "turn": 12,
  "current_player": 0,
  "players": [
    {
      "id": 0,
      "name": "玩家",
      "role": "ADAPTABLE",
      "grain": 420, "silver": 280, "troops": 550,
      "materials": { "STONE": 12, "IRON": 5, "WOOD": 8, "CLOTH": 3 },
      "physique": 4, "wisdom": 3, "agility": 3,
      "generals": [...], "scholars": [...],
      "techs": [],
      "victory_progress": { "BLACK": 35, "GOLD": 10, "RED": 15, "CYAN": 5, "PURPLE": 0 }
    },
    { "... AI 玩家 ..." }
  ],
  "hexes": {
    "0,0": { "owner": 0, "type": "CAPITAL", "garrison": 300, "durability": 180, "loyalty": 85, "building": -1 },
    "1,-1": { "owner": 0, "type": "NORMAL", "garrison": 100, "durability": 0, "building": "FORTRESS" }
  },
  "jade_seal_hex": "2,-2",
  "random_seed": 123456
}
```

---

## 十、Godot 4.6 工程配置要点

| 配置项 | 值 | 说明 |
|--------|-----|------|
| 视口分辨率 | 1280 × 720 | 基础分辨率，启用 stretch mode = canvas_items |
| 渲染器 | Forward+ | 2D 游戏，但备用兼容 |
| TileMap | Hexagonal, pointy-top | 尖顶六边形 |
| Cell Size | 64 × 64 | 单个六边形尺寸 |
| 输入 | 仅鼠标 | v1 不需要键盘/手柄 |
| 字体 | Noto Sans SC | 简体中文支持 |
| Autoload | GameState, EventBus, DataManager | 启动即加载 |

---

## 十一、开发顺序建议

| 阶段 | 内容 | 验证标准 |
|------|------|---------|
| **P0 骨架** | 项目创建 + Autoload 单例 + 主场景空壳 | 无报错启动 |
| **P1 地图** | HexMap 渲染 + 37 格生成 + 点击格子弹窗 | 格子可见可点 |
| **P2 签系统** | 抽签动画 + TokenBar + 签消耗逻辑 | 抽→排→消 流程跑通 |
| **P3 行动面板** | 分类列表 + 可用/不可用状态 + 点签联动 | 面板正确响应签 |
| **P4 行动执行** | 行军/征兵/攻城 + 地图交互 + 战斗结算 | 能攻城占格 |
| **P5 建造系统** | 建造 + 材料消耗 + 效果生效 | 能建堡垒 |
| **P6 资源流转** | 被动收入 + 军队维持 + 领土扩散 | 回合结算正确 |
| **P7 胜利条件** | 五条路径全部可触发 | 五种胜利各测一遍 |
| **P8 AI** | 简单 AI 完整决策 | AI 能独立玩 |
| **P9 存档** | 存盘/读档 + 中途退出恢复 | 存档可恢复 |
| **P10 打磨** | 动画、音效占位、UI 微调 | 体验流畅 |
