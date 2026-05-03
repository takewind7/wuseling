# 占位资源清单

本文档记录所有需要后期填充的素材/资源，方便统一处理。

---

## 一、图片素材

### 1.1 六边形格子贴图 (`assets/images/hex_tiles/`)
| 文件名 | 说明 | 状态 |
|--------|------|------|
| hex_neutral.png | 中立格（灰色六边形） | 缺 |
| hex_owned_p0.png | 玩家领土格（蓝色调） | 缺 |
| hex_owned_p1.png | AI领土格（红色调） | 缺 |
| hex_capital_p0.png | 玩家主城格 | 缺 |
| hex_capital_p1.png | AI主城格 | 缺 |
| hex_resource.png | 资源点格 | 缺 |
| hex_altar.png | 祭天坛格 | 缺 |
| hex_highlight_green.png | 绿色高亮遮罩 | 缺 |
| hex_highlight_orange.png | 橙色高亮遮罩 | 缺 |
| hex_highlight_red.png | 红色高亮遮罩 | 缺 |

**当前状态**：使用 `_draw()` 程序化绘制纯色六边形。勾边、填充色、悬停效果已实现。

### 1.2 五色签 (`assets/images/tokens/`)
| 文件名 | 说明 | 状态 |
|--------|------|------|
| token_back.png | 签背面（筒中待抽） | 缺 |
| token_black.png | 黑·兵祸 正面 | 缺 |
| token_gold.png | 金·建造 正面 | 缺 |
| token_red.png | 赤·人心 正面 | 缺 |
| token_cyan.png | 青·文化 正面 | 缺 |
| token_purple.png | 紫·天命 正面 | 缺 |

**当前状态**：签栏使用 TextureButton 占位（disabled=true），无贴图。

### 1.3 建筑图标 (`assets/images/buildings/`)
| 文件名 | 说明 | 状态 |
|--------|------|------|
| icon_fortress.png | 堡垒 | 缺 |
| icon_resource.png | 资源场 | 缺 |
| icon_barracks.png | 兵营 | 缺 |
| icon_academy.png | 学院 | 缺 |
| icon_tavern.png | 酒馆 | 缺 |
| icon_workshop.png | 工坊 | 缺 |

**当前状态**：建筑仅数据层可用，地图上无视觉表示。

### 1.4 UI 组件 (`assets/images/ui/`)
| 文件名 | 说明 | 状态 |
|--------|------|------|
| panel_bg.png | 面板背景 | 缺 |
| btn_normal.png | 按钮普通态 | 缺 |
| btn_hover.png | 按钮悬停态 | 缺 |
| btn_pressed.png | 按钮按下态 | 缺 |
| progress_bar_bg.png | 进度条背景 | 缺 |
| progress_bar_fill.png | 进度条填充 | 缺 |
| sign_tube.png | 签筒 | 缺 |
| overlay_mask.png | 半透明遮罩 | 缺 |
| separator.png | 分割线 | 缺 |

**当前状态**：使用 Godot 默认主题控件。

### 1.5 武将/文臣头像 (`assets/images/characters/`)
| 文件名 | 说明 | 状态 |
|--------|------|------|
| portrait_general_01.png | 武将占位头像 | 缺 |
| portrait_scholar_01.png | 文臣占位头像 | 缺 |
| portrait_advisor_01.png | 文士占位头像 | 缺 |

**当前状态**：无头像显示，仅数据层存在。

---

## 二、音效 (`assets/sounds/`)
| 文件名 | 说明 | 状态 |
|--------|------|------|
| sfx_draw_token.wav | 抽签音效 | 缺 |
| sfx_token_flip.wav | 翻签音效 | 缺 |
| sfx_march.wav | 行军音效 | 缺 |
| sfx_battle.wav | 战斗音效 | 缺 |
| sfx_build.wav | 建造音效 | 缺 |
| sfx_victory.wav | 胜利音效 | 缺 |
| sfx_ui_click.wav | UI 点击音效 | 缺 |
| bgm_ambient.ogg | 背景音乐 | 缺 |

**当前状态**：无音效系统，静默运行。

---

## 三、字体 (`assets/fonts/`)
| 文件名 | 说明 | 状态 |
|--------|------|------|
| - | 使用 Godot 默认中文字体 | OK |

---

## 四、主题 (`assets/themes/`)
| 文件名 | 说明 | 状态 |
|--------|------|------|
| default_theme.tres | 全局 UI 主题 | 缺 |

**当前状态**：使用 Godot 默认主题。

---

## 五、场景文件
| 文件 | 说明 | 状态 |
|------|------|------|
| scenes/ui/top_bar.tscn | 顶部信息栏（独立场景） | 缺（内嵌于 main_scene） |
| scenes/ui/action_panel.tscn | 左侧行动面板（独立场景） | 缺（内嵌于 main_scene） |
| scenes/ui/token_draw.tscn | 抽签弹出层 | 缺 |
| scenes/ui/hex_info_popup.tscn | 格子信息弹出层 | 缺 |
| scenes/ui/victory_screen.tscn | 胜利结算画面 | 缺 |
| scenes/ai/ai_controller.tscn | AI控制器 | 缺 |

---

## 六、脚本文件
| 文件 | 说明 | 状态 |
|------|------|------|
| scripts/controllers/turn_controller.gd | 回合流程控制 | **已完成** |
| scripts/controllers/battle_controller.gd | 战斗结算 | **已完成** |
| scripts/controllers/token_controller.gd | 令签抽取与消耗 | **已完成** |
| scripts/controllers/victory_controller.gd | 胜利条件检查 | **已完成** |
| scripts/ui/top_bar.gd | 顶部栏逻辑 | 已合并至 main_scene.gd |
| scripts/ui/action_panel.gd | 行动面板逻辑 | **已完成** |
| scripts/ui/token_draw_anim.gd | 抽签动画控制 | **已完成（简化版）** |
| scripts/ui/hex_info_popup.gd | 格子信息弹窗 | **已完成** |
| scripts/ui/victory_screen.gd | 胜利画面 | **已完成** |
| scripts/ai/ai_brain.gd | AI决策核心 | **已完成（简单难度）** |
| scripts/ai/ai_weights.gd | AI权重配置 | **已完成** |

---

## 更新记录
| 日期 | 内容 |
|------|------|
| 2026-04-27 | 初始清单，标记 P0-P1 完成后仍缺的资源 |
