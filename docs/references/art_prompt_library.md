# 美术 Prompt 库

一个编号 = 一张图 = 一条 prompt 的主体。按编号搜，不要通读。画什么样子以[美术方针](../design/ART_DIRECTION.md)为准；怎么出图、用哪个模型和风格核、装到哪里，见[出图流程](../../assets/imagegen/README.md)。

| 章节 | 找什么时打开 |
|---|---|
| [0. 使用说明](#0-使用说明) | 一条 prompt 由哪几段拼成；加一条要注意什么 |
| [1. 风格基准](#1-风格基准style-bible) | 风格核、负面词、画幅片段、调色板 |
| [2. 人物立绘](#2-人物立绘-c) | `C-` 泛型人物；`K-` 游戏里有名有姓的人（§2.6 本作角色） |
| [3. 表情与姿态差分](#3-表情与姿态差分-e--p) | `E-` 表情片段，`P-` 姿态片段 |
| [4. 地图图廓件](#4-地图图廓件-m) | `M-` 比例尺 |
| [5. 地形平铺贴图](#5-地形平铺贴图-t) | `T-` 彩铅地表贴图 |
| [6. 地图元素与图标](#6-地图元素与图标-i) | `I-` 图标，`D-` 庄园图例（§6.9），`G-` 货物（§6.10），`B-` 庄园、军队、信使彩绘（§6.11），`H-` 庄园建筑（§6.12） |
| [7. 战术地图元素](#7-战术地图元素-w) | `W-` 箭头、战线、棋子、标记，WAR ROOM 工具（§7.5） |
| [8. 事件插图](#8-事件插图-v) | `V-` 事件插图，序章的在 §8.6，随机事件的在 §8.7 |
| [9. UI 框架件](#9-ui-框架件-u) | `U-` 界面件，密函板在 §9.1 |
| [10. 质检](#10-质检) | 每批图过一遍的清单，尺寸，三条禁忌 |

不在本库里的条目（纹章、战争桌皮革、航拍地面、树冠、LEDGER 等）在 `assets/imagegen/` 各自的 `*_prompts.csv`，见出图流程的 "Before a batch"。

---

## 0. 使用说明

### 0.1 每条 prompt 的写法

```
[S] + <主体描述> + [C]
```

- `[S]` 是风格核，`[C]` 是画幅片段（§1.3），都由 `assets/imagegen/generate.py` 逐字拼上，不手抄、不改词：风格一致只靠风格描述逐字相同。
- 本库只写中间的主体。改了条目，运行 `python3 assets/imagegen/generate.py --build-csv` 重建 `prompts.csv`。
- 脚本只认三种写法：`#### ` 标题带编号加代码块；表格行（编号、名称、主体）；§9.1 那种自带画幅的宽表行。人物条目另有一行 `**外貌**`。

### 0.3 命名与文件组织

出图存进 `assets/imagegen/out/<目录>/`，文件名以编号开头，带模型和 seed。每个编号前缀的目录是 `generate.py` 的 `CHAPTER_DIR`。

---

## 1. 风格基准（Style Bible）

### 1.1 `[S]` 风格核

彩铅画的风格核是 `assets/imagegen/STYLE_CORE.txt`，条目没有另外说明时用它，下文叫"彩铅核"。其他风格核见附录 A。

### 1.2 负面 prompt

通用负面词是 `assets/imagegen/NEGATIVE.txt`，其他见附录 B。

### 1.3 `[C]` 画幅与构图片段

每个画幅的原文只写在 `assets/imagegen/canvas.json`，这里只说它给什么用。

| 代号 | 用途 |
|---|---|
| `[C-PORTRAIT]` | 人物立绘 |
| `[C-BUST]` | 对话头像 |
| `[C-FULL]` | 全身立绘（彩铅） |
| `[C-FIGURE]` | 全身立绘（写实厚涂） |
| `[C-ICON]` | 地图/UI 图标 |
| `[C-TILE]` | 可平铺贴图 |
| `[C-MAP]` | 俯视地图图版 |
| `[C-SCENE]` | 事件插图 |
| `[C-EVENT]` | 事件横幅插图（`V-35`+） |
| `[C-SYMBOL]` | 战术符号 |
| `[C-UIPIECE]` | UI 部件（`U-`） |
| `[C-UIWIDE]` | UI 长条部件（`U-03`/`U-08`/`U-13`/`U-17`，用 `--canvas C-UIWIDE`） |
| `[C-FRAME]` | 满屏装饰画框（`U-19`） |
| `[C-MAPMARK]` | 手绘地图符号（`D-`） |
| `[C-ESTATE]` | 庄园彩绘（`B-`） |
| `[C-COURIER]` | 信使彩绘（`B-43`~`B-47`） |
| `[C-WARPIECE]` | WAR ROOM 木质兵棋参考图（`W-41`~`W-58`，`war_piece_prompts.csv`） |
| `[C-ORB]` | LEDGER 星球材质球（`L-01`~`L-03`，`ledger_art_prompts.csv`） |
| `[C-STRAND]` | LEDGER 连线材质条（`L-04`~`L-06`，`ledger_art_prompts.csv`） |
| `[C-ARMS]` | 家族与国家纹章（`A-`；主体由 `assets/imagegen/arms_prompts.py` 从地图包的 `coa` 生成，不入本库） |
| `[C-APPICON]` | 游戏的应用图标（`X-01`，`app_icon_prompts.csv`） |
| `[C-TITLE]` | 标题画面（`U-27`，`title_frame_prompts.csv`） |
| `[C-LOGO]` | 标志与字标 |
| `[C-GLYPH]` | WAR ROOM 工具卷的墨线图标（`W-61`~`W-68`，`war_tool_prompts.csv`） |
| `[C-INTERIOR]` | WAR ROOM 房间概念图（`WR-`，`room_concept_prompts.csv`） |
| `[C-PROP]` | WAR ROOM 单件陈设参考图（`WP-`，`room_prop_prompts.csv`） |
| `[C-FLAT]` | WAR ROOM 平面织物与窗（`WP-08`、`WP-11`、`WP-13`，`room_prop_prompts.csv`） |
| `[C-MATCLOTH]` | UI 材质：垂挂的布（`ui_material_prompts.csv`） |
| `[C-MATSHEET]` | UI 材质：整张皮纸、写字板与皮框（`ui_material_prompts.csv`） |
| `[C-MATTILE]` | UI 材质：满幅表面（`ui_material_prompts.csv`） |

### 1.4 调色板（彩铅画）

| 角色 | 名称 | Hex | 用途 |
|---|---|---|---|
| 纸底 | Cream Laid | `#EDE3CE` | 所有资源的统一底色 |
| 主暗 | Raw Umber | `#5B4636` | 线条、阴影、文字 |
| 主暖 | Yellow Ochre | `#C8973F` | 皮肤、麦田、羊皮纸高光 |
| 次暖 | Burnt Sienna | `#9C5A34` | 木、砖、皮革 |
| 主冷 | Slate Blue | `#5A6B7C` | 水、远山、金属、阴影补色 |
| 植被 | Moss Green | `#6B7A4B` | 林地、草地 |
| 强调 | Oxblood | `#7A2E2B` | 敌对势力、危险、血、王权红 |
| 强调 | Verdigris | `#4E7A6B` | 己方势力、贸易、青铜 |

> **规则**：任何 prompt 都不得引入这 8 色以外的主色。需要区分势力时用**明度和饱和度**变化，不要引入新色相 —— 否则整套地图会花掉。

### 1.5 生成参数

模型、步数和 CFG 是 `generate.py` 的预设：默认 `qwen2512desk4`，改图默认 `qwenedit_desk`，各预设的用途见出图流程的 "Models and machines"。同一张图做变体时锁住 seed，只改要变的词。

---

## 2. 人物立绘 `C-`

> **多样性**：这些泛型人物在年龄、性别、体型、地域族裔、社会阶层、情绪基调上刻意打散。每条都明确写手在做什么：手最能传达性格，也最容易画崩。
>
> 主 prompt 前接 `[S]`、后接 `[C-PORTRAIT]`（另有标注的除外），半身像只用来定风格，不进游戏。
>
> **`**外貌**` 行**：只写长相和衣着，不写动作、道具、构图。全身和头像用它而不是主 prompt 来拼：`[S] + 外貌 + P-xx 姿态 + [C-FULL]`，`[S] + 外貌 + E-xx 表情 + [C-BUST]`。主 prompt 里的王座、酒杯、账簿在全身像里会变成半截家具。

### 2.1 王室与高等贵族

#### `C-01` 年迈的国王 · The Aging King
**性格**：多疑、疲惫、拒绝放权 | **画幅**：`[C-PORTRAIT]`
**外貌**：`a gaunt European king of sixty-eight, deeply lined face, sunken grey eyes under heavy lids, thin white hair under a simple open gold circlet, a sparse white beard, wearing an oxblood wool mantle lined with miniver over a long embroidered tunic with a round neck closed by a gold brooch, a gilded belt, dark hose and black leather turnshoes`
```
[S] a gaunt European king in his late sixties, deeply lined face, sunken grey eyes
under heavy lids, thin white hair pressed flat by a simple open gold circlet, sparse
white beard, wearing a heavy oxblood wool mantle lined with worn miniver fur over a
long embroidered tunic, one liver-spotted hand gripping the arm of a wooden throne so
hard the knuckles blanch, the other resting slack in his lap, mouth set in a hard
downward line, eyes narrowed with suspicion at something off frame, exhausted but
unyielding [C-PORTRAIT]
```

#### `C-02` 算计的王后 · The Calculating Queen
**性格**：冷静、耐心、手腕比国王更硬
**外貌**：`a composed European queen of forty-two, pale oval face with a high plucked forehead, dark steady eyes, hair concealed under a white linen wimple and barbette with a gold fillet, wearing a close-fitted slate blue wool gown with tight buttoned sleeves and a high collar laced at the throat, a woven girdle, long skirts and black leather turnshoes`
```
[S] a composed European queen in her early forties, pale oval face with high forehead
plucked in the fashion of the period, dark eyes steady and unblinking, hair entirely
concealed under a white linen wimple and barbette with a narrow gold fillet, wearing a
close-fitted slate blue gown with tight buttoned sleeves, holding a folded parchment
letter against her chest with both hands, thumb pressed over the broken wax seal, faint
knowing half smile that does not reach her eyes, absolutely still [C-PORTRAIT]
```

#### `C-03` 傲慢的王储 · The Impatient Heir
**性格**：自负、暴躁、能力不配野心
**外貌**：`a European crown prince of twenty-two, flushed cheeks, curled chestnut hair to the jaw, a thin moustache, wearing a fashionable parti-coloured cotehardie in ochre and oxblood with dagged sleeves and a high buttoned collar, a jewelled belt slung low on the hips, parti-coloured hose, a sheathed sword at the hip and pointed leather ankle boots`
```
[S] a European crown prince of twenty-two, handsome in a soft unearned way, flushed
cheeks, curled chestnut hair to the jaw, thin moustache, wearing a fashionable parti
coloured cotehardie in ochre and oxblood with dagged sleeves, a jewelled belt slung low
on the hips, right hand clamped impatiently on the pommel of a sheathed sword, left hand
gesturing dismissively mid sentence, chin raised, eyebrows drawn together in petulant
irritation, leaning back [C-PORTRAIT]
```

#### `C-04` 私生子 · The Bastard Son
**性格**：阴郁、观察者、被排除在外
**外貌**：`a young man of nineteen with the king's exact bone structure but plain undyed clothing, dark hair cut bluntly at the neck, wearing a plain undyed linen tunic with a keyhole neck slit tied by a drawstring and a narrow leather belt, brown hose and soft plain leather turnshoes without laces or decoration, no jewellery whatsoever`
```
[S] a young man of nineteen with the king's exact bone structure but plain undyed
clothing, dark hair cut bluntly at the neck, one shoulder turned away from the viewer as
if caught mid departure, glancing back over that shoulder with guarded resentful eyes,
wearing a coarse brown wool tunic with a plain leather belt and no jewellery whatsoever,
both hands hidden inside his sleeves, jaw tight, standing slightly off centre in the
frame with more empty paper on the side he is turning toward [C-PORTRAIT]
```

#### `C-05` 独眼老公爵 · The One-Eyed Duke
**性格**：暴烈、忠诚、活在过去的战争里
**外貌**：`a broad-shouldered European duke of sixty, weathered red face, a livid scar from the left temple through a milky blind eye to the jaw, iron-grey hair and full beard, wearing a mail hauberk under a faded heraldic surcoat with a neck slit laced at the throat, a sword belt, dark hose and leather riding boots`
```
[S] a broad shouldered European duke of sixty, thick neck, weathered red face, a livid
puckered scar running from left temple through a milky blind eye down to the jaw, iron
grey hair and full beard, wearing a mail hauberk under a faded surcoat with a barely
legible heraldic charge, thick fingers curled around a horn cup, other hand flat on the
table pushing forward, good eye blazing, mouth open mid shout, body leaning aggressively
into the frame [C-PORTRAIT]
```

#### `C-06` 掌权的寡妇伯爵 · The Widowed Countess Regnant
**性格**：精算、克制、不容置疑
**外貌**：`a European noblewoman of fifty, sharp intelligent face, thin lips, crow's feet, dressed entirely in undyed black wool, a black veil over a white linen wimple, a high round neckline fastened with a small jet brooch, a plain leather girdle, long skirts over black hose and black leather turnshoes, a single iron ring on her thumb`
```
[S] a European noblewoman of fifty in mourning, sharp intelligent face, thin lips,
crow's feet, entirely dressed in undyed black wool with a black veil over a white
wimple, a single iron ring on her thumb, one hand holding open a tall narrow account
ledger propped against her forearm, the other hand's index finger pressed to a line on
the page, looking up from the page directly at the viewer with cool assessing
impatience, spine straight [C-PORTRAIT]
```

#### `C-07` 幼年继承人 · The Child Heir
**性格**：惊惶、被推上位、渴望躲藏
**外貌**：`a European boy of eight, small pale face, wide brown eyes, fine blond hair, an adult gold circlet slipped too low over his forehead nearly to the eyebrows, swamped in an oversized ermine-trimmed crimson wool mantle, its keyhole neck slit gaping at the throat over a cream silk tunic, a soft gilded belt, red hose and leather turnshoes`
```
[S] a European boy of eight seated on an adult sized carved wooden throne, small pale
face, wide frightened brown eyes, fine blond hair, an adult gold circlet slipped down
too low over his forehead nearly to the eyebrows, swamped in an oversized ermine trimmed
crimson mantle whose folds pool around him, both small hands gripping the throne's arms
with feet not reaching the floor, mouth slightly open, shoulders drawn up toward his
ears [C-PORTRAIT]
```

#### `C-08` 政治联姻的公主 · The Bride of Alliance
**性格**：认命、体面、内里崩溃
**外貌**：`a European princess of sixteen, round young face, grey eyes with reddened rims, loose unbound fair hair to the waist under a circlet of flowers, wearing a pale gold silk bridal gown with a wide round neckline edged in pearls and tight laced sleeves, a jewelled girdle at the hips, long skirts, cream hose and silk-covered turnshoes`
```
[S] a European princess of sixteen in bridal dress, round young face, reddened rims
around clear grey eyes, loose unbound fair hair falling past the waist crowned with a
circlet of fresh flowers, wearing a stiff pale gold silk gown with a jewelled girdle,
hands clasped tightly in front of her waist with the fingers white where they press,
chin lifted in careful practised composure, a single tear track drying on one cheek,
lips pressed into a courteous smile [C-PORTRAIT]
```

#### `C-09` 铁腕摄政太后 · The Iron Regent
**性格**：绝对权威、政治动物、不带感情
**外貌**：`a European dowager queen of fifty-five, severe handsome face, strong nose, heavy-lidded pale eyes, a widow's black barbette and veil under a narrow gold coronet, wearing a dark slate blue wool surcoat with fur trim and a high round collar over a black gown, a plain girdle, long skirts, black leather turnshoes, one heavy signet ring worn inward`
```
[S] a European dowager queen of fifty five, severe handsome face with a strong nose,
heavy lidded pale eyes, wearing a widow's black barbette and veil with a narrow gold
coronet over it, a dark slate blue surcoat with fur trim, both hands folded one over the
other at the waist in absolute stillness, no ornament except a heavy signet ring turned
inward on the palm, expression completely neutral, gaze level and evaluating, frontal
symmetrical composition suggesting authority [C-PORTRAIT]
```

#### `C-10` 流亡贵族 · The Exiled Lord
**性格**：怨毒、体面尽失、随时反扑
**外貌**：`a European nobleman of thirty-eight in decline, hollow unshaven cheeks, long unkempt dark hair, wearing a once-fine burgundy velvet houppelande now stained and frayed at the cuffs with its fur trim torn away, the high collar hanging open at the throat, a fine sword belt with an empty scabbard, patched dark hose and cracked leather riding boots`
```
[S] a European nobleman of thirty eight in decline, hollow unshaven cheeks, long unkempt
dark hair, wearing a once fine burgundy velvet houppelande now stained, frayed at the
cuffs and missing its fur trim, a fine sword belt with an empty scabbard, one hand
pulling the cloak closed across his chest, the other clenched into a fist at his side,
looking sideways out of frame with bitter narrowed eyes and a slight sneer, standing in
a hunched defensive posture [C-PORTRAIT]
```

### 2.2 宫廷与行政

#### `C-11` 大法官 · The Chancellor
**性格**：滴水不漏、真正的权力经纪人
**外貌**：`a European chancellor of forty-five, clean-shaven ascetic face, thin arched eyebrows, close-cropped greying hair with a tonsure, wearing sober dark slate wool scholar's robes with a fur-lined hood pushed back from a high collar, a narrow leather belt, long skirts over black hose and plain leather turnshoes, a wax seal matrix on a cord at his neck`
```
[S] a European chancellor of forty five, clean shaven ascetic face, thin arched
eyebrows, close cropped greying hair with a clerical tonsure, wearing sober dark slate
scholar's robes with a fur lined hood pushed back and a wax seal matrix hanging from a
cord at his neck, one hand tucked into the opposite sleeve, the other extended palm up
in a small precise explanatory gesture, faint patient smile, eyes attentive and
completely unreadable [C-PORTRAIT]
```

#### `C-12` 内府总管 · The Steward
**性格**：和善、事无巨细、绝不亏空
**外貌**：`a plump European household steward of fifty, ruddy round face, close-trimmed grey beard, thinning hair, wearing a practical dark green wool tunic with a keyhole neck slit closed by a drawstring, a broad leather belt carrying a heavy iron ring of a dozen keys, brown hose and sturdy leather ankle boots`
```
[S] a plump European household steward of fifty, ruddy cheerful face, close trimmed grey
beard, thinning hair, wearing a practical dark green wool tunic with a broad leather belt
from which hangs a heavy iron ring of a dozen keys, one hand resting on the keys, the
other holding a wooden tally stick notched with accounts, warm creased eyes, an open
friendly smile with a shrewd edge to it, slight forward bow of the head [C-PORTRAIT]
```

#### `C-13` 密探首领 · The Spymaster
**性格**：无表情、无姓名、无痕迹
**外貌**：`a European figure of indeterminate age, deliberately forgettable features, a straight mouth and plain jaw, a brown hooded wool cloak drawn up over the head so the upper face lies in deep shadow, beneath it a dark tunic with a plain round neck, a narrow leather belt, dark hose and soft leather turnshoes, no ornament`
```
[S] a European figure of indeterminate age in dark unremarkable clothing, a plain brown
hooded cloak drawn up so the upper face is in deep shadow with only a straight mouth and
jaw catching the light, no ornament of any kind, hands folded inside opposite sleeves at
waist height, body angled away from the viewer, entirely still, deliberately forgettable
features, the paper around the figure left more heavily hatched and dim than in any other
portrait [C-PORTRAIT]
```

#### `C-14` 宫廷医师 · The Court Physician
**性格**：博学、审慎、地位微妙
**外貌**：`a Jewish physician of sixty in a medieval European court, dignified narrow face, long white beard, deep-set eyes, wearing a pointed scholar's cap and a long dark blue wool robe with a high round collar fastened at the throat, a narrow leather belt at the waist, the skirts falling to dark leather turnshoes`
```
[S] a Jewish physician of sixty in a medieval European court, dignified narrow face,
long white beard, deep set thoughtful eyes, wearing a long belted dark blue robe with a
pointed scholar's cap, holding a clear glass uroscopy flask up toward the light at eye
level with one hand while the other hand steadies the elbow, head tilted, brow furrowed
in genuine diagnostic concentration, lips slightly pursed, treated with full dignity and
gravity [C-PORTRAIT]
```

#### `C-15` 御前书记 · The Royal Scribe
**性格**：近视、迂腐、记得每一件事
**外貌**：`a European monastic scribe of thirty-five, pale indoor complexion, permanently squinting watery eyes, ink stains on the fingers and a smudge on one cheek, a small tonsure, wearing an undyed wool habit with a wide keyhole neck opening and a knotted cord belt, the long skirts over plain leather turnshoes, no jewellery`
```
[S] a European monastic scribe of thirty five, pale indoor complexion, permanently
squinting watery eyes, ink stains on the fingers and one smudge on the cheek, a slightly
hunched scholar's posture, wearing an undyed wool habit, holding a trimmed quill poised
above an unrolled parchment strip he holds close to his face, mouth slightly open in
concentration, shoulders rounded from decades at a writing desk [C-PORTRAIT]
```

#### `C-16` 使节 · The Envoy
**性格**：油滑、多语、忠于出价最高者
**外貌**：`a European diplomat of forty, olive complexion, a neat pointed black beard, quick dark eyes, wearing a fur-trimmed chaperon hat and a well-cut travelling houppelande in verdigris green with a high collar laced at the throat, a narrow belt at the waist, dark hose and fine leather ankle boots, a gold chain of office across the chest`
```
[S] a European diplomat of forty, olive complexion, neat pointed black beard, quick
mobile dark eyes, wearing a well cut travelling houppelande in verdigris green with a
gold chain of office and a fur trimmed chaperon hat, caught mid bow with one hand sweeping
outward and down in an elaborate courtly flourish and the other pressed to his chest,
broad charming smile showing teeth, eyebrows raised in practised delight [C-PORTRAIT]
```

#### `C-17` 弄臣 · The Fool
**性格**：唯一敢说真话的人
**外貌**：`a European court fool of forty-five, sharp asymmetrical face, one shoulder higher than the other, thinning red hair, wearing a soft hood with two limp points over a faded parti-coloured tunic in ochre and moss green, small tarnished bells at the hem, a round neck slit laced with a cord, mismatched hose and worn leather turnshoes`
```
[S] a European court fool of forty five, sharp asymmetrical face, one shoulder visibly
higher than the other, thinning red hair, wearing a faded parti coloured tunic in ochre
and moss green with small tarnished bells at the hem and a soft hood with two limp points,
holding a carved marotte stick loosely in one hand, the other hand raised with the index
finger extended in a mocking lecture, mouth stretched in a wide grin while the eyes stay
flat, cold and entirely serious [C-PORTRAIT]
```

#### `C-18` 税吏 · The Tax Collector
**性格**：冷漠、精确、被所有人憎恨
**外貌**：`a European tax official of forty-eight, thin bloodless face, small close-set eyes, a downturned mouth, wearing a clerk's flat cap and plain well-maintained dark brown wool with a round neck closed by a small bronze brooch, a leather scrip purse on the belt, brown hose and neat leather ankle boots`
```
[S] a European tax official of forty eight, thin bloodless face, small close set eyes,
downturned mouth, wearing plain but well maintained dark brown wool with a clerk's flat
cap, a leather scrip purse on the belt, one hand holding a wooden tally stick and the
other making a mark on a wax tablet with a stylus, not looking at the viewer but down at
the tablet, expression of complete bureaucratic indifference [C-PORTRAIT]
```

#### `C-19` 王后侍女 · The Lady-in-Waiting
**性格**：谨慎、观察一切、消息的枢纽
**外貌**：`a European noblewoman of twenty-six, delicate features, alert dark eyes, hair coiled in netted cauls either side of the head under a light linen veil, wearing a modest but fine moss green wool gown with tight laced sleeves and a round neckline edged with narrow braid, a slim girdle, long skirts, cream hose and soft leather turnshoes`
```
[S] a European noblewoman of twenty six, delicate features, alert dark eyes, hair coiled
in netted cauls either side of the head under a light veil, wearing a modest but fine
moss green gown with tight sleeves, standing half turned as if she has just stopped
walking, one hand holding a small psalter closed against her body and the other lifting
the veil's edge slightly, glancing sidelong at the viewer with a carefully composed
expression that is one degree too watchful [C-PORTRAIT]
```

#### `C-20` 匠师建筑师 · The Master Builder
**性格**：固执、专业、只服从结构
**外貌**：`a European master mason of fifty-two, weathered square face, grey stubble, broad scarred hands with cracked nails, wearing an undyed linen coif tied under the chin and a sturdy brown wool tunic with rolled sleeves and a keyhole neck slit laced at the throat, a wide leather belt, brown hose and heavy leather ankle boots`
```
[S] a European master mason of fifty two, weathered square face, grey stubble, broad
scarred hands with cracked nails, wearing a practical undyed linen coif tied under the
chin and a sturdy brown wool tunic with rolled sleeves, holding a pair of iron dividers
open in one hand and a rolled vellum plan tucked under the opposite arm, looking at the
viewer with blunt appraising directness, one eyebrow slightly raised, unimpressed
[C-PORTRAIT]
```

#### `C-21` 宫廷大臣的女儿 · The Ambitious Daughter
**性格**：野心勃勃、二十岁、比父亲更懂时局
**外貌**：`a European young noblewoman of twenty, sharp clever face, amber eyes, auburn hair in two netted braids under a fine linen veil, wearing an elegantly cut slate blue gown with a wide round neckline and tight laced sleeves, a silver girdle, long skirts, pale hose and soft leather turnshoes, a small pendant at her throat`
```
[S] a European young noblewoman of twenty, sharp clever face, quick amber eyes, auburn
hair in two netted braids under a fine linen veil, wearing an elegantly cut slate blue
gown slightly above her station, one hand resting on a closed book of hours and the other
lightly touching the pendant at her throat, head tilted with a small private smile,
looking directly and confidently into the viewer's eyes without deference [C-PORTRAIT]
```

### 2.3 军事

#### `C-22` 老元帅 · The Old Marshal
**性格**：沉稳、经验、不再热血
**外貌**：`a European marshal of sixty-two, close-cropped white hair, heavy jaw, a network of old scars on the cheek and the bridge of the nose, steady grey eyes, wearing a mail hauberk and coif with a plain undecorated linen surcoat slit at the round neck, a simple sword belt with a sheathed longsword, mail chausses and leather riding boots`
```
[S] a European marshal of sixty two, close cropped white hair, heavy jaw, a network of
old scars on the cheek and the bridge of the nose, calm steady grey eyes, wearing a mail
hauberk with a plain undecorated surcoat and a simple sword belt, both hands resting one
over the other on the quillons of a sword grounded point down before him, absolutely
level frontal stance, expression composed and tired, the face of a man who has already
counted the dead [C-PORTRAIT]
```

#### `C-23` 少壮骑士 · The Young Banneret
**性格**：意气风发、荣誉至上、必将被现实教育
**外貌**：`a European knight of twenty-four, bright open face, wide blue eyes, fair hair damp at the temples from a helmet, wearing a mail hauberk with the coif pushed back to the shoulders over a fresh oxblood and gold heraldic surcoat with a neck slit laced at the throat, a gilded sword belt, mail chausses and gilt-spurred leather riding boots`
```
[S] a European knight of twenty four, bright open face flushed with excitement, blue
eyes wide, fair hair damp at the temples from a helmet, wearing a mail hauberk and coif
pushed back to the shoulders over a fresh oxblood and gold heraldic surcoat, one gauntleted
fist raised holding a small pennon on a short staff, the other hand on his hip, chest out
and chin up in an eager forward lean, grinning with unguarded enthusiasm [C-PORTRAIT]
```

#### `C-24` 老军士长 · The Grizzled Sergeant
**性格**：粗野、务实、真正带兵的人
**外貌**：`a European infantry sergeant of forty-five, broken nose, an upper tooth missing, heavy stubble, sun-darkened skin, wearing an iron kettle hat pushed back on the head, a padded linen gambeson with a mail collar over its laced round neck, a broad leather belt, dark hose and scuffed leather ankle boots`
```
[S] a European infantry sergeant of forty five, broken nose, missing an upper tooth,
heavy stubble, sun darkened skin, wearing a padded gambeson with a mail collar and an
iron kettle hat pushed back on the head, a bearded axe resting on one shoulder held by
the haft, the other hand jabbing a thick finger toward the viewer, mouth open bawling an
order, eyes hard and completely unimpressed [C-PORTRAIT]
```

#### `C-25` 长弓手 · The Longbowman
**性格**：沉默、耐心、致命
**外貌**：`a spare European archer of thirty, weathered narrow face, a sparse beard, an overdeveloped left shoulder and back from a lifetime at the bow, wearing a simple hood over an undyed linen shirt with rolled sleeves and a laced keyhole neck opening, a leather bracer on the left forearm, a narrow belt, brown hose and plain leather turnshoes`
```
[S] a lean European archer of thirty, weathered narrow face, sparse beard, an
overdeveloped left shoulder and back from a lifetime at the bow, wearing an undyed linen
shirt with rolled sleeves, a simple hood and a leather bracer on the left forearm,
drawing a great yew warbow to the ear with three fingers, the string distorting the cheek,
one eye squinted shut and the other locked on a distant target off frame, jaw clenched,
holding absolutely still [C-PORTRAIT]
```

#### `C-26` 弩手 · The Crossbowman
**性格**：技术工种、冷静、按流程做事
**外貌**：`a stocky European crossbowman of thirty-four, square unremarkable face, a short dark beard, wearing a mail collar over a quilted linen gambeson laced at the round neck, a large pavise shield slung on his back, a heavy belt with a spanning hook, dark hose and stout leather ankle boots`
```
[S] a stocky European crossbowman of thirty four, square unremarkable face, short dark
beard, wearing a mail collar over a quilted gambeson with a large pavise shield slung on
his back, bent forward with one foot in the stirrup of a crossbow spanning it with a belt
hook, both hands and the whole back straining at the cord, teeth gritted, eyes down on
the mechanism, a workmanlike expression of pure mechanical focus [C-PORTRAIT]
```

#### `C-27` 雇佣兵队长 · The Mercenary Captain
**性格**：贪婪、可靠到合同结束为止
**外貌**：`a European mercenary captain of thirty-eight, hard handsome face, dark hair tied back, a gold ring in one ear, wearing a jumble of fine mismatched equipment, an Italian mail shirt with one odd pauldron under a scavenged heraldic surcoat with the arms defaced and its neck slit laced askew, a sword belt, dark hose and worn riding boots`
```
[S] a European mercenary captain of thirty eight, hard handsome face, a gold ring in one
ear, dark hair tied back, a jumble of mismatched high quality equipment taken from
different dead men, a fine Italian mail shirt with a mismatched pauldron and a scavenged
heraldic surcoat with the arms deliberately defaced, one hand held out palm up rubbing
the fingertips together in the universal gesture for payment, the other resting on a
sword hilt, one eyebrow raised, a thin amused smile [C-PORTRAIT]
```

#### `C-28` 扈从少年 · The Squire
**性格**：崇拜、笨拙、还没杀过人
**外貌**：`a European squire of fifteen, round unfinished face, freckles across the nose, ears too large, unruly straw-coloured hair, cheeks smudged, wearing a plain oversized wool tunic belted twice to make it fit, its keyhole neck slit gaping at the throat, brown hose sagging at the knee and scuffed leather turnshoes, no jewellery`
```
[S] a European squire of fifteen, round unfinished face, freckles across the nose, ears
too large, unruly straw coloured hair, wearing a plain oversized wool tunic belted twice
to make it fit, kneeling and polishing a mail sleeve draped across his lap with a rag and
sand, glancing up at the viewer mid task with startled wide eyes and an open mouth, cheeks
smudged, an eager anxious to please expression [C-PORTRAIT]
```

#### `C-29` 攻城工程师 · The Siege Engineer
**性格**：数学脑、对人命不感兴趣
**外貌**：`a European siege engineer of forty, gaunt narrow face, wild greying hair escaping a linen coif, burn scars on the backs of both hands, wearing a filthy leather apron over an undyed wool tunic with a laced round neck, a belt of small tools at the waist, dark hose and heavy leather ankle boots`
```
[S] a European siege engineer of forty, gaunt intense face, wild greying hair escaping a
linen coif, burn scars on the backs of both hands, wearing a filthy leather apron over
undyed wool, holding up a small wooden scale model of a trebuchet counterweight in one
hand and pointing at its pivot with the other, staring at the model rather than the
viewer, eyebrows raised in the delighted absorbed expression of a man solving a problem
[C-PORTRAIT]
```

#### `C-30` 守城的女领主 · The Lady Holding the Walls
**性格**：临危受命、寸步不让（历史有据）
**外貌**：`a European noblewoman of thirty-five, strong-boned face streaked with soot, hair bound up tightly under a plain linen kerchief rather than a courtly veil, wearing a man's mail collar over the shoulders of a practical dark wool gown with a high laced neckline, the skirts hitched and belted up at the hip over dark hose and leather ankle boots`
```
[S] a European noblewoman of thirty five directing a castle's defence, strong boned
determined face streaked with soot, hair bound up tightly under a plain linen kerchief
rather than a courtly veil, wearing a practical dark gown with the skirts hitched and
belted up and a man's mail collar over the shoulders, one arm flung out pointing off
frame with the whole body committed to the gesture, the other hand fisted, shouting, eyes
blazing with absolute refusal [C-PORTRAIT]
```

#### `C-31` 残废老兵 · The Maimed Veteran
**性格**：被遗忘、酗酒、还在打上一场仗
**外貌**：`a European veteran of fifty, prematurely aged, deeply hollowed cheeks, a milky scar across the forehead, an empty left sleeve pinned up at the shoulder, wearing the rotted remains of a military gambeson under a patched beggar's cloak with a hood, the neck opening tied with a scrap of cord, frayed hose and broken leather turnshoes`
```
[S] a European veteran of fifty, prematurely aged, deeply hollowed cheeks, an empty left
sleeve pinned up at the shoulder, a milky scar across the forehead, wearing the rotted
remains of a military gambeson under a beggar's patched cloak, his single hand gripping a
crude crutch under the armpit, staring past the viewer at nothing with a flat thousand
yard gaze, mouth slightly open, entirely still [C-PORTRAIT]
```

#### `C-32` 骑兵队长 · The Cavalry Captain
**性格**：华丽、冲动、爱马胜过爱人
**外貌**：`a European cavalry captain of twenty-nine, sun-browned aquiline face, a well-kept moustache, long dark hair, wearing a mail hauberk under a well-fitted verdigris surcoat with a laced round neck, a fine sword belt, mail chausses, gilt spurs and tall leather riding boots`
```
[S] a European cavalry captain of twenty nine, sun browned aquiline face, a well kept
moustache, long dark hair, wearing a mail hauberk under a well fitted verdigris surcoat
with gilt spurs and a fine sword belt, one hand holding a coiled riding whip and a set of
reins, the other adjusting the strap of a great helm tucked under the arm, glancing back
over the shoulder at the viewer with a reckless confident grin, body already turning away
[C-PORTRAIT]
```

### 2.4 教会

#### `C-33` 主教 · The Bishop
**性格**：世俗、富有、政治动物
**外貌**：`a well-fed European bishop of fifty-five, smooth heavy-jowled face, small shrewd eyes, soft pink hands, wearing a tall white mitre and a richly embroidered silk cope clasped at the breast with a jewelled morse over a white linen alb with an embroidered round collar, a knotted cincture, red silk slippers, an enormous amethyst ring`
```
[S] a well fed European bishop of fifty five, smooth heavy jowled face, small shrewd
eyes, soft pink hands, wearing a rich embroidered cope over a white alb with a tall
mitre and holding a gilded crozier, an enormous amethyst ring on the blessing hand which
is raised in a perfunctory two fingered benediction, the other hand resting comfortably
on his own stomach, expression benign, complacent and entirely worldly [C-PORTRAIT]
```

#### `C-34` 苦修隐士 · The Ascetic Hermit
**性格**：狂热、真诚、危险
**外貌**：`an emaciated European hermit of sixty, skeletal face with every bone visible, a wild matted white beard to the chest, fever-bright eyes, sun-blackened skin, wearing only a rope-belted undyed linen robe, threadbare and ragged at the hem, its slit neck open at the collarbone, a knotted cord scourge at the waist, and bare dirty feet`
```
[S] an emaciated European hermit of sixty, skeletal face with every bone visible, a wild
matted white beard to the chest, burning fever bright eyes, sun blackened skin, wearing
only a rope belted sackcloth robe with bare feet and a knotted cord scourge at the waist,
one bony arm raised straight up with the index finger pointing at heaven, the other hand
clutching a rough wooden cross to his breast, mouth open mid prophecy, entirely
transported [C-PORTRAIT]
```

#### `C-35` 修道院长 · The Abbot
**性格**：务实、经营者、比多数领主更懂账
**外貌**：`a European Benedictine abbot of forty-eight, broad even face, clean-shaven with a neat tonsure, mild brown eyes, wearing a plain black wool habit with a hood lying flat over the shoulders and a round neck opening, a leather cincture at the waist, long skirts over black hose and plain leather turnshoes, a pectoral cross on a cord`
```
[S] a European Benedictine abbot of forty eight, calm broad face, clean shaven with a
neat tonsure, mild but shrewd brown eyes, wearing a plain black wool habit with a
pectoral cross and a simple staff, one hand holding a closed account roll against his
side and the other tucked into the opposite sleeve, standing squarely and comfortably,
faint pragmatic smile, the unhurried expression of a competent administrator [C-PORTRAIT]
```

#### `C-36` 女修道院长 · The Abbess
**性格**：严厉、博学、比主教更有原则
**外貌**：`a European abbess of fifty-seven, austere finely boned face, pale eyes, completely veiled in black over a white linen wimple drawn close around the face, wearing an undyed wool habit with a high round neck under a black scapular, a knotted cincture, long skirts over plain leather turnshoes, a plain silver ring of office`
```
[S] a European abbess of fifty seven, austere finely boned face, pale unwavering eyes,
completely veiled in black over a white wimple that frames the face tightly, wearing an
undyed habit with a plain silver ring of office, both hands resting on a closed illuminated
manuscript held at her waist, chin level, meeting the viewer's gaze with unblinking moral
authority and no warmth whatsoever [C-PORTRAIT]
```

#### `C-37` 托钵修士 · The Mendicant Friar
**性格**：亲民、走遍天下、真信
**外貌**：`a European friar of thirty-three, open weathered face, laugh lines around warm brown eyes, a rough tonsure grown out, dusty from the road, wearing a patched grey-brown wool habit with a pointed hood and a round neck opening, a rope cincture with a battered wooden bowl hanging from it, and bare dirty feet`
```
[S] a European friar of thirty three, open weathered kind face, dusty from the road,
laugh lines around warm brown eyes, a rough tonsure grown out, wearing a patched grey
brown habit with a rope cincture and bare dirty feet, a battered wooden bowl hanging from
the belt, both arms spread wide and low in an inclusive welcoming gesture mid sermon,
head tilted back slightly, mouth open in a broad genuine laugh [C-PORTRAIT]
```

#### `C-38` 异端审判官 · The Inquisitor
**性格**：冷静、有条理、毫无恶意——这才可怕
**外貌**：`a European Dominican inquisitor of forty-two, still symmetrical face, pale grey eyes, thin colourless lips, a precise tonsure, wearing a spotless black cappa with a hood over a white wool habit with a round neck opening, a leather cincture, the long skirts falling to black leather turnshoes, no ornament but a small plain cross`
```
[S] a European Dominican inquisitor of forty two, still symmetrical face, absolutely calm
pale grey eyes, thin colourless lips, a precise tonsure, wearing a spotless black cappa
over a white habit, one hand holding a small closed notebook and the other resting flat
on the table before him, sitting perfectly upright, head slightly tilted in polite
attentive listening, a faint courteous expression of mild patient interest, no anger at
all [C-PORTRAIT]
```

#### `C-39` 抄经僧 · The Illuminator
**性格**：眼睛快瞎了、活在颜料里
**外貌**：`an elderly European monastic illuminator of seventy, tiny stooped body, a milky cataract clouding one eye and the other squinted almost shut, a deeply wrinkled face, fingertips stained ultramarine and vermilion, a worn tonsure, wearing an undyed wool habit with a round neck and an ink-spotted scapular, a cord belt, plain leather turnshoes`
```
[S] an elderly European monastic illuminator of seventy, tiny stooped frame, milky
cataract clouding one eye, the other squinted almost shut, deeply wrinkled face, stained
fingertips in ultramarine and vermilion, wearing an undyed habit with an ink spotted
scapular, holding a fine squirrel hair brush a hand's width from his own eye while the
other hand steadies a small gold leafed initial on a vellum leaf, mouth pursed in intense
concentration [C-PORTRAIT]
```

#### `C-40` 随军教士 · The Crusade Preacher
**性格**：煽动、雄辩、送别人去死
**外貌**：`a European crusade preacher of forty-five, gaunt magnetic face, deep-set fanatical eyes, a shock of dark hair, wearing a plain undyed wool habit with a large red cloth cross sewn onto the breast, a wide keyhole neck slit at the throat, a rope cincture, the dusty skirts over plain leather turnshoes`
```
[S] a European crusade preacher of forty five, gaunt magnetic face, deep set fanatical
eyes, a shock of dark hair, wearing a coarse habit with a large red cloth cross sewn onto
the breast, both hands raised above the head gripping a plain wooden cross aloft, head
thrown back, mouth wide open in a full throated shout, cords standing out on the neck,
entire body straining upward [C-PORTRAIT]
```

### 2.5 平民与市井

#### `C-41` 铁匠 · The Blacksmith
**性格**：沉默、力量、村里真正被需要的人
**外貌**：`a European village blacksmith of forty, enormous corded forearms, soot-blackened skin, a singed beard, thick burn scars on the hands, wearing a heavy leather apron over a bare chest with its neck strap crossing one shoulder, rough linen braies at the hip, and plain leather ankle boots`
```
[S] a European village blacksmith of forty, enormous corded forearms, soot blackened
skin, sweat running through the grime, a singed beard, thick burn scars on the hands,
wearing a heavy leather apron over a bare chest and rough braies, gripping a hammer in
one fist and holding tongs with a glowing billet in the other, half turned toward the
viewer with a neutral incurious glance, unbothered [C-PORTRAIT]
```

#### `C-42` 行会长 · The Guild Master
**性格**：暴富、讲究排场、政治上很危险
**外貌**：`a prosperous European guild master of fifty-two, heavy well-fed face, a neatly forked grey beard, wearing an expensive fur-trimmed burgundy wool gown far finer than his birth entitles, its high collar closed at the throat, a broad tooled belt, dark hose and fine leather ankle boots, rings on four fingers and a guild chain of office over the shoulders`
```
[S] a prosperous European guild master of fifty two, heavy well fed face, neatly forked
grey beard, rings on four fingers, wearing an expensive fur trimmed burgundy gown far
finer than his birth entitles and a guild chain of office over it, one thumb hooked into
his belt and the other hand holding a small locked strongbox against his hip, chin
tucked, looking down his nose at the viewer with proprietary self satisfaction
[C-PORTRAIT]
```

#### `C-43` 客栈老板娘 · The Innkeeper
**性格**：泼辣、见多识广、知道所有八卦
**外貌**：`a European alewife of forty-four, broad ruddy face, strong bare forearms, greying brown hair escaping a linen kerchief, wearing a practical moss green kirtle with the sleeves pushed up and a round neck laced across the breast, a stained linen apron over the long skirts, wool hose and stout leather turnshoes`
```
[S] a European alewife of forty four, broad ruddy face, strong bare forearms, greying
brown hair escaping a linen kerchief, wearing a practical moss green kirtle with the
sleeves pushed up and a stained apron, one fist planted firmly on her hip and the other
hand holding a heavy ale jug by the handle, head cocked to one side, one eyebrow raised,
mouth twisted in a sceptical amused smirk, sizing the viewer up [C-PORTRAIT]
```

#### `C-44` 老农 · The Old Ploughman
**性格**：沉默、耐劳、见过三次饥荒
**外貌**：`a European peasant farmer of fifty-eight who looks seventy, deeply seamed sun-blackened face, white stubble, a permanently bent spine, enormous knotted arthritic hands, wearing a shapeless undyed wool tunic with a frayed hem and a plain slit neck tied with cord, a rope belt, bare legs wrapped in linen strips, and crude leather turnshoes`
```
[S] a European peasant farmer of fifty eight who looks seventy, deeply seamed sun
blackened face, white stubble, permanently bent spine, enormous knotted arthritic hands,
wearing a shapeless undyed wool tunic with the hem frayed, bare legs wrapped in cloth,
leaning both hands and his whole weight on the handles of a wooden plough, looking up
from under his brows with patient exhausted resignation [C-PORTRAIT]
```

#### `C-45` 磨坊主 · The Miller
**性格**：狡黠、缺斤短两、人人都恨他
**外貌**：`a European miller of forty-one, round dusty face, small darting eyes, everything from hair to eyebrows to clothing coated in a fine white film of flour, wearing a floury soft cap and a light-coloured wool tunic with a round neck slit tied at the throat, a leather belt, pale hose and dusty leather turnshoes`
```
[S] a European miller of forty one, round dusty face, everything from hair to eyebrows to
clothing coated in a fine white film of flour, small darting eyes, wearing a light coloured
wool tunic and a floury cap, one hand holding the neck of a grain sack and the other
resting on the beam of a balance scale with one finger pressing very slightly on the pan,
grinning ingratiatingly, eyes sliding away from the viewer [C-PORTRAIT]
```

#### `C-46` 草药婆与接生婆 · The Herbwife
**性格**：智慧、被需要也被恐惧
**外貌**：`a European village midwife of sixty-three, sharp knowing face, one clouded eye, deep lines, silver hair under a plain dark kerchief, wearing a worn undyed kirtle with a round neckline laced across the breast, a wide belt hung with small linen pouches, long skirts over dark hose and old leather turnshoes`
```
[S] a European village midwife of sixty three, sharp knowing face, one clouded eye, deep
lines, silver hair under a plain dark kerchief, wearing a worn undyed kirtle with a wide
belt hung with linen pouches, holding a bound bundle of dried herbs up to her nose with
one hand while the other hand's fingers rub a crushed leaf, eyes half closed in
assessment, mouth pursed, quietly formidable [C-PORTRAIT]
```

#### `C-47` 乞丐 · The Beggar
**性格**：绝望、隐形、社会的底
**外貌**：`a European beggar of indeterminate age between thirty and sixty, filthy matted hair and beard, one leg twisted and useless, sores visible on the shin, wearing layered rags tied with cord over a torn tunic with a gaping slit neck, a scrap of sacking as a hood, and both feet bound in rag strips`
```
[S] a European beggar of indeterminate age between thirty and sixty, filthy matted hair
and beard, one leg twisted and useless, sores visible on the shin, wearing layered rags
tied with cord and a scrap of sacking as a hood, kneeling and holding out a chipped wooden
bowl with both trembling hands, head bowed so the face is seen from above at an angle,
looking up with hopeless practised supplication [C-PORTRAIT]
```

#### `C-48` 小偷 · The Cutpurse
**性格**：敏捷、机会主义、随时准备跑
**外貌**：`a wiry European thief of twenty-three, thin quick face, sharp cheekbones, dark eyes, a knife scar through one eyebrow, wearing close-fitting dark nondescript clothing, a hood half up over a plain round-necked tunic laced at the throat, a narrow belt with a small sheathed blade, dark hose and soft leather shoes`
```
[S] a wiry European thief of twenty three, thin quick face, sharp cheekbones, dark eyes
already looking at the exit, a knife scar through one eyebrow, wearing close fitting dark
nondescript clothing with soft shoes and a hood half up, body coiled in a low crouch with
the weight on the balls of the feet, one hand palming a small blade close to the body, the
other reaching out sideways, glancing back over the shoulder, mouth in a tight nervous
grin [C-PORTRAIT]
```

#### `C-49` 游吟诗人 · The Minstrel
**性格**：表演型人格、消息贩子、不可信
**外貌**：`a European minstrel of twenty-seven, mobile youthful face, long dark curls, a theatrical arched eyebrow, wearing a feathered cap at a rakish angle over a jaunty parti-coloured tunic in ochre and verdigris with a laced round neck, a slim belt, mismatched hose and pointed leather ankle boots`
```
[S] a European minstrel of twenty seven, animated expressive face, long dark curls, a
theatrical arched eyebrow, wearing a jaunty parti coloured tunic in ochre and verdigris
with a feathered cap at a rakish angle, mid performance with a lute held high across the
body, one hand fretting the neck and the other caught in a downward strum, head thrown
back, mouth wide open singing, one leg forward, entire body in motion [C-PORTRAIT]
```

#### `C-50` 伦巴第银行家 · The Lombard Banker
**性格**：算计、跨国、比国王更懂钱
**外貌**：`a northern Italian banker of forty-six in medieval Europe, olive complexion, a neat short dark beard, heavy-lidded eyes, wearing a plain flat cap and a sober but extremely fine dark red wool gown with a fur collar clasped at the throat, a narrow belt with a purse, dark hose and fine leather turnshoes`
```
[S] a northern Italian banker of forty six in medieval Europe, olive complexion, neat
short dark beard, heavy lidded patient eyes, wearing a sober but extremely fine dark red
gown with a fur collar and a plain flat cap, seated behind a cloth covered counting board
with coins arranged in columns, one hand moving a counter across the board and the other
holding a bound ledger closed with a finger inside marking the page, looking up with a
polite immovable expression [C-PORTRAIT]
```

### 2.6 异邦与边缘

#### `C-51` 诺斯首领 · The Norse Jarl
**性格**：豪迈、暴力、重誓言
**外貌**：`a Scandinavian jarl of forty-two, weather-beaten face, a thick red-blond beard braided into two forks, hair shaved at the sides and long on top, wearing a fur mantle over a mail shirt and a blue wool tunic whose round neck is pinned by a penannular brooch, a wide belt, silver arm rings, dark trousers and leather ankle boots`
```
[S] a Scandinavian jarl of forty two, broad weather beaten face, pale blue eyes, a thick
red blond beard braided into two forks with small silver rings, hair shaved at the sides
and long on top, wearing a heavy fur mantle over a mail shirt with a large penannular
brooch and thick arm rings, both hands resting on the head of a long bearded axe grounded
before him, feet planted wide, head tilted back, roaring with laughter [C-PORTRAIT]
```

#### `C-52` 拜占庭将军 · The Byzantine Strategos
**性格**：文明、傲慢、视西欧人为蛮族
**外貌**：`a Byzantine general of fifty, olive-skinned face, an oiled square-cut black and grey beard, dark eyes, wearing a lamellar klibanion over a purple and gold silk tunic with a high embroidered collar, a jewelled pteruges skirt, a cloak fastened at the right shoulder by a gold fibula, a sword belt with a sheathed spathion and tall red leather boots`
```
[S] a Byzantine general of fifty, refined olive skinned face, an oiled square cut black
and grey beard, dark intelligent eyes, wearing a lamellar klibanion over a rich purple
and gold silk tunic with a jewelled pteruges skirt and a cloak fastened at the shoulder
with a gold fibula, one hand holding a rolled dispatch and the other resting on the hilt
of a spathion, standing in composed frontal stillness, expression of cultivated
condescension [C-PORTRAIT]
```

#### `C-53` 安达卢西亚学者 · The Andalusi Scholar
**性格**：沉静、渊博、被三方争抢
**外貌**：`an Andalusi scholar of fifty-five, thoughtful ascetic face, a closely trimmed grey beard, dark eyes, wearing an elegantly wound cream turban and a fine sober robe of cream linen and indigo silk whose high round neck is closed at the throat with a small cloth knot, a narrow sash at the waist, and soft leather slippers`
```
[S] an Andalusi scholar of fifty five, thoughtful ascetic face, closely trimmed grey
beard, calm dark eyes, wearing a fine but sober cream and indigo robe with an elegantly
wound turban, holding a brass astrolabe up at chest height with one hand while the other
turns the rete with a fingertip, head bent toward the instrument, absorbed, a faint smile
of intellectual pleasure, treated with full scholarly dignity [C-PORTRAIT]
```

#### `C-54` 草原弓骑 · The Steppe Horse-Archer
**性格**：风霜、寡言、来去如风
**外貌**：`a steppe nomad horse archer of thirty, broad high-cheekboned wind-burned face, a thin drooping moustache, narrow dark eyes, hair in a long braid under a fur-trimmed pointed cap, wearing a padded silk deel coat over lamellar, crossed and fastened high at the collar, a wide sash, a gorytos quiver at the hip, loose trousers and soft leather riding boots`
```
[S] a steppe nomad horse archer of thirty, broad high cheekboned wind burned face, thin
drooping moustache, narrow watchful dark eyes, hair in a long braid under a fur trimmed
pointed cap, wearing a padded silk over lamellar deel coat with a wide sash and a
gorytos quiver at the hip, holding a short recurve composite bow across the body with an
arrow nocked but undrawn, scanning the horizon off frame, expression completely flat and
alert [C-PORTRAIT]
```

#### `C-55` 黎凡特香料商 · The Levantine Spice Merchant
**性格**：世故、多语、和所有人做生意
**外貌**：`a Levantine merchant of forty-eight, warm brown skin, a full well-groomed dark beard going grey at the chin, crow's feet, wearing a wrapped headcloth and layered robes of fine linen and striped silk with a round neck opening slit at the throat, a wide sash at the waist, and soft leather slippers`
```
[S] a Levantine merchant of forty eight, warm brown skin, a full well groomed dark beard
going grey at the chin, crow's feet from smiling, wearing layered fine linen and striped
silk robes with a wrapped headcloth and a wide sash, holding a small open brass scale in
one hand with a pinch of saffron threads offered forward on the open palm of the other,
leaning in confidentially, eyebrows raised, a broad genuinely warm salesman's smile
[C-PORTRAIT]
```

---

## 2.6 本作角色 `K-`

> `C-` 是泛型人物，`K-` 是游戏里有名有姓的人，一人一条。年龄、性格、身份取自 `data/council/roles.csv`（顾问的在 `founding_council.csv`），不是编的；面部细节是为区分人物而设定的。
>
> **每条都有 `**外貌**` 行**，没有它脚本会退回用带道具的主 prompt。`K-` 用风格核 `STYLE_CORE_commanders_fp2.txt` 和 `[C-FIGURE]` 出全身，见出图流程的 "People"。
>
> **角色 id** 那一行是游戏里的 id。`assets/imagegen/cast_art.csv` 把它对应到 `K-` 编号，装成 `assets/2D/portraits/cast/<id>.png` 和 `full/<id>.png`。
>
> **不出现任何王国名**（`CLAUDE.md`，设计不变量 5）：外邦人物只写"来自西部丘陵""来自东方宫廷"这类说法。

#### `K-01` 国王阿尔德里克 · King Aldric Valorin

**角色 id**：`you`

**外貌**：`a European king of forty, strong-jawed and clean-browed, short dark hair greying at the temples under a plain open gold circlet, a close-trimmed dark beard, wearing a deep blue wool mantle lined with miniver over a long embroidered tunic closed at the throat by a gold brooch, a gilded belt, dark hose and black leather turnshoes`

```
[S], a European king of forty in his prime, strong-jawed, short dark hair greying at the temples under a plain gold circlet, a close-trimmed beard, wearing a deep blue mantle over an embroidered tunic, one hand resting on the arm of a wooden throne, steady and unhurried, meeting the viewer's eye, [C-PORTRAIT]
```

#### `K-02` 大法官奥德温·里夫 · Chancellor Aldwin Reeve

**角色 id**：`char_chancellor`

**外貌**：`a European man of fifty-eight, narrow-faced and dry, thinning grey hair cut level at the ears, deep lines from nose to mouth, wearing a long dark green gown of fine wool with wide sleeves and a fur-trimmed collar over a black undertunic, a soft flat cap, and a plain leather belt`

```
[S], a European chancellor of fifty-eight, narrow-faced, thinning grey hair, wearing a long fur-collared green gown and a soft flat cap, hands folded one over the other at his waist, chin slightly lowered, watching with an appraising half-smile, [C-PORTRAIT]
```

#### `K-03` 元帅布兰特 · Ser Brandt of Harrow

**角色 id**：`char_marshal`

**外貌**：`a European knight of forty-five, heavy-browed and weather-beaten, short iron-grey hair and a cropped beard, an old white scar through one eyebrow, wearing a padded arming coat of oxblood wool over a mail hauberk, a broad belt with a sword hanger, mail chausses and leather boots`

```
[S], a European marshal of forty-five, weather-beaten, iron-grey cropped hair and beard, a scar through one eyebrow, in a padded oxblood arming coat over mail, one fist on his belt, shoulders squared, jaw set hard, [C-PORTRAIT]
```

#### `K-04` 内府总管米蕾拉 · Mirella of the Weighhouse

**角色 id**：`char_steward`

**外貌**：`a European woman of forty-one, square-faced and plain, brown hair drawn back entirely under a white linen coif and wimple, level brows, wearing a practical slate-grey wool gown with tight buttoned sleeves and a broad woven girdle hung with a ring of keys, dark hose and flat leather shoes`

```
[S], a European stewardess of forty-one, square-faced, hair under a white linen coif, in a slate-grey gown with a girdle of keys, arms folded, looking straight out with a flat unimpressed expression, [C-PORTRAIT]
```

#### `K-05` 密探首领奎尔 · Quill

**角色 id**：`char_spymaster`

**外貌**：`a wiry European of thirty-seven, sharp-featured and sallow, lank black hair to the jaw, restless dark eyes set close, wearing an unremarkable brown hooded cloak over a close-fitting grey doublet with no badge or ornament of any kind, dark hose and soft quiet shoes`

```
[S], a wiry European spymaster of thirty-seven, sharp-featured, lank black hair, in a plain brown hooded cloak, half turned away with the hood pushed back, glancing sideways at the viewer without moving his head, [C-PORTRAIT]
```

#### `K-06` 随军教士奥多神父 · Father Odo

**角色 id**：`char_chaplain`

**外貌**：`a European priest of sixty-three, round-faced and softened by age, a fringe of white hair around a shaved tonsure, heavy pouched eyes, wearing a plain undyed woollen habit belted with a knotted cord, a wooden cross on a leather thong, and worn sandals`

```
[S], a European priest of sixty-three, round-faced, white fringe around a tonsure, in a plain belted woollen habit with a wooden cross, both hands closed around the cross at his chest, eyes lowered, calm and tired, [C-PORTRAIT]
```

#### `K-07` 王后维多利亚 · Queen Victoria

**角色 id**：`char_queen`

**外貌**：`a European queen of thirty-six, oval-faced with a high plucked forehead, dark steady eyes, hair entirely concealed under a white linen wimple and barbette with a narrow gold fillet, wearing a close-fitted deep red gown with tight buttoned sleeves, a woven girdle, long skirts and black leather turnshoes`

```
[S], a European queen of thirty-six, composed, hair under a white wimble and gold fillet, in a close-fitted deep red gown, standing very still with her hands lightly clasped, a faint knowing half-smile that does not reach her eyes, [C-PORTRAIT]
```

#### `K-08` 公主诺拉 · Princess Nora O-kala

**角色 id**：`char_princess`

**外貌**：`a young white European woman of nineteen with fair skin lightly tanned by riding, strong straight brows and close-cropped black curls uncovered, an athletic build, wearing a short riding cotehardie of dark green wool cut for movement over hose and calf boots, a narrow belt, and no jewellery but a small gold ring`

```
[S], a young white European woman of nineteen with fair sun-touched skin and cropped black curls, athletic, in a short green riding cotehardie and boots, weight on one leg with her chin up, restless and openly impatient, [C-PORTRAIT]
```

#### `K-09` 托马斯公爵 · Duke Tomas Valorin

**角色 id**：`char_duke_tomas`

**外貌**：`a European nobleman of forty-four, handsome and sharp-boned, dark hair worn to the collar and swept back, a thin moustache, wearing a fashionable parti-coloured cotehardie in black and gold with dagged sleeves, a jewelled belt slung low, parti-coloured hose and pointed leather ankle boots`

```
[S], a European duke of forty-four, handsome and sharp-boned, dark swept-back hair, in a black-and-gold parti-coloured cotehardie with a jewelled belt, leaning back at ease with one eyebrow raised, entirely pleased with himself, [C-PORTRAIT]
```

#### `K-10` 伊索尔德夫人 · Lady Ysolde Valorin

**角色 id**：`char_lady_ysolde`

**外貌**：`a European woman of twenty-seven, pretty and soft-featured, fair hair dressed in two coiled braids over the ears under a fine gold net, wearing a pale rose gown of light wool with long trailing sleeves, a jewelled girdle high at the waist, and soft embroidered shoes`

```
[S], a European lady of twenty-seven, pretty and soft-featured, fair hair in coiled braids under a gold net, in a pale rose gown with trailing sleeves, one hand at her throat, smiling for an audience that is not the viewer, [C-PORTRAIT]
```

#### `K-11` 海尔上尉 · Captain Hale Fenwick

**角色 id**：`char_captain_hale`

**外貌**：`a European soldier of fifty-two, broad and thickset, close-cropped grey hair, a broken nose and a jaw of stubble, wearing a plain leather brigandine over a russet tunic, a soldier's wide belt, sturdy hose and heavy marching boots`

```
[S], a European captain of fifty-two, broad and thickset, cropped grey hair and a broken nose, in a plain leather brigandine, standing squarely at rest with his hands behind his back, patient and entirely unimpressed, [C-PORTRAIT]
```

#### `K-12` 科琳娜夫人 · Lady Corina Ashvale

**角色 id**：`char_lady_corina`

**外貌**：`a European noblewoman of forty-three, fine-boned with a long neck, dark hair smoothed back under a crespine of gold net and a sheer veil, hooded watchful eyes, wearing a deep violet gown with a fitted bodice and a fur-lined surcoat, a slender jewelled girdle`

```
[S], a European noblewoman of forty-three, fine-boned, dark hair under a gold crespine and veil, in a deep violet gown and fur-lined surcoat, standing three-quarters away and looking back over one shoulder, measuring the viewer, [C-PORTRAIT]
```

#### `K-13` 埃德加领主 · Lord Edgar Harrow

**角色 id**：`char_lord_edgar`

**外貌**：`a European lord of forty-nine, square and ruddy, thick sandy hair going grey and a full short beard, wearing a heavy russet houppelande with wide fur-lined sleeves over a dark tunic, a broad worked belt, and stout riding boots`

```
[S], a European lord of forty-nine, square and ruddy, sandy greying hair and a short beard, in a russet fur-lined houppelande, feet planted wide and both thumbs hooked in his belt, blunt and unbothered, [C-PORTRAIT]
```

#### `K-14` 马尔文领主 · Lord Malvern

**角色 id**：`char_lord_malvern`

**外貌**：`a European lord of seventy-one, gaunt and stooped, sparse white hair over a spotted scalp, sunken eyes and hollow cheeks, wearing a long dark brown furred gown far too heavy for the season, a soft cap, and thick lined shoes`

```
[S], a European lord of seventy-one, gaunt and stooped, sparse white hair, in a long furred gown too heavy for the season, one hand closed on the head of a walking stick, upright by effort, lucid and unhurried, [C-PORTRAIT]
```

#### `K-15` 赤足者卡西安 · Cassian the Barefoot

**角色 id**：`char_prophet_cassian`

**外貌**：`a European man of thirty-three, lean and sun-blackened, wild dark hair to the shoulders and an untrimmed beard, burning deep-set eyes, wearing a single coarse undyed woollen robe belted with rope, sleeves pushed back over thin forearms, and bare dirty feet`

```
[S], a European preacher of thirty-three, lean and sun-blackened, wild dark hair and beard, in a rope-belted undyed robe and bare feet, one arm half raised mid-sentence, eyes fixed on something past the viewer, [C-PORTRAIT]
```

#### `K-16` 战酋奥斯里克 · Warchief Osric

**角色 id**：`char_king_osric`

**外貌**：`a European warlord of forty-seven from the western hills, huge and thick-necked, long red-brown hair in plaits and a heavy braided beard, pale scarred skin, wearing a wolfskin mantle over a mail shirt, iron arm rings, rough woollen trews and cross-gartered boots`

```
[S], a European warlord of forty-seven, huge and thick-necked, plaited red-brown hair and a braided beard, in a wolfskin mantle over mail with iron arm rings, filling the frame, chin down and staring flatly out, [C-PORTRAIT]
```

#### `K-17` 使节佩特拉 · Envoy Petra Kolev

**角色 id**：`char_envoy_petra`

**外貌**：`a European woman of thirty-eight from the eastern courts, olive-skinned and neat-featured, black hair coiled and pinned under a small embroidered cap, wearing a high-collared travelling gown of dark teal wool with fitted sleeves, a short fur-lined mantle clasped at the shoulder, and riding boots`

```
[S], a European envoy of thirty-eight, olive-skinned and neat, black coiled hair under an embroidered cap, in a dark teal travelling gown and fur-lined mantle, standing straight with her hands quiet in front of her, pleasant and telling nothing, [C-PORTRAIT]
```

#### `K-18` 王后伊莎博 · Queen Isabeau

**角色 id**：`char_queen_isabeau`

**外貌**：`a European queen of forty-five, handsome and hard-eyed, dark-blonde hair streaked with grey, parted in the middle and gathered over each ear into a rounded net of gold cord edged with small pearls, a small narrow gold crown set with garnets and pearls on the top of her head, an ivory silk veil falling behind her shoulders, wearing a stiff cloth-of-gold gown with a long trailing train and a jewelled collar at the shoulders`

```
[S], a European queen of forty-five, handsome and hard-eyed, dark-blonde hair streaked with grey, parted in the middle and gathered over each ear into a rounded net of gold cord edged with small pearls, a small narrow gold crown set with garnets and pearls on the top of her head, an ivory silk veil falling behind her shoulders, in a stiff cloth-of-gold gown and jewelled collar, drawn to full height with her hands clasped low, looking down at the viewer, [C-PORTRAIT]
```

#### `K-19` 皇帝康斯坦斯 · Emperor Constans

**角色 id**：`char_emperor`

**外貌**：`a European young man of twenty-four, pale and slight with a soft unformed face, fine light hair to the jaw and no beard, wearing an enormous jewelled imperial mantle of purple and gold that overwhelms his shoulders, a heavy closed crown, and embroidered shoes`

```
[S], a European emperor of twenty-four, pale and slight with a soft unformed face, in an enormous jewelled purple mantle and a heavy crown that overwhelm him, sitting very upright, uncertain and trying not to show it, [C-PORTRAIT]
```

#### `K-20` 乐师科尔文 · Master Corvin Lute

**角色 id**：`char_bard_corvin`

**外貌**：`a European man of thirty-one, lively and good-looking, chestnut hair curling to the collar, a neat moustache, wearing a bright particoloured doublet in blue and saffron with slashed sleeves, a soft feathered cap at an angle, tight hose and pointed shoes`

```
[S], a European minstrel of thirty-one, lively and good-looking, curling chestnut hair and a feathered cap at an angle, in a blue-and-saffron particoloured doublet, mid-flourish with one hand open, grinning straight at the viewer, [C-PORTRAIT]
```

#### `K-21` 行会长苔莎 · Guildmaster Tessa Marden

**角色 id**：`char_guildmaster_tessa`

**外貌**：`a European woman of thirty-nine, broad-shouldered and capable, brown hair plaited and pinned under a simple white linen cap, strong hands, wearing a sober dark brown gown of good cloth with a fur-trimmed collar, a guild badge at the breast, and a heavy purse on a plain girdle`

```
[S], a European guildmaster of thirty-nine, broad-shouldered and capable, plaited brown hair under a linen cap, in a sober fur-collared brown gown with a guild badge, one hand resting on her purse, direct and businesslike, [C-PORTRAIT]
```

### 指挥官

> 人物不携带王冠、旗帜或文字。

#### `K-22` Dame Delphine O-kala

**角色 id**：`char_player_delphine_o_kala`

**外貌**：`a 24-year-old white European woman with fair skin lightly tanned, strong straight eyebrows, close-cropped black curls, a rounded jaw and alert dark eyes, a lean athletic build, wearing a well-used moss-green wool riding tunic over a plain quilted linen arming coat, a short muted ochre shoulder cloak fastened with a simple bronze clasp, a narrow brown leather belt, dark hose and worn calf-high leather boots`

```
[S], a 24-year-old white European woman with fair skin lightly tanned, strong straight eyebrows, close-cropped black curls, a rounded jaw and alert dark eyes, a lean athletic build, wearing a well-used moss-green wool riding tunic over a plain quilted linen arming coat, a short muted ochre shoulder cloak fastened with a simple bronze clasp, a narrow brown leather belt, dark hose and worn calf-high leather boots, calm and attentive, standing with her weight settled evenly, her hands loosely clasped at her waist with fingers together, one person only, bare-headed, empty hands, no text, no lettering, no crown, no flag, [C-FULL]
```

#### `K-23` Ser Berengar Ashvale

**角色 id**：`char_player_berengar_ashvale`

**外貌**：`a 36-year-old European man, narrow long face with an aquiline nose, light olive skin, wavy dark brown hair cut at the ears, clean-shaven with thoughtful grey eyes, a slim upright build, wearing a sober slate-blue wool surcoat over a worn mail shirt and a padded brown arming coat, a plain leather belt, dark wool hose and scuffed leather riding boots`

```
[S], a 36-year-old European man, narrow long face with an aquiline nose, light olive skin, wavy dark brown hair cut at the ears, clean-shaven with thoughtful grey eyes, a slim upright build, wearing a sober slate-blue wool surcoat over a worn mail shirt and a padded brown arming coat, a plain leather belt, dark wool hose and scuffed leather riding boots, reserved and observant, standing quietly in three-quarter view, both hands relaxed together at his belt with fingers closed, one person only, bare-headed, empty hands, no text, no lettering, no crown, no flag, [C-FULL]
```

#### `K-24` Dame Beatrice Reedmere

**角色 id**：`char_raider_beatrice_reedmere`

**外貌**：`a 55-year-old European woman with a broad weather-beaten face, pale freckled skin, visible lines around the mouth and eyes, steel-grey hair braided close to the head with a few loose wisps, a sturdy build, wearing a faded oxblood wool tunic beneath a sleeveless matte dark brown wool surcoat with an unbroken closed front over a padded linen coat, its short neck slit tied with two simple linen cords, hand-sewn hems and no metal chest fasteners or pockets, a short drab olive wool cloak clasped at the shoulder, a wide plain belt, dark hose and patched leather boots`

```
[S], a 55-year-old European woman with a broad weather-beaten face, pale freckled skin, visible lines around the mouth and eyes, steel-grey hair braided close to the head with a few loose wisps, a sturdy build, wearing a faded oxblood wool tunic beneath a sleeveless matte dark brown wool surcoat with an unbroken closed front over a padded linen coat, its short neck slit tied with two simple linen cords, hand-sewn hems and no metal chest fasteners or pockets, a short drab olive wool cloak clasped at the shoulder, a wide plain belt, dark hose and patched leather boots, patient and steady-eyed, standing in an unhurried three-quarter pose, hands folded at her waist with fingers together, one person only, bare-headed, empty hands, no text, no lettering, no crown, no flag, [C-FULL]
```

#### `K-25` Ser Alaric Fenwick

**角色 id**：`char_player_alaric_fenwick`

**外貌**：`a 52-year-old man with a very long narrow bony face, a high forehead and visibly hollow cheeks, light olive skin, a long aquiline nose, narrow dark brown eyes, receding silver-grey hair cropped close above the ears, a bald crown, a clean-shaven face, pronounced age lines around his deep-set eyes and thin mouth, a tall lean narrow-shouldered build, wearing a deep olive wool surcoat over a padded linen coat with a modest mail collar, a simple brown leather belt, dark wool hose and worn leather boots, a plain dark brown wool mantle fastened by two plain linen cords, the outer tunic front made as continuous matte woven cloth with a short laced neck slit and hand-sewn seams, bare-headed, no chest zipper, no machine-made fasteners, no patch pockets`

```
[S], a 52-year-old man with a very long narrow bony face, a high forehead and visibly hollow cheeks, light olive skin, a long aquiline nose, narrow dark brown eyes, receding silver-grey hair cropped close above the ears, a bald crown, a clean-shaven face, pronounced age lines around his deep-set eyes and thin mouth, a tall lean narrow-shouldered build, wearing a deep olive wool surcoat over a padded linen coat with a modest mail collar, a simple brown leather belt, dark wool hose and worn leather boots, a plain dark brown wool mantle fastened by two plain linen cords, the outer tunic front made as continuous matte woven cloth with a short laced neck slit and hand-sewn seams, bare-headed, no chest zipper, no machine-made fasteners, no patch pockets, one standing figure with empty hands, [C-FULL]
```

#### `K-26` Ser Ansel Harrow

**角色 id**：`char_player_ansel_harrow`

**外貌**：`a 57-year-old man, a broad weathered face and low cheekbones, ruddy pale skin, a straight narrow nose, calm pale blue eyes, straight black streaked with grey hair to the jaw, smooth bare cheeks and a smooth bare chin, no beard or moustache, deep crow feet and pronounced lines around the mouth, a noticeably tall thin build with narrow shoulders and long limbs, wearing a smoky grey wool surcoat over a padded linen coat with a modest mail collar, a simple brown leather belt, dark wool hose and worn leather boots, a short muted ochre wool shoulder cloak fastened by two plain linen cords, the outer tunic front made as continuous matte woven cloth with a short laced neck slit and hand-sewn seams, bare-headed, no chest zipper, no machine-made fasteners, no patch pockets`

```
[S], a 57-year-old man, a broad weathered face and low cheekbones, ruddy pale skin, a straight narrow nose, calm pale blue eyes, straight black streaked with grey hair to the jaw, smooth bare cheeks and a smooth bare chin, no beard or moustache, deep crow feet and pronounced lines around the mouth, a noticeably tall thin build with narrow shoulders and long limbs, wearing a smoky grey wool surcoat over a padded linen coat with a modest mail collar, a simple brown leather belt, dark wool hose and worn leather boots, a short muted ochre wool shoulder cloak fastened by two plain linen cords, the outer tunic front made as continuous matte woven cloth with a short laced neck slit and hand-sewn seams, bare-headed, no chest zipper, no machine-made fasteners, no patch pockets, one standing figure with empty hands, [C-FULL]
```

#### `K-27` Ser Cedric Valorin

**角色 id**：`char_player_cedric_valorin`

**外貌**：`a 44-year-old man, a compact face and a small cleft chin, light olive skin, a slightly crooked nose, wide grey eyes, straight chestnut hair to the jaw, a broad close-trimmed beard, visible fine forehead wrinkles and lines around the eyes, a short compact muscular build with thick neck and broad forearms, wearing a deep olive wool surcoat over a padded linen coat with a modest mail collar, a simple brown leather belt, dark wool hose and worn leather boots, a short faded olive wool cloak fastened by two plain linen cords, the outer tunic front made as continuous matte woven cloth with a short laced neck slit and hand-sewn seams, bare-headed, no chest zipper, no machine-made fasteners, no patch pockets`

```
[S], a 44-year-old man, a compact face and a small cleft chin, light olive skin, a slightly crooked nose, wide grey eyes, straight chestnut hair to the jaw, a broad close-trimmed beard, visible fine forehead wrinkles and lines around the eyes, a short compact muscular build with thick neck and broad forearms, wearing a deep olive wool surcoat over a padded linen coat with a modest mail collar, a simple brown leather belt, dark wool hose and worn leather boots, a short faded olive wool cloak fastened by two plain linen cords, the outer tunic front made as continuous matte woven cloth with a short laced neck slit and hand-sewn seams, bare-headed, no chest zipper, no machine-made fasteners, no patch pockets, one standing figure with empty hands, [C-FULL]
```

#### `K-28` Ser Dorian Malvern

**角色 id**：`char_player_dorian_malvern`

**外貌**：`a 41-year-old man, a long narrow face with high cheekbones, warm tan skin, a broad blunt nose, narrow dark brown eyes, visibly receding sparse sandy brown hair cut short, a long thin moustache above a completely bare smooth chin, visible fine forehead wrinkles and lines around the eyes, a noticeably tall thin build with narrow shoulders and long limbs, wearing a faded russet wool pullover tunic made from one unbroken cloth panel over a padded linen shirt with a modest mail collar, a simple brown leather belt, dark wool hose and worn leather boots, a plain dark brown wool mantle fastened by two plain linen cords, the outer tunic front made as continuous matte woven cloth with a short laced neck slit and hand-sewn seams, bare-headed, all clothing pulled over the head, a single small neck opening tied shut with two thick natural linen cords, entirely plain cloth across the chest`

```
[S], a 41-year-old man, a long narrow face with high cheekbones, warm tan skin, a broad blunt nose, narrow dark brown eyes, visibly receding sparse sandy brown hair cut short, a long thin moustache above a completely bare smooth chin, visible fine forehead wrinkles and lines around the eyes, a noticeably tall thin build with narrow shoulders and long limbs, wearing a faded russet wool pullover tunic made from one unbroken cloth panel over a padded linen shirt with a modest mail collar, a simple brown leather belt, dark wool hose and worn leather boots, a plain dark brown wool mantle fastened by two plain linen cords, the outer tunic front made as continuous matte woven cloth with a short laced neck slit and hand-sewn seams, bare-headed, all clothing pulled over the head, a single small neck opening tied shut with two thick natural linen cords, entirely plain cloth across the chest, one standing figure with empty hands, [C-FULL]
```

#### `K-29` Ser Edric O-kala

**角色 id**：`char_player_edric_o_kala`

**外貌**：`a 28-year-old white European man of the O-kala family, a visibly youthful round face with a wide forehead and full cheeks, fair weathered complexion, a slightly crooked nose, narrow dark brown eyes, tightly curled black hair cropped close, clean-shaven cheeks and chin, a youthful unlined complexion, a broad sturdy build, wearing a muted oxblood red wool knee-length tunic over a quilted linen coat, close-fitting sleeves, a narrow leather belt, dark hose and worn leather ankle boots, a plain dark brown wool mantle fastened by two plain linen cords, the outer tunic front made as continuous matte woven cloth with a short laced neck slit and hand-sewn seams, bare-headed, no chest zipper, no machine-made fasteners, no patch pockets`

```
[S], a 28-year-old white European man of the O-kala family, a visibly youthful round face with a wide forehead and full cheeks, fair weathered complexion, a slightly crooked nose, narrow dark brown eyes, tightly curled black hair cropped close, clean-shaven cheeks and chin, a youthful unlined complexion, a broad sturdy build, wearing a muted oxblood red wool knee-length tunic over a quilted linen coat, close-fitting sleeves, a narrow leather belt, dark hose and worn leather ankle boots, a plain dark brown wool mantle fastened by two plain linen cords, the outer tunic front made as continuous matte woven cloth with a short laced neck slit and hand-sewn seams, bare-headed, no chest zipper, no machine-made fasteners, no patch pockets, one standing figure with empty hands, [C-FULL]
```

#### `K-30` Ser Emrys Reeve

**角色 id**：`char_player_emrys_reeve`

**外貌**：`a 54-year-old man, a long narrow face with high cheekbones, warm tan skin, a broad blunt nose, hooded green eyes, sandy brown streaked with grey close-cut curls, smooth bare cheeks and a smooth bare chin, no beard or moustache, visible fine forehead wrinkles and lines around the eyes, a noticeably tall thin build with narrow shoulders and long limbs, wearing a dark umber wool knee-length tunic over a quilted linen coat, close-fitting sleeves, a narrow leather belt, dark hose and worn leather ankle boots, a short faded olive wool cloak fastened by two plain linen cords, the outer tunic front made as continuous matte woven cloth with a short laced neck slit and hand-sewn seams, bare-headed, no chest zipper, no machine-made fasteners, no patch pockets`

```
[S], a 54-year-old man, a long narrow face with high cheekbones, warm tan skin, a broad blunt nose, hooded green eyes, sandy brown streaked with grey close-cut curls, smooth bare cheeks and a smooth bare chin, no beard or moustache, visible fine forehead wrinkles and lines around the eyes, a noticeably tall thin build with narrow shoulders and long limbs, wearing a dark umber wool knee-length tunic over a quilted linen coat, close-fitting sleeves, a narrow leather belt, dark hose and worn leather ankle boots, a short faded olive wool cloak fastened by two plain linen cords, the outer tunic front made as continuous matte woven cloth with a short laced neck slit and hand-sewn seams, bare-headed, no chest zipper, no machine-made fasteners, no patch pockets, one standing figure with empty hands, [C-FULL]
```

#### `K-31` Ser Florian Weighhouse

**角色 id**：`char_player_florian_weighhouse`

**外貌**：`a 31-year-old man, a very broad square jaw, a low forehead and thick heavy eyebrows, ruddy pale skin, a wide nose with a low bridge, deep-set hazel eyes, wavy black hair cut at the ears, rough stubble, visible fine forehead wrinkles and lines around the eyes, a noticeably tall thin build with narrow shoulders and long limbs, wearing a smoky grey wool knee-length tunic over a quilted linen coat, close-fitting sleeves, a narrow leather belt, dark hose and worn leather ankle boots, a plain dark brown wool mantle fastened by two plain linen cords, the outer tunic front made as continuous matte woven cloth with a short laced neck slit and hand-sewn seams, bare-headed, no chest zipper, no machine-made fasteners, no patch pockets`

```
[S], a 31-year-old man, a very broad square jaw, a low forehead and thick heavy eyebrows, ruddy pale skin, a wide nose with a low bridge, deep-set hazel eyes, wavy black hair cut at the ears, rough stubble, visible fine forehead wrinkles and lines around the eyes, a noticeably tall thin build with narrow shoulders and long limbs, wearing a smoky grey wool knee-length tunic over a quilted linen coat, close-fitting sleeves, a narrow leather belt, dark hose and worn leather ankle boots, a plain dark brown wool mantle fastened by two plain linen cords, the outer tunic front made as continuous matte woven cloth with a short laced neck slit and hand-sewn seams, bare-headed, no chest zipper, no machine-made fasteners, no patch pockets, one standing figure with empty hands, [C-FULL]
```

#### `K-32` Ser Gareth Fenwick

**角色 id**：`char_player_gareth_fenwick`

**外貌**：`a 41-year-old man, a long face with a rounded jaw, light olive skin, a long aquiline nose, wide grey eyes, wavy chestnut hair cut at the ears, rough stubble, visible fine forehead wrinkles and lines around the eyes, a short compact muscular build with thick neck and broad forearms, wearing a deep olive wool knee-length tunic over a quilted linen coat, close-fitting sleeves, a narrow leather belt, dark hose and worn leather ankle boots, a plain dark brown wool mantle fastened by two plain linen cords, the outer tunic front made as continuous matte woven cloth with a short laced neck slit and hand-sewn seams, bare-headed, no chest zipper, no machine-made fasteners, no patch pockets`

```
[S], a 41-year-old man, a long face with a rounded jaw, light olive skin, a long aquiline nose, wide grey eyes, wavy chestnut hair cut at the ears, rough stubble, visible fine forehead wrinkles and lines around the eyes, a short compact muscular build with thick neck and broad forearms, wearing a deep olive wool knee-length tunic over a quilted linen coat, close-fitting sleeves, a narrow leather belt, dark hose and worn leather ankle boots, a plain dark brown wool mantle fastened by two plain linen cords, the outer tunic front made as continuous matte woven cloth with a short laced neck slit and hand-sewn seams, bare-headed, no chest zipper, no machine-made fasteners, no patch pockets, one standing figure with empty hands, [C-FULL]
```

#### `K-33` Ser Hadrian Harrow

**角色 id**：`char_player_hadrian_harrow`

**外貌**：`a 43-year-old man, a triangular heart-shaped face, wide forehead and a markedly pointed narrow chin, ruddy pale skin, a wide nose with a low bridge, calm pale blue eyes, visibly receding sparse black hair cut short, rough stubble, visible fine forehead wrinkles and lines around the eyes, a short lean wiry build with thin arms and a narrow waist, wearing a smoky grey wool knee-length tunic over a quilted linen coat, close-fitting sleeves, a narrow leather belt, dark hose and worn leather ankle boots, a short muted ochre wool shoulder cloak fastened by two plain linen cords, the outer tunic front made as continuous matte woven cloth with a short laced neck slit and hand-sewn seams, bare-headed, no chest zipper, no machine-made fasteners, no patch pockets`

```
[S], a 43-year-old man, a triangular heart-shaped face, wide forehead and a markedly pointed narrow chin, ruddy pale skin, a wide nose with a low bridge, calm pale blue eyes, visibly receding sparse black hair cut short, rough stubble, visible fine forehead wrinkles and lines around the eyes, a short lean wiry build with thin arms and a narrow waist, wearing a smoky grey wool knee-length tunic over a quilted linen coat, close-fitting sleeves, a narrow leather belt, dark hose and worn leather ankle boots, a short muted ochre wool shoulder cloak fastened by two plain linen cords, the outer tunic front made as continuous matte woven cloth with a short laced neck slit and hand-sewn seams, bare-headed, no chest zipper, no machine-made fasteners, no patch pockets, one standing figure with empty hands, [C-FULL]
```

#### `K-34` Ser Ivo Ashvale

**角色 id**：`char_player_ivo_ashvale`

**外貌**：`a 50-year-old man, a very long narrow bony face with visibly hollow cheeks, light olive skin, a gently curved prominent nose, narrow dark brown eyes, wavy chestnut streaked with grey hair cut at the ears, a broad close-trimmed beard, visible fine forehead wrinkles and lines around the eyes, a short compact muscular build with thick neck and broad forearms, wearing a muted oxblood red wool knee-length tunic over a quilted linen coat, close-fitting sleeves, a narrow leather belt, dark hose and worn leather ankle boots, a short faded olive wool cloak fastened by two plain linen cords, the outer tunic front made as continuous matte woven cloth with a short laced neck slit and hand-sewn seams, bare-headed, no chest zipper, no machine-made fasteners, no patch pockets`

```
[S], a 50-year-old man, a very long narrow bony face with visibly hollow cheeks, light olive skin, a gently curved prominent nose, narrow dark brown eyes, wavy chestnut streaked with grey hair cut at the ears, a broad close-trimmed beard, visible fine forehead wrinkles and lines around the eyes, a short compact muscular build with thick neck and broad forearms, wearing a muted oxblood red wool knee-length tunic over a quilted linen coat, close-fitting sleeves, a narrow leather belt, dark hose and worn leather ankle boots, a short faded olive wool cloak fastened by two plain linen cords, the outer tunic front made as continuous matte woven cloth with a short laced neck slit and hand-sewn seams, bare-headed, no chest zipper, no machine-made fasteners, no patch pockets, one standing figure with empty hands, [C-FULL]
```

#### `K-35` Ser Jasper Valorin

**角色 id**：`char_player_jasper_valorin`

**外貌**：`a 45-year-old man with a broad round face, full cheeks, a double chin and a small flat forehead, light olive skin, a broad blunt nose, calm pale blue eyes, short straight dark chestnut hair cropped above the ears, a very short broad nose, clean-shaven cheeks and chin, natural fine lines around the eyes, a short visibly stout heavyset build with a round waist and broad chest, wearing a deep olive wool knee-length tunic over a quilted linen coat, close-fitting sleeves, a narrow leather belt, dark hose and worn leather ankle boots, a short muted ochre wool shoulder cloak fastened by two plain linen cords, the outer tunic front made as continuous matte woven cloth with a short laced neck slit and hand-sewn seams, bare-headed, no chest zipper, no machine-made fasteners, no patch pockets`

```
[S], a 45-year-old man with a broad round face, full cheeks, a double chin and a small flat forehead, light olive skin, a broad blunt nose, calm pale blue eyes, short straight dark chestnut hair cropped above the ears, a very short broad nose, clean-shaven cheeks and chin, natural fine lines around the eyes, a short visibly stout heavyset build with a round waist and broad chest, wearing a deep olive wool knee-length tunic over a quilted linen coat, close-fitting sleeves, a narrow leather belt, dark hose and worn leather ankle boots, a short muted ochre wool shoulder cloak fastened by two plain linen cords, the outer tunic front made as continuous matte woven cloth with a short laced neck slit and hand-sewn seams, bare-headed, no chest zipper, no machine-made fasteners, no patch pockets, one standing figure with empty hands, [C-FULL]
```

#### `K-36` Ser Leofric Malvern

**角色 id**：`char_player_leofric_malvern`

**外貌**：`a 57-year-old man, a very long narrow bony face with visibly hollow cheeks, warm tan skin, a wide nose with a low bridge, deep-set hazel eyes, straight sandy brown streaked with grey hair to the jaw, a short neat beard, deep crow feet and pronounced lines around the mouth, a noticeably tall thin build with narrow shoulders and long limbs, wearing a faded russet wool knee-length tunic over a quilted linen coat, close-fitting sleeves, a narrow leather belt, dark hose and worn leather ankle boots, a short faded olive wool cloak fastened by two plain linen cords, the outer tunic front made as continuous matte woven cloth with a short laced neck slit and hand-sewn seams, bare-headed, no chest zipper, no machine-made fasteners, no patch pockets`

```
[S], a 57-year-old man, a very long narrow bony face with visibly hollow cheeks, warm tan skin, a wide nose with a low bridge, deep-set hazel eyes, straight sandy brown streaked with grey hair to the jaw, a short neat beard, deep crow feet and pronounced lines around the mouth, a noticeably tall thin build with narrow shoulders and long limbs, wearing a faded russet wool knee-length tunic over a quilted linen coat, close-fitting sleeves, a narrow leather belt, dark hose and worn leather ankle boots, a short faded olive wool cloak fastened by two plain linen cords, the outer tunic front made as continuous matte woven cloth with a short laced neck slit and hand-sewn seams, bare-headed, no chest zipper, no machine-made fasteners, no patch pockets, one standing figure with empty hands, [C-FULL]
```

#### `K-37` Ser Lucan O-kala

**角色 id**：`char_player_lucan_o_kala`

**外貌**：`a 46-year-old white European man of the O-kala family with a fair weathered complexion, a long face with a rounded jaw, fair skin, a slightly crooked nose, calm pale blue eyes, rough black hair brushed back from the forehead, a long thin moustache above a completely bare smooth chin, visible fine forehead wrinkles and lines around the eyes, a noticeably tall thin build with narrow shoulders and long limbs, wearing a muted oxblood red wool knee-length tunic over a quilted linen coat, close-fitting sleeves, a narrow leather belt, dark hose and worn leather ankle boots, a short faded olive wool cloak fastened by two plain linen cords, the outer tunic front made as continuous matte woven cloth with a short laced neck slit and hand-sewn seams, bare-headed, all clothing pulled over the head, a single small neck opening tied shut with two thick natural linen cords, entirely plain cloth across the chest`

```
[S], a 46-year-old white European man of the O-kala family with a fair weathered complexion, a long face with a rounded jaw, fair skin, a slightly crooked nose, calm pale blue eyes, rough black hair brushed back from the forehead, a long thin moustache above a completely bare smooth chin, visible fine forehead wrinkles and lines around the eyes, a noticeably tall thin build with narrow shoulders and long limbs, wearing a muted oxblood red wool knee-length tunic over a quilted linen coat, close-fitting sleeves, a narrow leather belt, dark hose and worn leather ankle boots, a short faded olive wool cloak fastened by two plain linen cords, the outer tunic front made as continuous matte woven cloth with a short laced neck slit and hand-sewn seams, bare-headed, all clothing pulled over the head, a single small neck opening tied shut with two thick natural linen cords, entirely plain cloth across the chest, one standing figure with empty hands, [C-FULL]
```

#### `K-38` Ser Merek Reeve

**角色 id**：`char_player_merek_reeve`

**外貌**：`a 42-year-old man, a broad weathered face and low cheekbones, warm tan skin, a gently curved prominent nose, alert amber-brown eyes, wavy sandy brown hair cut at the ears, smooth bare cheeks and a smooth bare chin, no beard or moustache, visible fine forehead wrinkles and lines around the eyes, a short lean wiry build with thin arms and a narrow waist, wearing a dark umber wool knee-length tunic over a quilted linen coat, close-fitting sleeves, a narrow leather belt, dark hose and worn leather ankle boots, a short faded olive wool cloak fastened by two plain linen cords, the outer tunic front made as continuous matte woven cloth with a short laced neck slit and hand-sewn seams, bare-headed, all clothing pulled over the head, a single small neck opening tied shut with two thick natural linen cords, entirely plain cloth across the chest`

```
[S], a 42-year-old man, a broad weathered face and low cheekbones, warm tan skin, a gently curved prominent nose, alert amber-brown eyes, wavy sandy brown hair cut at the ears, smooth bare cheeks and a smooth bare chin, no beard or moustache, visible fine forehead wrinkles and lines around the eyes, a short lean wiry build with thin arms and a narrow waist, wearing a dark umber wool knee-length tunic over a quilted linen coat, close-fitting sleeves, a narrow leather belt, dark hose and worn leather ankle boots, a short faded olive wool cloak fastened by two plain linen cords, the outer tunic front made as continuous matte woven cloth with a short laced neck slit and hand-sewn seams, bare-headed, all clothing pulled over the head, a single small neck opening tied shut with two thick natural linen cords, entirely plain cloth across the chest, one standing figure with empty hands, [C-FULL]
```

#### `K-39` Ser Odo Weighhouse

**角色 id**：`char_player_odo_weighhouse`

**外貌**：`a 54-year-old man, a triangular heart-shaped face, wide forehead and a markedly pointed narrow chin, ruddy pale skin, a slightly crooked nose, calm pale blue eyes, visibly receding sparse black streaked with grey hair cut short, a long thin moustache above a completely bare smooth chin, visible fine forehead wrinkles and lines around the eyes, a short lean wiry build with thin arms and a narrow waist, wearing a smoky grey wool knee-length tunic over a quilted linen coat, close-fitting sleeves, a narrow leather belt, dark hose and worn leather ankle boots, a short muted ochre wool shoulder cloak fastened by two plain linen cords, the outer tunic front made as continuous matte woven cloth with a short laced neck slit and hand-sewn seams, bare-headed, all clothing pulled over the head, a single small neck opening tied shut with two thick natural linen cords, entirely plain cloth across the chest`

```
[S], a 54-year-old man, a triangular heart-shaped face, wide forehead and a markedly pointed narrow chin, ruddy pale skin, a slightly crooked nose, calm pale blue eyes, visibly receding sparse black streaked with grey hair cut short, a long thin moustache above a completely bare smooth chin, visible fine forehead wrinkles and lines around the eyes, a short lean wiry build with thin arms and a narrow waist, wearing a smoky grey wool knee-length tunic over a quilted linen coat, close-fitting sleeves, a narrow leather belt, dark hose and worn leather ankle boots, a short muted ochre wool shoulder cloak fastened by two plain linen cords, the outer tunic front made as continuous matte woven cloth with a short laced neck slit and hand-sewn seams, bare-headed, all clothing pulled over the head, a single small neck opening tied shut with two thick natural linen cords, entirely plain cloth across the chest, one standing figure with empty hands, [C-FULL]
```

#### `K-40` Ser Percival Fenwick

**角色 id**：`char_player_percival_fenwick`

**外貌**：`a 35-year-old man, an oval face with a wide forehead, light olive skin, a broad blunt nose, hooded green eyes, short cropped chestnut hair, a long thin moustache above a completely bare smooth chin, visible fine forehead wrinkles and lines around the eyes, a noticeably tall thin build with narrow shoulders and long limbs, wearing a deep olive wool knee-length tunic over a quilted linen coat, close-fitting sleeves, a narrow leather belt, dark hose and worn leather ankle boots, a short faded olive wool cloak fastened by two plain linen cords, the outer tunic front made as continuous matte woven cloth with a short laced neck slit and hand-sewn seams, bare-headed, all clothing pulled over the head, a single small neck opening tied shut with two thick natural linen cords, entirely plain cloth across the chest`

```
[S], a 35-year-old man, an oval face with a wide forehead, light olive skin, a broad blunt nose, hooded green eyes, short cropped chestnut hair, a long thin moustache above a completely bare smooth chin, visible fine forehead wrinkles and lines around the eyes, a noticeably tall thin build with narrow shoulders and long limbs, wearing a deep olive wool knee-length tunic over a quilted linen coat, close-fitting sleeves, a narrow leather belt, dark hose and worn leather ankle boots, a short faded olive wool cloak fastened by two plain linen cords, the outer tunic front made as continuous matte woven cloth with a short laced neck slit and hand-sewn seams, bare-headed, all clothing pulled over the head, a single small neck opening tied shut with two thick natural linen cords, entirely plain cloth across the chest, one standing figure with empty hands, [C-FULL]
```

#### `K-41` Ser Quentin Harrow

**角色 id**：`char_player_quentin_harrow`

**外貌**：`a 47-year-old man, a long narrow face with high cheekbones, ruddy pale skin, a wide nose with a low bridge, narrow dark brown eyes, visibly receding sparse black hair cut short, a broad close-trimmed beard, visible fine forehead wrinkles and lines around the eyes, a broad sturdy build, wearing a smoky grey wool riding surcoat over a quilted linen arming coat, a plain mail collar at the throat, a narrow leather belt, dark wool hose and worn calf-high riding boots, a short muted ochre wool shoulder cloak fastened by two plain linen cords, the outer tunic front made as continuous matte woven cloth with a short laced neck slit and hand-sewn seams, bare-headed, all clothing pulled over the head, a single small neck opening tied shut with two thick natural linen cords, entirely plain cloth across the chest`

```
[S], a 47-year-old man, a long narrow face with high cheekbones, ruddy pale skin, a wide nose with a low bridge, narrow dark brown eyes, visibly receding sparse black hair cut short, a broad close-trimmed beard, visible fine forehead wrinkles and lines around the eyes, a broad sturdy build, wearing a smoky grey wool riding surcoat over a quilted linen arming coat, a plain mail collar at the throat, a narrow leather belt, dark wool hose and worn calf-high riding boots, a short muted ochre wool shoulder cloak fastened by two plain linen cords, the outer tunic front made as continuous matte woven cloth with a short laced neck slit and hand-sewn seams, bare-headed, all clothing pulled over the head, a single small neck opening tied shut with two thick natural linen cords, entirely plain cloth across the chest, one standing figure with empty hands, [C-FULL]
```

#### `K-42` Ser Roderic Ashvale

**角色 id**：`char_player_roderic_ashvale`

**外貌**：`a 59-year-old man, a long narrow face with high cheekbones, light olive skin, a long aquiline nose, hooded green eyes, chestnut streaked with grey close-cut curls, a long thin moustache above a completely bare smooth chin, deep crow feet and pronounced lines around the mouth, a short lean wiry build with thin arms and a narrow waist, wearing a muted oxblood red wool riding surcoat over a quilted linen arming coat, a plain mail collar at the throat, a narrow leather belt, dark wool hose and worn calf-high riding boots, a short faded olive wool cloak fastened by two plain linen cords, the outer tunic front made as continuous matte woven cloth with a short laced neck slit and hand-sewn seams, bare-headed, all clothing pulled over the head, a single small neck opening tied shut with two thick natural linen cords, entirely plain cloth across the chest`

```
[S], a 59-year-old man, a long narrow face with high cheekbones, light olive skin, a long aquiline nose, hooded green eyes, chestnut streaked with grey close-cut curls, a long thin moustache above a completely bare smooth chin, deep crow feet and pronounced lines around the mouth, a short lean wiry build with thin arms and a narrow waist, wearing a muted oxblood red wool riding surcoat over a quilted linen arming coat, a plain mail collar at the throat, a narrow leather belt, dark wool hose and worn calf-high riding boots, a short faded olive wool cloak fastened by two plain linen cords, the outer tunic front made as continuous matte woven cloth with a short laced neck slit and hand-sewn seams, bare-headed, all clothing pulled over the head, a single small neck opening tied shut with two thick natural linen cords, entirely plain cloth across the chest, one standing figure with empty hands, [C-FULL]
```

#### `K-43` Ser Silas Valorin

**角色 id**：`char_player_silas_valorin`

**外貌**：`a 22-year-old man, a visibly broad round face with full cheeks and a heavy rounded chin, light olive skin, a slightly crooked nose, narrow dark brown eyes, short cropped chestnut hair, a long thin moustache above a completely bare smooth chin, a youthful unlined complexion, a short lean wiry build with thin arms and a narrow waist, wearing a deep olive wool riding surcoat over a quilted linen arming coat, a plain mail collar at the throat, a narrow leather belt, dark wool hose and worn calf-high riding boots, a short muted ochre wool shoulder cloak fastened by two plain linen cords, the outer tunic front made as continuous matte woven cloth with a short laced neck slit and hand-sewn seams, bare-headed, all clothing pulled over the head, a single small neck opening tied shut with two thick natural linen cords, entirely plain cloth across the chest`

```
[S], a 22-year-old man, a visibly broad round face with full cheeks and a heavy rounded chin, light olive skin, a slightly crooked nose, narrow dark brown eyes, short cropped chestnut hair, a long thin moustache above a completely bare smooth chin, a youthful unlined complexion, a short lean wiry build with thin arms and a narrow waist, wearing a deep olive wool riding surcoat over a quilted linen arming coat, a plain mail collar at the throat, a narrow leather belt, dark wool hose and worn calf-high riding boots, a short muted ochre wool shoulder cloak fastened by two plain linen cords, the outer tunic front made as continuous matte woven cloth with a short laced neck slit and hand-sewn seams, bare-headed, all clothing pulled over the head, a single small neck opening tied shut with two thick natural linen cords, entirely plain cloth across the chest, one standing figure with empty hands, [C-FULL]
```

#### `K-44` Ser Theobald Malvern

**角色 id**：`char_player_theobald_malvern`

**外貌**：`a 44-year-old man, a long face with a rounded jaw, warm tan skin, a straight narrow nose, alert amber-brown eyes, straight sandy brown hair to the jaw, a short neat beard, visible fine forehead wrinkles and lines around the eyes, a noticeably tall thin build with narrow shoulders and long limbs, wearing a faded russet wool riding surcoat over a quilted linen arming coat, a plain mail collar at the throat, a narrow leather belt, dark wool hose and worn calf-high riding boots, a short faded olive wool cloak fastened by two plain linen cords, the outer tunic front made as continuous matte woven cloth with a short laced neck slit and hand-sewn seams, bare-headed, all clothing pulled over the head, a single small neck opening tied shut with two thick natural linen cords, entirely plain cloth across the chest`

```
[S], a 44-year-old man, a long face with a rounded jaw, warm tan skin, a straight narrow nose, alert amber-brown eyes, straight sandy brown hair to the jaw, a short neat beard, visible fine forehead wrinkles and lines around the eyes, a noticeably tall thin build with narrow shoulders and long limbs, wearing a faded russet wool riding surcoat over a quilted linen arming coat, a plain mail collar at the throat, a narrow leather belt, dark wool hose and worn calf-high riding boots, a short faded olive wool cloak fastened by two plain linen cords, the outer tunic front made as continuous matte woven cloth with a short laced neck slit and hand-sewn seams, bare-headed, all clothing pulled over the head, a single small neck opening tied shut with two thick natural linen cords, entirely plain cloth across the chest, one standing figure with empty hands, [C-FULL]
```

#### `K-45` Ser Tristan O-kala

**角色 id**：`char_player_tristan_o_kala`

**外貌**：`a 52-year-old white European man of the O-kala family with a fair weathered complexion, a long face with a rounded jaw, fair skin, a short rounded nose, calm pale blue eyes, rough silver-grey and black tightly curled hair brushed back from the forehead, a short neat beard, visible fine forehead wrinkles and lines around the eyes, a short lean wiry build with thin arms and a narrow waist, wearing a muted oxblood red wool riding surcoat over a quilted linen arming coat, a plain mail collar at the throat, a narrow leather belt, dark wool hose and worn calf-high riding boots, a short faded olive wool cloak fastened by two plain linen cords, the outer tunic front made as continuous matte woven cloth with a short laced neck slit and hand-sewn seams, bare-headed, all clothing pulled over the head, a single small neck opening tied shut with two thick natural linen cords, entirely plain cloth across the chest`

```
[S], a 52-year-old white European man of the O-kala family with a fair weathered complexion, a long face with a rounded jaw, fair skin, a short rounded nose, calm pale blue eyes, rough silver-grey and black tightly curled hair brushed back from the forehead, a short neat beard, visible fine forehead wrinkles and lines around the eyes, a short lean wiry build with thin arms and a narrow waist, wearing a muted oxblood red wool riding surcoat over a quilted linen arming coat, a plain mail collar at the throat, a narrow leather belt, dark wool hose and worn calf-high riding boots, a short faded olive wool cloak fastened by two plain linen cords, the outer tunic front made as continuous matte woven cloth with a short laced neck slit and hand-sewn seams, bare-headed, all clothing pulled over the head, a single small neck opening tied shut with two thick natural linen cords, entirely plain cloth across the chest, one standing figure with empty hands, [C-FULL]
```

#### `K-46` Ser Ulric Reeve

**角色 id**：`char_player_ulric_reeve`

**外貌**：`a 62-year-old man, a long face with a rounded jaw, warm tan skin, a wide nose with a low bridge, wide grey eyes, wavy silver-grey hair cut at the ears, smooth bare cheeks and a smooth bare chin, no beard or moustache, deep crow feet and pronounced lines around the mouth, a short compact muscular build with thick neck and broad forearms, wearing a dark umber wool riding surcoat over a quilted linen arming coat, a plain mail collar at the throat, a narrow leather belt, dark wool hose and worn calf-high riding boots, a short muted ochre wool shoulder cloak fastened by two plain linen cords, the outer tunic front made as continuous matte woven cloth with a short laced neck slit and hand-sewn seams, bare-headed, all clothing pulled over the head, a single small neck opening tied shut with two thick natural linen cords, entirely plain cloth across the chest`

```
[S], a 62-year-old man, a long face with a rounded jaw, warm tan skin, a wide nose with a low bridge, wide grey eyes, wavy silver-grey hair cut at the ears, smooth bare cheeks and a smooth bare chin, no beard or moustache, deep crow feet and pronounced lines around the mouth, a short compact muscular build with thick neck and broad forearms, wearing a dark umber wool riding surcoat over a quilted linen arming coat, a plain mail collar at the throat, a narrow leather belt, dark wool hose and worn calf-high riding boots, a short muted ochre wool shoulder cloak fastened by two plain linen cords, the outer tunic front made as continuous matte woven cloth with a short laced neck slit and hand-sewn seams, bare-headed, all clothing pulled over the head, a single small neck opening tied shut with two thick natural linen cords, entirely plain cloth across the chest, one standing figure with empty hands, [C-FULL]
```

#### `K-47` Ser Valerian Weighhouse

**角色 id**：`char_player_valerian_weighhouse`

**外貌**：`a 54-year-old man, a visibly broad round face with full cheeks and a heavy rounded chin, ruddy pale skin, a gently curved prominent nose, narrow dark brown eyes, short cropped black streaked with grey hair, a broad close-trimmed beard, visible fine forehead wrinkles and lines around the eyes, a short lean wiry build with thin arms and a narrow waist, wearing a smoky grey wool riding surcoat over a quilted linen arming coat, a plain mail collar at the throat, a narrow leather belt, dark wool hose and worn calf-high riding boots, a plain dark brown wool mantle fastened by two plain linen cords, the outer tunic front made as continuous matte woven cloth with a short laced neck slit and hand-sewn seams, bare-headed, all clothing pulled over the head, a single small neck opening tied shut with two thick natural linen cords, entirely plain cloth across the chest`

```
[S], a 54-year-old man, a visibly broad round face with full cheeks and a heavy rounded chin, ruddy pale skin, a gently curved prominent nose, narrow dark brown eyes, short cropped black streaked with grey hair, a broad close-trimmed beard, visible fine forehead wrinkles and lines around the eyes, a short lean wiry build with thin arms and a narrow waist, wearing a smoky grey wool riding surcoat over a quilted linen arming coat, a plain mail collar at the throat, a narrow leather belt, dark wool hose and worn calf-high riding boots, a plain dark brown wool mantle fastened by two plain linen cords, the outer tunic front made as continuous matte woven cloth with a short laced neck slit and hand-sewn seams, bare-headed, all clothing pulled over the head, a single small neck opening tied shut with two thick natural linen cords, entirely plain cloth across the chest, one standing figure with empty hands, [C-FULL]
```

#### `K-48` Ser Wulfric Fenwick

**角色 id**：`char_player_wulfric_fenwick`

**外貌**：`a 53-year-old man with a bald crown,  a very broad rounded face and a broad downturned moustache over a bare chin, light olive skin, a short rounded nose, narrow dark brown eyes, sparse short grey hair around the sides of the bald crown, smooth bare chin, visible fine forehead wrinkles and lines around the eyes, a noticeably tall thin build with narrow shoulders and long limbs, wearing a deep olive wool riding surcoat over a quilted linen arming coat, a plain mail collar at the throat, a narrow leather belt, dark wool hose and worn calf-high riding boots, a short muted ochre wool shoulder cloak fastened by two plain linen cords, the outer tunic front made as continuous matte woven cloth with a short laced neck slit and hand-sewn seams, bare-headed, all clothing pulled over the head, a single small neck opening tied shut with two thick natural linen cords, entirely plain cloth across the chest`

```
[S], a 53-year-old man with a bald crown,  a very broad rounded face and a broad downturned moustache over a bare chin, light olive skin, a short rounded nose, narrow dark brown eyes, sparse short grey hair around the sides of the bald crown, smooth bare chin, visible fine forehead wrinkles and lines around the eyes, a noticeably tall thin build with narrow shoulders and long limbs, wearing a deep olive wool riding surcoat over a quilted linen arming coat, a plain mail collar at the throat, a narrow leather belt, dark wool hose and worn calf-high riding boots, a short muted ochre wool shoulder cloak fastened by two plain linen cords, the outer tunic front made as continuous matte woven cloth with a short laced neck slit and hand-sewn seams, bare-headed, all clothing pulled over the head, a single small neck opening tied shut with two thick natural linen cords, entirely plain cloth across the chest, one standing figure with empty hands, [C-FULL]
```

#### `K-49` Ser Ysarn Harrow

**角色 id**：`char_player_ysarn_harrow`

**外貌**：`a 53-year-old man, an oval face with a wide forehead, ruddy pale skin, a broad blunt nose, deep-set hazel eyes, visibly receding sparse black streaked with grey hair cut short, smooth bare cheeks and a smooth bare chin, no beard or moustache, visible fine forehead wrinkles and lines around the eyes, a broad sturdy build, wearing a smoky grey wool riding surcoat over a quilted linen arming coat, a plain mail collar at the throat, a narrow leather belt, dark wool hose and worn calf-high riding boots, a plain dark brown wool mantle fastened by two plain linen cords, the outer tunic front made as continuous matte woven cloth with a short laced neck slit and hand-sewn seams, bare-headed, all clothing pulled over the head, a single small neck opening tied shut with two thick natural linen cords, entirely plain cloth across the chest`

```
[S], a 53-year-old man, an oval face with a wide forehead, ruddy pale skin, a broad blunt nose, deep-set hazel eyes, visibly receding sparse black streaked with grey hair cut short, smooth bare cheeks and a smooth bare chin, no beard or moustache, visible fine forehead wrinkles and lines around the eyes, a broad sturdy build, wearing a smoky grey wool riding surcoat over a quilted linen arming coat, a plain mail collar at the throat, a narrow leather belt, dark wool hose and worn calf-high riding boots, a plain dark brown wool mantle fastened by two plain linen cords, the outer tunic front made as continuous matte woven cloth with a short laced neck slit and hand-sewn seams, bare-headed, all clothing pulled over the head, a single small neck opening tied shut with two thick natural linen cords, entirely plain cloth across the chest, one standing figure with empty hands, [C-FULL]
```

#### `K-50` Dame Adelina Ashvale

**角色 id**：`char_player_adelina_ashvale`

**外貌**：`a 45-year-old woman, a visibly broad round face with full cheeks and a heavy rounded chin, light olive skin, a slightly crooked nose, narrow dark brown eyes, chestnut hair braided close around the head, visible fine forehead wrinkles and lines around the eyes, a noticeably tall thin build with narrow shoulders and long limbs, wearing a muted oxblood red wool riding surcoat over a quilted linen arming coat, a plain mail collar at the throat, a narrow leather belt, dark wool hose and worn calf-high riding boots, a short faded olive wool cloak fastened by two plain linen cords, the outer tunic front made as continuous matte woven cloth with a short laced neck slit and hand-sewn seams, bare-headed, all clothing pulled over the head, a single small neck opening tied shut with two thick natural linen cords, entirely plain cloth across the chest`

```
[S], a 45-year-old woman, a visibly broad round face with full cheeks and a heavy rounded chin, light olive skin, a slightly crooked nose, narrow dark brown eyes, chestnut hair braided close around the head, visible fine forehead wrinkles and lines around the eyes, a noticeably tall thin build with narrow shoulders and long limbs, wearing a muted oxblood red wool riding surcoat over a quilted linen arming coat, a plain mail collar at the throat, a narrow leather belt, dark wool hose and worn calf-high riding boots, a short faded olive wool cloak fastened by two plain linen cords, the outer tunic front made as continuous matte woven cloth with a short laced neck slit and hand-sewn seams, bare-headed, all clothing pulled over the head, a single small neck opening tied shut with two thick natural linen cords, entirely plain cloth across the chest, one standing figure with empty hands, [C-FULL]
```

#### `K-51` Dame Beatrice Valorin

**角色 id**：`char_player_beatrice_valorin`

**外貌**：`a 42-year-old woman, a triangular heart-shaped face, wide forehead and a markedly pointed narrow chin, light olive skin, a straight narrow nose, calm pale blue eyes, chestnut hair braided back from a high forehead, visible fine forehead wrinkles and lines around the eyes, a short compact muscular build with thick neck and broad forearms, wearing a deep olive wool riding surcoat over a quilted linen arming coat, a plain mail collar at the throat, a narrow leather belt, dark wool hose and worn calf-high riding boots, a short muted ochre wool shoulder cloak fastened by two plain linen cords, the outer tunic front made as continuous matte woven cloth with a short laced neck slit and hand-sewn seams, bare-headed, all clothing pulled over the head, a single small neck opening tied shut with two thick natural linen cords, entirely plain cloth across the chest`

```
[S], a 42-year-old woman, a triangular heart-shaped face, wide forehead and a markedly pointed narrow chin, light olive skin, a straight narrow nose, calm pale blue eyes, chestnut hair braided back from a high forehead, visible fine forehead wrinkles and lines around the eyes, a short compact muscular build with thick neck and broad forearms, wearing a deep olive wool riding surcoat over a quilted linen arming coat, a plain mail collar at the throat, a narrow leather belt, dark wool hose and worn calf-high riding boots, a short muted ochre wool shoulder cloak fastened by two plain linen cords, the outer tunic front made as continuous matte woven cloth with a short laced neck slit and hand-sewn seams, bare-headed, all clothing pulled over the head, a single small neck opening tied shut with two thick natural linen cords, entirely plain cloth across the chest, one standing figure with empty hands, [C-FULL]
```

#### `K-52` Dame Cecily Malvern

**角色 id**：`char_player_cecily_malvern`

**外貌**：`a 44-year-old woman, a long narrow face with high cheekbones, warm tan skin, a short rounded nose, deep-set hazel eyes, sandy brown hair braided close around the head, visible fine forehead wrinkles and lines around the eyes, a noticeably tall thin build with narrow shoulders and long limbs, wearing a faded russet wool riding surcoat over a quilted linen arming coat, a plain mail collar at the throat, a narrow leather belt, dark wool hose and worn calf-high riding boots, a plain dark brown wool mantle fastened by two plain linen cords, the outer tunic front made as continuous matte woven cloth with a short laced neck slit and hand-sewn seams, bare-headed, all clothing pulled over the head, a single small neck opening tied shut with two thick natural linen cords, entirely plain cloth across the chest`

```
[S], a 44-year-old woman, a long narrow face with high cheekbones, warm tan skin, a short rounded nose, deep-set hazel eyes, sandy brown hair braided close around the head, visible fine forehead wrinkles and lines around the eyes, a noticeably tall thin build with narrow shoulders and long limbs, wearing a faded russet wool riding surcoat over a quilted linen arming coat, a plain mail collar at the throat, a narrow leather belt, dark wool hose and worn calf-high riding boots, a plain dark brown wool mantle fastened by two plain linen cords, the outer tunic front made as continuous matte woven cloth with a short laced neck slit and hand-sewn seams, bare-headed, all clothing pulled over the head, a single small neck opening tied shut with two thick natural linen cords, entirely plain cloth across the chest, one standing figure with empty hands, [C-FULL]
```

#### `K-53` Dame Eleanor Reeve

**角色 id**：`char_player_eleanor_reeve`

**外貌**：`a 45-year-old woman, a visibly broad round face with full cheeks and a heavy rounded chin, warm tan skin, a short rounded nose, deep-set hazel eyes, sandy brown short curls above the jaw, visible fine forehead wrinkles and lines around the eyes, a short visibly stout heavyset build with a round waist and broad chest, wearing a dark umber wool riding surcoat over a quilted linen arming coat, a plain mail collar at the throat, a narrow leather belt, dark wool hose and worn calf-high riding boots, a short muted ochre wool shoulder cloak fastened by two plain linen cords, the outer tunic front made as continuous matte woven cloth with a short laced neck slit and hand-sewn seams, bare-headed, all clothing pulled over the head, a single small neck opening tied shut with two thick natural linen cords, entirely plain cloth across the chest`

```
[S], a 45-year-old woman, a visibly broad round face with full cheeks and a heavy rounded chin, warm tan skin, a short rounded nose, deep-set hazel eyes, sandy brown short curls above the jaw, visible fine forehead wrinkles and lines around the eyes, a short visibly stout heavyset build with a round waist and broad chest, wearing a dark umber wool riding surcoat over a quilted linen arming coat, a plain mail collar at the throat, a narrow leather belt, dark wool hose and worn calf-high riding boots, a short muted ochre wool shoulder cloak fastened by two plain linen cords, the outer tunic front made as continuous matte woven cloth with a short laced neck slit and hand-sewn seams, bare-headed, all clothing pulled over the head, a single small neck opening tied shut with two thick natural linen cords, entirely plain cloth across the chest, one standing figure with empty hands, [C-FULL]
```

#### `K-54` Dame Freya Weighhouse

**角色 id**：`char_player_freya_weighhouse`

**外貌**：`a 24-year-old woman, a broad weathered face and low cheekbones, ruddy pale skin, a straight narrow nose, alert amber-brown eyes, black hair in a single thick plait over one shoulder, a youthful unlined complexion, a short visibly stout heavyset build with a round waist and broad chest, wearing a smoky grey wool riding surcoat over a quilted linen arming coat, a plain mail collar at the throat, a narrow leather belt, dark wool hose and worn calf-high riding boots, a short faded olive wool cloak fastened by two plain linen cords, the outer tunic front made as continuous matte woven cloth with a short laced neck slit and hand-sewn seams, bare-headed, all clothing pulled over the head, a single small neck opening tied shut with two thick natural linen cords, entirely plain cloth across the chest`

```
[S], a 24-year-old woman, a broad weathered face and low cheekbones, ruddy pale skin, a straight narrow nose, alert amber-brown eyes, black hair in a single thick plait over one shoulder, a youthful unlined complexion, a short visibly stout heavyset build with a round waist and broad chest, wearing a smoky grey wool riding surcoat over a quilted linen arming coat, a plain mail collar at the throat, a narrow leather belt, dark wool hose and worn calf-high riding boots, a short faded olive wool cloak fastened by two plain linen cords, the outer tunic front made as continuous matte woven cloth with a short laced neck slit and hand-sewn seams, bare-headed, all clothing pulled over the head, a single small neck opening tied shut with two thick natural linen cords, entirely plain cloth across the chest, one standing figure with empty hands, [C-FULL]
```

#### `K-55` Dame Gisela Fenwick

**角色 id**：`char_player_gisela_fenwick`

**外貌**：`a 38-year-old woman, a long face with a rounded jaw, light olive skin, a wide nose with a low bridge, calm pale blue eyes, short uneven chestnut hair tucked behind the ears, visible fine forehead wrinkles and lines around the eyes, a short lean wiry build with thin arms and a narrow waist, wearing a deep olive wool riding surcoat over a quilted linen arming coat, a plain mail collar at the throat, a narrow leather belt, dark wool hose and worn calf-high riding boots, a plain dark brown wool mantle fastened by two plain linen cords, the outer tunic front made as continuous matte woven cloth with a short laced neck slit and hand-sewn seams, bare-headed, all clothing pulled over the head, a single small neck opening tied shut with two thick natural linen cords, entirely plain cloth across the chest`

```
[S], a 38-year-old woman, a long face with a rounded jaw, light olive skin, a wide nose with a low bridge, calm pale blue eyes, short uneven chestnut hair tucked behind the ears, visible fine forehead wrinkles and lines around the eyes, a short lean wiry build with thin arms and a narrow waist, wearing a deep olive wool riding surcoat over a quilted linen arming coat, a plain mail collar at the throat, a narrow leather belt, dark wool hose and worn calf-high riding boots, a plain dark brown wool mantle fastened by two plain linen cords, the outer tunic front made as continuous matte woven cloth with a short laced neck slit and hand-sewn seams, bare-headed, all clothing pulled over the head, a single small neck opening tied shut with two thick natural linen cords, entirely plain cloth across the chest, one standing figure with empty hands, [C-FULL]
```

#### `K-56` Dame Helena Harrow

**角色 id**：`char_player_helena_harrow`

**外貌**：`a 48-year-old woman, a very long narrow bony face with visibly hollow cheeks, ruddy pale skin, a slightly crooked nose, narrow dark brown eyes, black streaked with grey hair in a single thick plait over one shoulder, visible fine forehead wrinkles and lines around the eyes, a short compact muscular build with thick neck and broad forearms, wearing a smoky grey wool riding surcoat over a quilted linen arming coat, a plain mail collar at the throat, a narrow leather belt, dark wool hose and worn calf-high riding boots, a plain dark brown wool mantle fastened by two plain linen cords, the outer tunic front made as continuous matte woven cloth with a short laced neck slit and hand-sewn seams, bare-headed, all clothing pulled over the head, a single small neck opening tied shut with two thick natural linen cords, entirely plain cloth across the chest`

```
[S], a 48-year-old woman, a very long narrow bony face with visibly hollow cheeks, ruddy pale skin, a slightly crooked nose, narrow dark brown eyes, black streaked with grey hair in a single thick plait over one shoulder, visible fine forehead wrinkles and lines around the eyes, a short compact muscular build with thick neck and broad forearms, wearing a smoky grey wool riding surcoat over a quilted linen arming coat, a plain mail collar at the throat, a narrow leather belt, dark wool hose and worn calf-high riding boots, a plain dark brown wool mantle fastened by two plain linen cords, the outer tunic front made as continuous matte woven cloth with a short laced neck slit and hand-sewn seams, bare-headed, all clothing pulled over the head, a single small neck opening tied shut with two thick natural linen cords, entirely plain cloth across the chest, one standing figure with empty hands, [C-FULL]
```

#### `K-57` Dame Isolde Ashvale

**角色 id**：`char_player_isolde_ashvale`

**外貌**：`a 32-year-old woman, a visibly broad round face with full cheeks and a heavy rounded chin, light olive skin, a broad blunt nose, narrow dark brown eyes, chestnut hair braided close around the head, visible fine forehead wrinkles and lines around the eyes, a short compact muscular build with thick neck and broad forearms, wearing a muted oxblood red wool riding surcoat over a quilted linen arming coat, a plain mail collar at the throat, a narrow leather belt, dark wool hose and worn calf-high riding boots, a plain dark brown wool mantle fastened by two plain linen cords, the outer tunic front made as continuous matte woven cloth with a short laced neck slit and hand-sewn seams, bare-headed, all clothing pulled over the head, a single small neck opening tied shut with two thick natural linen cords, entirely plain cloth across the chest`

```
[S], a 32-year-old woman, a visibly broad round face with full cheeks and a heavy rounded chin, light olive skin, a broad blunt nose, narrow dark brown eyes, chestnut hair braided close around the head, visible fine forehead wrinkles and lines around the eyes, a short compact muscular build with thick neck and broad forearms, wearing a muted oxblood red wool riding surcoat over a quilted linen arming coat, a plain mail collar at the throat, a narrow leather belt, dark wool hose and worn calf-high riding boots, a plain dark brown wool mantle fastened by two plain linen cords, the outer tunic front made as continuous matte woven cloth with a short laced neck slit and hand-sewn seams, bare-headed, all clothing pulled over the head, a single small neck opening tied shut with two thick natural linen cords, entirely plain cloth across the chest, one standing figure with empty hands, [C-FULL]
```

#### `K-58` Dame Johanna Valorin

**角色 id**：`char_player_johanna_valorin`

**外貌**：`a 21-year-old woman, a long narrow face with high cheekbones, light olive skin, a long aquiline nose, hooded green eyes, chestnut short curls above the jaw, a youthful unlined complexion, a broad sturdy build, wearing a deep olive wool riding surcoat over a quilted linen arming coat, a plain mail collar at the throat, a narrow leather belt, dark wool hose and worn calf-high riding boots, a short muted ochre wool shoulder cloak fastened by two plain linen cords, the outer tunic front made as continuous matte woven cloth with a short laced neck slit and hand-sewn seams, bare-headed, all clothing pulled over the head, a single small neck opening tied shut with two thick natural linen cords, entirely plain cloth across the chest`

```
[S], a 21-year-old woman, a long narrow face with high cheekbones, light olive skin, a long aquiline nose, hooded green eyes, chestnut short curls above the jaw, a youthful unlined complexion, a broad sturdy build, wearing a deep olive wool riding surcoat over a quilted linen arming coat, a plain mail collar at the throat, a narrow leather belt, dark wool hose and worn calf-high riding boots, a short muted ochre wool shoulder cloak fastened by two plain linen cords, the outer tunic front made as continuous matte woven cloth with a short laced neck slit and hand-sewn seams, bare-headed, all clothing pulled over the head, a single small neck opening tied shut with two thick natural linen cords, entirely plain cloth across the chest, one standing figure with empty hands, [C-FULL]
```

#### `K-59` Dame Kateryn Malvern

**角色 id**：`char_player_kateryn_malvern`

**外貌**：`a 37-year-old woman, a long narrow face with high cheekbones, warm tan skin, a short rounded nose, narrow dark brown eyes, sandy brown hair braided back from a high forehead, visible fine forehead wrinkles and lines around the eyes, a short lean wiry build with thin arms and a narrow waist, wearing a faded russet wool riding surcoat over a quilted linen arming coat, a plain mail collar at the throat, a narrow leather belt, dark wool hose and worn calf-high riding boots, a short faded olive wool cloak fastened by two plain linen cords, the outer tunic front made as continuous matte woven cloth with a short laced neck slit and hand-sewn seams, bare-headed, all clothing pulled over the head, a single small neck opening tied shut with two thick natural linen cords, entirely plain cloth across the chest`

```
[S], a 37-year-old woman, a long narrow face with high cheekbones, warm tan skin, a short rounded nose, narrow dark brown eyes, sandy brown hair braided back from a high forehead, visible fine forehead wrinkles and lines around the eyes, a short lean wiry build with thin arms and a narrow waist, wearing a faded russet wool riding surcoat over a quilted linen arming coat, a plain mail collar at the throat, a narrow leather belt, dark wool hose and worn calf-high riding boots, a short faded olive wool cloak fastened by two plain linen cords, the outer tunic front made as continuous matte woven cloth with a short laced neck slit and hand-sewn seams, bare-headed, all clothing pulled over the head, a single small neck opening tied shut with two thick natural linen cords, entirely plain cloth across the chest, one standing figure with empty hands, [C-FULL]
```

#### `K-60` Dame Leonora O-kala

**角色 id**：`char_player_leonora_o_kala`

**外貌**：`a 53-year-old white European woman of the O-kala family with a fair weathered complexion, a visibly broad round face with full cheeks and a heavy rounded chin, fair skin, a broad blunt nose, narrow dark brown eyes, black streaked with grey hair braided close around the head, visible fine forehead wrinkles and lines around the eyes, a broad sturdy build, wearing a muted oxblood red wool riding surcoat over a quilted linen arming coat, a plain mail collar at the throat, a narrow leather belt, dark wool hose and worn calf-high riding boots, a short muted ochre wool shoulder cloak fastened by two plain linen cords, the outer tunic front made as continuous matte woven cloth with a short laced neck slit and hand-sewn seams, bare-headed, all clothing pulled over the head, a single small neck opening tied shut with two thick natural linen cords, entirely plain cloth across the chest`

```
[S], a 53-year-old white European woman of the O-kala family with a fair weathered complexion, a visibly broad round face with full cheeks and a heavy rounded chin, fair skin, a broad blunt nose, narrow dark brown eyes, black streaked with grey hair braided close around the head, visible fine forehead wrinkles and lines around the eyes, a broad sturdy build, wearing a muted oxblood red wool riding surcoat over a quilted linen arming coat, a plain mail collar at the throat, a narrow leather belt, dark wool hose and worn calf-high riding boots, a short muted ochre wool shoulder cloak fastened by two plain linen cords, the outer tunic front made as continuous matte woven cloth with a short laced neck slit and hand-sewn seams, bare-headed, all clothing pulled over the head, a single small neck opening tied shut with two thick natural linen cords, entirely plain cloth across the chest, one standing figure with empty hands, [C-FULL]
```

#### `K-61` Dame Maelis Reeve

**角色 id**：`char_player_maelis_reeve`

**外貌**：`a 50-year-old woman, a long face with a rounded jaw, warm tan skin, a slightly crooked nose, wide grey eyes, sandy brown streaked with grey hair in a single thick plait over one shoulder, visible fine forehead wrinkles and lines around the eyes, a broad sturdy build, wearing a dark umber wool riding surcoat over a quilted linen arming coat, a plain mail collar at the throat, a narrow leather belt, dark wool hose and worn calf-high riding boots, a plain dark brown wool mantle fastened by two plain linen cords, the outer tunic front made as continuous matte woven cloth with a short laced neck slit and hand-sewn seams, bare-headed, all clothing pulled over the head, a single small neck opening tied shut with two thick natural linen cords, entirely plain cloth across the chest`

```
[S], a 50-year-old woman, a long face with a rounded jaw, warm tan skin, a slightly crooked nose, wide grey eyes, sandy brown streaked with grey hair in a single thick plait over one shoulder, visible fine forehead wrinkles and lines around the eyes, a broad sturdy build, wearing a dark umber wool riding surcoat over a quilted linen arming coat, a plain mail collar at the throat, a narrow leather belt, dark wool hose and worn calf-high riding boots, a plain dark brown wool mantle fastened by two plain linen cords, the outer tunic front made as continuous matte woven cloth with a short laced neck slit and hand-sewn seams, bare-headed, all clothing pulled over the head, a single small neck opening tied shut with two thick natural linen cords, entirely plain cloth across the chest, one standing figure with empty hands, [C-FULL]
```

#### `K-62` Dame Nerissa Weighhouse

**角色 id**：`char_player_nerissa_weighhouse`

**外貌**：`a 42-year-old woman, a broad weathered face and low cheekbones, ruddy pale skin, a broad blunt nose, alert amber-brown eyes, black hair in a single thick plait over one shoulder, visible fine forehead wrinkles and lines around the eyes, a short lean wiry build with thin arms and a narrow waist, wearing a smoky grey wool riding surcoat over a quilted linen arming coat, a plain mail collar at the throat, a narrow leather belt, dark wool hose and worn calf-high riding boots, a short muted ochre wool shoulder cloak fastened by two plain linen cords, the outer tunic front made as continuous matte woven cloth with a short laced neck slit and hand-sewn seams, bare-headed, all clothing pulled over the head, a single small neck opening tied shut with two thick natural linen cords, entirely plain cloth across the chest`

```
[S], a 42-year-old woman, a broad weathered face and low cheekbones, ruddy pale skin, a broad blunt nose, alert amber-brown eyes, black hair in a single thick plait over one shoulder, visible fine forehead wrinkles and lines around the eyes, a short lean wiry build with thin arms and a narrow waist, wearing a smoky grey wool riding surcoat over a quilted linen arming coat, a plain mail collar at the throat, a narrow leather belt, dark wool hose and worn calf-high riding boots, a short muted ochre wool shoulder cloak fastened by two plain linen cords, the outer tunic front made as continuous matte woven cloth with a short laced neck slit and hand-sewn seams, bare-headed, all clothing pulled over the head, a single small neck opening tied shut with two thick natural linen cords, entirely plain cloth across the chest, one standing figure with empty hands, [C-FULL]
```

#### `K-63` Dame Odette Fenwick

**角色 id**：`char_player_odette_fenwick`

**外貌**：`a 38-year-old woman, a broad weathered face and low cheekbones, light olive skin, a straight narrow nose, alert amber-brown eyes, chestnut hair in a single thick plait over one shoulder, visible fine forehead wrinkles and lines around the eyes, a short visibly stout heavyset build with a round waist and broad chest, wearing a deep olive wool riding surcoat over a quilted linen arming coat, a plain mail collar at the throat, a narrow leather belt, dark wool hose and worn calf-high riding boots, a short muted ochre wool shoulder cloak fastened by two plain linen cords, the outer tunic front made as continuous matte woven cloth with a short laced neck slit and hand-sewn seams, bare-headed, all clothing pulled over the head, a single small neck opening tied shut with two thick natural linen cords, entirely plain cloth across the chest`

```
[S], a 38-year-old woman, a broad weathered face and low cheekbones, light olive skin, a straight narrow nose, alert amber-brown eyes, chestnut hair in a single thick plait over one shoulder, visible fine forehead wrinkles and lines around the eyes, a short visibly stout heavyset build with a round waist and broad chest, wearing a deep olive wool riding surcoat over a quilted linen arming coat, a plain mail collar at the throat, a narrow leather belt, dark wool hose and worn calf-high riding boots, a short muted ochre wool shoulder cloak fastened by two plain linen cords, the outer tunic front made as continuous matte woven cloth with a short laced neck slit and hand-sewn seams, bare-headed, all clothing pulled over the head, a single small neck opening tied shut with two thick natural linen cords, entirely plain cloth across the chest, one standing figure with empty hands, [C-FULL]
```

#### `K-64` Dame Philippa Harrow

**角色 id**：`char_player_philippa_harrow`

**外貌**：`a 35-year-old woman, an oval face with a wide forehead, ruddy pale skin, a short rounded nose, deep-set hazel eyes, black hair braided back from a high forehead, visible fine forehead wrinkles and lines around the eyes, a short visibly stout heavyset build with a round waist and broad chest, wearing a smoky grey wool riding surcoat over a quilted linen arming coat, a plain mail collar at the throat, a narrow leather belt, dark wool hose and worn calf-high riding boots, a short faded olive wool cloak fastened by two plain linen cords, the outer tunic front made as continuous matte woven cloth with a short laced neck slit and hand-sewn seams, bare-headed, all clothing pulled over the head, a single small neck opening tied shut with two thick natural linen cords, entirely plain cloth across the chest`

```
[S], a 35-year-old woman, an oval face with a wide forehead, ruddy pale skin, a short rounded nose, deep-set hazel eyes, black hair braided back from a high forehead, visible fine forehead wrinkles and lines around the eyes, a short visibly stout heavyset build with a round waist and broad chest, wearing a smoky grey wool riding surcoat over a quilted linen arming coat, a plain mail collar at the throat, a narrow leather belt, dark wool hose and worn calf-high riding boots, a short faded olive wool cloak fastened by two plain linen cords, the outer tunic front made as continuous matte woven cloth with a short laced neck slit and hand-sewn seams, bare-headed, all clothing pulled over the head, a single small neck opening tied shut with two thick natural linen cords, entirely plain cloth across the chest, one standing figure with empty hands, [C-FULL]
```

#### `K-65` Dame Rosamund Ashvale

**角色 id**：`char_player_rosamund_ashvale`

**外貌**：`a 63-year-old woman, a long narrow face with high cheekbones, light olive skin, a gently curved prominent nose, narrow dark brown eyes, silver-grey hair braided back from a high forehead, deep crow feet and pronounced lines around the mouth, a short lean wiry build with thin arms and a narrow waist, wearing a muted oxblood red wool riding surcoat over a quilted linen arming coat, a plain mail collar at the throat, a narrow leather belt, dark wool hose and worn calf-high riding boots, a short muted ochre wool shoulder cloak fastened by two plain linen cords, the outer tunic front made as continuous matte woven cloth with a short laced neck slit and hand-sewn seams, bare-headed, all clothing pulled over the head, a single small neck opening tied shut with two thick natural linen cords, entirely plain cloth across the chest`

```
[S], a 63-year-old woman, a long narrow face with high cheekbones, light olive skin, a gently curved prominent nose, narrow dark brown eyes, silver-grey hair braided back from a high forehead, deep crow feet and pronounced lines around the mouth, a short lean wiry build with thin arms and a narrow waist, wearing a muted oxblood red wool riding surcoat over a quilted linen arming coat, a plain mail collar at the throat, a narrow leather belt, dark wool hose and worn calf-high riding boots, a short muted ochre wool shoulder cloak fastened by two plain linen cords, the outer tunic front made as continuous matte woven cloth with a short laced neck slit and hand-sewn seams, bare-headed, all clothing pulled over the head, a single small neck opening tied shut with two thick natural linen cords, entirely plain cloth across the chest, one standing figure with empty hands, [C-FULL]
```

#### `K-66` Dame Sabina Valorin

**角色 id**：`char_player_sabina_valorin`

**外貌**：`a 34-year-old woman, an oval face with a wide forehead, light olive skin, a short rounded nose, deep-set hazel eyes, chestnut hair braided back from a high forehead, visible fine forehead wrinkles and lines around the eyes, a short visibly stout heavyset build with a round waist and broad chest, wearing a deep olive wool riding surcoat over a quilted linen arming coat, a plain mail collar at the throat, a narrow leather belt, dark wool hose and worn calf-high riding boots, a plain dark brown wool mantle fastened by two plain linen cords, the outer tunic front made as continuous matte woven cloth with a short laced neck slit and hand-sewn seams, bare-headed, all clothing pulled over the head, a single small neck opening tied shut with two thick natural linen cords, entirely plain cloth across the chest`

```
[S], a 34-year-old woman, an oval face with a wide forehead, light olive skin, a short rounded nose, deep-set hazel eyes, chestnut hair braided back from a high forehead, visible fine forehead wrinkles and lines around the eyes, a short visibly stout heavyset build with a round waist and broad chest, wearing a deep olive wool riding surcoat over a quilted linen arming coat, a plain mail collar at the throat, a narrow leather belt, dark wool hose and worn calf-high riding boots, a plain dark brown wool mantle fastened by two plain linen cords, the outer tunic front made as continuous matte woven cloth with a short laced neck slit and hand-sewn seams, bare-headed, all clothing pulled over the head, a single small neck opening tied shut with two thick natural linen cords, entirely plain cloth across the chest, one standing figure with empty hands, [C-FULL]
```

#### `K-67` Dame Sybilla Malvern

**角色 id**：`char_player_sybilla_malvern`

**外貌**：`a 35-year-old woman, an oval face with a wide forehead, warm tan skin, a short rounded nose, narrow dark brown eyes, sandy brown short curls above the jaw, visible fine forehead wrinkles and lines around the eyes, a broad sturdy build, wearing a faded russet wool riding surcoat over a quilted linen arming coat, a plain mail collar at the throat, a narrow leather belt, dark wool hose and worn calf-high riding boots, a short muted ochre wool shoulder cloak fastened by two plain linen cords, the outer tunic front made as continuous matte woven cloth with a short laced neck slit and hand-sewn seams, bare-headed, all clothing pulled over the head, a single small neck opening tied shut with two thick natural linen cords, entirely plain cloth across the chest`

```
[S], a 35-year-old woman, an oval face with a wide forehead, warm tan skin, a short rounded nose, narrow dark brown eyes, sandy brown short curls above the jaw, visible fine forehead wrinkles and lines around the eyes, a broad sturdy build, wearing a faded russet wool riding surcoat over a quilted linen arming coat, a plain mail collar at the throat, a narrow leather belt, dark wool hose and worn calf-high riding boots, a short muted ochre wool shoulder cloak fastened by two plain linen cords, the outer tunic front made as continuous matte woven cloth with a short laced neck slit and hand-sewn seams, bare-headed, all clothing pulled over the head, a single small neck opening tied shut with two thick natural linen cords, entirely plain cloth across the chest, one standing figure with empty hands, [C-FULL]
```

#### `K-68` Dame Theodora O-kala

**角色 id**：`char_player_theodora_o_kala`

**外貌**：`a 54-year-old white European woman of the O-kala family with a fair weathered complexion, a triangular heart-shaped face, wide forehead and a markedly pointed narrow chin, fair skin, a wide nose with a low bridge, alert amber-brown eyes, black streaked with grey short curls above the jaw, visible fine forehead wrinkles and lines around the eyes, a broad sturdy build, wearing a muted oxblood red wool riding surcoat over a quilted linen arming coat, a plain mail collar at the throat, a narrow leather belt, dark wool hose and worn calf-high riding boots, a plain dark brown wool mantle fastened by two plain linen cords, the outer tunic front made as continuous matte woven cloth with a short laced neck slit and hand-sewn seams, bare-headed, all clothing pulled over the head, a single small neck opening tied shut with two thick natural linen cords, entirely plain cloth across the chest`

```
[S], a 54-year-old white European woman of the O-kala family with a fair weathered complexion, a triangular heart-shaped face, wide forehead and a markedly pointed narrow chin, fair skin, a wide nose with a low bridge, alert amber-brown eyes, black streaked with grey short curls above the jaw, visible fine forehead wrinkles and lines around the eyes, a broad sturdy build, wearing a muted oxblood red wool riding surcoat over a quilted linen arming coat, a plain mail collar at the throat, a narrow leather belt, dark wool hose and worn calf-high riding boots, a plain dark brown wool mantle fastened by two plain linen cords, the outer tunic front made as continuous matte woven cloth with a short laced neck slit and hand-sewn seams, bare-headed, all clothing pulled over the head, a single small neck opening tied shut with two thick natural linen cords, entirely plain cloth across the chest, one standing figure with empty hands, [C-FULL]
```

#### `K-69` Dame Ursula Reeve

**角色 id**：`char_player_ursula_reeve`

**外貌**：`a 46-year-old woman, a very broad square jaw, a low forehead and thick heavy eyebrows, warm tan skin, a slightly crooked nose, deep-set hazel eyes, sandy brown hair in a single thick plait over one shoulder, visible fine forehead wrinkles and lines around the eyes, a short compact muscular build with thick neck and broad forearms, wearing a dark umber wool riding surcoat over a quilted linen arming coat, a plain mail collar at the throat, a narrow leather belt, dark wool hose and worn calf-high riding boots, a plain dark brown wool mantle fastened by two plain linen cords, the outer tunic front made as continuous matte woven cloth with a short laced neck slit and hand-sewn seams, bare-headed, all clothing pulled over the head, a single small neck opening tied shut with two thick natural linen cords, entirely plain cloth across the chest`

```
[S], a 46-year-old woman, a very broad square jaw, a low forehead and thick heavy eyebrows, warm tan skin, a slightly crooked nose, deep-set hazel eyes, sandy brown hair in a single thick plait over one shoulder, visible fine forehead wrinkles and lines around the eyes, a short compact muscular build with thick neck and broad forearms, wearing a dark umber wool riding surcoat over a quilted linen arming coat, a plain mail collar at the throat, a narrow leather belt, dark wool hose and worn calf-high riding boots, a plain dark brown wool mantle fastened by two plain linen cords, the outer tunic front made as continuous matte woven cloth with a short laced neck slit and hand-sewn seams, bare-headed, all clothing pulled over the head, a single small neck opening tied shut with two thick natural linen cords, entirely plain cloth across the chest, one standing figure with empty hands, [C-FULL]
```

#### `K-70` Dame Verena Weighhouse

**角色 id**：`char_player_verena_weighhouse`

**外貌**：`a 27-year-old woman, a broad weathered face and low cheekbones, ruddy pale skin, a long aquiline nose, calm pale blue eyes, black hair swept back into a plain low bun, a youthful unlined complexion, a short visibly stout heavyset build with a round waist and broad chest, wearing a smoky grey wool riding surcoat over a quilted linen arming coat, a plain mail collar at the throat, a narrow leather belt, dark wool hose and worn calf-high riding boots, a short faded olive wool cloak fastened by two plain linen cords, the outer tunic front made as continuous matte woven cloth with a short laced neck slit and hand-sewn seams, bare-headed, all clothing pulled over the head, a single small neck opening tied shut with two thick natural linen cords, entirely plain cloth across the chest`

```
[S], a 27-year-old woman, a broad weathered face and low cheekbones, ruddy pale skin, a long aquiline nose, calm pale blue eyes, black hair swept back into a plain low bun, a youthful unlined complexion, a short visibly stout heavyset build with a round waist and broad chest, wearing a smoky grey wool riding surcoat over a quilted linen arming coat, a plain mail collar at the throat, a narrow leather belt, dark wool hose and worn calf-high riding boots, a short faded olive wool cloak fastened by two plain linen cords, the outer tunic front made as continuous matte woven cloth with a short laced neck slit and hand-sewn seams, bare-headed, all clothing pulled over the head, a single small neck opening tied shut with two thick natural linen cords, entirely plain cloth across the chest, one standing figure with empty hands, [C-FULL]
```

#### `K-71` Dame Wilhelma Fenwick

**角色 id**：`char_player_wilhelma_fenwick`

**外貌**：`a 38-year-old woman, a blunt wide face with prominent cheekbones, light olive skin, a slightly crooked nose, alert amber-brown eyes, chestnut hair braided back from a high forehead, visible fine forehead wrinkles and lines around the eyes, a short lean wiry build with thin arms and a narrow waist, wearing a deep olive wool riding surcoat over a quilted linen arming coat, a plain mail collar at the throat, a narrow leather belt, dark wool hose and worn calf-high riding boots, a short muted ochre wool shoulder cloak fastened by two plain linen cords, the outer tunic front made as continuous matte woven cloth with a short laced neck slit and hand-sewn seams, bare-headed, all clothing pulled over the head, a single small neck opening tied shut with two thick natural linen cords, entirely plain cloth across the chest`

```
[S], a 38-year-old woman, a blunt wide face with prominent cheekbones, light olive skin, a slightly crooked nose, alert amber-brown eyes, chestnut hair braided back from a high forehead, visible fine forehead wrinkles and lines around the eyes, a short lean wiry build with thin arms and a narrow waist, wearing a deep olive wool riding surcoat over a quilted linen arming coat, a plain mail collar at the throat, a narrow leather belt, dark wool hose and worn calf-high riding boots, a short muted ochre wool shoulder cloak fastened by two plain linen cords, the outer tunic front made as continuous matte woven cloth with a short laced neck slit and hand-sewn seams, bare-headed, all clothing pulled over the head, a single small neck opening tied shut with two thick natural linen cords, entirely plain cloth across the chest, one standing figure with empty hands, [C-FULL]
```

#### `K-72` Dame Ysabel Harrow

**角色 id**：`char_player_ysabel_harrow`

**外貌**：`a 22-year-old woman, a visibly broad round face with full cheeks and a heavy rounded chin, ruddy pale skin, a wide nose with a low bridge, narrow dark brown eyes, black hair braided close around the head, a youthful unlined complexion, a short visibly stout heavyset build with a round waist and broad chest, wearing a smoky grey wool riding surcoat over a quilted linen arming coat, a plain mail collar at the throat, a narrow leather belt, dark wool hose and worn calf-high riding boots, a short muted ochre wool shoulder cloak fastened by two plain linen cords, the outer tunic front made as continuous matte woven cloth with a short laced neck slit and hand-sewn seams, bare-headed, all clothing pulled over the head, a single small neck opening tied shut with two thick natural linen cords, entirely plain cloth across the chest`

```
[S], a 22-year-old woman, a visibly broad round face with full cheeks and a heavy rounded chin, ruddy pale skin, a wide nose with a low bridge, narrow dark brown eyes, black hair braided close around the head, a youthful unlined complexion, a short visibly stout heavyset build with a round waist and broad chest, wearing a smoky grey wool riding surcoat over a quilted linen arming coat, a plain mail collar at the throat, a narrow leather belt, dark wool hose and worn calf-high riding boots, a short muted ochre wool shoulder cloak fastened by two plain linen cords, the outer tunic front made as continuous matte woven cloth with a short laced neck slit and hand-sewn seams, bare-headed, all clothing pulled over the head, a single small neck opening tied shut with two thick natural linen cords, entirely plain cloth across the chest, one standing figure with empty hands, [C-FULL]
```

#### `K-73` Ser Alaric Valorin

**角色 id**：`char_player_alaric_valorin`

**外貌**：`a 48-year-old man, a visibly broad round face with full cheeks and a heavy rounded chin, light olive skin, a broad blunt nose, hooded green eyes, visibly receding sparse chestnut streaked with grey hair cut short, a broad close-trimmed beard, visible fine forehead wrinkles and lines around the eyes, a short compact muscular build with thick neck and broad forearms, wearing a deep olive wool riding surcoat over a quilted linen arming coat, a plain mail collar at the throat, a narrow leather belt, dark wool hose and worn calf-high riding boots, a short muted ochre wool shoulder cloak fastened by two plain linen cords, the outer tunic front made as continuous matte woven cloth with a short laced neck slit and hand-sewn seams, bare-headed, all clothing pulled over the head, a single small neck opening tied shut with two thick natural linen cords, entirely plain cloth across the chest`

```
[S], a 48-year-old man, a visibly broad round face with full cheeks and a heavy rounded chin, light olive skin, a broad blunt nose, hooded green eyes, visibly receding sparse chestnut streaked with grey hair cut short, a broad close-trimmed beard, visible fine forehead wrinkles and lines around the eyes, a short compact muscular build with thick neck and broad forearms, wearing a deep olive wool riding surcoat over a quilted linen arming coat, a plain mail collar at the throat, a narrow leather belt, dark wool hose and worn calf-high riding boots, a short muted ochre wool shoulder cloak fastened by two plain linen cords, the outer tunic front made as continuous matte woven cloth with a short laced neck slit and hand-sewn seams, bare-headed, all clothing pulled over the head, a single small neck opening tied shut with two thick natural linen cords, entirely plain cloth across the chest, one standing figure with empty hands, [C-FULL]
```

#### `K-74` Ser Ansel Malvern

**角色 id**：`char_player_ansel_malvern`

**外貌**：`a 63-year-old man, a visibly broad round face with full cheeks and a heavy rounded chin, warm tan skin, a gently curved prominent nose, narrow dark brown eyes, short cropped silver-grey hair, a broad close-trimmed beard, deep crow feet and pronounced lines around the mouth, a broad sturdy build, wearing a faded russet wool riding surcoat over a quilted linen arming coat, a plain mail collar at the throat, a narrow leather belt, dark wool hose and worn calf-high riding boots, a short faded olive wool cloak fastened by two plain linen cords, the outer tunic front made as continuous matte woven cloth with a short laced neck slit and hand-sewn seams, bare-headed, all clothing pulled over the head, a single small neck opening tied shut with two thick natural linen cords, entirely plain cloth across the chest`

```
[S], a 63-year-old man, a visibly broad round face with full cheeks and a heavy rounded chin, warm tan skin, a gently curved prominent nose, narrow dark brown eyes, short cropped silver-grey hair, a broad close-trimmed beard, deep crow feet and pronounced lines around the mouth, a broad sturdy build, wearing a faded russet wool riding surcoat over a quilted linen arming coat, a plain mail collar at the throat, a narrow leather belt, dark wool hose and worn calf-high riding boots, a short faded olive wool cloak fastened by two plain linen cords, the outer tunic front made as continuous matte woven cloth with a short laced neck slit and hand-sewn seams, bare-headed, all clothing pulled over the head, a single small neck opening tied shut with two thick natural linen cords, entirely plain cloth across the chest, one standing figure with empty hands, [C-FULL]
```

#### `K-75` Ser Berengar O-kala

**角色 id**：`char_player_berengar_o_kala`

**外貌**：`a 58-year-old white European man of the O-kala family with a fair weathered complexion, a long face with a rounded jaw, fair skin, a short rounded nose, wide grey eyes, wavy black streaked with grey hair cut at the ears, a long thin moustache above a completely bare smooth chin, deep crow feet and pronounced lines around the mouth, a short visibly stout heavyset build with a round waist and broad chest, wearing a muted oxblood red wool riding surcoat over a quilted linen arming coat, a plain mail collar at the throat, a narrow leather belt, dark wool hose and worn calf-high riding boots, a plain dark brown wool mantle fastened by two plain linen cords, the outer tunic front made as continuous matte woven cloth with a short laced neck slit and hand-sewn seams, bare-headed, all clothing pulled over the head, a single small neck opening tied shut with two thick natural linen cords, entirely plain cloth across the chest`

```
[S], a 58-year-old white European man of the O-kala family with a fair weathered complexion, a long face with a rounded jaw, fair skin, a short rounded nose, wide grey eyes, wavy black streaked with grey hair cut at the ears, a long thin moustache above a completely bare smooth chin, deep crow feet and pronounced lines around the mouth, a short visibly stout heavyset build with a round waist and broad chest, wearing a muted oxblood red wool riding surcoat over a quilted linen arming coat, a plain mail collar at the throat, a narrow leather belt, dark wool hose and worn calf-high riding boots, a plain dark brown wool mantle fastened by two plain linen cords, the outer tunic front made as continuous matte woven cloth with a short laced neck slit and hand-sewn seams, bare-headed, all clothing pulled over the head, a single small neck opening tied shut with two thick natural linen cords, entirely plain cloth across the chest, one standing figure with empty hands, [C-FULL]
```

#### `K-76` Ser Cedric Reeve

**角色 id**：`char_player_cedric_reeve`

**外貌**：`a 57-year-old man, a very broad square jaw, a low forehead and thick heavy eyebrows, warm tan skin, a broad blunt nose, deep-set hazel eyes, wavy sandy brown streaked with grey hair cut at the ears, a short neat beard, deep crow feet and pronounced lines around the mouth, a short compact muscular build with thick neck and broad forearms, wearing a dark umber wool surcoat over a padded linen coat with a modest mail collar, a simple brown leather belt, dark wool hose and worn leather boots, a short muted ochre wool shoulder cloak fastened by two plain linen cords, the outer tunic front made as continuous matte woven cloth with a short laced neck slit and hand-sewn seams, bare-headed, all clothing pulled over the head, a single small neck opening tied shut with two thick natural linen cords, entirely plain cloth across the chest`

```
[S], a 57-year-old man, a very broad square jaw, a low forehead and thick heavy eyebrows, warm tan skin, a broad blunt nose, deep-set hazel eyes, wavy sandy brown streaked with grey hair cut at the ears, a short neat beard, deep crow feet and pronounced lines around the mouth, a short compact muscular build with thick neck and broad forearms, wearing a dark umber wool surcoat over a padded linen coat with a modest mail collar, a simple brown leather belt, dark wool hose and worn leather boots, a short muted ochre wool shoulder cloak fastened by two plain linen cords, the outer tunic front made as continuous matte woven cloth with a short laced neck slit and hand-sewn seams, bare-headed, all clothing pulled over the head, a single small neck opening tied shut with two thick natural linen cords, entirely plain cloth across the chest, one standing figure with empty hands, [C-FULL]
```

#### `K-77` Ser Dorian Weighhouse

**角色 id**：`char_player_dorian_weighhouse`

**外貌**：`a 33-year-old man, a compact face and a small cleft chin, ruddy pale skin, a wide nose with a low bridge, wide grey eyes, straight black hair to the jaw, a broad close-trimmed beard, visible fine forehead wrinkles and lines around the eyes, a broad sturdy build, wearing a short smoky grey wool hooded cape laid back from the head over a simple brown wool tunic, a plain cord belt, dark hose and soft weathered leather shoes, a short muted ochre wool shoulder cloak fastened by two plain linen cords, the outer tunic front made as continuous matte woven cloth with a short laced neck slit and hand-sewn seams, bare-headed, all clothing pulled over the head, a single small neck opening tied shut with two thick natural linen cords, entirely plain cloth across the chest`

```
[S], a 33-year-old man, a compact face and a small cleft chin, ruddy pale skin, a wide nose with a low bridge, wide grey eyes, straight black hair to the jaw, a broad close-trimmed beard, visible fine forehead wrinkles and lines around the eyes, a broad sturdy build, wearing a short smoky grey wool hooded cape laid back from the head over a simple brown wool tunic, a plain cord belt, dark hose and soft weathered leather shoes, a short muted ochre wool shoulder cloak fastened by two plain linen cords, the outer tunic front made as continuous matte woven cloth with a short laced neck slit and hand-sewn seams, bare-headed, all clothing pulled over the head, a single small neck opening tied shut with two thick natural linen cords, entirely plain cloth across the chest, one standing figure with empty hands, [C-FULL]
```

#### `K-78` Ser Edric Fenwick

**角色 id**：`char_player_edric_fenwick`

**外貌**：`a 21-year-old man, a very long narrow bony face with visibly hollow cheeks, light olive skin, a long aquiline nose, deep-set hazel eyes, straight chestnut hair to the jaw, a long thin moustache above a completely bare smooth chin, a youthful unlined complexion, a short visibly stout heavyset build with a round waist and broad chest, wearing a short deep olive wool hooded cape laid back from the head over a simple brown wool tunic, a plain cord belt, dark hose and soft weathered leather shoes, a plain dark brown wool mantle fastened by two plain linen cords, the outer tunic front made as continuous matte woven cloth with a short laced neck slit and hand-sewn seams, bare-headed, all clothing pulled over the head, a single small neck opening tied shut with two thick natural linen cords, entirely plain cloth across the chest`

```
[S], a 21-year-old man, a very long narrow bony face with visibly hollow cheeks, light olive skin, a long aquiline nose, deep-set hazel eyes, straight chestnut hair to the jaw, a long thin moustache above a completely bare smooth chin, a youthful unlined complexion, a short visibly stout heavyset build with a round waist and broad chest, wearing a short deep olive wool hooded cape laid back from the head over a simple brown wool tunic, a plain cord belt, dark hose and soft weathered leather shoes, a plain dark brown wool mantle fastened by two plain linen cords, the outer tunic front made as continuous matte woven cloth with a short laced neck slit and hand-sewn seams, bare-headed, all clothing pulled over the head, a single small neck opening tied shut with two thick natural linen cords, entirely plain cloth across the chest, one standing figure with empty hands, [C-FULL]
```

#### `K-79` Ser Emrys Harrow

**角色 id**：`char_player_emrys_harrow`

**外貌**：`a 40-year-old man, a very long narrow bony face with visibly hollow cheeks, ruddy pale skin, a long aquiline nose, hooded green eyes, rough black hair brushed back from the forehead, rough stubble, visible fine forehead wrinkles and lines around the eyes, a broad sturdy build, wearing a smoky grey wool surcoat over a padded linen coat with a modest mail collar, a simple brown leather belt, dark wool hose and worn leather boots, a short muted ochre wool shoulder cloak fastened by two plain linen cords, the outer tunic front made as continuous matte woven cloth with a short laced neck slit and hand-sewn seams, bare-headed, all clothing pulled over the head, a single small neck opening tied shut with two thick natural linen cords, entirely plain cloth across the chest`

```
[S], a 40-year-old man, a very long narrow bony face with visibly hollow cheeks, ruddy pale skin, a long aquiline nose, hooded green eyes, rough black hair brushed back from the forehead, rough stubble, visible fine forehead wrinkles and lines around the eyes, a broad sturdy build, wearing a smoky grey wool surcoat over a padded linen coat with a modest mail collar, a simple brown leather belt, dark wool hose and worn leather boots, a short muted ochre wool shoulder cloak fastened by two plain linen cords, the outer tunic front made as continuous matte woven cloth with a short laced neck slit and hand-sewn seams, bare-headed, all clothing pulled over the head, a single small neck opening tied shut with two thick natural linen cords, entirely plain cloth across the chest, one standing figure with empty hands, [C-FULL]
```

#### `K-80` Ser Florian Ashvale

**角色 id**：`char_player_florian_ashvale`

**外貌**：`a 59-year-old man, a long face with a rounded jaw, light olive skin, a gently curved prominent nose, alert amber-brown eyes, straight chestnut streaked with grey hair to the jaw, a broad close-trimmed beard, deep crow feet and pronounced lines around the mouth, a short visibly stout heavyset build with a round waist and broad chest, wearing a muted oxblood red wool surcoat over a padded linen coat with a modest mail collar, a simple brown leather belt, dark wool hose and worn leather boots, a short muted ochre wool shoulder cloak fastened by two plain linen cords, the outer tunic front made as continuous matte woven cloth with a short laced neck slit and hand-sewn seams, bare-headed, all clothing pulled over the head, a single small neck opening tied shut with two thick natural linen cords, entirely plain cloth across the chest`

```
[S], a 59-year-old man, a long face with a rounded jaw, light olive skin, a gently curved prominent nose, alert amber-brown eyes, straight chestnut streaked with grey hair to the jaw, a broad close-trimmed beard, deep crow feet and pronounced lines around the mouth, a short visibly stout heavyset build with a round waist and broad chest, wearing a muted oxblood red wool surcoat over a padded linen coat with a modest mail collar, a simple brown leather belt, dark wool hose and worn leather boots, a short muted ochre wool shoulder cloak fastened by two plain linen cords, the outer tunic front made as continuous matte woven cloth with a short laced neck slit and hand-sewn seams, bare-headed, all clothing pulled over the head, a single small neck opening tied shut with two thick natural linen cords, entirely plain cloth across the chest, one standing figure with empty hands, [C-FULL]
```

#### `K-81` Ser Gareth Valorin

**角色 id**：`char_player_gareth_valorin`

**外貌**：`a 28-year-old man, an oval face with a wide forehead, light olive skin, a wide nose with a low bridge, narrow dark brown eyes, chestnut close-cut curls, a long thin moustache above a completely bare smooth chin, a youthful unlined complexion, a short lean wiry build with thin arms and a narrow waist, wearing a deep olive wool surcoat over a padded linen coat with a modest mail collar, a simple brown leather belt, dark wool hose and worn leather boots, a short muted ochre wool shoulder cloak fastened by two plain linen cords, the outer tunic front made as continuous matte woven cloth with a short laced neck slit and hand-sewn seams, bare-headed, all clothing pulled over the head, a single small neck opening tied shut with two thick natural linen cords, entirely plain cloth across the chest`

```
[S], a 28-year-old man, an oval face with a wide forehead, light olive skin, a wide nose with a low bridge, narrow dark brown eyes, chestnut close-cut curls, a long thin moustache above a completely bare smooth chin, a youthful unlined complexion, a short lean wiry build with thin arms and a narrow waist, wearing a deep olive wool surcoat over a padded linen coat with a modest mail collar, a simple brown leather belt, dark wool hose and worn leather boots, a short muted ochre wool shoulder cloak fastened by two plain linen cords, the outer tunic front made as continuous matte woven cloth with a short laced neck slit and hand-sewn seams, bare-headed, all clothing pulled over the head, a single small neck opening tied shut with two thick natural linen cords, entirely plain cloth across the chest, one standing figure with empty hands, [C-FULL]
```

#### `K-82` Ser Hadrian Malvern

**角色 id**：`char_player_hadrian_malvern`

**外貌**：`a 44-year-old man, a long narrow face with high cheekbones, warm tan skin, a straight narrow nose, narrow dark brown eyes, visibly receding sparse sandy brown hair cut short, rough stubble, visible fine forehead wrinkles and lines around the eyes, a broad sturdy build, wearing a faded russet wool surcoat over a padded linen coat with a modest mail collar, a simple brown leather belt, dark wool hose and worn leather boots, a plain dark brown wool mantle fastened by two plain linen cords, the outer tunic front made as continuous matte woven cloth with a short laced neck slit and hand-sewn seams, bare-headed, all clothing pulled over the head, a single small neck opening tied shut with two thick natural linen cords, entirely plain cloth across the chest`

```
[S], a 44-year-old man, a long narrow face with high cheekbones, warm tan skin, a straight narrow nose, narrow dark brown eyes, visibly receding sparse sandy brown hair cut short, rough stubble, visible fine forehead wrinkles and lines around the eyes, a broad sturdy build, wearing a faded russet wool surcoat over a padded linen coat with a modest mail collar, a simple brown leather belt, dark wool hose and worn leather boots, a plain dark brown wool mantle fastened by two plain linen cords, the outer tunic front made as continuous matte woven cloth with a short laced neck slit and hand-sewn seams, bare-headed, all clothing pulled over the head, a single small neck opening tied shut with two thick natural linen cords, entirely plain cloth across the chest, one standing figure with empty hands, [C-FULL]
```

#### `K-83` Ser Alaric Blackreed

**角色 id**：`char_raider_alaric_blackreed`

**外貌**：`a 45-year-old man, a very broad square jaw, a low forehead and thick heavy eyebrows, ruddy pale skin, a straight narrow nose, deep-set hazel eyes, wavy black hair cut at the ears, smooth bare cheeks and a smooth bare chin, no beard or moustache, visible fine forehead wrinkles and lines around the eyes, a broad sturdy build, wearing a slate blue wool surcoat over a padded linen coat with a modest mail collar, a simple brown leather belt, dark wool hose and worn leather boots, a plain dark brown wool mantle fastened by two plain linen cords, the outer tunic front made as continuous matte woven cloth with a short laced neck slit and hand-sewn seams, bare-headed, all clothing pulled over the head, a single small neck opening tied shut with two thick natural linen cords, entirely plain cloth across the chest`

```
[S], a 45-year-old man, a very broad square jaw, a low forehead and thick heavy eyebrows, ruddy pale skin, a straight narrow nose, deep-set hazel eyes, wavy black hair cut at the ears, smooth bare cheeks and a smooth bare chin, no beard or moustache, visible fine forehead wrinkles and lines around the eyes, a broad sturdy build, wearing a slate blue wool surcoat over a padded linen coat with a modest mail collar, a simple brown leather belt, dark wool hose and worn leather boots, a plain dark brown wool mantle fastened by two plain linen cords, the outer tunic front made as continuous matte woven cloth with a short laced neck slit and hand-sewn seams, bare-headed, all clothing pulled over the head, a single small neck opening tied shut with two thick natural linen cords, entirely plain cloth across the chest, one standing figure with empty hands, [C-FULL]
```

#### `K-84` Ser Ansel Thornmere

**角色 id**：`char_raider_ansel_thornmere`

**外貌**：`a 37-year-old man, an oval face with a wide forehead, fair freckled skin, a broad blunt nose, deep-set hazel eyes, visibly receding sparse dark brown hair cut short, smooth bare cheeks and a smooth bare chin, no beard or moustache, visible fine forehead wrinkles and lines around the eyes, a short lean wiry build with thin arms and a narrow waist, wearing a ochre brown wool surcoat over a padded linen coat with a modest mail collar, a simple brown leather belt, dark wool hose and worn leather boots, a short faded olive wool cloak fastened by two plain linen cords, the outer tunic front made as continuous matte woven cloth with a short laced neck slit and hand-sewn seams, bare-headed, all clothing pulled over the head, a single small neck opening tied shut with two thick natural linen cords, entirely plain cloth across the chest`

```
[S], a 37-year-old man, an oval face with a wide forehead, fair freckled skin, a broad blunt nose, deep-set hazel eyes, visibly receding sparse dark brown hair cut short, smooth bare cheeks and a smooth bare chin, no beard or moustache, visible fine forehead wrinkles and lines around the eyes, a short lean wiry build with thin arms and a narrow waist, wearing a ochre brown wool surcoat over a padded linen coat with a modest mail collar, a simple brown leather belt, dark wool hose and worn leather boots, a short faded olive wool cloak fastened by two plain linen cords, the outer tunic front made as continuous matte woven cloth with a short laced neck slit and hand-sewn seams, bare-headed, all clothing pulled over the head, a single small neck opening tied shut with two thick natural linen cords, entirely plain cloth across the chest, one standing figure with empty hands, [C-FULL]
```

#### `K-85` Ser Berengar Duskfen

**角色 id**：`char_raider_berengar_duskfen`

**外貌**：`a 48-year-old man, an oval face with a wide forehead, fair freckled skin, a wide nose with a low bridge, narrow dark brown eyes, dark brown streaked with grey close-cut curls, a long thin moustache above a completely bare smooth chin, visible fine forehead wrinkles and lines around the eyes, a short compact muscular build with thick neck and broad forearms, wearing a ochre brown wool surcoat over a padded linen coat with a modest mail collar, a simple brown leather belt, dark wool hose and worn leather boots, a short faded olive wool cloak fastened by two plain linen cords, the outer tunic front made as continuous matte woven cloth with a short laced neck slit and hand-sewn seams, bare-headed, all clothing pulled over the head, a single small neck opening tied shut with two thick natural linen cords, entirely plain cloth across the chest`

```
[S], a 48-year-old man, an oval face with a wide forehead, fair freckled skin, a wide nose with a low bridge, narrow dark brown eyes, dark brown streaked with grey close-cut curls, a long thin moustache above a completely bare smooth chin, visible fine forehead wrinkles and lines around the eyes, a short compact muscular build with thick neck and broad forearms, wearing a ochre brown wool surcoat over a padded linen coat with a modest mail collar, a simple brown leather belt, dark wool hose and worn leather boots, a short faded olive wool cloak fastened by two plain linen cords, the outer tunic front made as continuous matte woven cloth with a short laced neck slit and hand-sewn seams, bare-headed, all clothing pulled over the head, a single small neck opening tied shut with two thick natural linen cords, entirely plain cloth across the chest, one standing figure with empty hands, [C-FULL]
```

#### `K-86` Ser Cedric Wychford

**角色 id**：`char_raider_cedric_wychford`

**外貌**：`a 56-year-old man, a very broad square jaw, a low forehead and thick heavy eyebrows, warm tan skin, a short rounded nose, deep-set hazel eyes, wavy sandy brown streaked with grey hair cut at the ears, smooth bare cheeks and a smooth bare chin, no beard or moustache, deep crow feet and pronounced lines around the mouth, a short lean wiry build with thin arms and a narrow waist, wearing a faded russet wool surcoat over a padded linen coat with a modest mail collar, a simple brown leather belt, dark wool hose and worn leather boots, a short muted ochre wool shoulder cloak fastened by two plain linen cords, the outer tunic front made as continuous matte woven cloth with a short laced neck slit and hand-sewn seams, bare-headed, all clothing pulled over the head, a single small neck opening tied shut with two thick natural linen cords, entirely plain cloth across the chest`

```
[S], a 56-year-old man, a very broad square jaw, a low forehead and thick heavy eyebrows, warm tan skin, a short rounded nose, deep-set hazel eyes, wavy sandy brown streaked with grey hair cut at the ears, smooth bare cheeks and a smooth bare chin, no beard or moustache, deep crow feet and pronounced lines around the mouth, a short lean wiry build with thin arms and a narrow waist, wearing a faded russet wool surcoat over a padded linen coat with a modest mail collar, a simple brown leather belt, dark wool hose and worn leather boots, a short muted ochre wool shoulder cloak fastened by two plain linen cords, the outer tunic front made as continuous matte woven cloth with a short laced neck slit and hand-sewn seams, bare-headed, all clothing pulled over the head, a single small neck opening tied shut with two thick natural linen cords, entirely plain cloth across the chest, one standing figure with empty hands, [C-FULL]
```

#### `K-87` Ser Dorian Merewick

**角色 id**：`char_raider_dorian_merewick`

**外貌**：`a 34-year-old man, a triangular heart-shaped face, wide forehead and a markedly pointed narrow chin, fair freckled skin, a straight narrow nose, wide grey eyes, short cropped dark brown hair, a long thin moustache above a completely bare smooth chin, visible fine forehead wrinkles and lines around the eyes, a short compact muscular build with thick neck and broad forearms, wearing a moss green wool surcoat over a padded linen coat with a modest mail collar, a simple brown leather belt, dark wool hose and worn leather boots, a short muted ochre wool shoulder cloak fastened by two plain linen cords, the outer tunic front made as continuous matte woven cloth with a short laced neck slit and hand-sewn seams, bare-headed, all clothing pulled over the head, a single small neck opening tied shut with two thick natural linen cords, entirely plain cloth across the chest`

```
[S], a 34-year-old man, a triangular heart-shaped face, wide forehead and a markedly pointed narrow chin, fair freckled skin, a straight narrow nose, wide grey eyes, short cropped dark brown hair, a long thin moustache above a completely bare smooth chin, visible fine forehead wrinkles and lines around the eyes, a short compact muscular build with thick neck and broad forearms, wearing a moss green wool surcoat over a padded linen coat with a modest mail collar, a simple brown leather belt, dark wool hose and worn leather boots, a short muted ochre wool shoulder cloak fastened by two plain linen cords, the outer tunic front made as continuous matte woven cloth with a short laced neck slit and hand-sewn seams, bare-headed, all clothing pulled over the head, a single small neck opening tied shut with two thick natural linen cords, entirely plain cloth across the chest, one standing figure with empty hands, [C-FULL]
```

#### `K-88` Ser Edric Crowhurst

**角色 id**：`char_raider_edric_crowhurst`

**外貌**：`a 61-year-old man, a long narrow face with high cheekbones, warm tan skin, a gently curved prominent nose, hooded green eyes, silver-grey close-cut curls, rough stubble, deep crow feet and pronounced lines around the mouth, a broad sturdy build, wearing a dark umber wool surcoat over a padded linen coat with a modest mail collar, a simple brown leather belt, dark wool hose and worn leather boots, a short faded olive wool cloak fastened by two plain linen cords, the outer tunic front made as continuous matte woven cloth with a short laced neck slit and hand-sewn seams, bare-headed, all clothing pulled over the head, a single small neck opening tied shut with two thick natural linen cords, entirely plain cloth across the chest`

```
[S], a 61-year-old man, a long narrow face with high cheekbones, warm tan skin, a gently curved prominent nose, hooded green eyes, silver-grey close-cut curls, rough stubble, deep crow feet and pronounced lines around the mouth, a broad sturdy build, wearing a dark umber wool surcoat over a padded linen coat with a modest mail collar, a simple brown leather belt, dark wool hose and worn leather boots, a short faded olive wool cloak fastened by two plain linen cords, the outer tunic front made as continuous matte woven cloth with a short laced neck slit and hand-sewn seams, bare-headed, all clothing pulled over the head, a single small neck opening tied shut with two thick natural linen cords, entirely plain cloth across the chest, one standing figure with empty hands, [C-FULL]
```

#### `K-89` Ser Emrys Reedmere

**角色 id**：`char_raider_emrys_reedmere`

**外貌**：`a 39-year-old man, a long face with a rounded jaw, ruddy pale skin, a long aquiline nose, alert amber-brown eyes, straight black hair to the jaw, smooth bare cheeks and a smooth bare chin, no beard or moustache, visible fine forehead wrinkles and lines around the eyes, a short visibly stout heavyset build with a round waist and broad chest, wearing a slate blue wool surcoat over a padded linen coat with a modest mail collar, a simple brown leather belt, dark wool hose and worn leather boots, a plain dark brown wool mantle fastened by two plain linen cords, the outer tunic front made as continuous matte woven cloth with a short laced neck slit and hand-sewn seams, bare-headed, all clothing pulled over the head, a single small neck opening tied shut with two thick natural linen cords, entirely plain cloth across the chest`

```
[S], a 39-year-old man, a long face with a rounded jaw, ruddy pale skin, a long aquiline nose, alert amber-brown eyes, straight black hair to the jaw, smooth bare cheeks and a smooth bare chin, no beard or moustache, visible fine forehead wrinkles and lines around the eyes, a short visibly stout heavyset build with a round waist and broad chest, wearing a slate blue wool surcoat over a padded linen coat with a modest mail collar, a simple brown leather belt, dark wool hose and worn leather boots, a plain dark brown wool mantle fastened by two plain linen cords, the outer tunic front made as continuous matte woven cloth with a short laced neck slit and hand-sewn seams, bare-headed, all clothing pulled over the head, a single small neck opening tied shut with two thick natural linen cords, entirely plain cloth across the chest, one standing figure with empty hands, [C-FULL]
```

#### `K-90` Ser Florian Ashenholt

**角色 id**：`char_raider_florian_ashenholt`

**外貌**：`a 23-year-old man, a triangular heart-shaped face, wide forehead and a markedly pointed narrow chin, fair freckled skin, a long aquiline nose, wide grey eyes, short cropped dark brown hair, rough stubble, a youthful unlined complexion, a noticeably tall thin build with narrow shoulders and long limbs, wearing a moss green wool surcoat over a padded linen coat with a modest mail collar, a simple brown leather belt, dark wool hose and worn leather boots, a short faded olive wool cloak fastened by two plain linen cords, the outer tunic front made as continuous matte woven cloth with a short laced neck slit and hand-sewn seams, bare-headed, all clothing pulled over the head, a single small neck opening tied shut with two thick natural linen cords, entirely plain cloth across the chest`

```
[S], a 23-year-old man, a triangular heart-shaped face, wide forehead and a markedly pointed narrow chin, fair freckled skin, a long aquiline nose, wide grey eyes, short cropped dark brown hair, rough stubble, a youthful unlined complexion, a noticeably tall thin build with narrow shoulders and long limbs, wearing a moss green wool surcoat over a padded linen coat with a modest mail collar, a simple brown leather belt, dark wool hose and worn leather boots, a short faded olive wool cloak fastened by two plain linen cords, the outer tunic front made as continuous matte woven cloth with a short laced neck slit and hand-sewn seams, bare-headed, all clothing pulled over the head, a single small neck opening tied shut with two thick natural linen cords, entirely plain cloth across the chest, one standing figure with empty hands, [C-FULL]
```

#### `K-91` Ser Gareth Blackreed

**角色 id**：`char_raider_gareth_blackreed`

**外貌**：`a 32-year-old man, a visibly broad round face with full cheeks and a heavy rounded chin, ruddy pale skin, a long aquiline nose, hooded green eyes, visibly receding sparse black hair cut short, rough stubble, visible fine forehead wrinkles and lines around the eyes, a noticeably tall thin build with narrow shoulders and long limbs, wearing a slate blue wool surcoat over a padded linen coat with a modest mail collar, a simple brown leather belt, dark wool hose and worn leather boots, a short muted ochre wool shoulder cloak fastened by two plain linen cords, the outer tunic front made as continuous matte woven cloth with a short laced neck slit and hand-sewn seams, bare-headed, all clothing pulled over the head, a single small neck opening tied shut with two thick natural linen cords, entirely plain cloth across the chest`

```
[S], a 32-year-old man, a visibly broad round face with full cheeks and a heavy rounded chin, ruddy pale skin, a long aquiline nose, hooded green eyes, visibly receding sparse black hair cut short, rough stubble, visible fine forehead wrinkles and lines around the eyes, a noticeably tall thin build with narrow shoulders and long limbs, wearing a slate blue wool surcoat over a padded linen coat with a modest mail collar, a simple brown leather belt, dark wool hose and worn leather boots, a short muted ochre wool shoulder cloak fastened by two plain linen cords, the outer tunic front made as continuous matte woven cloth with a short laced neck slit and hand-sewn seams, bare-headed, all clothing pulled over the head, a single small neck opening tied shut with two thick natural linen cords, entirely plain cloth across the chest, one standing figure with empty hands, [C-FULL]
```

#### `K-92` Ser Hadrian Thornmere

**角色 id**：`char_raider_hadrian_thornmere`

**外貌**：`a 52-year-old man, a broad weathered face and low cheekbones, fair freckled skin, a wide nose with a low bridge, wide grey eyes, rough dark brown streaked with grey hair brushed back from the forehead, a short neat beard, visible fine forehead wrinkles and lines around the eyes, a broad sturdy build, wearing a ochre brown wool surcoat over a padded linen coat with a modest mail collar, a simple brown leather belt, dark wool hose and worn leather boots, a plain dark brown wool mantle fastened by two plain linen cords, the outer tunic front made as continuous matte woven cloth with a short laced neck slit and hand-sewn seams, bare-headed, all clothing pulled over the head, a single small neck opening tied shut with two thick natural linen cords, entirely plain cloth across the chest`

```
[S], a 52-year-old man, a broad weathered face and low cheekbones, fair freckled skin, a wide nose with a low bridge, wide grey eyes, rough dark brown streaked with grey hair brushed back from the forehead, a short neat beard, visible fine forehead wrinkles and lines around the eyes, a broad sturdy build, wearing a ochre brown wool surcoat over a padded linen coat with a modest mail collar, a simple brown leather belt, dark wool hose and worn leather boots, a plain dark brown wool mantle fastened by two plain linen cords, the outer tunic front made as continuous matte woven cloth with a short laced neck slit and hand-sewn seams, bare-headed, all clothing pulled over the head, a single small neck opening tied shut with two thick natural linen cords, entirely plain cloth across the chest, one standing figure with empty hands, [C-FULL]
```

#### `K-93` Ser Ivo Duskfen

**角色 id**：`char_raider_ivo_duskfen`

**外貌**：`a 49-year-old man, a broad weathered face and low cheekbones, fair freckled skin, a straight narrow nose, calm pale blue eyes, straight dark brown streaked with grey hair to the jaw, smooth bare cheeks and a smooth bare chin, no beard or moustache, visible fine forehead wrinkles and lines around the eyes, a short compact muscular build with thick neck and broad forearms, wearing a ochre brown wool surcoat over a padded linen coat with a modest mail collar, a simple brown leather belt, dark wool hose and worn leather boots, a plain dark brown wool mantle fastened by two plain linen cords, the outer tunic front made as continuous matte woven cloth with a short laced neck slit and hand-sewn seams, bare-headed, all clothing pulled over the head, a single small neck opening tied shut with two thick natural linen cords, entirely plain cloth across the chest`

```
[S], a 49-year-old man, a broad weathered face and low cheekbones, fair freckled skin, a straight narrow nose, calm pale blue eyes, straight dark brown streaked with grey hair to the jaw, smooth bare cheeks and a smooth bare chin, no beard or moustache, visible fine forehead wrinkles and lines around the eyes, a short compact muscular build with thick neck and broad forearms, wearing a ochre brown wool surcoat over a padded linen coat with a modest mail collar, a simple brown leather belt, dark wool hose and worn leather boots, a plain dark brown wool mantle fastened by two plain linen cords, the outer tunic front made as continuous matte woven cloth with a short laced neck slit and hand-sewn seams, bare-headed, all clothing pulled over the head, a single small neck opening tied shut with two thick natural linen cords, entirely plain cloth across the chest, one standing figure with empty hands, [C-FULL]
```

#### `K-94` Ser Jasper Wychford

**角色 id**：`char_raider_jasper_wychford`

**外貌**：`a 44-year-old man, a long face with a rounded jaw, warm tan skin, a gently curved prominent nose, wide grey eyes, wavy sandy brown hair cut at the ears, a short neat beard, visible fine forehead wrinkles and lines around the eyes, a short compact muscular build with thick neck and broad forearms, wearing a faded russet wool surcoat over a padded linen coat with a modest mail collar, a simple brown leather belt, dark wool hose and worn leather boots, a short faded olive wool cloak fastened by two plain linen cords, the outer tunic front made as continuous matte woven cloth with a short laced neck slit and hand-sewn seams, bare-headed, all clothing pulled over the head, a single small neck opening tied shut with two thick natural linen cords, entirely plain cloth across the chest`

```
[S], a 44-year-old man, a long face with a rounded jaw, warm tan skin, a gently curved prominent nose, wide grey eyes, wavy sandy brown hair cut at the ears, a short neat beard, visible fine forehead wrinkles and lines around the eyes, a short compact muscular build with thick neck and broad forearms, wearing a faded russet wool surcoat over a padded linen coat with a modest mail collar, a simple brown leather belt, dark wool hose and worn leather boots, a short faded olive wool cloak fastened by two plain linen cords, the outer tunic front made as continuous matte woven cloth with a short laced neck slit and hand-sewn seams, bare-headed, all clothing pulled over the head, a single small neck opening tied shut with two thick natural linen cords, entirely plain cloth across the chest, one standing figure with empty hands, [C-FULL]
```

#### `K-95` Ser Leofric Merewick

**角色 id**：`char_raider_leofric_merewick`

**外貌**：`a 21-year-old man, an oval face with a wide forehead, fair freckled skin, a broad blunt nose, hooded green eyes, short cropped dark brown hair, a long thin moustache above a completely bare smooth chin, a youthful unlined complexion, a short visibly stout heavyset build with a round waist and broad chest, wearing a moss green wool surcoat over a padded linen coat with a modest mail collar, a simple brown leather belt, dark wool hose and worn leather boots, a short muted ochre wool shoulder cloak fastened by two plain linen cords, the outer tunic front made as continuous matte woven cloth with a short laced neck slit and hand-sewn seams, bare-headed, all clothing pulled over the head, a single small neck opening tied shut with two thick natural linen cords, entirely plain cloth across the chest`

```
[S], a 21-year-old man, an oval face with a wide forehead, fair freckled skin, a broad blunt nose, hooded green eyes, short cropped dark brown hair, a long thin moustache above a completely bare smooth chin, a youthful unlined complexion, a short visibly stout heavyset build with a round waist and broad chest, wearing a moss green wool surcoat over a padded linen coat with a modest mail collar, a simple brown leather belt, dark wool hose and worn leather boots, a short muted ochre wool shoulder cloak fastened by two plain linen cords, the outer tunic front made as continuous matte woven cloth with a short laced neck slit and hand-sewn seams, bare-headed, all clothing pulled over the head, a single small neck opening tied shut with two thick natural linen cords, entirely plain cloth across the chest, one standing figure with empty hands, [C-FULL]
```

#### `K-96` Ser Lucan Crowhurst

**角色 id**：`char_raider_lucan_crowhurst`

**外貌**：`a 54-year-old man, a visibly broad round face with full cheeks and a heavy rounded chin, warm tan skin, a long aquiline nose, deep-set hazel eyes, sandy brown streaked with grey close-cut curls, a broad close-trimmed beard, visible fine forehead wrinkles and lines around the eyes, a short compact muscular build with thick neck and broad forearms, wearing a dark umber wool surcoat over a padded linen coat with a modest mail collar, a simple brown leather belt, dark wool hose and worn leather boots, a plain dark brown wool mantle fastened by two plain linen cords, the outer tunic front made as continuous matte woven cloth with a short laced neck slit and hand-sewn seams, bare-headed, all clothing pulled over the head, a single small neck opening tied shut with two thick natural linen cords, entirely plain cloth across the chest`

```
[S], a 54-year-old man, a visibly broad round face with full cheeks and a heavy rounded chin, warm tan skin, a long aquiline nose, deep-set hazel eyes, sandy brown streaked with grey close-cut curls, a broad close-trimmed beard, visible fine forehead wrinkles and lines around the eyes, a short compact muscular build with thick neck and broad forearms, wearing a dark umber wool surcoat over a padded linen coat with a modest mail collar, a simple brown leather belt, dark wool hose and worn leather boots, a plain dark brown wool mantle fastened by two plain linen cords, the outer tunic front made as continuous matte woven cloth with a short laced neck slit and hand-sewn seams, bare-headed, all clothing pulled over the head, a single small neck opening tied shut with two thick natural linen cords, entirely plain cloth across the chest, one standing figure with empty hands, [C-FULL]
```

#### `K-97` Ser Merek Reedmere

**角色 id**：`char_raider_merek_reedmere`

**外貌**：`a 56-year-old man, a visibly broad round face with full cheeks and a heavy rounded chin, ruddy pale skin, a gently curved prominent nose, narrow dark brown eyes, short cropped black streaked with grey hair, a broad close-trimmed beard, deep crow feet and pronounced lines around the mouth, a short lean wiry build with thin arms and a narrow waist, wearing a slate blue wool surcoat over a padded linen coat with a modest mail collar, a simple brown leather belt, dark wool hose and worn leather boots, a short muted ochre wool shoulder cloak fastened by two plain linen cords, the outer tunic front made as continuous matte woven cloth with a short laced neck slit and hand-sewn seams, bare-headed, all clothing pulled over the head, a single small neck opening tied shut with two thick natural linen cords, entirely plain cloth across the chest`

```
[S], a 56-year-old man, a visibly broad round face with full cheeks and a heavy rounded chin, ruddy pale skin, a gently curved prominent nose, narrow dark brown eyes, short cropped black streaked with grey hair, a broad close-trimmed beard, deep crow feet and pronounced lines around the mouth, a short lean wiry build with thin arms and a narrow waist, wearing a slate blue wool surcoat over a padded linen coat with a modest mail collar, a simple brown leather belt, dark wool hose and worn leather boots, a short muted ochre wool shoulder cloak fastened by two plain linen cords, the outer tunic front made as continuous matte woven cloth with a short laced neck slit and hand-sewn seams, bare-headed, all clothing pulled over the head, a single small neck opening tied shut with two thick natural linen cords, entirely plain cloth across the chest, one standing figure with empty hands, [C-FULL]
```

#### `K-98` Ser Odo Ashenholt

**角色 id**：`char_raider_odo_ashenholt`

**外貌**：`a 35-year-old man, a triangular heart-shaped face, wide forehead and a markedly pointed narrow chin, fair freckled skin, a straight narrow nose, calm pale blue eyes, visibly receding sparse dark brown hair cut short, smooth bare cheeks and a smooth bare chin, no beard or moustache, visible fine forehead wrinkles and lines around the eyes, a short lean wiry build with thin arms and a narrow waist, wearing a moss green wool surcoat over a padded linen coat with a modest mail collar, a simple brown leather belt, dark wool hose and worn leather boots, a short muted ochre wool shoulder cloak fastened by two plain linen cords, the outer tunic front made as continuous matte woven cloth with a short laced neck slit and hand-sewn seams, bare-headed, all clothing pulled over the head, a single small neck opening tied shut with two thick natural linen cords, entirely plain cloth across the chest`

```
[S], a 35-year-old man, a triangular heart-shaped face, wide forehead and a markedly pointed narrow chin, fair freckled skin, a straight narrow nose, calm pale blue eyes, visibly receding sparse dark brown hair cut short, smooth bare cheeks and a smooth bare chin, no beard or moustache, visible fine forehead wrinkles and lines around the eyes, a short lean wiry build with thin arms and a narrow waist, wearing a moss green wool surcoat over a padded linen coat with a modest mail collar, a simple brown leather belt, dark wool hose and worn leather boots, a short muted ochre wool shoulder cloak fastened by two plain linen cords, the outer tunic front made as continuous matte woven cloth with a short laced neck slit and hand-sewn seams, bare-headed, all clothing pulled over the head, a single small neck opening tied shut with two thick natural linen cords, entirely plain cloth across the chest, one standing figure with empty hands, [C-FULL]
```

#### `K-99` Ser Percival Blackreed

**角色 id**：`char_raider_percival_blackreed`

**外貌**：`a 32-year-old man, a long face with a rounded jaw, ruddy pale skin, a wide nose with a low bridge, calm pale blue eyes, rough black hair brushed back from the forehead, rough stubble, visible fine forehead wrinkles and lines around the eyes, a short compact muscular build with thick neck and broad forearms, wearing a slate blue wool surcoat over a padded linen coat with a modest mail collar, a simple brown leather belt, dark wool hose and worn leather boots, a short faded olive wool cloak fastened by two plain linen cords, the outer tunic front made as continuous matte woven cloth with a short laced neck slit and hand-sewn seams, bare-headed, all clothing pulled over the head, a single small neck opening tied shut with two thick natural linen cords, entirely plain cloth across the chest`

```
[S], a 32-year-old man, a long face with a rounded jaw, ruddy pale skin, a wide nose with a low bridge, calm pale blue eyes, rough black hair brushed back from the forehead, rough stubble, visible fine forehead wrinkles and lines around the eyes, a short compact muscular build with thick neck and broad forearms, wearing a slate blue wool surcoat over a padded linen coat with a modest mail collar, a simple brown leather belt, dark wool hose and worn leather boots, a short faded olive wool cloak fastened by two plain linen cords, the outer tunic front made as continuous matte woven cloth with a short laced neck slit and hand-sewn seams, bare-headed, all clothing pulled over the head, a single small neck opening tied shut with two thick natural linen cords, entirely plain cloth across the chest, one standing figure with empty hands, [C-FULL]
```

#### `K-100` Ser Quentin Thornmere

**角色 id**：`char_raider_quentin_thornmere`

**外貌**：`a 38-year-old man, a broad weathered face and low cheekbones, fair freckled skin, a long aquiline nose, calm pale blue eyes, straight dark brown hair to the jaw, a broad close-trimmed beard, visible fine forehead wrinkles and lines around the eyes, a short compact muscular build with thick neck and broad forearms, wearing a ochre brown wool surcoat over a padded linen coat with a modest mail collar, a simple brown leather belt, dark wool hose and worn leather boots, a short faded olive wool cloak fastened by two plain linen cords, the outer tunic front made as continuous matte woven cloth with a short laced neck slit and hand-sewn seams, bare-headed, all clothing pulled over the head, a single small neck opening tied shut with two thick natural linen cords, entirely plain cloth across the chest`

```
[S], a 38-year-old man, a broad weathered face and low cheekbones, fair freckled skin, a long aquiline nose, calm pale blue eyes, straight dark brown hair to the jaw, a broad close-trimmed beard, visible fine forehead wrinkles and lines around the eyes, a short compact muscular build with thick neck and broad forearms, wearing a ochre brown wool surcoat over a padded linen coat with a modest mail collar, a simple brown leather belt, dark wool hose and worn leather boots, a short faded olive wool cloak fastened by two plain linen cords, the outer tunic front made as continuous matte woven cloth with a short laced neck slit and hand-sewn seams, bare-headed, all clothing pulled over the head, a single small neck opening tied shut with two thick natural linen cords, entirely plain cloth across the chest, one standing figure with empty hands, [C-FULL]
```

#### `K-101` Ser Roderic Duskfen

**角色 id**：`char_raider_roderic_duskfen`

**外貌**：`a 44-year-old man, a broad weathered face and low cheekbones, fair freckled skin, a gently curved prominent nose, calm pale blue eyes, straight dark brown hair to the jaw, a long thin moustache above a completely bare smooth chin, visible fine forehead wrinkles and lines around the eyes, a short lean wiry build with thin arms and a narrow waist, wearing a ochre brown wool surcoat over a padded linen coat with a modest mail collar, a simple brown leather belt, dark wool hose and worn leather boots, a short faded olive wool cloak fastened by two plain linen cords, the outer tunic front made as continuous matte woven cloth with a short laced neck slit and hand-sewn seams, bare-headed, all clothing pulled over the head, a single small neck opening tied shut with two thick natural linen cords, entirely plain cloth across the chest`

```
[S], a 44-year-old man, a broad weathered face and low cheekbones, fair freckled skin, a gently curved prominent nose, calm pale blue eyes, straight dark brown hair to the jaw, a long thin moustache above a completely bare smooth chin, visible fine forehead wrinkles and lines around the eyes, a short lean wiry build with thin arms and a narrow waist, wearing a ochre brown wool surcoat over a padded linen coat with a modest mail collar, a simple brown leather belt, dark wool hose and worn leather boots, a short faded olive wool cloak fastened by two plain linen cords, the outer tunic front made as continuous matte woven cloth with a short laced neck slit and hand-sewn seams, bare-headed, all clothing pulled over the head, a single small neck opening tied shut with two thick natural linen cords, entirely plain cloth across the chest, one standing figure with empty hands, [C-FULL]
```

#### `K-102` Ser Silas Wychford

**角色 id**：`char_raider_silas_wychford`

**外貌**：`a 42-year-old man, a long face with a rounded jaw, warm tan skin, a straight narrow nose, wide grey eyes, wavy sandy brown hair cut at the ears, a long thin moustache above a completely bare smooth chin, visible fine forehead wrinkles and lines around the eyes, a short compact muscular build with thick neck and broad forearms, wearing a faded russet wool surcoat over a padded linen coat with a modest mail collar, a simple brown leather belt, dark wool hose and worn leather boots, a short muted ochre wool shoulder cloak fastened by two plain linen cords, the outer tunic front made as continuous matte woven cloth with a short laced neck slit and hand-sewn seams, bare-headed, all clothing pulled over the head, a single small neck opening tied shut with two thick natural linen cords, entirely plain cloth across the chest`

```
[S], a 42-year-old man, a long face with a rounded jaw, warm tan skin, a straight narrow nose, wide grey eyes, wavy sandy brown hair cut at the ears, a long thin moustache above a completely bare smooth chin, visible fine forehead wrinkles and lines around the eyes, a short compact muscular build with thick neck and broad forearms, wearing a faded russet wool surcoat over a padded linen coat with a modest mail collar, a simple brown leather belt, dark wool hose and worn leather boots, a short muted ochre wool shoulder cloak fastened by two plain linen cords, the outer tunic front made as continuous matte woven cloth with a short laced neck slit and hand-sewn seams, bare-headed, all clothing pulled over the head, a single small neck opening tied shut with two thick natural linen cords, entirely plain cloth across the chest, one standing figure with empty hands, [C-FULL]
```

#### `K-103` Ser Theobald Merewick

**角色 id**：`char_raider_theobald_merewick`

**外貌**：`a 46-year-old man, a broad weathered face and low cheekbones, fair freckled skin, a slightly crooked nose, wide grey eyes, rough dark brown hair brushed back from the forehead, rough stubble, visible fine forehead wrinkles and lines around the eyes, a short visibly stout heavyset build with a round waist and broad chest, wearing a moss green wool surcoat over a padded linen coat with a modest mail collar, a simple brown leather belt, dark wool hose and worn leather boots, a short muted ochre wool shoulder cloak fastened by two plain linen cords, the outer tunic front made as continuous matte woven cloth with a short laced neck slit and hand-sewn seams, bare-headed, all clothing pulled over the head, a single small neck opening tied shut with two thick natural linen cords, entirely plain cloth across the chest`

```
[S], a 46-year-old man, a broad weathered face and low cheekbones, fair freckled skin, a slightly crooked nose, wide grey eyes, rough dark brown hair brushed back from the forehead, rough stubble, visible fine forehead wrinkles and lines around the eyes, a short visibly stout heavyset build with a round waist and broad chest, wearing a moss green wool surcoat over a padded linen coat with a modest mail collar, a simple brown leather belt, dark wool hose and worn leather boots, a short muted ochre wool shoulder cloak fastened by two plain linen cords, the outer tunic front made as continuous matte woven cloth with a short laced neck slit and hand-sewn seams, bare-headed, all clothing pulled over the head, a single small neck opening tied shut with two thick natural linen cords, entirely plain cloth across the chest, one standing figure with empty hands, [C-FULL]
```

#### `K-104` Ser Tristan Crowhurst

**角色 id**：`char_raider_tristan_crowhurst`

**外貌**：`a 32-year-old man, a visibly broad round face with full cheeks and a heavy rounded chin, warm tan skin, a long aquiline nose, hooded green eyes, visibly receding sparse sandy brown hair cut short, rough stubble, visible fine forehead wrinkles and lines around the eyes, a short lean wiry build with thin arms and a narrow waist, wearing a dark umber wool surcoat over a padded linen coat with a modest mail collar, a simple brown leather belt, dark wool hose and worn leather boots, a plain dark brown wool mantle fastened by two plain linen cords, the outer tunic front made as continuous matte woven cloth with a short laced neck slit and hand-sewn seams, bare-headed, all clothing pulled over the head, a single small neck opening tied shut with two thick natural linen cords, entirely plain cloth across the chest`

```
[S], a 32-year-old man, a visibly broad round face with full cheeks and a heavy rounded chin, warm tan skin, a long aquiline nose, hooded green eyes, visibly receding sparse sandy brown hair cut short, rough stubble, visible fine forehead wrinkles and lines around the eyes, a short lean wiry build with thin arms and a narrow waist, wearing a dark umber wool surcoat over a padded linen coat with a modest mail collar, a simple brown leather belt, dark wool hose and worn leather boots, a plain dark brown wool mantle fastened by two plain linen cords, the outer tunic front made as continuous matte woven cloth with a short laced neck slit and hand-sewn seams, bare-headed, all clothing pulled over the head, a single small neck opening tied shut with two thick natural linen cords, entirely plain cloth across the chest, one standing figure with empty hands, [C-FULL]
```

#### `K-105` Ser Ulric Reedmere

**角色 id**：`char_raider_ulric_reedmere`

**外貌**：`a 50-year-old man, a broad weathered face and low cheekbones, ruddy pale skin, a short rounded nose, wide grey eyes, rough black streaked with grey hair brushed back from the forehead, smooth bare cheeks and a smooth bare chin, no beard or moustache, visible fine forehead wrinkles and lines around the eyes, a noticeably tall thin build with narrow shoulders and long limbs, wearing a slate blue wool surcoat over a padded linen coat with a modest mail collar, a simple brown leather belt, dark wool hose and worn leather boots, a short faded olive wool cloak fastened by two plain linen cords, the outer tunic front made as continuous matte woven cloth with a short laced neck slit and hand-sewn seams, bare-headed, all clothing pulled over the head, a single small neck opening tied shut with two thick natural linen cords, entirely plain cloth across the chest`

```
[S], a 50-year-old man, a broad weathered face and low cheekbones, ruddy pale skin, a short rounded nose, wide grey eyes, rough black streaked with grey hair brushed back from the forehead, smooth bare cheeks and a smooth bare chin, no beard or moustache, visible fine forehead wrinkles and lines around the eyes, a noticeably tall thin build with narrow shoulders and long limbs, wearing a slate blue wool surcoat over a padded linen coat with a modest mail collar, a simple brown leather belt, dark wool hose and worn leather boots, a short faded olive wool cloak fastened by two plain linen cords, the outer tunic front made as continuous matte woven cloth with a short laced neck slit and hand-sewn seams, bare-headed, all clothing pulled over the head, a single small neck opening tied shut with two thick natural linen cords, entirely plain cloth across the chest, one standing figure with empty hands, [C-FULL]
```

#### `K-106` Ser Valerian Ashenholt

**角色 id**：`char_raider_valerian_ashenholt`

**外貌**：`a 50-year-old man, a very long narrow bony face with visibly hollow cheeks, fair freckled skin, a slightly crooked nose, deep-set hazel eyes, straight dark brown streaked with grey hair to the jaw, a short neat beard, visible fine forehead wrinkles and lines around the eyes, a short visibly stout heavyset build with a round waist and broad chest, wearing a moss green wool surcoat over a padded linen coat with a modest mail collar, a simple brown leather belt, dark wool hose and worn leather boots, a short faded olive wool cloak fastened by two plain linen cords, the outer tunic front made as continuous matte woven cloth with a short laced neck slit and hand-sewn seams, bare-headed, all clothing pulled over the head, a single small neck opening tied shut with two thick natural linen cords, entirely plain cloth across the chest`

```
[S], a 50-year-old man, a very long narrow bony face with visibly hollow cheeks, fair freckled skin, a slightly crooked nose, deep-set hazel eyes, straight dark brown streaked with grey hair to the jaw, a short neat beard, visible fine forehead wrinkles and lines around the eyes, a short visibly stout heavyset build with a round waist and broad chest, wearing a moss green wool surcoat over a padded linen coat with a modest mail collar, a simple brown leather belt, dark wool hose and worn leather boots, a short faded olive wool cloak fastened by two plain linen cords, the outer tunic front made as continuous matte woven cloth with a short laced neck slit and hand-sewn seams, bare-headed, all clothing pulled over the head, a single small neck opening tied shut with two thick natural linen cords, entirely plain cloth across the chest, one standing figure with empty hands, [C-FULL]
```

#### `K-107` Ser Wulfric Blackreed

**角色 id**：`char_raider_wulfric_blackreed`

**外貌**：`a 55-year-old man, a compact face and a small cleft chin, ruddy pale skin, a straight narrow nose, wide grey eyes, straight black streaked with grey hair to the jaw, rough stubble, deep crow feet and pronounced lines around the mouth, a broad sturdy build, wearing a slate blue wool knee-length tunic over a quilted linen coat, close-fitting sleeves, a narrow leather belt, dark hose and worn leather ankle boots, a plain dark brown wool mantle fastened by two plain linen cords, the outer tunic front made as continuous matte woven cloth with a short laced neck slit and hand-sewn seams, bare-headed, all clothing pulled over the head, a single small neck opening tied shut with two thick natural linen cords, entirely plain cloth across the chest`

```
[S], a 55-year-old man, a compact face and a small cleft chin, ruddy pale skin, a straight narrow nose, wide grey eyes, straight black streaked with grey hair to the jaw, rough stubble, deep crow feet and pronounced lines around the mouth, a broad sturdy build, wearing a slate blue wool knee-length tunic over a quilted linen coat, close-fitting sleeves, a narrow leather belt, dark hose and worn leather ankle boots, a plain dark brown wool mantle fastened by two plain linen cords, the outer tunic front made as continuous matte woven cloth with a short laced neck slit and hand-sewn seams, bare-headed, all clothing pulled over the head, a single small neck opening tied shut with two thick natural linen cords, entirely plain cloth across the chest, one standing figure with empty hands, [C-FULL]
```

#### `K-108` Ser Ysarn Thornmere

**角色 id**：`char_raider_ysarn_thornmere`

**外貌**：`a 48-year-old man, a visibly broad round face with full cheeks and a heavy rounded chin, fair freckled skin, a broad blunt nose, hooded green eyes, visibly receding sparse dark brown streaked with grey hair cut short, a broad close-trimmed beard, visible fine forehead wrinkles and lines around the eyes, a short compact muscular build with thick neck and broad forearms, wearing a ochre brown wool knee-length tunic over a quilted linen coat, close-fitting sleeves, a narrow leather belt, dark hose and worn leather ankle boots, a plain dark brown wool mantle fastened by two plain linen cords, the outer tunic front made as continuous matte woven cloth with a short laced neck slit and hand-sewn seams, bare-headed, all clothing pulled over the head, a single small neck opening tied shut with two thick natural linen cords, entirely plain cloth across the chest`

```
[S], a 48-year-old man, a visibly broad round face with full cheeks and a heavy rounded chin, fair freckled skin, a broad blunt nose, hooded green eyes, visibly receding sparse dark brown streaked with grey hair cut short, a broad close-trimmed beard, visible fine forehead wrinkles and lines around the eyes, a short compact muscular build with thick neck and broad forearms, wearing a ochre brown wool knee-length tunic over a quilted linen coat, close-fitting sleeves, a narrow leather belt, dark hose and worn leather ankle boots, a plain dark brown wool mantle fastened by two plain linen cords, the outer tunic front made as continuous matte woven cloth with a short laced neck slit and hand-sewn seams, bare-headed, all clothing pulled over the head, a single small neck opening tied shut with two thick natural linen cords, entirely plain cloth across the chest, one standing figure with empty hands, [C-FULL]
```

#### `K-109` Dame Adelina Duskfen

**角色 id**：`char_raider_adelina_duskfen`

**外貌**：`a 53-year-old woman, a long narrow face with high cheekbones, fair freckled skin, a long aquiline nose, hooded green eyes, dark brown streaked with grey short curls above the jaw, visible fine forehead wrinkles and lines around the eyes, a short visibly stout heavyset build with a round waist and broad chest, wearing a ochre brown wool knee-length tunic over a quilted linen coat, close-fitting sleeves, a narrow leather belt, dark hose and worn leather ankle boots, a short muted ochre wool shoulder cloak fastened by two plain linen cords, the outer tunic front made as continuous matte woven cloth with a short laced neck slit and hand-sewn seams, bare-headed, all clothing pulled over the head, a single small neck opening tied shut with two thick natural linen cords, entirely plain cloth across the chest`

```
[S], a 53-year-old woman, a long narrow face with high cheekbones, fair freckled skin, a long aquiline nose, hooded green eyes, dark brown streaked with grey short curls above the jaw, visible fine forehead wrinkles and lines around the eyes, a short visibly stout heavyset build with a round waist and broad chest, wearing a ochre brown wool knee-length tunic over a quilted linen coat, close-fitting sleeves, a narrow leather belt, dark hose and worn leather ankle boots, a short muted ochre wool shoulder cloak fastened by two plain linen cords, the outer tunic front made as continuous matte woven cloth with a short laced neck slit and hand-sewn seams, bare-headed, all clothing pulled over the head, a single small neck opening tied shut with two thick natural linen cords, entirely plain cloth across the chest, one standing figure with empty hands, [C-FULL]
```

#### `K-110` Dame Beatrice Wychford

**角色 id**：`char_raider_beatrice_wychford`

**外貌**：`a 32-year-old woman, a long face with a rounded jaw, warm tan skin, a wide nose with a low bridge, alert amber-brown eyes, sandy brown hair swept back into a plain low bun, visible fine forehead wrinkles and lines around the eyes, a short visibly stout heavyset build with a round waist and broad chest, wearing a faded russet wool knee-length tunic over a quilted linen coat, close-fitting sleeves, a narrow leather belt, dark hose and worn leather ankle boots, a plain dark brown wool mantle fastened by two plain linen cords, the outer tunic front made as continuous matte woven cloth with a short laced neck slit and hand-sewn seams, bare-headed, all clothing pulled over the head, a single small neck opening tied shut with two thick natural linen cords, entirely plain cloth across the chest`

```
[S], a 32-year-old woman, a long face with a rounded jaw, warm tan skin, a wide nose with a low bridge, alert amber-brown eyes, sandy brown hair swept back into a plain low bun, visible fine forehead wrinkles and lines around the eyes, a short visibly stout heavyset build with a round waist and broad chest, wearing a faded russet wool knee-length tunic over a quilted linen coat, close-fitting sleeves, a narrow leather belt, dark hose and worn leather ankle boots, a plain dark brown wool mantle fastened by two plain linen cords, the outer tunic front made as continuous matte woven cloth with a short laced neck slit and hand-sewn seams, bare-headed, all clothing pulled over the head, a single small neck opening tied shut with two thick natural linen cords, entirely plain cloth across the chest, one standing figure with empty hands, [C-FULL]
```

#### `K-111` Dame Cecily Merewick

**角色 id**：`char_raider_cecily_merewick`

**外貌**：`a 41-year-old woman, an oval face with a wide forehead, fair freckled skin, a broad blunt nose, hooded green eyes, dark brown hair braided close around the head, visible fine forehead wrinkles and lines around the eyes, a noticeably tall thin build with narrow shoulders and long limbs, wearing a moss green wool knee-length tunic over a quilted linen coat, close-fitting sleeves, a narrow leather belt, dark hose and worn leather ankle boots, a plain dark brown wool mantle fastened by two plain linen cords, the outer tunic front made as continuous matte woven cloth with a short laced neck slit and hand-sewn seams, bare-headed, all clothing pulled over the head, a single small neck opening tied shut with two thick natural linen cords, entirely plain cloth across the chest`

```
[S], a 41-year-old woman, an oval face with a wide forehead, fair freckled skin, a broad blunt nose, hooded green eyes, dark brown hair braided close around the head, visible fine forehead wrinkles and lines around the eyes, a noticeably tall thin build with narrow shoulders and long limbs, wearing a moss green wool knee-length tunic over a quilted linen coat, close-fitting sleeves, a narrow leather belt, dark hose and worn leather ankle boots, a plain dark brown wool mantle fastened by two plain linen cords, the outer tunic front made as continuous matte woven cloth with a short laced neck slit and hand-sewn seams, bare-headed, all clothing pulled over the head, a single small neck opening tied shut with two thick natural linen cords, entirely plain cloth across the chest, one standing figure with empty hands, [C-FULL]
```

#### `K-112` Dame Delphine Crowhurst

**角色 id**：`char_raider_delphine_crowhurst`

**外貌**：`a 29-year-old woman, a blunt wide face with prominent cheekbones, warm tan skin, a long aquiline nose, alert amber-brown eyes, sandy brown hair braided back from a high forehead, a youthful unlined complexion, a noticeably tall thin build with narrow shoulders and long limbs, wearing a dark umber wool knee-length tunic over a quilted linen coat, close-fitting sleeves, a narrow leather belt, dark hose and worn leather ankle boots, a plain dark brown wool mantle fastened by two plain linen cords, the outer tunic front made as continuous matte woven cloth with a short laced neck slit and hand-sewn seams, bare-headed, all clothing pulled over the head, a single small neck opening tied shut with two thick natural linen cords, entirely plain cloth across the chest`

```
[S], a 29-year-old woman, a blunt wide face with prominent cheekbones, warm tan skin, a long aquiline nose, alert amber-brown eyes, sandy brown hair braided back from a high forehead, a youthful unlined complexion, a noticeably tall thin build with narrow shoulders and long limbs, wearing a dark umber wool knee-length tunic over a quilted linen coat, close-fitting sleeves, a narrow leather belt, dark hose and worn leather ankle boots, a plain dark brown wool mantle fastened by two plain linen cords, the outer tunic front made as continuous matte woven cloth with a short laced neck slit and hand-sewn seams, bare-headed, all clothing pulled over the head, a single small neck opening tied shut with two thick natural linen cords, entirely plain cloth across the chest, one standing figure with empty hands, [C-FULL]
```

#### `K-113` Dame Eleanor Reedmere

**角色 id**：`char_raider_eleanor_reedmere`

**外貌**：`a 34-year-old woman, a compact face and a small cleft chin, ruddy pale skin, a broad blunt nose, calm pale blue eyes, black hair in a single thick plait over one shoulder, visible fine forehead wrinkles and lines around the eyes, a short visibly stout heavyset build with a round waist and broad chest, wearing a slate blue wool knee-length tunic over a quilted linen coat, close-fitting sleeves, a narrow leather belt, dark hose and worn leather ankle boots, a plain dark brown wool mantle fastened by two plain linen cords, the outer tunic front made as continuous matte woven cloth with a short laced neck slit and hand-sewn seams, bare-headed, all clothing pulled over the head, a single small neck opening tied shut with two thick natural linen cords, entirely plain cloth across the chest`

```
[S], a 34-year-old woman, a compact face and a small cleft chin, ruddy pale skin, a broad blunt nose, calm pale blue eyes, black hair in a single thick plait over one shoulder, visible fine forehead wrinkles and lines around the eyes, a short visibly stout heavyset build with a round waist and broad chest, wearing a slate blue wool knee-length tunic over a quilted linen coat, close-fitting sleeves, a narrow leather belt, dark hose and worn leather ankle boots, a plain dark brown wool mantle fastened by two plain linen cords, the outer tunic front made as continuous matte woven cloth with a short laced neck slit and hand-sewn seams, bare-headed, all clothing pulled over the head, a single small neck opening tied shut with two thick natural linen cords, entirely plain cloth across the chest, one standing figure with empty hands, [C-FULL]
```

#### `K-114` Dame Freya Ashenholt

**角色 id**：`char_raider_freya_ashenholt`

**外貌**：`a 38-year-old woman, an oval face with a wide forehead, fair freckled skin, a short rounded nose, narrow dark brown eyes, dark brown short curls above the jaw, visible fine forehead wrinkles and lines around the eyes, a noticeably tall thin build with narrow shoulders and long limbs, wearing a moss green wool knee-length tunic over a quilted linen coat, close-fitting sleeves, a narrow leather belt, dark hose and worn leather ankle boots, a plain dark brown wool mantle fastened by two plain linen cords, the outer tunic front made as continuous matte woven cloth with a short laced neck slit and hand-sewn seams, bare-headed, all clothing pulled over the head, a single small neck opening tied shut with two thick natural linen cords, entirely plain cloth across the chest`

```
[S], a 38-year-old woman, an oval face with a wide forehead, fair freckled skin, a short rounded nose, narrow dark brown eyes, dark brown short curls above the jaw, visible fine forehead wrinkles and lines around the eyes, a noticeably tall thin build with narrow shoulders and long limbs, wearing a moss green wool knee-length tunic over a quilted linen coat, close-fitting sleeves, a narrow leather belt, dark hose and worn leather ankle boots, a plain dark brown wool mantle fastened by two plain linen cords, the outer tunic front made as continuous matte woven cloth with a short laced neck slit and hand-sewn seams, bare-headed, all clothing pulled over the head, a single small neck opening tied shut with two thick natural linen cords, entirely plain cloth across the chest, one standing figure with empty hands, [C-FULL]
```

#### `K-115` Dame Gisela Blackreed

**角色 id**：`char_raider_gisela_blackreed`

**外貌**：`a 31-year-old woman, an oval face with a wide forehead, ruddy pale skin, a slightly crooked nose, hooded green eyes, black hair braided close around the head, visible fine forehead wrinkles and lines around the eyes, a short compact muscular build with thick neck and broad forearms, wearing a slate blue wool knee-length tunic over a quilted linen coat, close-fitting sleeves, a narrow leather belt, dark hose and worn leather ankle boots, a short faded olive wool cloak fastened by two plain linen cords, the outer tunic front made as continuous matte woven cloth with a short laced neck slit and hand-sewn seams, bare-headed, all clothing pulled over the head, a single small neck opening tied shut with two thick natural linen cords, entirely plain cloth across the chest`

```
[S], a 31-year-old woman, an oval face with a wide forehead, ruddy pale skin, a slightly crooked nose, hooded green eyes, black hair braided close around the head, visible fine forehead wrinkles and lines around the eyes, a short compact muscular build with thick neck and broad forearms, wearing a slate blue wool knee-length tunic over a quilted linen coat, close-fitting sleeves, a narrow leather belt, dark hose and worn leather ankle boots, a short faded olive wool cloak fastened by two plain linen cords, the outer tunic front made as continuous matte woven cloth with a short laced neck slit and hand-sewn seams, bare-headed, all clothing pulled over the head, a single small neck opening tied shut with two thick natural linen cords, entirely plain cloth across the chest, one standing figure with empty hands, [C-FULL]
```

#### `K-116` Dame Helena Thornmere

**角色 id**：`char_raider_helena_thornmere`

**外貌**：`a 50-year-old woman, a very long narrow bony face with visibly hollow cheeks, fair freckled skin, a wide nose with a low bridge, hooded green eyes, short uneven dark brown streaked with grey hair tucked behind the ears, visible fine forehead wrinkles and lines around the eyes, a short lean wiry build with thin arms and a narrow waist, wearing a ochre brown wool knee-length tunic over a quilted linen coat, close-fitting sleeves, a narrow leather belt, dark hose and worn leather ankle boots, a plain dark brown wool mantle fastened by two plain linen cords, the outer tunic front made as continuous matte woven cloth with a short laced neck slit and hand-sewn seams, bare-headed, all clothing pulled over the head, a single small neck opening tied shut with two thick natural linen cords, entirely plain cloth across the chest`

```
[S], a 50-year-old woman, a very long narrow bony face with visibly hollow cheeks, fair freckled skin, a wide nose with a low bridge, hooded green eyes, short uneven dark brown streaked with grey hair tucked behind the ears, visible fine forehead wrinkles and lines around the eyes, a short lean wiry build with thin arms and a narrow waist, wearing a ochre brown wool knee-length tunic over a quilted linen coat, close-fitting sleeves, a narrow leather belt, dark hose and worn leather ankle boots, a plain dark brown wool mantle fastened by two plain linen cords, the outer tunic front made as continuous matte woven cloth with a short laced neck slit and hand-sewn seams, bare-headed, all clothing pulled over the head, a single small neck opening tied shut with two thick natural linen cords, entirely plain cloth across the chest, one standing figure with empty hands, [C-FULL]
```

#### `K-117` Dame Isolde Duskfen

**角色 id**：`char_raider_isolde_duskfen`

**外貌**：`a 29-year-old woman, a very long narrow bony face with visibly hollow cheeks, fair freckled skin, a slightly crooked nose, hooded green eyes, short uneven dark brown hair tucked behind the ears, a youthful unlined complexion, a short visibly stout heavyset build with a round waist and broad chest, wearing a ochre brown wool knee-length tunic over a quilted linen coat, close-fitting sleeves, a narrow leather belt, dark hose and worn leather ankle boots, a short muted ochre wool shoulder cloak fastened by two plain linen cords, the outer tunic front made as continuous matte woven cloth with a short laced neck slit and hand-sewn seams, bare-headed, all clothing pulled over the head, a single small neck opening tied shut with two thick natural linen cords, entirely plain cloth across the chest`

```
[S], a 29-year-old woman, a very long narrow bony face with visibly hollow cheeks, fair freckled skin, a slightly crooked nose, hooded green eyes, short uneven dark brown hair tucked behind the ears, a youthful unlined complexion, a short visibly stout heavyset build with a round waist and broad chest, wearing a ochre brown wool knee-length tunic over a quilted linen coat, close-fitting sleeves, a narrow leather belt, dark hose and worn leather ankle boots, a short muted ochre wool shoulder cloak fastened by two plain linen cords, the outer tunic front made as continuous matte woven cloth with a short laced neck slit and hand-sewn seams, bare-headed, all clothing pulled over the head, a single small neck opening tied shut with two thick natural linen cords, entirely plain cloth across the chest, one standing figure with empty hands, [C-FULL]
```

#### `K-118` Dame Johanna Wychford

**角色 id**：`char_raider_johanna_wychford`

**外貌**：`a 45-year-old woman, a long narrow face with high cheekbones, warm tan skin, a gently curved prominent nose, narrow dark brown eyes, sandy brown hair braided back from a high forehead, visible fine forehead wrinkles and lines around the eyes, a short lean wiry build with thin arms and a narrow waist, wearing a faded russet wool knee-length tunic over a quilted linen coat, close-fitting sleeves, a narrow leather belt, dark hose and worn leather ankle boots, a short muted ochre wool shoulder cloak fastened by two plain linen cords, the outer tunic front made as continuous matte woven cloth with a short laced neck slit and hand-sewn seams, bare-headed, all clothing pulled over the head, a single small neck opening tied shut with two thick natural linen cords, entirely plain cloth across the chest`

```
[S], a 45-year-old woman, a long narrow face with high cheekbones, warm tan skin, a gently curved prominent nose, narrow dark brown eyes, sandy brown hair braided back from a high forehead, visible fine forehead wrinkles and lines around the eyes, a short lean wiry build with thin arms and a narrow waist, wearing a faded russet wool knee-length tunic over a quilted linen coat, close-fitting sleeves, a narrow leather belt, dark hose and worn leather ankle boots, a short muted ochre wool shoulder cloak fastened by two plain linen cords, the outer tunic front made as continuous matte woven cloth with a short laced neck slit and hand-sewn seams, bare-headed, all clothing pulled over the head, a single small neck opening tied shut with two thick natural linen cords, entirely plain cloth across the chest, one standing figure with empty hands, [C-FULL]
```

#### `K-119` Dame Kateryn Merewick

**角色 id**：`char_raider_kateryn_merewick`

**外貌**：`a 26-year-old woman, a very broad square jaw, a low forehead and thick heavy eyebrows, fair freckled skin, a broad blunt nose, deep-set hazel eyes, dark brown hair in a single thick plait over one shoulder, a youthful unlined complexion, a short lean wiry build with thin arms and a narrow waist, wearing a moss green wool knee-length tunic over a quilted linen coat, close-fitting sleeves, a narrow leather belt, dark hose and worn leather ankle boots, a plain dark brown wool mantle fastened by two plain linen cords, the outer tunic front made as continuous matte woven cloth with a short laced neck slit and hand-sewn seams, bare-headed, all clothing pulled over the head, a single small neck opening tied shut with two thick natural linen cords, entirely plain cloth across the chest`

```
[S], a 26-year-old woman, a very broad square jaw, a low forehead and thick heavy eyebrows, fair freckled skin, a broad blunt nose, deep-set hazel eyes, dark brown hair in a single thick plait over one shoulder, a youthful unlined complexion, a short lean wiry build with thin arms and a narrow waist, wearing a moss green wool knee-length tunic over a quilted linen coat, close-fitting sleeves, a narrow leather belt, dark hose and worn leather ankle boots, a plain dark brown wool mantle fastened by two plain linen cords, the outer tunic front made as continuous matte woven cloth with a short laced neck slit and hand-sewn seams, bare-headed, all clothing pulled over the head, a single small neck opening tied shut with two thick natural linen cords, entirely plain cloth across the chest, one standing figure with empty hands, [C-FULL]
```

#### `K-120` Dame Leonora Crowhurst

**角色 id**：`char_raider_leonora_crowhurst`

**外貌**：`a 55-year-old woman, a visibly broad round face with full cheeks and a heavy rounded chin, warm tan skin, a gently curved prominent nose, hooded green eyes, sandy brown streaked with grey hair braided back from a high forehead, deep crow feet and pronounced lines around the mouth, a short lean wiry build with thin arms and a narrow waist, wearing a dark umber wool knee-length tunic over a quilted linen coat, close-fitting sleeves, a narrow leather belt, dark hose and worn leather ankle boots, a short muted ochre wool shoulder cloak fastened by two plain linen cords, the outer tunic front made as continuous matte woven cloth with a short laced neck slit and hand-sewn seams, bare-headed, all clothing pulled over the head, a single small neck opening tied shut with two thick natural linen cords, entirely plain cloth across the chest`

```
[S], a 55-year-old woman, a visibly broad round face with full cheeks and a heavy rounded chin, warm tan skin, a gently curved prominent nose, hooded green eyes, sandy brown streaked with grey hair braided back from a high forehead, deep crow feet and pronounced lines around the mouth, a short lean wiry build with thin arms and a narrow waist, wearing a dark umber wool knee-length tunic over a quilted linen coat, close-fitting sleeves, a narrow leather belt, dark hose and worn leather ankle boots, a short muted ochre wool shoulder cloak fastened by two plain linen cords, the outer tunic front made as continuous matte woven cloth with a short laced neck slit and hand-sewn seams, bare-headed, all clothing pulled over the head, a single small neck opening tied shut with two thick natural linen cords, entirely plain cloth across the chest, one standing figure with empty hands, [C-FULL]
```

#### `K-121` Dame Maelis Reedmere

**角色 id**：`char_raider_maelis_reedmere`

**外貌**：`a 24-year-old woman, a compact face and a small cleft chin, ruddy pale skin, a gently curved prominent nose, wide grey eyes, black hair swept back into a plain low bun, a youthful unlined complexion, a noticeably tall thin build with narrow shoulders and long limbs, wearing a slate blue wool knee-length tunic over a quilted linen coat, close-fitting sleeves, a narrow leather belt, dark hose and worn leather ankle boots, a plain dark brown wool mantle fastened by two plain linen cords, the outer tunic front made as continuous matte woven cloth with a short laced neck slit and hand-sewn seams, bare-headed, all clothing pulled over the head, a single small neck opening tied shut with two thick natural linen cords, entirely plain cloth across the chest`

```
[S], a 24-year-old woman, a compact face and a small cleft chin, ruddy pale skin, a gently curved prominent nose, wide grey eyes, black hair swept back into a plain low bun, a youthful unlined complexion, a noticeably tall thin build with narrow shoulders and long limbs, wearing a slate blue wool knee-length tunic over a quilted linen coat, close-fitting sleeves, a narrow leather belt, dark hose and worn leather ankle boots, a plain dark brown wool mantle fastened by two plain linen cords, the outer tunic front made as continuous matte woven cloth with a short laced neck slit and hand-sewn seams, bare-headed, all clothing pulled over the head, a single small neck opening tied shut with two thick natural linen cords, entirely plain cloth across the chest, one standing figure with empty hands, [C-FULL]
```

#### `K-122` Dame Nerissa Ashenholt

**角色 id**：`char_raider_nerissa_ashenholt`

**外貌**：`a 26-year-old woman, a broad weathered face and low cheekbones, fair freckled skin, a straight narrow nose, wide grey eyes, short uneven dark brown hair tucked behind the ears, a youthful unlined complexion, a short lean wiry build with thin arms and a narrow waist, wearing a moss green wool knee-length tunic over a quilted linen coat, close-fitting sleeves, a narrow leather belt, dark hose and worn leather ankle boots, a plain dark brown wool mantle fastened by two plain linen cords, the outer tunic front made as continuous matte woven cloth with a short laced neck slit and hand-sewn seams, bare-headed, all clothing pulled over the head, a single small neck opening tied shut with two thick natural linen cords, entirely plain cloth across the chest`

```
[S], a 26-year-old woman, a broad weathered face and low cheekbones, fair freckled skin, a straight narrow nose, wide grey eyes, short uneven dark brown hair tucked behind the ears, a youthful unlined complexion, a short lean wiry build with thin arms and a narrow waist, wearing a moss green wool knee-length tunic over a quilted linen coat, close-fitting sleeves, a narrow leather belt, dark hose and worn leather ankle boots, a plain dark brown wool mantle fastened by two plain linen cords, the outer tunic front made as continuous matte woven cloth with a short laced neck slit and hand-sewn seams, bare-headed, all clothing pulled over the head, a single small neck opening tied shut with two thick natural linen cords, entirely plain cloth across the chest, one standing figure with empty hands, [C-FULL]
```

#### `K-123` Dame Odette Blackreed

**角色 id**：`char_raider_odette_blackreed`

**外貌**：`a 43-year-old woman, a long face with a rounded jaw, ruddy pale skin, a short rounded nose, alert amber-brown eyes, black hair swept back into a plain low bun, visible fine forehead wrinkles and lines around the eyes, a short compact muscular build with thick neck and broad forearms, wearing a slate blue wool knee-length tunic over a quilted linen coat, close-fitting sleeves, a narrow leather belt, dark hose and worn leather ankle boots, a short muted ochre wool shoulder cloak fastened by two plain linen cords, the outer tunic front made as continuous matte woven cloth with a short laced neck slit and hand-sewn seams, bare-headed, all clothing pulled over the head, a single small neck opening tied shut with two thick natural linen cords, entirely plain cloth across the chest`

```
[S], a 43-year-old woman, a long face with a rounded jaw, ruddy pale skin, a short rounded nose, alert amber-brown eyes, black hair swept back into a plain low bun, visible fine forehead wrinkles and lines around the eyes, a short compact muscular build with thick neck and broad forearms, wearing a slate blue wool knee-length tunic over a quilted linen coat, close-fitting sleeves, a narrow leather belt, dark hose and worn leather ankle boots, a short muted ochre wool shoulder cloak fastened by two plain linen cords, the outer tunic front made as continuous matte woven cloth with a short laced neck slit and hand-sewn seams, bare-headed, all clothing pulled over the head, a single small neck opening tied shut with two thick natural linen cords, entirely plain cloth across the chest, one standing figure with empty hands, [C-FULL]
```

#### `K-124` Dame Philippa Thornmere

**角色 id**：`char_raider_philippa_thornmere`

**外貌**：`a 46-year-old woman, a long face with a rounded jaw, fair freckled skin, a wide nose with a low bridge, alert amber-brown eyes, dark brown hair swept back into a plain low bun, visible fine forehead wrinkles and lines around the eyes, a noticeably tall thin build with narrow shoulders and long limbs, wearing a ochre brown wool knee-length tunic over a quilted linen coat, close-fitting sleeves, a narrow leather belt, dark hose and worn leather ankle boots, a short muted ochre wool shoulder cloak fastened by two plain linen cords, the outer tunic front made as continuous matte woven cloth with a short laced neck slit and hand-sewn seams, bare-headed, all clothing pulled over the head, a single small neck opening tied shut with two thick natural linen cords, entirely plain cloth across the chest`

```
[S], a 46-year-old woman, a long face with a rounded jaw, fair freckled skin, a wide nose with a low bridge, alert amber-brown eyes, dark brown hair swept back into a plain low bun, visible fine forehead wrinkles and lines around the eyes, a noticeably tall thin build with narrow shoulders and long limbs, wearing a ochre brown wool knee-length tunic over a quilted linen coat, close-fitting sleeves, a narrow leather belt, dark hose and worn leather ankle boots, a short muted ochre wool shoulder cloak fastened by two plain linen cords, the outer tunic front made as continuous matte woven cloth with a short laced neck slit and hand-sewn seams, bare-headed, all clothing pulled over the head, a single small neck opening tied shut with two thick natural linen cords, entirely plain cloth across the chest, one standing figure with empty hands, [C-FULL]
```

#### `K-125` Dame Rosamund Duskfen

**角色 id**：`char_raider_rosamund_duskfen`

**外貌**：`a 22-year-old woman, a very long narrow bony face with visibly hollow cheeks, fair freckled skin, a straight narrow nose, narrow dark brown eyes, dark brown hair in a single thick plait over one shoulder, a youthful unlined complexion, a short lean wiry build with thin arms and a narrow waist, wearing a ochre brown wool knee-length tunic over a quilted linen coat, close-fitting sleeves, a narrow leather belt, dark hose and worn leather ankle boots, a short muted ochre wool shoulder cloak fastened by two plain linen cords, the outer tunic front made as continuous matte woven cloth with a short laced neck slit and hand-sewn seams, bare-headed, all clothing pulled over the head, a single small neck opening tied shut with two thick natural linen cords, entirely plain cloth across the chest`

```
[S], a 22-year-old woman, a very long narrow bony face with visibly hollow cheeks, fair freckled skin, a straight narrow nose, narrow dark brown eyes, dark brown hair in a single thick plait over one shoulder, a youthful unlined complexion, a short lean wiry build with thin arms and a narrow waist, wearing a ochre brown wool knee-length tunic over a quilted linen coat, close-fitting sleeves, a narrow leather belt, dark hose and worn leather ankle boots, a short muted ochre wool shoulder cloak fastened by two plain linen cords, the outer tunic front made as continuous matte woven cloth with a short laced neck slit and hand-sewn seams, bare-headed, all clothing pulled over the head, a single small neck opening tied shut with two thick natural linen cords, entirely plain cloth across the chest, one standing figure with empty hands, [C-FULL]
```

#### `K-126` Dame Sabina Wychford

**角色 id**：`char_raider_sabina_wychford`

**外貌**：`a 25-year-old woman, a long face with a rounded jaw, warm tan skin, a gently curved prominent nose, alert amber-brown eyes, sandy brown hair swept back into a plain low bun, a youthful unlined complexion, a short compact muscular build with thick neck and broad forearms, wearing a faded russet wool knee-length tunic over a quilted linen coat, close-fitting sleeves, a narrow leather belt, dark hose and worn leather ankle boots, a plain dark brown wool mantle fastened by two plain linen cords, the outer tunic front made as continuous matte woven cloth with a short laced neck slit and hand-sewn seams, bare-headed, all clothing pulled over the head, a single small neck opening tied shut with two thick natural linen cords, entirely plain cloth across the chest`

```
[S], a 25-year-old woman, a long face with a rounded jaw, warm tan skin, a gently curved prominent nose, alert amber-brown eyes, sandy brown hair swept back into a plain low bun, a youthful unlined complexion, a short compact muscular build with thick neck and broad forearms, wearing a faded russet wool knee-length tunic over a quilted linen coat, close-fitting sleeves, a narrow leather belt, dark hose and worn leather ankle boots, a plain dark brown wool mantle fastened by two plain linen cords, the outer tunic front made as continuous matte woven cloth with a short laced neck slit and hand-sewn seams, bare-headed, all clothing pulled over the head, a single small neck opening tied shut with two thick natural linen cords, entirely plain cloth across the chest, one standing figure with empty hands, [C-FULL]
```

#### `K-127` Dame Sybilla Merewick

**角色 id**：`char_raider_sybilla_merewick`

**外貌**：`a 23-year-old woman, a triangular heart-shaped face, wide forehead and a markedly pointed narrow chin, fair freckled skin, a broad blunt nose, alert amber-brown eyes, dark brown short curls above the jaw, a youthful unlined complexion, a short lean wiry build with thin arms and a narrow waist, wearing a moss green wool knee-length tunic over a quilted linen coat, close-fitting sleeves, a narrow leather belt, dark hose and worn leather ankle boots, a short muted ochre wool shoulder cloak fastened by two plain linen cords, the outer tunic front made as continuous matte woven cloth with a short laced neck slit and hand-sewn seams, bare-headed, all clothing pulled over the head, a single small neck opening tied shut with two thick natural linen cords, entirely plain cloth across the chest`

```
[S], a 23-year-old woman, a triangular heart-shaped face, wide forehead and a markedly pointed narrow chin, fair freckled skin, a broad blunt nose, alert amber-brown eyes, dark brown short curls above the jaw, a youthful unlined complexion, a short lean wiry build with thin arms and a narrow waist, wearing a moss green wool knee-length tunic over a quilted linen coat, close-fitting sleeves, a narrow leather belt, dark hose and worn leather ankle boots, a short muted ochre wool shoulder cloak fastened by two plain linen cords, the outer tunic front made as continuous matte woven cloth with a short laced neck slit and hand-sewn seams, bare-headed, all clothing pulled over the head, a single small neck opening tied shut with two thick natural linen cords, entirely plain cloth across the chest, one standing figure with empty hands, [C-FULL]
```

#### `K-128` Dame Theodora Crowhurst

**角色 id**：`char_raider_theodora_crowhurst`

**外貌**：`a 52-year-old woman, an oval face with a wide forehead, warm tan skin, a long aquiline nose, hooded green eyes, sandy brown streaked with grey hair braided close around the head, visible fine forehead wrinkles and lines around the eyes, a short visibly stout heavyset build with a round waist and broad chest, wearing a dark umber wool riding surcoat over a quilted linen arming coat, a plain mail collar at the throat, a narrow leather belt, dark wool hose and worn calf-high riding boots, a plain dark brown wool mantle fastened by two plain linen cords, the outer tunic front made as continuous matte woven cloth with a short laced neck slit and hand-sewn seams, bare-headed, all clothing pulled over the head, a single small neck opening tied shut with two thick natural linen cords, entirely plain cloth across the chest`

```
[S], a 52-year-old woman, an oval face with a wide forehead, warm tan skin, a long aquiline nose, hooded green eyes, sandy brown streaked with grey hair braided close around the head, visible fine forehead wrinkles and lines around the eyes, a short visibly stout heavyset build with a round waist and broad chest, wearing a dark umber wool riding surcoat over a quilted linen arming coat, a plain mail collar at the throat, a narrow leather belt, dark wool hose and worn calf-high riding boots, a plain dark brown wool mantle fastened by two plain linen cords, the outer tunic front made as continuous matte woven cloth with a short laced neck slit and hand-sewn seams, bare-headed, all clothing pulled over the head, a single small neck opening tied shut with two thick natural linen cords, entirely plain cloth across the chest, one standing figure with empty hands, [C-FULL]
```

#### `K-129` Dame Ursula Reedmere

**角色 id**：`char_raider_ursula_reedmere`

**外貌**：`a 26-year-old woman, a long face with a rounded jaw, ruddy pale skin, a straight narrow nose, calm pale blue eyes, short uneven black hair tucked behind the ears, a youthful unlined complexion, a short visibly stout heavyset build with a round waist and broad chest, wearing a slate blue wool riding surcoat over a quilted linen arming coat, a plain mail collar at the throat, a narrow leather belt, dark wool hose and worn calf-high riding boots, a plain dark brown wool mantle fastened by two plain linen cords, the outer tunic front made as continuous matte woven cloth with a short laced neck slit and hand-sewn seams, bare-headed, all clothing pulled over the head, a single small neck opening tied shut with two thick natural linen cords, entirely plain cloth across the chest`

```
[S], a 26-year-old woman, a long face with a rounded jaw, ruddy pale skin, a straight narrow nose, calm pale blue eyes, short uneven black hair tucked behind the ears, a youthful unlined complexion, a short visibly stout heavyset build with a round waist and broad chest, wearing a slate blue wool riding surcoat over a quilted linen arming coat, a plain mail collar at the throat, a narrow leather belt, dark wool hose and worn calf-high riding boots, a plain dark brown wool mantle fastened by two plain linen cords, the outer tunic front made as continuous matte woven cloth with a short laced neck slit and hand-sewn seams, bare-headed, all clothing pulled over the head, a single small neck opening tied shut with two thick natural linen cords, entirely plain cloth across the chest, one standing figure with empty hands, [C-FULL]
```

#### `K-130` Dame Verena Ashenholt

**角色 id**：`char_raider_verena_ashenholt`

**外貌**：`a 39-year-old woman, a visibly broad round face with full cheeks and a heavy rounded chin, fair freckled skin, a broad blunt nose, hooded green eyes, dark brown hair braided back from a high forehead, visible fine forehead wrinkles and lines around the eyes, a short lean wiry build with thin arms and a narrow waist, wearing a moss green wool riding surcoat over a quilted linen arming coat, a plain mail collar at the throat, a narrow leather belt, dark wool hose and worn calf-high riding boots, a plain dark brown wool mantle fastened by two plain linen cords, the outer tunic front made as continuous matte woven cloth with a short laced neck slit and hand-sewn seams, bare-headed, all clothing pulled over the head, a single small neck opening tied shut with two thick natural linen cords, entirely plain cloth across the chest`

```
[S], a 39-year-old woman, a visibly broad round face with full cheeks and a heavy rounded chin, fair freckled skin, a broad blunt nose, hooded green eyes, dark brown hair braided back from a high forehead, visible fine forehead wrinkles and lines around the eyes, a short lean wiry build with thin arms and a narrow waist, wearing a moss green wool riding surcoat over a quilted linen arming coat, a plain mail collar at the throat, a narrow leather belt, dark wool hose and worn calf-high riding boots, a plain dark brown wool mantle fastened by two plain linen cords, the outer tunic front made as continuous matte woven cloth with a short laced neck slit and hand-sewn seams, bare-headed, all clothing pulled over the head, a single small neck opening tied shut with two thick natural linen cords, entirely plain cloth across the chest, one standing figure with empty hands, [C-FULL]
```

#### `K-131` Dame Wilhelma Blackreed

**角色 id**：`char_raider_wilhelma_blackreed`

**外貌**：`a 30-year-old woman, an oval face with a wide forehead, ruddy pale skin, a slightly crooked nose, hooded green eyes, black hair braided close around the head, visible fine forehead wrinkles and lines around the eyes, a broad sturdy build, wearing a slate blue wool riding surcoat over a quilted linen arming coat, a plain mail collar at the throat, a narrow leather belt, dark wool hose and worn calf-high riding boots, a short faded olive wool cloak fastened by two plain linen cords, the outer tunic front made as continuous matte woven cloth with a short laced neck slit and hand-sewn seams, bare-headed, all clothing pulled over the head, a single small neck opening tied shut with two thick natural linen cords, entirely plain cloth across the chest`

```
[S], a 30-year-old woman, an oval face with a wide forehead, ruddy pale skin, a slightly crooked nose, hooded green eyes, black hair braided close around the head, visible fine forehead wrinkles and lines around the eyes, a broad sturdy build, wearing a slate blue wool riding surcoat over a quilted linen arming coat, a plain mail collar at the throat, a narrow leather belt, dark wool hose and worn calf-high riding boots, a short faded olive wool cloak fastened by two plain linen cords, the outer tunic front made as continuous matte woven cloth with a short laced neck slit and hand-sewn seams, bare-headed, all clothing pulled over the head, a single small neck opening tied shut with two thick natural linen cords, entirely plain cloth across the chest, one standing figure with empty hands, [C-FULL]
```

#### `K-132` Dame Ysabel Thornmere

**角色 id**：`char_raider_ysabel_thornmere`

**外貌**：`a 63-year-old woman, a very broad square jaw, a low forehead and thick heavy eyebrows, fair freckled skin, a straight narrow nose, narrow dark brown eyes, short uneven silver-grey hair tucked behind the ears, deep crow feet and pronounced lines around the mouth, a short compact muscular build with thick neck and broad forearms, wearing a ochre brown wool riding surcoat over a quilted linen arming coat, a plain mail collar at the throat, a narrow leather belt, dark wool hose and worn calf-high riding boots, a plain dark brown wool mantle fastened by two plain linen cords, the outer tunic front made as continuous matte woven cloth with a short laced neck slit and hand-sewn seams, bare-headed, all clothing pulled over the head, a single small neck opening tied shut with two thick natural linen cords, entirely plain cloth across the chest`

```
[S], a 63-year-old woman, a very broad square jaw, a low forehead and thick heavy eyebrows, fair freckled skin, a straight narrow nose, narrow dark brown eyes, short uneven silver-grey hair tucked behind the ears, deep crow feet and pronounced lines around the mouth, a short compact muscular build with thick neck and broad forearms, wearing a ochre brown wool riding surcoat over a quilted linen arming coat, a plain mail collar at the throat, a narrow leather belt, dark wool hose and worn calf-high riding boots, a plain dark brown wool mantle fastened by two plain linen cords, the outer tunic front made as continuous matte woven cloth with a short laced neck slit and hand-sewn seams, bare-headed, all clothing pulled over the head, a single small neck opening tied shut with two thick natural linen cords, entirely plain cloth across the chest, one standing figure with empty hands, [C-FULL]
```

#### `K-133` Ser Alaric Wychford

**角色 id**：`char_raider_alaric_wychford`

**外貌**：`a 22-year-old man, a triangular heart-shaped face, wide forehead and a markedly pointed narrow chin, warm tan skin, a gently curved prominent nose, wide grey eyes, short cropped sandy brown hair, a short neat beard, a youthful unlined complexion, a short compact muscular build with thick neck and broad forearms, wearing a faded russet wool riding surcoat over a quilted linen arming coat, a plain mail collar at the throat, a narrow leather belt, dark wool hose and worn calf-high riding boots, a plain dark brown wool mantle fastened by two plain linen cords, the outer tunic front made as continuous matte woven cloth with a short laced neck slit and hand-sewn seams, bare-headed, all clothing pulled over the head, a single small neck opening tied shut with two thick natural linen cords, entirely plain cloth across the chest`

```
[S], a 22-year-old man, a triangular heart-shaped face, wide forehead and a markedly pointed narrow chin, warm tan skin, a gently curved prominent nose, wide grey eyes, short cropped sandy brown hair, a short neat beard, a youthful unlined complexion, a short compact muscular build with thick neck and broad forearms, wearing a faded russet wool riding surcoat over a quilted linen arming coat, a plain mail collar at the throat, a narrow leather belt, dark wool hose and worn calf-high riding boots, a plain dark brown wool mantle fastened by two plain linen cords, the outer tunic front made as continuous matte woven cloth with a short laced neck slit and hand-sewn seams, bare-headed, all clothing pulled over the head, a single small neck opening tied shut with two thick natural linen cords, entirely plain cloth across the chest, one standing figure with empty hands, [C-FULL]
```

#### `K-134` Ser Ansel Merewick

**角色 id**：`char_raider_ansel_merewick`

**外貌**：`a 23-year-old man, a broad weathered face and low cheekbones, fair freckled skin, a gently curved prominent nose, alert amber-brown eyes, wavy dark brown hair cut at the ears, smooth bare cheeks and a smooth bare chin, no beard or moustache, a youthful unlined complexion, a short lean wiry build with thin arms and a narrow waist, wearing a moss green wool riding surcoat over a quilted linen arming coat, a plain mail collar at the throat, a narrow leather belt, dark wool hose and worn calf-high riding boots, a short muted ochre wool shoulder cloak fastened by two plain linen cords, the outer tunic front made as continuous matte woven cloth with a short laced neck slit and hand-sewn seams, bare-headed, all clothing pulled over the head, a single small neck opening tied shut with two thick natural linen cords, entirely plain cloth across the chest`

```
[S], a 23-year-old man, a broad weathered face and low cheekbones, fair freckled skin, a gently curved prominent nose, alert amber-brown eyes, wavy dark brown hair cut at the ears, smooth bare cheeks and a smooth bare chin, no beard or moustache, a youthful unlined complexion, a short lean wiry build with thin arms and a narrow waist, wearing a moss green wool riding surcoat over a quilted linen arming coat, a plain mail collar at the throat, a narrow leather belt, dark wool hose and worn calf-high riding boots, a short muted ochre wool shoulder cloak fastened by two plain linen cords, the outer tunic front made as continuous matte woven cloth with a short laced neck slit and hand-sewn seams, bare-headed, all clothing pulled over the head, a single small neck opening tied shut with two thick natural linen cords, entirely plain cloth across the chest, one standing figure with empty hands, [C-FULL]
```

#### `K-135` Ser Berengar Crowhurst

**角色 id**：`char_raider_berengar_crowhurst`

**外貌**：`a 32-year-old man, a broad weathered face and low cheekbones, warm tan skin, a broad blunt nose, alert amber-brown eyes, wavy sandy brown hair cut at the ears, a long thin moustache above a completely bare smooth chin, visible fine forehead wrinkles and lines around the eyes, a short compact muscular build with thick neck and broad forearms, wearing a dark umber wool riding surcoat over a quilted linen arming coat, a plain mail collar at the throat, a narrow leather belt, dark wool hose and worn calf-high riding boots, a plain dark brown wool mantle fastened by two plain linen cords, the outer tunic front made as continuous matte woven cloth with a short laced neck slit and hand-sewn seams, bare-headed, all clothing pulled over the head, a single small neck opening tied shut with two thick natural linen cords, entirely plain cloth across the chest`

```
[S], a 32-year-old man, a broad weathered face and low cheekbones, warm tan skin, a broad blunt nose, alert amber-brown eyes, wavy sandy brown hair cut at the ears, a long thin moustache above a completely bare smooth chin, visible fine forehead wrinkles and lines around the eyes, a short compact muscular build with thick neck and broad forearms, wearing a dark umber wool riding surcoat over a quilted linen arming coat, a plain mail collar at the throat, a narrow leather belt, dark wool hose and worn calf-high riding boots, a plain dark brown wool mantle fastened by two plain linen cords, the outer tunic front made as continuous matte woven cloth with a short laced neck slit and hand-sewn seams, bare-headed, all clothing pulled over the head, a single small neck opening tied shut with two thick natural linen cords, entirely plain cloth across the chest, one standing figure with empty hands, [C-FULL]
```

#### `K-136` Ser Cedric Reedmere

**角色 id**：`char_raider_cedric_reedmere`

**外貌**：`a 33-year-old man, a blunt wide face with prominent cheekbones, ruddy pale skin, a short rounded nose, wide grey eyes, black close-cut curls, a broad close-trimmed beard, visible fine forehead wrinkles and lines around the eyes, a broad sturdy build, wearing a slate blue wool riding surcoat over a quilted linen arming coat, a plain mail collar at the throat, a narrow leather belt, dark wool hose and worn calf-high riding boots, a short faded olive wool cloak fastened by two plain linen cords, the outer tunic front made as continuous matte woven cloth with a short laced neck slit and hand-sewn seams, bare-headed, all clothing pulled over the head, a single small neck opening tied shut with two thick natural linen cords, entirely plain cloth across the chest`

```
[S], a 33-year-old man, a blunt wide face with prominent cheekbones, ruddy pale skin, a short rounded nose, wide grey eyes, black close-cut curls, a broad close-trimmed beard, visible fine forehead wrinkles and lines around the eyes, a broad sturdy build, wearing a slate blue wool riding surcoat over a quilted linen arming coat, a plain mail collar at the throat, a narrow leather belt, dark wool hose and worn calf-high riding boots, a short faded olive wool cloak fastened by two plain linen cords, the outer tunic front made as continuous matte woven cloth with a short laced neck slit and hand-sewn seams, bare-headed, all clothing pulled over the head, a single small neck opening tied shut with two thick natural linen cords, entirely plain cloth across the chest, one standing figure with empty hands, [C-FULL]
```

#### `K-137` Ser Dorian Ashenholt

**角色 id**：`char_raider_dorian_ashenholt`

**外貌**：`a 21-year-old man, an oval face with a wide forehead, fair freckled skin, a wide nose with a low bridge, deep-set hazel eyes, visibly receding sparse dark brown hair cut short, a short neat beard, a youthful unlined complexion, a broad sturdy build, wearing a moss green wool riding surcoat over a quilted linen arming coat, a plain mail collar at the throat, a narrow leather belt, dark wool hose and worn calf-high riding boots, a plain dark brown wool mantle fastened by two plain linen cords, the outer tunic front made as continuous matte woven cloth with a short laced neck slit and hand-sewn seams, bare-headed, all clothing pulled over the head, a single small neck opening tied shut with two thick natural linen cords, entirely plain cloth across the chest`

```
[S], a 21-year-old man, an oval face with a wide forehead, fair freckled skin, a wide nose with a low bridge, deep-set hazel eyes, visibly receding sparse dark brown hair cut short, a short neat beard, a youthful unlined complexion, a broad sturdy build, wearing a moss green wool riding surcoat over a quilted linen arming coat, a plain mail collar at the throat, a narrow leather belt, dark wool hose and worn calf-high riding boots, a plain dark brown wool mantle fastened by two plain linen cords, the outer tunic front made as continuous matte woven cloth with a short laced neck slit and hand-sewn seams, bare-headed, all clothing pulled over the head, a single small neck opening tied shut with two thick natural linen cords, entirely plain cloth across the chest, one standing figure with empty hands, [C-FULL]
```

#### `K-138` Ser Edric Blackreed

**角色 id**：`char_raider_edric_blackreed`

**外貌**：`a 51-year-old man, a triangular heart-shaped face, wide forehead and a markedly pointed narrow chin, ruddy pale skin, a long aquiline nose, calm pale blue eyes, visibly receding sparse black streaked with grey hair cut short, a broad close-trimmed beard, visible fine forehead wrinkles and lines around the eyes, a noticeably tall thin build with narrow shoulders and long limbs, wearing a slate blue wool riding surcoat over a quilted linen arming coat, a plain mail collar at the throat, a narrow leather belt, dark wool hose and worn calf-high riding boots, a short faded olive wool cloak fastened by two plain linen cords, the outer tunic front made as continuous matte woven cloth with a short laced neck slit and hand-sewn seams, bare-headed, all clothing pulled over the head, a single small neck opening tied shut with two thick natural linen cords, entirely plain cloth across the chest`

```
[S], a 51-year-old man, a triangular heart-shaped face, wide forehead and a markedly pointed narrow chin, ruddy pale skin, a long aquiline nose, calm pale blue eyes, visibly receding sparse black streaked with grey hair cut short, a broad close-trimmed beard, visible fine forehead wrinkles and lines around the eyes, a noticeably tall thin build with narrow shoulders and long limbs, wearing a slate blue wool riding surcoat over a quilted linen arming coat, a plain mail collar at the throat, a narrow leather belt, dark wool hose and worn calf-high riding boots, a short faded olive wool cloak fastened by two plain linen cords, the outer tunic front made as continuous matte woven cloth with a short laced neck slit and hand-sewn seams, bare-headed, all clothing pulled over the head, a single small neck opening tied shut with two thick natural linen cords, entirely plain cloth across the chest, one standing figure with empty hands, [C-FULL]
```

#### `K-139` Ser Emrys Thornmere

**角色 id**：`char_raider_emrys_thornmere`

**外貌**：`a 25-year-old man, a very broad square jaw, a low forehead and thick heavy eyebrows, fair freckled skin, a broad blunt nose, hooded green eyes, straight dark brown hair to the jaw, a broad close-trimmed beard, a youthful unlined complexion, a short lean wiry build with thin arms and a narrow waist, wearing a ochre brown wool riding surcoat over a quilted linen arming coat, a plain mail collar at the throat, a narrow leather belt, dark wool hose and worn calf-high riding boots, a short faded olive wool cloak fastened by two plain linen cords, the outer tunic front made as continuous matte woven cloth with a short laced neck slit and hand-sewn seams, bare-headed, all clothing pulled over the head, a single small neck opening tied shut with two thick natural linen cords, entirely plain cloth across the chest`

```
[S], a 25-year-old man, a very broad square jaw, a low forehead and thick heavy eyebrows, fair freckled skin, a broad blunt nose, hooded green eyes, straight dark brown hair to the jaw, a broad close-trimmed beard, a youthful unlined complexion, a short lean wiry build with thin arms and a narrow waist, wearing a ochre brown wool riding surcoat over a quilted linen arming coat, a plain mail collar at the throat, a narrow leather belt, dark wool hose and worn calf-high riding boots, a short faded olive wool cloak fastened by two plain linen cords, the outer tunic front made as continuous matte woven cloth with a short laced neck slit and hand-sewn seams, bare-headed, all clothing pulled over the head, a single small neck opening tied shut with two thick natural linen cords, entirely plain cloth across the chest, one standing figure with empty hands, [C-FULL]
```

#### `K-140` Ser Florian Duskfen

**角色 id**：`char_raider_florian_duskfen`

**外貌**：`a 25-year-old man, a long face with a rounded jaw, fair freckled skin, a long aquiline nose, alert amber-brown eyes, straight dark brown hair to the jaw, smooth bare cheeks and a smooth bare chin, no beard or moustache, a youthful unlined complexion, a broad sturdy build, wearing a ochre brown wool riding surcoat over a quilted linen arming coat, a plain mail collar at the throat, a narrow leather belt, dark wool hose and worn calf-high riding boots, a short faded olive wool cloak fastened by two plain linen cords, the outer tunic front made as continuous matte woven cloth with a short laced neck slit and hand-sewn seams, bare-headed, all clothing pulled over the head, a single small neck opening tied shut with two thick natural linen cords, entirely plain cloth across the chest`

```
[S], a 25-year-old man, a long face with a rounded jaw, fair freckled skin, a long aquiline nose, alert amber-brown eyes, straight dark brown hair to the jaw, smooth bare cheeks and a smooth bare chin, no beard or moustache, a youthful unlined complexion, a broad sturdy build, wearing a ochre brown wool riding surcoat over a quilted linen arming coat, a plain mail collar at the throat, a narrow leather belt, dark wool hose and worn calf-high riding boots, a short faded olive wool cloak fastened by two plain linen cords, the outer tunic front made as continuous matte woven cloth with a short laced neck slit and hand-sewn seams, bare-headed, all clothing pulled over the head, a single small neck opening tied shut with two thick natural linen cords, entirely plain cloth across the chest, one standing figure with empty hands, [C-FULL]
```

#### `K-141` Ser Gareth Wychford

**角色 id**：`char_raider_gareth_wychford`

**外貌**：`a 29-year-old man, a compact face and a small cleft chin, warm tan skin, a gently curved prominent nose, alert amber-brown eyes, rough sandy brown hair brushed back from the forehead, a broad close-trimmed beard, a youthful unlined complexion, a short visibly stout heavyset build with a round waist and broad chest, wearing a faded russet wool riding surcoat over a quilted linen arming coat, a plain mail collar at the throat, a narrow leather belt, dark wool hose and worn calf-high riding boots, a short faded olive wool cloak fastened by two plain linen cords, the outer tunic front made as continuous matte woven cloth with a short laced neck slit and hand-sewn seams, bare-headed, all clothing pulled over the head, a single small neck opening tied shut with two thick natural linen cords, entirely plain cloth across the chest`

```
[S], a 29-year-old man, a compact face and a small cleft chin, warm tan skin, a gently curved prominent nose, alert amber-brown eyes, rough sandy brown hair brushed back from the forehead, a broad close-trimmed beard, a youthful unlined complexion, a short visibly stout heavyset build with a round waist and broad chest, wearing a faded russet wool riding surcoat over a quilted linen arming coat, a plain mail collar at the throat, a narrow leather belt, dark wool hose and worn calf-high riding boots, a short faded olive wool cloak fastened by two plain linen cords, the outer tunic front made as continuous matte woven cloth with a short laced neck slit and hand-sewn seams, bare-headed, all clothing pulled over the head, a single small neck opening tied shut with two thick natural linen cords, entirely plain cloth across the chest, one standing figure with empty hands, [C-FULL]
```

#### `K-142` Ser Hadrian Merewick

**角色 id**：`char_raider_hadrian_merewick`

**外貌**：`a 33-year-old man, a very long narrow bony face with visibly hollow cheeks, fair freckled skin, a straight narrow nose, hooded green eyes, rough dark brown hair brushed back from the forehead, a long thin moustache above a completely bare smooth chin, visible fine forehead wrinkles and lines around the eyes, a short compact muscular build with thick neck and broad forearms, wearing a moss green wool riding surcoat over a quilted linen arming coat, a plain mail collar at the throat, a narrow leather belt, dark wool hose and worn calf-high riding boots, a plain dark brown wool mantle fastened by two plain linen cords, the outer tunic front made as continuous matte woven cloth with a short laced neck slit and hand-sewn seams, bare-headed, all clothing pulled over the head, a single small neck opening tied shut with two thick natural linen cords, entirely plain cloth across the chest`

```
[S], a 33-year-old man, a very long narrow bony face with visibly hollow cheeks, fair freckled skin, a straight narrow nose, hooded green eyes, rough dark brown hair brushed back from the forehead, a long thin moustache above a completely bare smooth chin, visible fine forehead wrinkles and lines around the eyes, a short compact muscular build with thick neck and broad forearms, wearing a moss green wool riding surcoat over a quilted linen arming coat, a plain mail collar at the throat, a narrow leather belt, dark wool hose and worn calf-high riding boots, a plain dark brown wool mantle fastened by two plain linen cords, the outer tunic front made as continuous matte woven cloth with a short laced neck slit and hand-sewn seams, bare-headed, all clothing pulled over the head, a single small neck opening tied shut with two thick natural linen cords, entirely plain cloth across the chest, one standing figure with empty hands, [C-FULL]
```

#### `K-143` Ser Ivo Crowhurst

**角色 id**：`char_raider_ivo_crowhurst`

**外貌**：`a 25-year-old man, a very long narrow bony face with visibly hollow cheeks, warm tan skin, a straight narrow nose, deep-set hazel eyes, straight sandy brown hair to the jaw, a broad close-trimmed beard, a youthful unlined complexion, a noticeably tall thin build with narrow shoulders and long limbs, wearing a dark umber wool riding surcoat over a quilted linen arming coat, a plain mail collar at the throat, a narrow leather belt, dark wool hose and worn calf-high riding boots, a plain dark brown wool mantle fastened by two plain linen cords, the outer tunic front made as continuous matte woven cloth with a short laced neck slit and hand-sewn seams, bare-headed, all clothing pulled over the head, a single small neck opening tied shut with two thick natural linen cords, entirely plain cloth across the chest`

```
[S], a 25-year-old man, a very long narrow bony face with visibly hollow cheeks, warm tan skin, a straight narrow nose, deep-set hazel eyes, straight sandy brown hair to the jaw, a broad close-trimmed beard, a youthful unlined complexion, a noticeably tall thin build with narrow shoulders and long limbs, wearing a dark umber wool riding surcoat over a quilted linen arming coat, a plain mail collar at the throat, a narrow leather belt, dark wool hose and worn calf-high riding boots, a plain dark brown wool mantle fastened by two plain linen cords, the outer tunic front made as continuous matte woven cloth with a short laced neck slit and hand-sewn seams, bare-headed, all clothing pulled over the head, a single small neck opening tied shut with two thick natural linen cords, entirely plain cloth across the chest, one standing figure with empty hands, [C-FULL]
```

#### `K-144` Ser Jasper Reedmere

**角色 id**：`char_raider_jasper_reedmere`

**外貌**：`a 36-year-old man, a very long narrow bony face with visibly hollow cheeks, ruddy pale skin, a wide nose with a low bridge, deep-set hazel eyes, straight black hair to the jaw, a short neat beard, visible fine forehead wrinkles and lines around the eyes, a short visibly stout heavyset build with a round waist and broad chest, wearing a slate blue wool riding surcoat over a quilted linen arming coat, a plain mail collar at the throat, a narrow leather belt, dark wool hose and worn calf-high riding boots, a plain dark brown wool mantle fastened by two plain linen cords, the outer tunic front made as continuous matte woven cloth with a short laced neck slit and hand-sewn seams, bare-headed, all clothing pulled over the head, a single small neck opening tied shut with two thick natural linen cords, entirely plain cloth across the chest`

```
[S], a 36-year-old man, a very long narrow bony face with visibly hollow cheeks, ruddy pale skin, a wide nose with a low bridge, deep-set hazel eyes, straight black hair to the jaw, a short neat beard, visible fine forehead wrinkles and lines around the eyes, a short visibly stout heavyset build with a round waist and broad chest, wearing a slate blue wool riding surcoat over a quilted linen arming coat, a plain mail collar at the throat, a narrow leather belt, dark wool hose and worn calf-high riding boots, a plain dark brown wool mantle fastened by two plain linen cords, the outer tunic front made as continuous matte woven cloth with a short laced neck slit and hand-sewn seams, bare-headed, all clothing pulled over the head, a single small neck opening tied shut with two thick natural linen cords, entirely plain cloth across the chest, one standing figure with empty hands, [C-FULL]
```

#### `K-145` Ser Leofric Ashenholt

**角色 id**：`char_raider_leofric_ashenholt`

**外貌**：`a 41-year-old man, a long narrow face with high cheekbones, fair freckled skin, a gently curved prominent nose, deep-set hazel eyes, short cropped dark brown hair, a long thin moustache above a completely bare smooth chin, visible fine forehead wrinkles and lines around the eyes, a noticeably tall thin build with narrow shoulders and long limbs, wearing a moss green wool riding surcoat over a quilted linen arming coat, a plain mail collar at the throat, a narrow leather belt, dark wool hose and worn calf-high riding boots, a short muted ochre wool shoulder cloak fastened by two plain linen cords, the outer tunic front made as continuous matte woven cloth with a short laced neck slit and hand-sewn seams, bare-headed, all clothing pulled over the head, a single small neck opening tied shut with two thick natural linen cords, entirely plain cloth across the chest`

```
[S], a 41-year-old man, a long narrow face with high cheekbones, fair freckled skin, a gently curved prominent nose, deep-set hazel eyes, short cropped dark brown hair, a long thin moustache above a completely bare smooth chin, visible fine forehead wrinkles and lines around the eyes, a noticeably tall thin build with narrow shoulders and long limbs, wearing a moss green wool riding surcoat over a quilted linen arming coat, a plain mail collar at the throat, a narrow leather belt, dark wool hose and worn calf-high riding boots, a short muted ochre wool shoulder cloak fastened by two plain linen cords, the outer tunic front made as continuous matte woven cloth with a short laced neck slit and hand-sewn seams, bare-headed, all clothing pulled over the head, a single small neck opening tied shut with two thick natural linen cords, entirely plain cloth across the chest, one standing figure with empty hands, [C-FULL]
```

#### `K-146` Ser Lucan Blackreed

**角色 id**：`char_raider_lucan_blackreed`

**外貌**：`a 29-year-old man, a long narrow face with high cheekbones, ruddy pale skin, a broad blunt nose, deep-set hazel eyes, short cropped black hair, a short neat beard, a youthful unlined complexion, a short visibly stout heavyset build with a round waist and broad chest, wearing a slate blue wool riding surcoat over a quilted linen arming coat, a plain mail collar at the throat, a narrow leather belt, dark wool hose and worn calf-high riding boots, a plain dark brown wool mantle fastened by two plain linen cords, the outer tunic front made as continuous matte woven cloth with a short laced neck slit and hand-sewn seams, bare-headed, all clothing pulled over the head, a single small neck opening tied shut with two thick natural linen cords, entirely plain cloth across the chest`

```
[S], a 29-year-old man, a long narrow face with high cheekbones, ruddy pale skin, a broad blunt nose, deep-set hazel eyes, short cropped black hair, a short neat beard, a youthful unlined complexion, a short visibly stout heavyset build with a round waist and broad chest, wearing a slate blue wool riding surcoat over a quilted linen arming coat, a plain mail collar at the throat, a narrow leather belt, dark wool hose and worn calf-high riding boots, a plain dark brown wool mantle fastened by two plain linen cords, the outer tunic front made as continuous matte woven cloth with a short laced neck slit and hand-sewn seams, bare-headed, all clothing pulled over the head, a single small neck opening tied shut with two thick natural linen cords, entirely plain cloth across the chest, one standing figure with empty hands, [C-FULL]
```

#### `K-147` Ser Merek Thornmere

**角色 id**：`char_raider_merek_thornmere`

**外貌**：`a 59-year-old man, a very long narrow bony face with visibly hollow cheeks, fair freckled skin, a gently curved prominent nose, hooded green eyes, rough dark brown streaked with grey hair brushed back from the forehead, a short neat beard, deep crow feet and pronounced lines around the mouth, a short visibly stout heavyset build with a round waist and broad chest, wearing a ochre brown wool riding surcoat over a quilted linen arming coat, a plain mail collar at the throat, a narrow leather belt, dark wool hose and worn calf-high riding boots, a short faded olive wool cloak fastened by two plain linen cords, the outer tunic front made as continuous matte woven cloth with a short laced neck slit and hand-sewn seams, bare-headed, all clothing pulled over the head, a single small neck opening tied shut with two thick natural linen cords, entirely plain cloth across the chest`

```
[S], a 59-year-old man, a very long narrow bony face with visibly hollow cheeks, fair freckled skin, a gently curved prominent nose, hooded green eyes, rough dark brown streaked with grey hair brushed back from the forehead, a short neat beard, deep crow feet and pronounced lines around the mouth, a short visibly stout heavyset build with a round waist and broad chest, wearing a ochre brown wool riding surcoat over a quilted linen arming coat, a plain mail collar at the throat, a narrow leather belt, dark wool hose and worn calf-high riding boots, a short faded olive wool cloak fastened by two plain linen cords, the outer tunic front made as continuous matte woven cloth with a short laced neck slit and hand-sewn seams, bare-headed, all clothing pulled over the head, a single small neck opening tied shut with two thick natural linen cords, entirely plain cloth across the chest, one standing figure with empty hands, [C-FULL]
```

#### `K-148` Ser Odo Duskfen

**角色 id**：`char_raider_odo_duskfen`

**外貌**：`a 24-year-old man, an oval face with a wide forehead, fair freckled skin, a broad blunt nose, narrow dark brown eyes, dark brown close-cut curls, rough stubble, a youthful unlined complexion, a short visibly stout heavyset build with a round waist and broad chest, wearing a ochre brown wool riding surcoat over a quilted linen arming coat, a plain mail collar at the throat, a narrow leather belt, dark wool hose and worn calf-high riding boots, a plain dark brown wool mantle fastened by two plain linen cords, the outer tunic front made as continuous matte woven cloth with a short laced neck slit and hand-sewn seams, bare-headed, all clothing pulled over the head, a single small neck opening tied shut with two thick natural linen cords, entirely plain cloth across the chest`

```
[S], a 24-year-old man, an oval face with a wide forehead, fair freckled skin, a broad blunt nose, narrow dark brown eyes, dark brown close-cut curls, rough stubble, a youthful unlined complexion, a short visibly stout heavyset build with a round waist and broad chest, wearing a ochre brown wool riding surcoat over a quilted linen arming coat, a plain mail collar at the throat, a narrow leather belt, dark wool hose and worn calf-high riding boots, a plain dark brown wool mantle fastened by two plain linen cords, the outer tunic front made as continuous matte woven cloth with a short laced neck slit and hand-sewn seams, bare-headed, all clothing pulled over the head, a single small neck opening tied shut with two thick natural linen cords, entirely plain cloth across the chest, one standing figure with empty hands, [C-FULL]
```

#### `K-149` Ser Percival Wychford

**角色 id**：`char_raider_percival_wychford`

**外貌**：`a 32-year-old man, a compact face and a small cleft chin, warm tan skin, a slightly crooked nose, alert amber-brown eyes, rough sandy brown hair brushed back from the forehead, a broad close-trimmed beard, visible fine forehead wrinkles and lines around the eyes, a short visibly stout heavyset build with a round waist and broad chest, wearing a faded russet wool riding surcoat over a quilted linen arming coat, a plain mail collar at the throat, a narrow leather belt, dark wool hose and worn calf-high riding boots, a plain dark brown wool mantle fastened by two plain linen cords, the outer tunic front made as continuous matte woven cloth with a short laced neck slit and hand-sewn seams, bare-headed, all clothing pulled over the head, a single small neck opening tied shut with two thick natural linen cords, entirely plain cloth across the chest`

```
[S], a 32-year-old man, a compact face and a small cleft chin, warm tan skin, a slightly crooked nose, alert amber-brown eyes, rough sandy brown hair brushed back from the forehead, a broad close-trimmed beard, visible fine forehead wrinkles and lines around the eyes, a short visibly stout heavyset build with a round waist and broad chest, wearing a faded russet wool riding surcoat over a quilted linen arming coat, a plain mail collar at the throat, a narrow leather belt, dark wool hose and worn calf-high riding boots, a plain dark brown wool mantle fastened by two plain linen cords, the outer tunic front made as continuous matte woven cloth with a short laced neck slit and hand-sewn seams, bare-headed, all clothing pulled over the head, a single small neck opening tied shut with two thick natural linen cords, entirely plain cloth across the chest, one standing figure with empty hands, [C-FULL]
```

#### `K-150` Ser Quentin Merewick

**角色 id**：`char_raider_quentin_merewick`

**外貌**：`a 37-year-old man, an oval face with a wide forehead, fair freckled skin, a short rounded nose, narrow dark brown eyes, dark brown close-cut curls, rough stubble, visible fine forehead wrinkles and lines around the eyes, a noticeably tall thin build with narrow shoulders and long limbs, wearing a moss green wool riding surcoat over a quilted linen arming coat, a plain mail collar at the throat, a narrow leather belt, dark wool hose and worn calf-high riding boots, a short faded olive wool cloak fastened by two plain linen cords, the outer tunic front made as continuous matte woven cloth with a short laced neck slit and hand-sewn seams, bare-headed, all clothing pulled over the head, a single small neck opening tied shut with two thick natural linen cords, entirely plain cloth across the chest`

```
[S], a 37-year-old man, an oval face with a wide forehead, fair freckled skin, a short rounded nose, narrow dark brown eyes, dark brown close-cut curls, rough stubble, visible fine forehead wrinkles and lines around the eyes, a noticeably tall thin build with narrow shoulders and long limbs, wearing a moss green wool riding surcoat over a quilted linen arming coat, a plain mail collar at the throat, a narrow leather belt, dark wool hose and worn calf-high riding boots, a short faded olive wool cloak fastened by two plain linen cords, the outer tunic front made as continuous matte woven cloth with a short laced neck slit and hand-sewn seams, bare-headed, all clothing pulled over the head, a single small neck opening tied shut with two thick natural linen cords, entirely plain cloth across the chest, one standing figure with empty hands, [C-FULL]
```

#### `K-151` Ser Roderic Crowhurst

**角色 id**：`char_raider_roderic_crowhurst`

**外貌**：`a 40-year-old man, a blunt wide face with prominent cheekbones, warm tan skin, a slightly crooked nose, calm pale blue eyes, short cropped sandy brown hair, a short neat beard, visible fine forehead wrinkles and lines around the eyes, a noticeably tall thin build with narrow shoulders and long limbs, wearing a dark umber wool riding surcoat over a quilted linen arming coat, a plain mail collar at the throat, a narrow leather belt, dark wool hose and worn calf-high riding boots, a short faded olive wool cloak fastened by two plain linen cords, the outer tunic front made as continuous matte woven cloth with a short laced neck slit and hand-sewn seams, bare-headed, all clothing pulled over the head, a single small neck opening tied shut with two thick natural linen cords, entirely plain cloth across the chest`

```
[S], a 40-year-old man, a blunt wide face with prominent cheekbones, warm tan skin, a slightly crooked nose, calm pale blue eyes, short cropped sandy brown hair, a short neat beard, visible fine forehead wrinkles and lines around the eyes, a noticeably tall thin build with narrow shoulders and long limbs, wearing a dark umber wool riding surcoat over a quilted linen arming coat, a plain mail collar at the throat, a narrow leather belt, dark wool hose and worn calf-high riding boots, a short faded olive wool cloak fastened by two plain linen cords, the outer tunic front made as continuous matte woven cloth with a short laced neck slit and hand-sewn seams, bare-headed, all clothing pulled over the head, a single small neck opening tied shut with two thick natural linen cords, entirely plain cloth across the chest, one standing figure with empty hands, [C-FULL]
```

#### `K-152` Ser Silas Reedmere

**角色 id**：`char_raider_silas_reedmere`

**外貌**：`a 52-year-old man, a very broad square jaw, a low forehead and thick heavy eyebrows, ruddy pale skin, a long aquiline nose, narrow dark brown eyes, rough black streaked with grey hair brushed back from the forehead, a short neat beard, visible fine forehead wrinkles and lines around the eyes, a short lean wiry build with thin arms and a narrow waist, wearing a slate blue wool riding surcoat over a quilted linen arming coat, a plain mail collar at the throat, a narrow leather belt, dark wool hose and worn calf-high riding boots, a short faded olive wool cloak fastened by two plain linen cords, the outer tunic front made as continuous matte woven cloth with a short laced neck slit and hand-sewn seams, bare-headed, all clothing pulled over the head, a single small neck opening tied shut with two thick natural linen cords, entirely plain cloth across the chest`

```
[S], a 52-year-old man, a very broad square jaw, a low forehead and thick heavy eyebrows, ruddy pale skin, a long aquiline nose, narrow dark brown eyes, rough black streaked with grey hair brushed back from the forehead, a short neat beard, visible fine forehead wrinkles and lines around the eyes, a short lean wiry build with thin arms and a narrow waist, wearing a slate blue wool riding surcoat over a quilted linen arming coat, a plain mail collar at the throat, a narrow leather belt, dark wool hose and worn calf-high riding boots, a short faded olive wool cloak fastened by two plain linen cords, the outer tunic front made as continuous matte woven cloth with a short laced neck slit and hand-sewn seams, bare-headed, all clothing pulled over the head, a single small neck opening tied shut with two thick natural linen cords, entirely plain cloth across the chest, one standing figure with empty hands, [C-FULL]
```

#### `K-153` Ser Theobald Ashenholt

**角色 id**：`char_raider_theobald_ashenholt`

**外貌**：`a 54-year-old man, a very broad square jaw, a low forehead and thick heavy eyebrows, fair freckled skin, a wide nose with a low bridge, deep-set hazel eyes, wavy dark brown streaked with grey hair cut at the ears, rough stubble, visible fine forehead wrinkles and lines around the eyes, a short lean wiry build with thin arms and a narrow waist, wearing a moss green wool riding surcoat over a quilted linen arming coat, a plain mail collar at the throat, a narrow leather belt, dark wool hose and worn calf-high riding boots, a plain dark brown wool mantle fastened by two plain linen cords, the outer tunic front made as continuous matte woven cloth with a short laced neck slit and hand-sewn seams, bare-headed, all clothing pulled over the head, a single small neck opening tied shut with two thick natural linen cords, entirely plain cloth across the chest`

```
[S], a 54-year-old man, a very broad square jaw, a low forehead and thick heavy eyebrows, fair freckled skin, a wide nose with a low bridge, deep-set hazel eyes, wavy dark brown streaked with grey hair cut at the ears, rough stubble, visible fine forehead wrinkles and lines around the eyes, a short lean wiry build with thin arms and a narrow waist, wearing a moss green wool riding surcoat over a quilted linen arming coat, a plain mail collar at the throat, a narrow leather belt, dark wool hose and worn calf-high riding boots, a plain dark brown wool mantle fastened by two plain linen cords, the outer tunic front made as continuous matte woven cloth with a short laced neck slit and hand-sewn seams, bare-headed, all clothing pulled over the head, a single small neck opening tied shut with two thick natural linen cords, entirely plain cloth across the chest, one standing figure with empty hands, [C-FULL]
```

#### `K-154` Ser Tristan Blackreed

**角色 id**：`char_raider_tristan_blackreed`

**外貌**：`a 63-year-old man, a broad weathered face and low cheekbones, ruddy pale skin, a straight narrow nose, wide grey eyes, rough silver-grey hair brushed back from the forehead, a broad close-trimmed beard, deep crow feet and pronounced lines around the mouth, a broad sturdy build, wearing a slate blue wool riding surcoat over a quilted linen arming coat, a plain mail collar at the throat, a narrow leather belt, dark wool hose and worn calf-high riding boots, a short muted ochre wool shoulder cloak fastened by two plain linen cords, the outer tunic front made as continuous matte woven cloth with a short laced neck slit and hand-sewn seams, bare-headed, all clothing pulled over the head, a single small neck opening tied shut with two thick natural linen cords, entirely plain cloth across the chest`

```
[S], a 63-year-old man, a broad weathered face and low cheekbones, ruddy pale skin, a straight narrow nose, wide grey eyes, rough silver-grey hair brushed back from the forehead, a broad close-trimmed beard, deep crow feet and pronounced lines around the mouth, a broad sturdy build, wearing a slate blue wool riding surcoat over a quilted linen arming coat, a plain mail collar at the throat, a narrow leather belt, dark wool hose and worn calf-high riding boots, a short muted ochre wool shoulder cloak fastened by two plain linen cords, the outer tunic front made as continuous matte woven cloth with a short laced neck slit and hand-sewn seams, bare-headed, all clothing pulled over the head, a single small neck opening tied shut with two thick natural linen cords, entirely plain cloth across the chest, one standing figure with empty hands, [C-FULL]
```

#### `K-155` Ser Ulric Thornmere

**角色 id**：`char_raider_ulric_thornmere`

**外貌**：`a 25-year-old man, a long narrow face with high cheekbones, fair freckled skin, a wide nose with a low bridge, deep-set hazel eyes, short cropped dark brown hair, rough stubble, a youthful unlined complexion, a noticeably tall thin build with narrow shoulders and long limbs, wearing a ochre brown wool surcoat over a padded linen coat with a modest mail collar, a simple brown leather belt, dark wool hose and worn leather boots, a plain dark brown wool mantle fastened by two plain linen cords, the outer tunic front made as continuous matte woven cloth with a short laced neck slit and hand-sewn seams, bare-headed, all clothing pulled over the head, a single small neck opening tied shut with two thick natural linen cords, entirely plain cloth across the chest`

```
[S], a 25-year-old man, a long narrow face with high cheekbones, fair freckled skin, a wide nose with a low bridge, deep-set hazel eyes, short cropped dark brown hair, rough stubble, a youthful unlined complexion, a noticeably tall thin build with narrow shoulders and long limbs, wearing a ochre brown wool surcoat over a padded linen coat with a modest mail collar, a simple brown leather belt, dark wool hose and worn leather boots, a plain dark brown wool mantle fastened by two plain linen cords, the outer tunic front made as continuous matte woven cloth with a short laced neck slit and hand-sewn seams, bare-headed, all clothing pulled over the head, a single small neck opening tied shut with two thick natural linen cords, entirely plain cloth across the chest, one standing figure with empty hands, [C-FULL]
```

#### `K-156` Ser Valerian Duskfen

**角色 id**：`char_raider_valerian_duskfen`

**外貌**：`a 33-year-old man, a visibly broad round face with full cheeks and a heavy rounded chin, fair freckled skin, a gently curved prominent nose, hooded green eyes, visibly receding sparse dark brown hair cut short, a short neat beard, visible fine forehead wrinkles and lines around the eyes, a short visibly stout heavyset build with a round waist and broad chest, wearing a short ochre brown wool hooded cape laid back from the head over a simple brown wool tunic, a plain cord belt, dark hose and soft weathered leather shoes, a short muted ochre wool shoulder cloak fastened by two plain linen cords, the outer tunic front made as continuous matte woven cloth with a short laced neck slit and hand-sewn seams, bare-headed, all clothing pulled over the head, a single small neck opening tied shut with two thick natural linen cords, entirely plain cloth across the chest`

```
[S], a 33-year-old man, a visibly broad round face with full cheeks and a heavy rounded chin, fair freckled skin, a gently curved prominent nose, hooded green eyes, visibly receding sparse dark brown hair cut short, a short neat beard, visible fine forehead wrinkles and lines around the eyes, a short visibly stout heavyset build with a round waist and broad chest, wearing a short ochre brown wool hooded cape laid back from the head over a simple brown wool tunic, a plain cord belt, dark hose and soft weathered leather shoes, a short muted ochre wool shoulder cloak fastened by two plain linen cords, the outer tunic front made as continuous matte woven cloth with a short laced neck slit and hand-sewn seams, bare-headed, all clothing pulled over the head, a single small neck opening tied shut with two thick natural linen cords, entirely plain cloth across the chest, one standing figure with empty hands, [C-FULL]
```

#### `K-157` Ser Wulfric Wychford

**角色 id**：`char_raider_wulfric_wychford`

**外貌**：`a 22-year-old man, an oval face with a wide forehead, warm tan skin, a broad blunt nose, narrow dark brown eyes, sandy brown close-cut curls, rough stubble, a youthful unlined complexion, a short lean wiry build with thin arms and a narrow waist, wearing a short faded russet wool hooded cape laid back from the head over a simple brown wool tunic, a plain cord belt, dark hose and soft weathered leather shoes, a short faded olive wool cloak fastened by two plain linen cords, the outer tunic front made as continuous matte woven cloth with a short laced neck slit and hand-sewn seams, bare-headed, all clothing pulled over the head, a single small neck opening tied shut with two thick natural linen cords, entirely plain cloth across the chest`

```
[S], a 22-year-old man, an oval face with a wide forehead, warm tan skin, a broad blunt nose, narrow dark brown eyes, sandy brown close-cut curls, rough stubble, a youthful unlined complexion, a short lean wiry build with thin arms and a narrow waist, wearing a short faded russet wool hooded cape laid back from the head over a simple brown wool tunic, a plain cord belt, dark hose and soft weathered leather shoes, a short faded olive wool cloak fastened by two plain linen cords, the outer tunic front made as continuous matte woven cloth with a short laced neck slit and hand-sewn seams, bare-headed, all clothing pulled over the head, a single small neck opening tied shut with two thick natural linen cords, entirely plain cloth across the chest, one standing figure with empty hands, [C-FULL]
```

#### `K-158` Ser Ysarn Merewick

**角色 id**：`char_raider_ysarn_merewick`

**外貌**：`a 49-year-old man, a very long narrow bony face with visibly hollow cheeks, fair freckled skin, a straight narrow nose, narrow dark brown eyes, wavy dark brown streaked with grey hair cut at the ears, a short neat beard, visible fine forehead wrinkles and lines around the eyes, a broad sturdy build, wearing a short moss green wool hooded cape laid back from the head over a simple brown wool tunic, a plain cord belt, dark hose and soft weathered leather shoes, a plain dark brown wool mantle fastened by two plain linen cords, the outer tunic front made as continuous matte woven cloth with a short laced neck slit and hand-sewn seams, bare-headed, all clothing pulled over the head, a single small neck opening tied shut with two thick natural linen cords, entirely plain cloth across the chest`

```
[S], a 49-year-old man, a very long narrow bony face with visibly hollow cheeks, fair freckled skin, a straight narrow nose, narrow dark brown eyes, wavy dark brown streaked with grey hair cut at the ears, a short neat beard, visible fine forehead wrinkles and lines around the eyes, a broad sturdy build, wearing a short moss green wool hooded cape laid back from the head over a simple brown wool tunic, a plain cord belt, dark hose and soft weathered leather shoes, a plain dark brown wool mantle fastened by two plain linen cords, the outer tunic front made as continuous matte woven cloth with a short laced neck slit and hand-sewn seams, bare-headed, all clothing pulled over the head, a single small neck opening tied shut with two thick natural linen cords, entirely plain cloth across the chest, one standing figure with empty hands, [C-FULL]
```

#### `K-159` Dame Adelina Crowhurst

**角色 id**：`char_raider_adelina_crowhurst`

**外貌**：`a 36-year-old woman, a long face with a rounded jaw, warm tan skin, a long aquiline nose, calm pale blue eyes, short uneven sandy brown hair tucked behind the ears, visible fine forehead wrinkles and lines around the eyes, a noticeably tall thin build with narrow shoulders and long limbs, wearing a short dark umber wool hooded cape laid back from the head over a simple brown wool tunic, a plain cord belt, dark hose and soft weathered leather shoes, a short faded olive wool cloak fastened by two plain linen cords, the outer tunic front made as continuous matte woven cloth with a short laced neck slit and hand-sewn seams, bare-headed, all clothing pulled over the head, a single small neck opening tied shut with two thick natural linen cords, entirely plain cloth across the chest`

```
[S], a 36-year-old woman, a long face with a rounded jaw, warm tan skin, a long aquiline nose, calm pale blue eyes, short uneven sandy brown hair tucked behind the ears, visible fine forehead wrinkles and lines around the eyes, a noticeably tall thin build with narrow shoulders and long limbs, wearing a short dark umber wool hooded cape laid back from the head over a simple brown wool tunic, a plain cord belt, dark hose and soft weathered leather shoes, a short faded olive wool cloak fastened by two plain linen cords, the outer tunic front made as continuous matte woven cloth with a short laced neck slit and hand-sewn seams, bare-headed, all clothing pulled over the head, a single small neck opening tied shut with two thick natural linen cords, entirely plain cloth across the chest, one standing figure with empty hands, [C-FULL]
```

#### `K-160` Dame Cecily Ashenholt

**角色 id**：`char_raider_cecily_ashenholt`

**外貌**：`a 21-year-old woman, a long face with a rounded jaw, fair freckled skin, a slightly crooked nose, wide grey eyes, dark brown hair in a single thick plait over one shoulder, a youthful unlined complexion, a broad sturdy build, wearing a moss green wool surcoat over a padded linen coat with a modest mail collar, a simple brown leather belt, dark wool hose and worn leather boots, a short faded olive wool cloak fastened by two plain linen cords, the outer tunic front made as continuous matte woven cloth with a short laced neck slit and hand-sewn seams, bare-headed, all clothing pulled over the head, a single small neck opening tied shut with two thick natural linen cords, entirely plain cloth across the chest`

```
[S], a 21-year-old woman, a long face with a rounded jaw, fair freckled skin, a slightly crooked nose, wide grey eyes, dark brown hair in a single thick plait over one shoulder, a youthful unlined complexion, a broad sturdy build, wearing a moss green wool surcoat over a padded linen coat with a modest mail collar, a simple brown leather belt, dark wool hose and worn leather boots, a short faded olive wool cloak fastened by two plain linen cords, the outer tunic front made as continuous matte woven cloth with a short laced neck slit and hand-sewn seams, bare-headed, all clothing pulled over the head, a single small neck opening tied shut with two thick natural linen cords, entirely plain cloth across the chest, one standing figure with empty hands, [C-FULL]
```

#### `K-161` Dame Delphine Blackreed

**角色 id**：`char_raider_delphine_blackreed`

**外貌**：`a 25-year-old woman, a long face with a rounded jaw, ruddy pale skin, a long aquiline nose, wide grey eyes, black hair in a single thick plait over one shoulder, a youthful unlined complexion, a broad sturdy build, wearing a slate blue wool surcoat over a padded linen coat with a modest mail collar, a simple brown leather belt, dark wool hose and worn leather boots, a short faded olive wool cloak fastened by two plain linen cords, the outer tunic front made as continuous matte woven cloth with a short laced neck slit and hand-sewn seams, bare-headed, all clothing pulled over the head, a single small neck opening tied shut with two thick natural linen cords, entirely plain cloth across the chest`

```
[S], a 25-year-old woman, a long face with a rounded jaw, ruddy pale skin, a long aquiline nose, wide grey eyes, black hair in a single thick plait over one shoulder, a youthful unlined complexion, a broad sturdy build, wearing a slate blue wool surcoat over a padded linen coat with a modest mail collar, a simple brown leather belt, dark wool hose and worn leather boots, a short faded olive wool cloak fastened by two plain linen cords, the outer tunic front made as continuous matte woven cloth with a short laced neck slit and hand-sewn seams, bare-headed, all clothing pulled over the head, a single small neck opening tied shut with two thick natural linen cords, entirely plain cloth across the chest, one standing figure with empty hands, [C-FULL]
```

#### `K-162` Dame Eleanor Thornmere

**角色 id**：`char_raider_eleanor_thornmere`

**外貌**：`a 60-year-old woman, a very long narrow bony face with visibly hollow cheeks, fair freckled skin, a gently curved prominent nose, deep-set hazel eyes, silver-grey hair swept back into a plain low bun, deep crow feet and pronounced lines around the mouth, a broad sturdy build, wearing a ochre brown wool surcoat over a padded linen coat with a modest mail collar, a simple brown leather belt, dark wool hose and worn leather boots, a plain dark brown wool mantle fastened by two plain linen cords, the outer tunic front made as continuous matte woven cloth with a short laced neck slit and hand-sewn seams, bare-headed, all clothing pulled over the head, a single small neck opening tied shut with two thick natural linen cords, entirely plain cloth across the chest`

```
[S], a 60-year-old woman, a very long narrow bony face with visibly hollow cheeks, fair freckled skin, a gently curved prominent nose, deep-set hazel eyes, silver-grey hair swept back into a plain low bun, deep crow feet and pronounced lines around the mouth, a broad sturdy build, wearing a ochre brown wool surcoat over a padded linen coat with a modest mail collar, a simple brown leather belt, dark wool hose and worn leather boots, a plain dark brown wool mantle fastened by two plain linen cords, the outer tunic front made as continuous matte woven cloth with a short laced neck slit and hand-sewn seams, bare-headed, all clothing pulled over the head, a single small neck opening tied shut with two thick natural linen cords, entirely plain cloth across the chest, one standing figure with empty hands, [C-FULL]
```

---

#### `K-163` Adela Harrow

**角色 id**：`char_adela_harrow`

**外貌**：`a 24-year-old woman, a broad round face with full cheeks, fair freckled skin, a long aquiline nose, alert amber-brown eyes, copper red hair in a single long braid, a youthful unlined complexion, an athletic build, wearing a deep madder red wool riding gown under a sideless undyed oatmeal surcote, a plain leather belt, dark wool hose, worn leather turnshoes, wearing a plain white linen veil`

```
[S], a 24-year-old woman, a broad round face with full cheeks, fair freckled skin, a long aquiline nose, alert amber-brown eyes, copper red hair in a single long braid, a youthful unlined complexion, an athletic build, wearing a deep madder red wool riding gown under a sideless undyed oatmeal surcote, a plain leather belt, dark wool hose, worn leather turnshoes, wearing a plain white linen veil, one standing figure with empty hands, [C-FULL]
```

#### `K-164` Baldwin Harrow

**角色 id**：`char_baldwin_harrow`

**外貌**：`a 25-year-old man, a lean angular face with hollow cheeks, fair freckled skin, a straight narrow nose, pale blue eyes, shoulder-length black hair tied back, a forked beard, a youthful unlined complexion, a short stocky build, wearing a quilted deep madder red gambeson under an undyed oatmeal leather jerkin, a plain leather belt, dark wool hose, knee-high riding boots, bare-headed`

```
[S], a 25-year-old man, a lean angular face with hollow cheeks, fair freckled skin, a straight narrow nose, pale blue eyes, shoulder-length black hair tied back, a forked beard, a youthful unlined complexion, a short stocky build, wearing a quilted deep madder red gambeson under an undyed oatmeal leather jerkin, a plain leather belt, dark wool hose, knee-high riding boots, bare-headed, one standing figure with empty hands, [C-FULL]
```

#### `K-165` Celia Harrow

**角色 id**：`char_celia_harrow`

**外貌**：`a 26-year-old woman, a square face with a strong jaw, fair freckled skin, a broad blunt nose, large dark eyes, dark blond hair in two braids, a youthful unlined complexion, a short stocky build, wearing a deep madder red wool gown with long tight sleeves, a broad leather belt with a brass buckle, dark wool hose, worn leather turnshoes, wearing a narrow undyed oatmeal fillet`

```
[S], a 26-year-old woman, a square face with a strong jaw, fair freckled skin, a broad blunt nose, large dark eyes, dark blond hair in two braids, a youthful unlined complexion, a short stocky build, wearing a deep madder red wool gown with long tight sleeves, a broad leather belt with a brass buckle, dark wool hose, worn leather turnshoes, wearing a narrow undyed oatmeal fillet, one standing figure with empty hands, [C-FULL]
```

#### `K-166` Dorian Harrow

**角色 id**：`char_dorian_harrow`

**外貌**：`a 27-year-old man, a heart-shaped face with a narrow chin, fair freckled skin, a broad blunt nose, narrow dark brown eyes, close-cropped copper red hair, smooth bare cheeks and chin, a youthful unlined complexion, a tall thin build with long limbs, wearing a deep madder red wool cote with an undyed oatmeal trimmed hem, a woven undyed oatmeal girdle, dark wool hose, calf-high leather riding boots, wearing a deep madder red wool hood thrown back`

```
[S], a 27-year-old man, a heart-shaped face with a narrow chin, fair freckled skin, a broad blunt nose, narrow dark brown eyes, close-cropped copper red hair, smooth bare cheeks and chin, a youthful unlined complexion, a tall thin build with long limbs, wearing a deep madder red wool cote with an undyed oatmeal trimmed hem, a woven undyed oatmeal girdle, dark wool hose, calf-high leather riding boots, wearing a deep madder red wool hood thrown back, one standing figure with empty hands, [C-FULL]
```

#### `K-167` Elin Harrow

**角色 id**：`char_elin_harrow`

**外貌**：`a 28-year-old woman, an oval face with high cheekbones, ruddy pale skin, a hooked nose, wide hazel eyes, loose wavy ash blond hair to the shoulders, a youthful unlined complexion, a tall thin build with long limbs, wearing a deep madder red wool gown with long tight sleeves under a sideless undyed oatmeal surcote, a narrow belt with a pouch, dark wool hose, ankle boots, bare-headed`

```
[S], a 28-year-old woman, an oval face with high cheekbones, ruddy pale skin, a hooked nose, wide hazel eyes, loose wavy ash blond hair to the shoulders, a youthful unlined complexion, a tall thin build with long limbs, wearing a deep madder red wool gown with long tight sleeves under a sideless undyed oatmeal surcote, a narrow belt with a pouch, dark wool hose, ankle boots, bare-headed, one standing figure with empty hands, [C-FULL]
```

#### `K-168` Florian Harrow

**角色 id**：`char_florian_harrow`

**外貌**：`a 29-year-old man, a square face with a strong jaw, pale skin with rosy cheeks, a straight narrow nose, alert amber-brown eyes, dark brown hair cut short, a full short beard, a youthful unlined complexion, a slight build with narrow shoulders, wearing a deep madder red wool tunic to the knee under a short undyed oatmeal wool shoulder cape with a hood, a plain leather belt, dark wool hose, calf-high leather riding boots, bare-headed`

```
[S], a 29-year-old man, a square face with a strong jaw, pale skin with rosy cheeks, a straight narrow nose, alert amber-brown eyes, dark brown hair cut short, a full short beard, a youthful unlined complexion, a slight build with narrow shoulders, wearing a deep madder red wool tunic to the knee under a short undyed oatmeal wool shoulder cape with a hood, a plain leather belt, dark wool hose, calf-high leather riding boots, bare-headed, one standing figure with empty hands, [C-FULL]
```

#### `K-169` Gareth Harrow

**角色 id**：`char_gareth_harrow`

**外貌**：`a 30-year-old man, a square face with a strong jaw, ruddy pale skin, a hooked nose, narrow dark brown eyes, thick chestnut hair swept back, a full short beard, faint lines around the eyes, a lean wiry build, wearing a quilted deep madder red gambeson under an undyed oatmeal wool tabard split at the sides, a woven undyed oatmeal girdle, dark wool hose, ankle boots, wearing a soft undyed oatmeal wool cap`

```
[S], a 30-year-old man, a square face with a strong jaw, ruddy pale skin, a hooked nose, narrow dark brown eyes, thick chestnut hair swept back, a full short beard, faint lines around the eyes, a lean wiry build, wearing a quilted deep madder red gambeson under an undyed oatmeal wool tabard split at the sides, a woven undyed oatmeal girdle, dark wool hose, ankle boots, wearing a soft undyed oatmeal wool cap, one standing figure with empty hands, [C-FULL]
```

#### `K-170` Helena Harrow

**角色 id**：`char_helena_harrow`

**外貌**：`a 31-year-old woman, a soft rounded face with a small chin, pale skin with rosy cheeks, a long aquiline nose, narrow dark brown eyes, copper red hair coiled at the nape, faint lines around the eyes, an athletic build, wearing a deep madder red wool gown with long tight sleeves under a sideless undyed oatmeal surcote, a broad leather belt with a brass buckle, dark wool hose, worn leather turnshoes, wearing a narrow undyed oatmeal fillet`

```
[S], a 31-year-old woman, a soft rounded face with a small chin, pale skin with rosy cheeks, a long aquiline nose, narrow dark brown eyes, copper red hair coiled at the nape, faint lines around the eyes, an athletic build, wearing a deep madder red wool gown with long tight sleeves under a sideless undyed oatmeal surcote, a broad leather belt with a brass buckle, dark wool hose, worn leather turnshoes, wearing a narrow undyed oatmeal fillet, one standing figure with empty hands, [C-FULL]
```

#### `K-171` Ivor Harrow

**角色 id**：`char_ivor_harrow`

**外貌**：`a 32-year-old man, a long narrow face with a pointed chin, fair freckled skin, a small rounded nose, alert amber-brown eyes, copper red hair cut short, a moustache and stubble, faint lines around the eyes, an athletic build, wearing a deep madder red wool tunic to the knee under a sleeveless undyed oatmeal wool surcote, a broad leather belt with a brass buckle, dark wool hose, knee-high riding boots, wearing a deep madder red wool hood thrown back`

```
[S], a 32-year-old man, a long narrow face with a pointed chin, fair freckled skin, a small rounded nose, alert amber-brown eyes, copper red hair cut short, a moustache and stubble, faint lines around the eyes, an athletic build, wearing a deep madder red wool tunic to the knee under a sleeveless undyed oatmeal wool surcote, a broad leather belt with a brass buckle, dark wool hose, knee-high riding boots, wearing a deep madder red wool hood thrown back, one standing figure with empty hands, [C-FULL]
```

#### `K-172` Joanna Harrow

**角色 id**：`char_joanna_harrow`

**外貌**：`a 33-year-old woman, a soft rounded face with a small chin, fair freckled skin, a hooked nose, heavy-lidded green eyes, loose wavy dark blond hair to the shoulders, faint lines around the eyes, a tall thin build with long limbs, wearing a deep madder red wool riding gown under a short undyed oatmeal wool shoulder cape with a hood, a woven undyed oatmeal girdle, dark wool hose, worn leather turnshoes, wearing a narrow undyed oatmeal fillet`

```
[S], a 33-year-old woman, a soft rounded face with a small chin, fair freckled skin, a hooked nose, heavy-lidded green eyes, loose wavy dark blond hair to the shoulders, faint lines around the eyes, a tall thin build with long limbs, wearing a deep madder red wool riding gown under a short undyed oatmeal wool shoulder cape with a hood, a woven undyed oatmeal girdle, dark wool hose, worn leather turnshoes, wearing a narrow undyed oatmeal fillet, one standing figure with empty hands, [C-FULL]
```

#### `K-173` Kieran Harrow

**角色 id**：`char_kieran_harrow`

**外貌**：`a 34-year-old man, a soft rounded face with a small chin, ruddy pale skin, a slightly crooked nose, pale blue eyes, dark brown hair cut short, a forked beard, faint lines around the eyes, a heavyset build, wearing a quilted deep madder red gambeson under a short undyed oatmeal wool shoulder cape with a hood, a woven undyed oatmeal girdle, dark wool hose, calf-high leather riding boots, wearing a soft undyed oatmeal wool cap`

```
[S], a 34-year-old man, a soft rounded face with a small chin, ruddy pale skin, a slightly crooked nose, pale blue eyes, dark brown hair cut short, a forked beard, faint lines around the eyes, a heavyset build, wearing a quilted deep madder red gambeson under a short undyed oatmeal wool shoulder cape with a hood, a woven undyed oatmeal girdle, dark wool hose, calf-high leather riding boots, wearing a soft undyed oatmeal wool cap, one standing figure with empty hands, [C-FULL]
```

#### `K-174` Lucia Harrow

**角色 id**：`char_lucia_harrow`

**外貌**：`a 35-year-old woman, a broad round face with full cheeks, pale skin with rosy cheeks, a small rounded nose, alert amber-brown eyes, chestnut hair in two braids, faint lines around the eyes, a tall thin build with long limbs, wearing a deep madder red wool riding gown under a sideless undyed oatmeal surcote, a woven undyed oatmeal girdle, dark wool hose, knee-high riding boots, wearing a linen hair net`

```
[S], a 35-year-old woman, a broad round face with full cheeks, pale skin with rosy cheeks, a small rounded nose, alert amber-brown eyes, chestnut hair in two braids, faint lines around the eyes, a tall thin build with long limbs, wearing a deep madder red wool riding gown under a sideless undyed oatmeal surcote, a woven undyed oatmeal girdle, dark wool hose, knee-high riding boots, wearing a linen hair net, one standing figure with empty hands, [C-FULL]
```

#### `K-175` Merek Harrow

**角色 id**：`char_merek_harrow`

**外貌**：`a 36-year-old man, a lean angular face with hollow cheeks, fair freckled skin, a small rounded nose, large dark eyes, close-cropped chestnut hair, a close-trimmed beard, faint lines around the eyes, a heavyset build, wearing a deep madder red wool tunic to the knee under a short undyed oatmeal wool shoulder cape with a hood, a broad leather belt with a brass buckle, dark wool hose, knee-high riding boots, bare-headed`

```
[S], a 36-year-old man, a lean angular face with hollow cheeks, fair freckled skin, a small rounded nose, large dark eyes, close-cropped chestnut hair, a close-trimmed beard, faint lines around the eyes, a heavyset build, wearing a deep madder red wool tunic to the knee under a short undyed oatmeal wool shoulder cape with a hood, a broad leather belt with a brass buckle, dark wool hose, knee-high riding boots, bare-headed, one standing figure with empty hands, [C-FULL]
```

#### `K-176` Nerida Harrow

**角色 id**：`char_nerida_harrow`

**外貌**：`a 37-year-old woman, an oval face with high cheekbones, pale skin with rosy cheeks, a hooked nose, large dark eyes, mouse brown hair coiled at the nape, faint lines around the eyes, an athletic build, wearing a deep madder red wool kirtle with fitted sleeves under an undyed oatmeal wool overgown open at the front, a broad leather belt with a brass buckle, dark wool hose, calf-high leather riding boots, wearing a plain white linen veil`

```
[S], a 37-year-old woman, an oval face with high cheekbones, pale skin with rosy cheeks, a hooked nose, large dark eyes, mouse brown hair coiled at the nape, faint lines around the eyes, an athletic build, wearing a deep madder red wool kirtle with fitted sleeves under an undyed oatmeal wool overgown open at the front, a broad leather belt with a brass buckle, dark wool hose, calf-high leather riding boots, wearing a plain white linen veil, one standing figure with empty hands, [C-FULL]
```

#### `K-177` Owen Harrow

**角色 id**：`char_owen_harrow`

**外貌**：`a 38-year-old man, a lean angular face with hollow cheeks, ruddy pale skin, a straight narrow nose, pale blue eyes, black hair cut short, a moustache and stubble, faint lines around the eyes, a lean wiry build, wearing a quilted deep madder red gambeson under an undyed oatmeal wool tabard split at the sides, a woven undyed oatmeal girdle, dark wool hose, ankle boots, wearing a soft undyed oatmeal wool cap`

```
[S], a 38-year-old man, a lean angular face with hollow cheeks, ruddy pale skin, a straight narrow nose, pale blue eyes, black hair cut short, a moustache and stubble, faint lines around the eyes, a lean wiry build, wearing a quilted deep madder red gambeson under an undyed oatmeal wool tabard split at the sides, a woven undyed oatmeal girdle, dark wool hose, ankle boots, wearing a soft undyed oatmeal wool cap, one standing figure with empty hands, [C-FULL]
```

#### `K-178` Philippa Harrow

**角色 id**：`char_philippa_harrow`

**外貌**：`a 39-year-old woman, a broad round face with full cheeks, fair freckled skin, a slightly crooked nose, heavy-lidded green eyes, copper red hair coiled at the nape, faint lines around the eyes, a tall thin build with long limbs, wearing a deep madder red wool kirtle with fitted sleeves under a short undyed oatmeal wool shoulder cape with a hood, a narrow belt with a pouch, dark wool hose, knee-high riding boots, wearing a plain white linen veil`

```
[S], a 39-year-old woman, a broad round face with full cheeks, fair freckled skin, a slightly crooked nose, heavy-lidded green eyes, copper red hair coiled at the nape, faint lines around the eyes, a tall thin build with long limbs, wearing a deep madder red wool kirtle with fitted sleeves under a short undyed oatmeal wool shoulder cape with a hood, a narrow belt with a pouch, dark wool hose, knee-high riding boots, wearing a plain white linen veil, one standing figure with empty hands, [C-FULL]
```

#### `K-179` Quentin Harrow

**角色 id**：`char_quentin_harrow`

**外貌**：`a 40-year-old man, a square face with a strong jaw, pale skin with rosy cheeks, a straight narrow nose, narrow dark brown eyes, thick copper red hair swept back, smooth bare cheeks and chin, visible fine forehead wrinkles and lines around the eyes, an athletic build, wearing a deep madder red wool tunic to the knee under a short undyed oatmeal wool shoulder cape with a hood, a woven undyed oatmeal girdle, dark wool hose, ankle boots, wearing a deep madder red wool hood thrown back`

```
[S], a 40-year-old man, a square face with a strong jaw, pale skin with rosy cheeks, a straight narrow nose, narrow dark brown eyes, thick copper red hair swept back, smooth bare cheeks and chin, visible fine forehead wrinkles and lines around the eyes, an athletic build, wearing a deep madder red wool tunic to the knee under a short undyed oatmeal wool shoulder cape with a hood, a woven undyed oatmeal girdle, dark wool hose, ankle boots, wearing a deep madder red wool hood thrown back, one standing figure with empty hands, [C-FULL]
```

#### `K-180` Rosamund Harrow

**角色 id**：`char_rosamund_harrow`

**外貌**：`a 41-year-old woman, a square face with a strong jaw, pale skin with rosy cheeks, a slightly crooked nose, wide hazel eyes, copper red hair braided close around the head, visible fine forehead wrinkles and lines around the eyes, a tall thin build with long limbs, wearing a deep madder red wool gown with long tight sleeves under a sideless undyed oatmeal surcote, a narrow belt with a pouch, dark wool hose, calf-high leather riding boots, wearing a plain white linen veil`

```
[S], a 41-year-old woman, a square face with a strong jaw, pale skin with rosy cheeks, a slightly crooked nose, wide hazel eyes, copper red hair braided close around the head, visible fine forehead wrinkles and lines around the eyes, a tall thin build with long limbs, wearing a deep madder red wool gown with long tight sleeves under a sideless undyed oatmeal surcote, a narrow belt with a pouch, dark wool hose, calf-high leather riding boots, wearing a plain white linen veil, one standing figure with empty hands, [C-FULL]
```

#### `K-181` Silas Harrow

**角色 id**：`char_silas_harrow`

**外貌**：`a 42-year-old man, a heart-shaped face with a narrow chin, ruddy pale skin, a hooked nose, alert amber-brown eyes, thick copper red hair swept back, a full short beard, visible fine forehead wrinkles and lines around the eyes, an athletic build, wearing a deep madder red wool cote with fitted sleeves, a plain leather belt, dark wool hose, ankle boots, bare-headed`

```
[S], a 42-year-old man, a heart-shaped face with a narrow chin, ruddy pale skin, a hooked nose, alert amber-brown eyes, thick copper red hair swept back, a full short beard, visible fine forehead wrinkles and lines around the eyes, an athletic build, wearing a deep madder red wool cote with fitted sleeves, a plain leather belt, dark wool hose, ankle boots, bare-headed, one standing figure with empty hands, [C-FULL]
```

#### `K-182` Tamsin Harrow

**角色 id**：`char_tamsin_harrow`

**外貌**：`a 43-year-old woman, a broad round face with full cheeks, fair freckled skin, a long aquiline nose, wide hazel eyes, black hair in a single long braid, visible fine forehead wrinkles and lines around the eyes, an athletic build, wearing a deep madder red wool riding gown under a sideless undyed oatmeal surcote, a woven undyed oatmeal girdle, dark wool hose, ankle boots, wearing a plain white linen veil`

```
[S], a 43-year-old woman, a broad round face with full cheeks, fair freckled skin, a long aquiline nose, wide hazel eyes, black hair in a single long braid, visible fine forehead wrinkles and lines around the eyes, an athletic build, wearing a deep madder red wool riding gown under a sideless undyed oatmeal surcote, a woven undyed oatmeal girdle, dark wool hose, ankle boots, wearing a plain white linen veil, one standing figure with empty hands, [C-FULL]
```

#### `K-183` Adela Ashvale

**角色 id**：`char_adela_ashvale`

**外貌**：`a 44-year-old woman, a broad round face with full cheeks, warm tan skin, a hooked nose, deep-set grey eyes, black hair braided close around the head, visible fine forehead wrinkles and lines around the eyes, a broad sturdy build, wearing an ash grey wool gown with long tight sleeves under a sideless muted moss green surcote, a broad leather belt with a brass buckle, dark wool hose, ankle boots, wearing a plain white linen veil`

```
[S], a 44-year-old woman, a broad round face with full cheeks, warm tan skin, a hooked nose, deep-set grey eyes, black hair braided close around the head, visible fine forehead wrinkles and lines around the eyes, a broad sturdy build, wearing an ash grey wool gown with long tight sleeves under a sideless muted moss green surcote, a broad leather belt with a brass buckle, dark wool hose, ankle boots, wearing a plain white linen veil, one standing figure with empty hands, [C-FULL]
```

#### `K-184` Baldwin Ashvale

**角色 id**：`char_baldwin_ashvale`

**外貌**：`a 45-year-old man, a lean angular face with hollow cheeks, light olive skin, a slightly crooked nose, pale blue eyes, curly chestnut hair, smooth bare cheeks and chin, visible fine forehead wrinkles and lines around the eyes, a lean wiry build, wearing a quilted ash grey gambeson under a sleeveless muted moss green wool surcote, a narrow belt with a pouch, dark wool hose, ankle boots, bare-headed`

```
[S], a 45-year-old man, a lean angular face with hollow cheeks, light olive skin, a slightly crooked nose, pale blue eyes, curly chestnut hair, smooth bare cheeks and chin, visible fine forehead wrinkles and lines around the eyes, a lean wiry build, wearing a quilted ash grey gambeson under a sleeveless muted moss green wool surcote, a narrow belt with a pouch, dark wool hose, ankle boots, bare-headed, one standing figure with empty hands, [C-FULL]
```

#### `K-185` Celia Ashvale

**角色 id**：`char_celia_ashvale`

**外貌**：`a 46-year-old woman, a broad round face with full cheeks, olive skin, a small rounded nose, alert amber-brown eyes, dark blond hair in two braids, visible fine forehead wrinkles and lines around the eyes, an athletic build, wearing an ash grey wool riding gown under a muted moss green wool overgown open at the front, a plain leather belt, dark wool hose, calf-high leather riding boots, wearing a plain white linen veil`

```
[S], a 46-year-old woman, a broad round face with full cheeks, olive skin, a small rounded nose, alert amber-brown eyes, dark blond hair in two braids, visible fine forehead wrinkles and lines around the eyes, an athletic build, wearing an ash grey wool riding gown under a muted moss green wool overgown open at the front, a plain leather belt, dark wool hose, calf-high leather riding boots, wearing a plain white linen veil, one standing figure with empty hands, [C-FULL]
```

#### `K-186` Dorian Ashvale

**角色 id**：`char_dorian_ashvale`

**外貌**：`a 47-year-old man, a heart-shaped face with a narrow chin, olive skin, a short upturned nose, large dark eyes, close-cropped auburn hair, smooth bare cheeks and chin, visible fine forehead wrinkles and lines around the eyes, a heavyset build, wearing an ash grey wool tunic to the knee under a muted moss green leather jerkin, a woven muted moss green girdle, dark wool hose, ankle boots, wearing an ash grey wool hood thrown back`

```
[S], a 47-year-old man, a heart-shaped face with a narrow chin, olive skin, a short upturned nose, large dark eyes, close-cropped auburn hair, smooth bare cheeks and chin, visible fine forehead wrinkles and lines around the eyes, a heavyset build, wearing an ash grey wool tunic to the knee under a muted moss green leather jerkin, a woven muted moss green girdle, dark wool hose, ankle boots, wearing an ash grey wool hood thrown back, one standing figure with empty hands, [C-FULL]
```

#### `K-187` Elin Ashvale

**角色 id**：`char_elin_ashvale`

**外貌**：`a 48-year-old woman, a broad round face with full cheeks, olive skin, a broad blunt nose, narrow dark brown eyes, black hair streaked with grey in two braids, deep lines on the forehead and around the mouth, greying at the temples, an athletic build, wearing an ash grey wool riding gown, a broad leather belt with a brass buckle, dark wool hose, calf-high leather riding boots, bare-headed`

```
[S], a 48-year-old woman, a broad round face with full cheeks, olive skin, a broad blunt nose, narrow dark brown eyes, black hair streaked with grey in two braids, deep lines on the forehead and around the mouth, greying at the temples, an athletic build, wearing an ash grey wool riding gown, a broad leather belt with a brass buckle, dark wool hose, calf-high leather riding boots, bare-headed, one standing figure with empty hands, [C-FULL]
```

#### `K-188` Florian Ashvale

**角色 id**：`char_florian_ashvale`

**外貌**：`a 49-year-old man, a soft rounded face with a small chin, warm tan skin, a hooked nose, alert amber-brown eyes, close-cropped dark blond hair streaked with grey, smooth bare cheeks and chin, deep lines on the forehead and around the mouth, greying at the temples, an athletic build, wearing an ash grey wool tunic to the knee under a short muted moss green wool shoulder cape with a hood, a broad leather belt with a brass buckle, dark wool hose, worn leather turnshoes, wearing an ash grey wool hood thrown back`

```
[S], a 49-year-old man, a soft rounded face with a small chin, warm tan skin, a hooked nose, alert amber-brown eyes, close-cropped dark blond hair streaked with grey, smooth bare cheeks and chin, deep lines on the forehead and around the mouth, greying at the temples, an athletic build, wearing an ash grey wool tunic to the knee under a short muted moss green wool shoulder cape with a hood, a broad leather belt with a brass buckle, dark wool hose, worn leather turnshoes, wearing an ash grey wool hood thrown back, one standing figure with empty hands, [C-FULL]
```

#### `K-189` Gareth Ashvale

**角色 id**：`char_gareth_ashvale`

**外貌**：`a 50-year-old man, a heart-shaped face with a narrow chin, light olive skin, a small rounded nose, pale blue eyes, auburn hair streaked with grey cut short, smooth bare cheeks and chin, deep lines on the forehead and around the mouth, greying at the temples, a slight build with narrow shoulders, wearing a quilted ash grey gambeson under a muted moss green leather jerkin, a broad leather belt with a brass buckle, dark wool hose, knee-high riding boots, wearing a soft muted moss green wool cap`

```
[S], a 50-year-old man, a heart-shaped face with a narrow chin, light olive skin, a small rounded nose, pale blue eyes, auburn hair streaked with grey cut short, smooth bare cheeks and chin, deep lines on the forehead and around the mouth, greying at the temples, a slight build with narrow shoulders, wearing a quilted ash grey gambeson under a muted moss green leather jerkin, a broad leather belt with a brass buckle, dark wool hose, knee-high riding boots, wearing a soft muted moss green wool cap, one standing figure with empty hands, [C-FULL]
```

#### `K-190` Helena Ashvale

**角色 id**：`char_helena_ashvale`

**外貌**：`a 51-year-old woman, a lean angular face with hollow cheeks, warm tan skin, a broad blunt nose, wide hazel eyes, loose wavy auburn hair streaked with grey to the shoulders, deep lines on the forehead and around the mouth, greying at the temples, a slight build with narrow shoulders, wearing an ash grey wool riding gown, a narrow belt with a pouch, dark wool hose, calf-high leather riding boots, wearing a plain white linen veil`

```
[S], a 51-year-old woman, a lean angular face with hollow cheeks, warm tan skin, a broad blunt nose, wide hazel eyes, loose wavy auburn hair streaked with grey to the shoulders, deep lines on the forehead and around the mouth, greying at the temples, a slight build with narrow shoulders, wearing an ash grey wool riding gown, a narrow belt with a pouch, dark wool hose, calf-high leather riding boots, wearing a plain white linen veil, one standing figure with empty hands, [C-FULL]
```

#### `K-191` Ivor Ashvale

**角色 id**：`char_ivor_ashvale`

**外貌**：`a 52-year-old man, a square face with a strong jaw, olive skin, a broad blunt nose, large dark eyes, shoulder-length copper red hair tied back, a moustache and stubble, deep lines on the forehead and around the mouth, greying at the temples, a tall thin build with long limbs, wearing an ash grey wool cote with a muted moss green trimmed hem under a muted moss green leather jerkin, a woven muted moss green girdle, dark wool hose, ankle boots, wearing a soft muted moss green wool cap`

```
[S], a 52-year-old man, a square face with a strong jaw, olive skin, a broad blunt nose, large dark eyes, shoulder-length copper red hair tied back, a moustache and stubble, deep lines on the forehead and around the mouth, greying at the temples, a tall thin build with long limbs, wearing an ash grey wool cote with a muted moss green trimmed hem under a muted moss green leather jerkin, a woven muted moss green girdle, dark wool hose, ankle boots, wearing a soft muted moss green wool cap, one standing figure with empty hands, [C-FULL]
```

#### `K-192` Joanna Ashvale

**角色 id**：`char_joanna_ashvale`

**外貌**：`a 53-year-old woman, a lean angular face with hollow cheeks, light olive skin, a short upturned nose, deep-set grey eyes, mouse brown hair streaked with grey coiled at the nape, deep lines on the forehead and around the mouth, greying at the temples, a slight build with narrow shoulders, wearing an ash grey wool riding gown, a broad leather belt with a brass buckle, dark wool hose, knee-high riding boots, wearing a plain white linen veil`

```
[S], a 53-year-old woman, a lean angular face with hollow cheeks, light olive skin, a short upturned nose, deep-set grey eyes, mouse brown hair streaked with grey coiled at the nape, deep lines on the forehead and around the mouth, greying at the temples, a slight build with narrow shoulders, wearing an ash grey wool riding gown, a broad leather belt with a brass buckle, dark wool hose, knee-high riding boots, wearing a plain white linen veil, one standing figure with empty hands, [C-FULL]
```

#### `K-193` Kieran Ashvale

**角色 id**：`char_kieran_ashvale`

**外貌**：`a 24-year-old man, a heart-shaped face with a narrow chin, warm tan skin, a slightly crooked nose, wide hazel eyes, curly auburn hair, a forked beard, a youthful unlined complexion, a short stocky build, wearing an ash grey wool cote with fitted sleeves under a short muted moss green wool shoulder cape with a hood, a woven muted moss green girdle, dark wool hose, calf-high leather riding boots, wearing a soft muted moss green wool cap`

```
[S], a 24-year-old man, a heart-shaped face with a narrow chin, warm tan skin, a slightly crooked nose, wide hazel eyes, curly auburn hair, a forked beard, a youthful unlined complexion, a short stocky build, wearing an ash grey wool cote with fitted sleeves under a short muted moss green wool shoulder cape with a hood, a woven muted moss green girdle, dark wool hose, calf-high leather riding boots, wearing a soft muted moss green wool cap, one standing figure with empty hands, [C-FULL]
```

#### `K-194` Lucia Ashvale

**角色 id**：`char_lucia_ashvale`

**外貌**：`a 25-year-old woman, an oval face with high cheekbones, olive skin, a hooked nose, large dark eyes, mouse brown hair in a single long braid, a youthful unlined complexion, a heavyset build, wearing an ash grey wool kirtle with fitted sleeves under a muted moss green wool overgown open at the front, a broad leather belt with a brass buckle, dark wool hose, knee-high riding boots, wearing a linen hair net`

```
[S], a 25-year-old woman, an oval face with high cheekbones, olive skin, a hooked nose, large dark eyes, mouse brown hair in a single long braid, a youthful unlined complexion, a heavyset build, wearing an ash grey wool kirtle with fitted sleeves under a muted moss green wool overgown open at the front, a broad leather belt with a brass buckle, dark wool hose, knee-high riding boots, wearing a linen hair net, one standing figure with empty hands, [C-FULL]
```

#### `K-195` Merek Ashvale

**角色 id**：`char_merek_ashvale`

**外貌**：`a 26-year-old man, a wide face with a heavy brow, light olive skin, a short upturned nose, alert amber-brown eyes, dark brown hair cut short, smooth bare cheeks and chin, a youthful unlined complexion, a broad sturdy build, wearing an ash grey wool tunic to the knee under a sleeveless muted moss green wool surcote, a narrow belt with a pouch, dark wool hose, ankle boots, wearing a soft muted moss green wool cap`

```
[S], a 26-year-old man, a wide face with a heavy brow, light olive skin, a short upturned nose, alert amber-brown eyes, dark brown hair cut short, smooth bare cheeks and chin, a youthful unlined complexion, a broad sturdy build, wearing an ash grey wool tunic to the knee under a sleeveless muted moss green wool surcote, a narrow belt with a pouch, dark wool hose, ankle boots, wearing a soft muted moss green wool cap, one standing figure with empty hands, [C-FULL]
```

#### `K-196` Nerida Ashvale

**角色 id**：`char_nerida_ashvale`

**外貌**：`a 27-year-old woman, a wide face with a heavy brow, olive skin, a straight narrow nose, narrow dark brown eyes, dark blond hair braided close around the head, a youthful unlined complexion, a lean wiry build, wearing an ash grey wool riding gown under a short muted moss green wool shoulder cape with a hood, a woven muted moss green girdle, dark wool hose, calf-high leather riding boots, bare-headed`

```
[S], a 27-year-old woman, a wide face with a heavy brow, olive skin, a straight narrow nose, narrow dark brown eyes, dark blond hair braided close around the head, a youthful unlined complexion, a lean wiry build, wearing an ash grey wool riding gown under a short muted moss green wool shoulder cape with a hood, a woven muted moss green girdle, dark wool hose, calf-high leather riding boots, bare-headed, one standing figure with empty hands, [C-FULL]
```

#### `K-197` Owen Ashvale

**角色 id**：`char_owen_ashvale`

**外貌**：`a 28-year-old man, a wide face with a heavy brow, warm tan skin, a broad blunt nose, large dark eyes, thick dark blond hair swept back, a short pointed beard, a youthful unlined complexion, a tall thin build with long limbs, wearing a quilted ash grey gambeson under a short muted moss green wool shoulder cape with a hood, a plain leather belt, dark wool hose, ankle boots, wearing an ash grey wool hood thrown back`

```
[S], a 28-year-old man, a wide face with a heavy brow, warm tan skin, a broad blunt nose, large dark eyes, thick dark blond hair swept back, a short pointed beard, a youthful unlined complexion, a tall thin build with long limbs, wearing a quilted ash grey gambeson under a short muted moss green wool shoulder cape with a hood, a plain leather belt, dark wool hose, ankle boots, wearing an ash grey wool hood thrown back, one standing figure with empty hands, [C-FULL]
```

#### `K-198` Philippa Ashvale

**角色 id**：`char_philippa_ashvale`

**外貌**：`a 29-year-old woman, a soft rounded face with a small chin, olive skin, a slightly crooked nose, deep-set grey eyes, mouse brown hair braided close around the head, a youthful unlined complexion, a lean wiry build, wearing an ash grey wool kirtle with fitted sleeves under a short muted moss green wool shoulder cape with a hood, a plain leather belt, dark wool hose, ankle boots, bare-headed`

```
[S], a 29-year-old woman, a soft rounded face with a small chin, olive skin, a slightly crooked nose, deep-set grey eyes, mouse brown hair braided close around the head, a youthful unlined complexion, a lean wiry build, wearing an ash grey wool kirtle with fitted sleeves under a short muted moss green wool shoulder cape with a hood, a plain leather belt, dark wool hose, ankle boots, bare-headed, one standing figure with empty hands, [C-FULL]
```

#### `K-199` Quentin Ashvale

**角色 id**：`char_quentin_ashvale`

**外貌**：`a 30-year-old man, a broad round face with full cheeks, light olive skin, a hooked nose, narrow dark brown eyes, shoulder-length copper red hair tied back, a full short beard, faint lines around the eyes, an athletic build, wearing an ash grey wool cote with a muted moss green trimmed hem, a narrow belt with a pouch, dark wool hose, calf-high leather riding boots, wearing an ash grey wool hood thrown back`

```
[S], a 30-year-old man, a broad round face with full cheeks, light olive skin, a hooked nose, narrow dark brown eyes, shoulder-length copper red hair tied back, a full short beard, faint lines around the eyes, an athletic build, wearing an ash grey wool cote with a muted moss green trimmed hem, a narrow belt with a pouch, dark wool hose, calf-high leather riding boots, wearing an ash grey wool hood thrown back, one standing figure with empty hands, [C-FULL]
```

#### `K-200` Rosamund Ashvale

**角色 id**：`char_rosamund_ashvale`

**外貌**：`a 31-year-old woman, a lean angular face with hollow cheeks, olive skin, a long aquiline nose, heavy-lidded green eyes, ash blond hair braided close around the head, faint lines around the eyes, a heavyset build, wearing an ash grey wool gown with long tight sleeves, a narrow belt with a pouch, dark wool hose, calf-high leather riding boots, wearing a plain white linen veil`

```
[S], a 31-year-old woman, a lean angular face with hollow cheeks, olive skin, a long aquiline nose, heavy-lidded green eyes, ash blond hair braided close around the head, faint lines around the eyes, a heavyset build, wearing an ash grey wool gown with long tight sleeves, a narrow belt with a pouch, dark wool hose, calf-high leather riding boots, wearing a plain white linen veil, one standing figure with empty hands, [C-FULL]
```

#### `K-201` Silas Ashvale

**角色 id**：`char_silas_ashvale`

**外貌**：`a 32-year-old man, a square face with a strong jaw, light olive skin, a small rounded nose, pale blue eyes, shoulder-length chestnut hair tied back, smooth bare cheeks and chin, faint lines around the eyes, a heavyset build, wearing an ash grey wool tunic to the knee under a short muted moss green wool shoulder cape with a hood, a plain leather belt, dark wool hose, knee-high riding boots, wearing an ash grey wool hood thrown back`

```
[S], a 32-year-old man, a square face with a strong jaw, light olive skin, a small rounded nose, pale blue eyes, shoulder-length chestnut hair tied back, smooth bare cheeks and chin, faint lines around the eyes, a heavyset build, wearing an ash grey wool tunic to the knee under a short muted moss green wool shoulder cape with a hood, a plain leather belt, dark wool hose, knee-high riding boots, wearing an ash grey wool hood thrown back, one standing figure with empty hands, [C-FULL]
```

#### `K-202` Tamsin Ashvale

**角色 id**：`char_tamsin_ashvale`

**外貌**：`a 33-year-old woman, a soft rounded face with a small chin, light olive skin, a broad blunt nose, narrow dark brown eyes, chestnut hair in a single long braid, faint lines around the eyes, a tall thin build with long limbs, wearing an ash grey wool gown with long tight sleeves under a short muted moss green wool shoulder cape with a hood, a plain leather belt, dark wool hose, calf-high leather riding boots, wearing a narrow muted moss green fillet`

```
[S], a 33-year-old woman, a soft rounded face with a small chin, light olive skin, a broad blunt nose, narrow dark brown eyes, chestnut hair in a single long braid, faint lines around the eyes, a tall thin build with long limbs, wearing an ash grey wool gown with long tight sleeves under a short muted moss green wool shoulder cape with a hood, a plain leather belt, dark wool hose, calf-high leather riding boots, wearing a narrow muted moss green fillet, one standing figure with empty hands, [C-FULL]
```

#### `K-203` Adela Fenwick

**角色 id**：`char_adela_fenwick`

**外貌**：`a 34-year-old woman, a long narrow face with a pointed chin, fair freckled skin, a slightly crooked nose, pale blue eyes, auburn hair in two braids, faint lines around the eyes, a tall thin build with long limbs, wearing a dark slate blue wool kirtle with fitted sleeves under a sideless pale ochre surcote, a plain leather belt, dark wool hose, worn leather turnshoes, bare-headed`

```
[S], a 34-year-old woman, a long narrow face with a pointed chin, fair freckled skin, a slightly crooked nose, pale blue eyes, auburn hair in two braids, faint lines around the eyes, a tall thin build with long limbs, wearing a dark slate blue wool kirtle with fitted sleeves under a sideless pale ochre surcote, a plain leather belt, dark wool hose, worn leather turnshoes, bare-headed, one standing figure with empty hands, [C-FULL]
```

#### `K-204` Baldwin Fenwick

**角色 id**：`char_baldwin_fenwick`

**外貌**：`a 35-year-old man, a heart-shaped face with a narrow chin, fair freckled skin, a small rounded nose, heavy-lidded green eyes, mouse brown hair cut short, a forked beard, faint lines around the eyes, a tall thin build with long limbs, wearing a quilted dark slate blue gambeson under a short pale ochre wool shoulder cape with a hood, a woven pale ochre girdle, dark wool hose, knee-high riding boots, wearing a dark slate blue wool hood thrown back`

```
[S], a 35-year-old man, a heart-shaped face with a narrow chin, fair freckled skin, a small rounded nose, heavy-lidded green eyes, mouse brown hair cut short, a forked beard, faint lines around the eyes, a tall thin build with long limbs, wearing a quilted dark slate blue gambeson under a short pale ochre wool shoulder cape with a hood, a woven pale ochre girdle, dark wool hose, knee-high riding boots, wearing a dark slate blue wool hood thrown back, one standing figure with empty hands, [C-FULL]
```

#### `K-205` Celia Fenwick

**角色 id**：`char_celia_fenwick`

**外貌**：`a 36-year-old woman, a soft rounded face with a small chin, fair skin, a long aquiline nose, narrow dark brown eyes, dark brown hair braided close around the head, faint lines around the eyes, a slight build with narrow shoulders, wearing a dark slate blue wool riding gown under a short pale ochre wool shoulder cape with a hood, a woven pale ochre girdle, dark wool hose, knee-high riding boots, bare-headed`

```
[S], a 36-year-old woman, a soft rounded face with a small chin, fair skin, a long aquiline nose, narrow dark brown eyes, dark brown hair braided close around the head, faint lines around the eyes, a slight build with narrow shoulders, wearing a dark slate blue wool riding gown under a short pale ochre wool shoulder cape with a hood, a woven pale ochre girdle, dark wool hose, knee-high riding boots, bare-headed, one standing figure with empty hands, [C-FULL]
```

#### `K-206` Dorian Fenwick

**角色 id**：`char_dorian_fenwick`

**外貌**：`a 37-year-old man, a square face with a strong jaw, fair freckled skin, a short upturned nose, narrow dark brown eyes, dark brown hair cut short, a short pointed beard, faint lines around the eyes, a tall thin build with long limbs, wearing a dark slate blue wool cote with fitted sleeves under a pale ochre wool tabard split at the sides, a broad leather belt with a brass buckle, dark wool hose, worn leather turnshoes, wearing a soft pale ochre wool cap`

```
[S], a 37-year-old man, a square face with a strong jaw, fair freckled skin, a short upturned nose, narrow dark brown eyes, dark brown hair cut short, a short pointed beard, faint lines around the eyes, a tall thin build with long limbs, wearing a dark slate blue wool cote with fitted sleeves under a pale ochre wool tabard split at the sides, a broad leather belt with a brass buckle, dark wool hose, worn leather turnshoes, wearing a soft pale ochre wool cap, one standing figure with empty hands, [C-FULL]
```

#### `K-207` Elin Fenwick

**角色 id**：`char_elin_fenwick`

**外貌**：`a 38-year-old woman, a broad round face with full cheeks, ruddy pale skin, a slightly crooked nose, heavy-lidded green eyes, auburn hair coiled at the nape, faint lines around the eyes, a short stocky build, wearing a dark slate blue wool gown with long tight sleeves, a woven pale ochre girdle, dark wool hose, worn leather turnshoes, bare-headed`

```
[S], a 38-year-old woman, a broad round face with full cheeks, ruddy pale skin, a slightly crooked nose, heavy-lidded green eyes, auburn hair coiled at the nape, faint lines around the eyes, a short stocky build, wearing a dark slate blue wool gown with long tight sleeves, a woven pale ochre girdle, dark wool hose, worn leather turnshoes, bare-headed, one standing figure with empty hands, [C-FULL]
```

#### `K-208` Florian Fenwick

**角色 id**：`char_florian_fenwick`

**外貌**：`a 39-year-old man, a square face with a strong jaw, fair skin, a broad blunt nose, large dark eyes, close-cropped copper red hair, a full short beard, faint lines around the eyes, a lean wiry build, wearing a dark slate blue wool tunic to the knee under a pale ochre leather jerkin, a plain leather belt, dark wool hose, knee-high riding boots, bare-headed`

```
[S], a 39-year-old man, a square face with a strong jaw, fair skin, a broad blunt nose, large dark eyes, close-cropped copper red hair, a full short beard, faint lines around the eyes, a lean wiry build, wearing a dark slate blue wool tunic to the knee under a pale ochre leather jerkin, a plain leather belt, dark wool hose, knee-high riding boots, bare-headed, one standing figure with empty hands, [C-FULL]
```

#### `K-209` Gareth Fenwick

**角色 id**：`char_gareth_fenwick`

**外貌**：`a 40-year-old man, a long narrow face with a pointed chin, fair freckled skin, a hooked nose, large dark eyes, copper red hair cut short, smooth bare cheeks and chin, visible fine forehead wrinkles and lines around the eyes, a heavyset build, wearing a dark slate blue wool tunic to the knee under a pale ochre leather jerkin, a broad leather belt with a brass buckle, dark wool hose, calf-high leather riding boots, wearing a soft pale ochre wool cap`

```
[S], a 40-year-old man, a long narrow face with a pointed chin, fair freckled skin, a hooked nose, large dark eyes, copper red hair cut short, smooth bare cheeks and chin, visible fine forehead wrinkles and lines around the eyes, a heavyset build, wearing a dark slate blue wool tunic to the knee under a pale ochre leather jerkin, a broad leather belt with a brass buckle, dark wool hose, calf-high leather riding boots, wearing a soft pale ochre wool cap, one standing figure with empty hands, [C-FULL]
```

#### `K-210` Helena Fenwick

**角色 id**：`char_helena_fenwick`

**外貌**：`a 41-year-old woman, a wide face with a heavy brow, fair freckled skin, a long aquiline nose, narrow dark brown eyes, dark blond hair in a single long braid, visible fine forehead wrinkles and lines around the eyes, a heavyset build, wearing a dark slate blue wool riding gown under a sideless pale ochre surcote, a woven pale ochre girdle, dark wool hose, ankle boots, wearing a narrow pale ochre fillet`

```
[S], a 41-year-old woman, a wide face with a heavy brow, fair freckled skin, a long aquiline nose, narrow dark brown eyes, dark blond hair in a single long braid, visible fine forehead wrinkles and lines around the eyes, a heavyset build, wearing a dark slate blue wool riding gown under a sideless pale ochre surcote, a woven pale ochre girdle, dark wool hose, ankle boots, wearing a narrow pale ochre fillet, one standing figure with empty hands, [C-FULL]
```

#### `K-211` Ivor Fenwick

**角色 id**：`char_ivor_fenwick`

**外貌**：`a 42-year-old man, a broad round face with full cheeks, fair skin, a broad blunt nose, large dark eyes, thick auburn hair swept back, a forked beard, visible fine forehead wrinkles and lines around the eyes, an athletic build, wearing a quilted dark slate blue gambeson under a sleeveless pale ochre wool surcote, a broad leather belt with a brass buckle, dark wool hose, knee-high riding boots, bare-headed`

```
[S], a 42-year-old man, a broad round face with full cheeks, fair skin, a broad blunt nose, large dark eyes, thick auburn hair swept back, a forked beard, visible fine forehead wrinkles and lines around the eyes, an athletic build, wearing a quilted dark slate blue gambeson under a sleeveless pale ochre wool surcote, a broad leather belt with a brass buckle, dark wool hose, knee-high riding boots, bare-headed, one standing figure with empty hands, [C-FULL]
```

#### `K-212` Joanna Fenwick

**角色 id**：`char_joanna_fenwick`

**外貌**：`a 43-year-old woman, a wide face with a heavy brow, ruddy pale skin, a straight narrow nose, deep-set grey eyes, loose wavy ash blond hair to the shoulders, visible fine forehead wrinkles and lines around the eyes, a heavyset build, wearing a dark slate blue wool kirtle with fitted sleeves under a sideless pale ochre surcote, a narrow belt with a pouch, dark wool hose, ankle boots, wearing a plain white linen veil`

```
[S], a 43-year-old woman, a wide face with a heavy brow, ruddy pale skin, a straight narrow nose, deep-set grey eyes, loose wavy ash blond hair to the shoulders, visible fine forehead wrinkles and lines around the eyes, a heavyset build, wearing a dark slate blue wool kirtle with fitted sleeves under a sideless pale ochre surcote, a narrow belt with a pouch, dark wool hose, ankle boots, wearing a plain white linen veil, one standing figure with empty hands, [C-FULL]
```

#### `K-213` Kieran Fenwick

**角色 id**：`char_kieran_fenwick`

**外貌**：`a 44-year-old man, a lean angular face with hollow cheeks, fair skin, a long aquiline nose, pale blue eyes, mouse brown hair cut short, a forked beard, visible fine forehead wrinkles and lines around the eyes, an athletic build, wearing a quilted dark slate blue gambeson under a pale ochre wool tabard split at the sides, a narrow belt with a pouch, dark wool hose, worn leather turnshoes, bare-headed`

```
[S], a 44-year-old man, a lean angular face with hollow cheeks, fair skin, a long aquiline nose, pale blue eyes, mouse brown hair cut short, a forked beard, visible fine forehead wrinkles and lines around the eyes, an athletic build, wearing a quilted dark slate blue gambeson under a pale ochre wool tabard split at the sides, a narrow belt with a pouch, dark wool hose, worn leather turnshoes, bare-headed, one standing figure with empty hands, [C-FULL]
```

#### `K-214` Lucia Fenwick

**角色 id**：`char_lucia_fenwick`

**外貌**：`a 45-year-old woman, a heart-shaped face with a narrow chin, ruddy pale skin, a hooked nose, wide hazel eyes, dark brown hair in a single long braid, visible fine forehead wrinkles and lines around the eyes, a heavyset build, wearing a dark slate blue wool kirtle with fitted sleeves under a short pale ochre wool shoulder cape with a hood, a broad leather belt with a brass buckle, dark wool hose, knee-high riding boots, wearing a narrow pale ochre fillet`

```
[S], a 45-year-old woman, a heart-shaped face with a narrow chin, ruddy pale skin, a hooked nose, wide hazel eyes, dark brown hair in a single long braid, visible fine forehead wrinkles and lines around the eyes, a heavyset build, wearing a dark slate blue wool kirtle with fitted sleeves under a short pale ochre wool shoulder cape with a hood, a broad leather belt with a brass buckle, dark wool hose, knee-high riding boots, wearing a narrow pale ochre fillet, one standing figure with empty hands, [C-FULL]
```

#### `K-215` Merek Fenwick

**角色 id**：`char_merek_fenwick`

**外貌**：`a 46-year-old man, a square face with a strong jaw, fair freckled skin, a broad blunt nose, wide hazel eyes, auburn hair to the jaw, a moustache and stubble, visible fine forehead wrinkles and lines around the eyes, a broad sturdy build, wearing a dark slate blue wool cote with fitted sleeves under a pale ochre wool tabard split at the sides, a plain leather belt, dark wool hose, ankle boots, wearing a dark slate blue wool hood thrown back`

```
[S], a 46-year-old man, a square face with a strong jaw, fair freckled skin, a broad blunt nose, wide hazel eyes, auburn hair to the jaw, a moustache and stubble, visible fine forehead wrinkles and lines around the eyes, a broad sturdy build, wearing a dark slate blue wool cote with fitted sleeves under a pale ochre wool tabard split at the sides, a plain leather belt, dark wool hose, ankle boots, wearing a dark slate blue wool hood thrown back, one standing figure with empty hands, [C-FULL]
```

#### `K-216` Nerida Fenwick

**角色 id**：`char_nerida_fenwick`

**外貌**：`a 47-year-old woman, a lean angular face with hollow cheeks, fair skin, a straight narrow nose, heavy-lidded green eyes, dark blond hair coiled at the nape, visible fine forehead wrinkles and lines around the eyes, a tall thin build with long limbs, wearing a dark slate blue wool riding gown under a short pale ochre wool shoulder cape with a hood, a woven pale ochre girdle, dark wool hose, worn leather turnshoes, bare-headed`

```
[S], a 47-year-old woman, a lean angular face with hollow cheeks, fair skin, a straight narrow nose, heavy-lidded green eyes, dark blond hair coiled at the nape, visible fine forehead wrinkles and lines around the eyes, a tall thin build with long limbs, wearing a dark slate blue wool riding gown under a short pale ochre wool shoulder cape with a hood, a woven pale ochre girdle, dark wool hose, worn leather turnshoes, bare-headed, one standing figure with empty hands, [C-FULL]
```

#### `K-217` Owen Fenwick

**角色 id**：`char_owen_fenwick`

**外貌**：`a 48-year-old man, an oval face with high cheekbones, ruddy pale skin, a broad blunt nose, narrow dark brown eyes, thick copper red hair swept back, smooth bare cheeks and chin, deep lines on the forehead and around the mouth, greying at the temples, a lean wiry build, wearing a dark slate blue wool cote with a pale ochre trimmed hem under a sleeveless pale ochre wool surcote, a plain leather belt, dark wool hose, calf-high leather riding boots, wearing a soft pale ochre wool cap`

```
[S], a 48-year-old man, an oval face with high cheekbones, ruddy pale skin, a broad blunt nose, narrow dark brown eyes, thick copper red hair swept back, smooth bare cheeks and chin, deep lines on the forehead and around the mouth, greying at the temples, a lean wiry build, wearing a dark slate blue wool cote with a pale ochre trimmed hem under a sleeveless pale ochre wool surcote, a plain leather belt, dark wool hose, calf-high leather riding boots, wearing a soft pale ochre wool cap, one standing figure with empty hands, [C-FULL]
```

#### `K-218` Philippa Fenwick

**角色 id**：`char_philippa_fenwick`

**外貌**：`a 49-year-old woman, a lean angular face with hollow cheeks, ruddy pale skin, a straight narrow nose, narrow dark brown eyes, mouse brown hair streaked with grey in a single long braid, deep lines on the forehead and around the mouth, greying at the temples, a lean wiry build, wearing a dark slate blue wool gown with long tight sleeves under a pale ochre wool overgown open at the front, a narrow belt with a pouch, dark wool hose, calf-high leather riding boots, wearing a plain white linen veil`

```
[S], a 49-year-old woman, a lean angular face with hollow cheeks, ruddy pale skin, a straight narrow nose, narrow dark brown eyes, mouse brown hair streaked with grey in a single long braid, deep lines on the forehead and around the mouth, greying at the temples, a lean wiry build, wearing a dark slate blue wool gown with long tight sleeves under a pale ochre wool overgown open at the front, a narrow belt with a pouch, dark wool hose, calf-high leather riding boots, wearing a plain white linen veil, one standing figure with empty hands, [C-FULL]
```

#### `K-219` Quentin Fenwick

**角色 id**：`char_quentin_fenwick`

**外貌**：`a 50-year-old man, a heart-shaped face with a narrow chin, fair freckled skin, a slightly crooked nose, pale blue eyes, copper red hair streaked with grey cut short, a short pointed beard, deep lines on the forehead and around the mouth, greying at the temples, a slight build with narrow shoulders, wearing a dark slate blue wool tunic to the knee under a pale ochre leather jerkin, a woven pale ochre girdle, dark wool hose, calf-high leather riding boots, bare-headed`

```
[S], a 50-year-old man, a heart-shaped face with a narrow chin, fair freckled skin, a slightly crooked nose, pale blue eyes, copper red hair streaked with grey cut short, a short pointed beard, deep lines on the forehead and around the mouth, greying at the temples, a slight build with narrow shoulders, wearing a dark slate blue wool tunic to the knee under a pale ochre leather jerkin, a woven pale ochre girdle, dark wool hose, calf-high leather riding boots, bare-headed, one standing figure with empty hands, [C-FULL]
```

#### `K-220` Rosamund Fenwick

**角色 id**：`char_rosamund_fenwick`

**外貌**：`a 51-year-old woman, a broad round face with full cheeks, fair freckled skin, a short upturned nose, narrow dark brown eyes, black hair streaked with grey coiled at the nape, deep lines on the forehead and around the mouth, greying at the temples, a heavyset build, wearing a dark slate blue wool riding gown under a short pale ochre wool shoulder cape with a hood, a broad leather belt with a brass buckle, dark wool hose, ankle boots, wearing a linen hair net`

```
[S], a 51-year-old woman, a broad round face with full cheeks, fair freckled skin, a short upturned nose, narrow dark brown eyes, black hair streaked with grey coiled at the nape, deep lines on the forehead and around the mouth, greying at the temples, a heavyset build, wearing a dark slate blue wool riding gown under a short pale ochre wool shoulder cape with a hood, a broad leather belt with a brass buckle, dark wool hose, ankle boots, wearing a linen hair net, one standing figure with empty hands, [C-FULL]
```

#### `K-221` Silas Fenwick

**角色 id**：`char_silas_fenwick`

**外貌**：`a 52-year-old man, a wide face with a heavy brow, ruddy pale skin, a slightly crooked nose, pale blue eyes, shoulder-length dark brown hair tied back, smooth bare cheeks and chin, deep lines on the forehead and around the mouth, greying at the temples, a short stocky build, wearing a dark slate blue wool cote with a pale ochre trimmed hem, a plain leather belt, dark wool hose, calf-high leather riding boots, bare-headed`

```
[S], a 52-year-old man, a wide face with a heavy brow, ruddy pale skin, a slightly crooked nose, pale blue eyes, shoulder-length dark brown hair tied back, smooth bare cheeks and chin, deep lines on the forehead and around the mouth, greying at the temples, a short stocky build, wearing a dark slate blue wool cote with a pale ochre trimmed hem, a plain leather belt, dark wool hose, calf-high leather riding boots, bare-headed, one standing figure with empty hands, [C-FULL]
```

#### `K-222` Tamsin Fenwick

**角色 id**：`char_tamsin_fenwick`

**外貌**：`a 53-year-old woman, a soft rounded face with a small chin, fair freckled skin, a broad blunt nose, wide hazel eyes, black hair in a single long braid, deep lines on the forehead and around the mouth, greying at the temples, a broad sturdy build, wearing a dark slate blue wool riding gown under a short pale ochre wool shoulder cape with a hood, a broad leather belt with a brass buckle, dark wool hose, worn leather turnshoes, wearing a narrow pale ochre fillet`

```
[S], a 53-year-old woman, a soft rounded face with a small chin, fair freckled skin, a broad blunt nose, wide hazel eyes, black hair in a single long braid, deep lines on the forehead and around the mouth, greying at the temples, a broad sturdy build, wearing a dark slate blue wool riding gown under a short pale ochre wool shoulder cape with a hood, a broad leather belt with a brass buckle, dark wool hose, worn leather turnshoes, wearing a narrow pale ochre fillet, one standing figure with empty hands, [C-FULL]
```

#### `K-223` Adela Blackthorn

**角色 id**：`char_adela_blackthorn`

**外貌**：`a 24-year-old woman, a soft rounded face with a small chin, ruddy pale skin, a small rounded nose, deep-set grey eyes, loose wavy dark blond hair to the shoulders, a youthful unlined complexion, a slight build with narrow shoulders, wearing a charcoal black wool gown with long tight sleeves under a faded oxblood wool overgown open at the front, a woven faded oxblood girdle, dark wool hose, worn leather turnshoes, a plain bronze arm ring, wearing a plain white linen veil`

```
[S], a 24-year-old woman, a soft rounded face with a small chin, ruddy pale skin, a small rounded nose, deep-set grey eyes, loose wavy dark blond hair to the shoulders, a youthful unlined complexion, a slight build with narrow shoulders, wearing a charcoal black wool gown with long tight sleeves under a faded oxblood wool overgown open at the front, a woven faded oxblood girdle, dark wool hose, worn leather turnshoes, a plain bronze arm ring, wearing a plain white linen veil, one standing figure with empty hands, [C-FULL]
```

#### `K-224` Baldwin Blackthorn

**角色 id**：`char_baldwin_blackthorn`

**外貌**：`a 25-year-old man, a lean angular face with hollow cheeks, weathered tan skin, a long aquiline nose, alert amber-brown eyes, mouse brown hair to the jaw, smooth bare cheeks and chin, a youthful unlined complexion, a heavyset build, wearing a charcoal black wool cote with a faded oxblood trimmed hem under a sleeveless faded oxblood wool surcote, a plain leather belt, dark wool hose, calf-high leather riding boots, a plain bronze arm ring, wearing a soft faded oxblood wool cap`

```
[S], a 25-year-old man, a lean angular face with hollow cheeks, weathered tan skin, a long aquiline nose, alert amber-brown eyes, mouse brown hair to the jaw, smooth bare cheeks and chin, a youthful unlined complexion, a heavyset build, wearing a charcoal black wool cote with a faded oxblood trimmed hem under a sleeveless faded oxblood wool surcote, a plain leather belt, dark wool hose, calf-high leather riding boots, a plain bronze arm ring, wearing a soft faded oxblood wool cap, one standing figure with empty hands, [C-FULL]
```

#### `K-225` Celia Blackthorn

**角色 id**：`char_celia_blackthorn`

**外貌**：`a 26-year-old woman, an oval face with high cheekbones, ruddy pale skin, a small rounded nose, alert amber-brown eyes, ash blond hair coiled at the nape, a youthful unlined complexion, a heavyset build, wearing a charcoal black wool riding gown under a short faded oxblood wool shoulder cape with a hood, a woven faded oxblood girdle, dark wool hose, worn leather turnshoes, a plain bronze arm ring, wearing a narrow faded oxblood fillet`

```
[S], a 26-year-old woman, an oval face with high cheekbones, ruddy pale skin, a small rounded nose, alert amber-brown eyes, ash blond hair coiled at the nape, a youthful unlined complexion, a heavyset build, wearing a charcoal black wool riding gown under a short faded oxblood wool shoulder cape with a hood, a woven faded oxblood girdle, dark wool hose, worn leather turnshoes, a plain bronze arm ring, wearing a narrow faded oxblood fillet, one standing figure with empty hands, [C-FULL]
```

#### `K-226` Dorian Blackthorn

**角色 id**：`char_dorian_blackthorn`

**外貌**：`a 27-year-old man, a heart-shaped face with a narrow chin, weathered tan skin, a short upturned nose, deep-set grey eyes, curly auburn hair, smooth bare cheeks and chin, a youthful unlined complexion, a heavyset build, wearing a charcoal black wool cote with fitted sleeves under a faded oxblood wool tabard split at the sides, a narrow belt with a pouch, dark wool hose, worn leather turnshoes, a bone toggle at the throat, wearing a soft faded oxblood wool cap`

```
[S], a 27-year-old man, a heart-shaped face with a narrow chin, weathered tan skin, a short upturned nose, deep-set grey eyes, curly auburn hair, smooth bare cheeks and chin, a youthful unlined complexion, a heavyset build, wearing a charcoal black wool cote with fitted sleeves under a faded oxblood wool tabard split at the sides, a narrow belt with a pouch, dark wool hose, worn leather turnshoes, a bone toggle at the throat, wearing a soft faded oxblood wool cap, one standing figure with empty hands, [C-FULL]
```

#### `K-227` Elin Blackthorn

**角色 id**：`char_elin_blackthorn`

**外貌**：`a 28-year-old woman, an oval face with high cheekbones, ruddy pale skin, a slightly crooked nose, pale blue eyes, loose wavy auburn hair to the shoulders, a youthful unlined complexion, a tall thin build with long limbs, wearing a charcoal black wool riding gown, a woven faded oxblood girdle, dark wool hose, ankle boots, tablet-woven trim at the neck, bare-headed`

```
[S], a 28-year-old woman, an oval face with high cheekbones, ruddy pale skin, a slightly crooked nose, pale blue eyes, loose wavy auburn hair to the shoulders, a youthful unlined complexion, a tall thin build with long limbs, wearing a charcoal black wool riding gown, a woven faded oxblood girdle, dark wool hose, ankle boots, tablet-woven trim at the neck, bare-headed, one standing figure with empty hands, [C-FULL]
```

#### `K-228` Florian Blackthorn

**角色 id**：`char_florian_blackthorn`

**外貌**：`a 29-year-old man, a broad round face with full cheeks, pale skin, a long aquiline nose, narrow dark brown eyes, curly chestnut hair, smooth bare cheeks and chin, a youthful unlined complexion, an athletic build, wearing a charcoal black wool cote with a faded oxblood trimmed hem under a sleeveless faded oxblood wool surcote, a woven faded oxblood girdle, dark wool hose, knee-high riding boots, stitched leather cuffs, wearing a charcoal black wool hood thrown back`

```
[S], a 29-year-old man, a broad round face with full cheeks, pale skin, a long aquiline nose, narrow dark brown eyes, curly chestnut hair, smooth bare cheeks and chin, a youthful unlined complexion, an athletic build, wearing a charcoal black wool cote with a faded oxblood trimmed hem under a sleeveless faded oxblood wool surcote, a woven faded oxblood girdle, dark wool hose, knee-high riding boots, stitched leather cuffs, wearing a charcoal black wool hood thrown back, one standing figure with empty hands, [C-FULL]
```

#### `K-229` Gareth Blackthorn

**角色 id**：`char_gareth_blackthorn`

**外貌**：`a 30-year-old man, a heart-shaped face with a narrow chin, weathered tan skin, a straight narrow nose, large dark eyes, auburn hair cut short, smooth bare cheeks and chin, faint lines around the eyes, a slight build with narrow shoulders, wearing a quilted charcoal black gambeson under a faded oxblood leather jerkin, a woven faded oxblood girdle, dark wool hose, calf-high leather riding boots, a bone toggle at the throat, wearing a charcoal black wool hood thrown back`

```
[S], a 30-year-old man, a heart-shaped face with a narrow chin, weathered tan skin, a straight narrow nose, large dark eyes, auburn hair cut short, smooth bare cheeks and chin, faint lines around the eyes, a slight build with narrow shoulders, wearing a quilted charcoal black gambeson under a faded oxblood leather jerkin, a woven faded oxblood girdle, dark wool hose, calf-high leather riding boots, a bone toggle at the throat, wearing a charcoal black wool hood thrown back, one standing figure with empty hands, [C-FULL]
```

#### `K-230` Helena Blackthorn

**角色 id**：`char_helena_blackthorn`

**外貌**：`a 31-year-old woman, a long narrow face with a pointed chin, ruddy pale skin, a long aquiline nose, heavy-lidded green eyes, dark blond hair coiled at the nape, faint lines around the eyes, a lean wiry build, wearing a charcoal black wool gown with long tight sleeves under a faded oxblood wool overgown open at the front, a broad leather belt with a brass buckle, dark wool hose, worn leather turnshoes, stitched leather cuffs, bare-headed`

```
[S], a 31-year-old woman, a long narrow face with a pointed chin, ruddy pale skin, a long aquiline nose, heavy-lidded green eyes, dark blond hair coiled at the nape, faint lines around the eyes, a lean wiry build, wearing a charcoal black wool gown with long tight sleeves under a faded oxblood wool overgown open at the front, a broad leather belt with a brass buckle, dark wool hose, worn leather turnshoes, stitched leather cuffs, bare-headed, one standing figure with empty hands, [C-FULL]
```

#### `K-231` Ivor Blackthorn

**角色 id**：`char_ivor_blackthorn`

**外貌**：`a 32-year-old man, a soft rounded face with a small chin, weathered tan skin, a small rounded nose, narrow dark brown eyes, shoulder-length ash blond hair tied back, a short pointed beard, faint lines around the eyes, a slight build with narrow shoulders, wearing a charcoal black wool cote with a faded oxblood trimmed hem under a sleeveless faded oxblood wool surcote, a broad leather belt with a brass buckle, dark wool hose, knee-high riding boots, a bone toggle at the throat, bare-headed`

```
[S], a 32-year-old man, a soft rounded face with a small chin, weathered tan skin, a small rounded nose, narrow dark brown eyes, shoulder-length ash blond hair tied back, a short pointed beard, faint lines around the eyes, a slight build with narrow shoulders, wearing a charcoal black wool cote with a faded oxblood trimmed hem under a sleeveless faded oxblood wool surcote, a broad leather belt with a brass buckle, dark wool hose, knee-high riding boots, a bone toggle at the throat, bare-headed, one standing figure with empty hands, [C-FULL]
```

#### `K-232` Joanna Blackthorn

**角色 id**：`char_joanna_blackthorn`

**外貌**：`a 33-year-old woman, a wide face with a heavy brow, pale skin, a long aquiline nose, narrow dark brown eyes, auburn hair in two braids, faint lines around the eyes, a slight build with narrow shoulders, wearing a charcoal black wool gown with long tight sleeves, a plain leather belt, dark wool hose, knee-high riding boots, a bone toggle at the throat, bare-headed`

```
[S], a 33-year-old woman, a wide face with a heavy brow, pale skin, a long aquiline nose, narrow dark brown eyes, auburn hair in two braids, faint lines around the eyes, a slight build with narrow shoulders, wearing a charcoal black wool gown with long tight sleeves, a plain leather belt, dark wool hose, knee-high riding boots, a bone toggle at the throat, bare-headed, one standing figure with empty hands, [C-FULL]
```

#### `K-233` Kieran Blackthorn

**角色 id**：`char_kieran_blackthorn`

**外貌**：`a 34-year-old man, a soft rounded face with a small chin, pale skin, a straight narrow nose, heavy-lidded green eyes, dark brown hair cut short, smooth bare cheeks and chin, faint lines around the eyes, a tall thin build with long limbs, wearing a quilted charcoal black gambeson under a faded oxblood leather jerkin, a woven faded oxblood girdle, dark wool hose, knee-high riding boots, a bone toggle at the throat, bare-headed`

```
[S], a 34-year-old man, a soft rounded face with a small chin, pale skin, a straight narrow nose, heavy-lidded green eyes, dark brown hair cut short, smooth bare cheeks and chin, faint lines around the eyes, a tall thin build with long limbs, wearing a quilted charcoal black gambeson under a faded oxblood leather jerkin, a woven faded oxblood girdle, dark wool hose, knee-high riding boots, a bone toggle at the throat, bare-headed, one standing figure with empty hands, [C-FULL]
```

#### `K-234` Lucia Blackthorn

**角色 id**：`char_lucia_blackthorn`

**外貌**：`a 35-year-old woman, a heart-shaped face with a narrow chin, pale skin, a small rounded nose, wide hazel eyes, ash blond hair in two braids, faint lines around the eyes, a short stocky build, wearing a charcoal black wool gown with long tight sleeves under a short faded oxblood wool shoulder cape with a hood, a broad leather belt with a brass buckle, dark wool hose, knee-high riding boots, tablet-woven trim at the neck, bare-headed`

```
[S], a 35-year-old woman, a heart-shaped face with a narrow chin, pale skin, a small rounded nose, wide hazel eyes, ash blond hair in two braids, faint lines around the eyes, a short stocky build, wearing a charcoal black wool gown with long tight sleeves under a short faded oxblood wool shoulder cape with a hood, a broad leather belt with a brass buckle, dark wool hose, knee-high riding boots, tablet-woven trim at the neck, bare-headed, one standing figure with empty hands, [C-FULL]
```

#### `K-235` Merek Blackthorn

**角色 id**：`char_merek_blackthorn`

**外貌**：`a 36-year-old man, a soft rounded face with a small chin, ruddy pale skin, a long aquiline nose, pale blue eyes, thick dark blond hair swept back, a short pointed beard, faint lines around the eyes, an athletic build, wearing a quilted charcoal black gambeson under a faded oxblood wool tabard split at the sides, a narrow belt with a pouch, dark wool hose, calf-high leather riding boots, stitched leather cuffs, wearing a charcoal black wool hood thrown back`

```
[S], a 36-year-old man, a soft rounded face with a small chin, ruddy pale skin, a long aquiline nose, pale blue eyes, thick dark blond hair swept back, a short pointed beard, faint lines around the eyes, an athletic build, wearing a quilted charcoal black gambeson under a faded oxblood wool tabard split at the sides, a narrow belt with a pouch, dark wool hose, calf-high leather riding boots, stitched leather cuffs, wearing a charcoal black wool hood thrown back, one standing figure with empty hands, [C-FULL]
```

#### `K-236` Nerida Blackthorn

**角色 id**：`char_nerida_blackthorn`

**外貌**：`a 37-year-old woman, a wide face with a heavy brow, ruddy pale skin, a slightly crooked nose, pale blue eyes, ash blond hair coiled at the nape, faint lines around the eyes, a tall thin build with long limbs, wearing a charcoal black wool riding gown under a faded oxblood wool overgown open at the front, a woven faded oxblood girdle, dark wool hose, knee-high riding boots, tablet-woven trim at the neck, bare-headed`

```
[S], a 37-year-old woman, a wide face with a heavy brow, ruddy pale skin, a slightly crooked nose, pale blue eyes, ash blond hair coiled at the nape, faint lines around the eyes, a tall thin build with long limbs, wearing a charcoal black wool riding gown under a faded oxblood wool overgown open at the front, a woven faded oxblood girdle, dark wool hose, knee-high riding boots, tablet-woven trim at the neck, bare-headed, one standing figure with empty hands, [C-FULL]
```

#### `K-237` Owen Blackthorn

**角色 id**：`char_owen_blackthorn`

**外貌**：`a 38-year-old man, a lean angular face with hollow cheeks, ruddy pale skin, a long aquiline nose, large dark eyes, close-cropped dark brown hair, a full short beard, faint lines around the eyes, a short stocky build, wearing a charcoal black wool cote with fitted sleeves under a sleeveless faded oxblood wool surcote, a woven faded oxblood girdle, dark wool hose, ankle boots, a bone toggle at the throat, wearing a soft faded oxblood wool cap`

```
[S], a 38-year-old man, a lean angular face with hollow cheeks, ruddy pale skin, a long aquiline nose, large dark eyes, close-cropped dark brown hair, a full short beard, faint lines around the eyes, a short stocky build, wearing a charcoal black wool cote with fitted sleeves under a sleeveless faded oxblood wool surcote, a woven faded oxblood girdle, dark wool hose, ankle boots, a bone toggle at the throat, wearing a soft faded oxblood wool cap, one standing figure with empty hands, [C-FULL]
```

#### `K-238` Philippa Blackthorn

**角色 id**：`char_philippa_blackthorn`

**外貌**：`a 39-year-old woman, a long narrow face with a pointed chin, weathered tan skin, a slightly crooked nose, pale blue eyes, ash blond hair braided close around the head, faint lines around the eyes, a tall thin build with long limbs, wearing a charcoal black wool riding gown under a sideless faded oxblood surcote, a woven faded oxblood girdle, dark wool hose, knee-high riding boots, tablet-woven trim at the neck, bare-headed`

```
[S], a 39-year-old woman, a long narrow face with a pointed chin, weathered tan skin, a slightly crooked nose, pale blue eyes, ash blond hair braided close around the head, faint lines around the eyes, a tall thin build with long limbs, wearing a charcoal black wool riding gown under a sideless faded oxblood surcote, a woven faded oxblood girdle, dark wool hose, knee-high riding boots, tablet-woven trim at the neck, bare-headed, one standing figure with empty hands, [C-FULL]
```

#### `K-239` Quentin Blackthorn

**角色 id**：`char_quentin_blackthorn`

**外貌**：`a 40-year-old man, a wide face with a heavy brow, weathered tan skin, a small rounded nose, alert amber-brown eyes, curly dark brown hair, a close-trimmed beard, visible fine forehead wrinkles and lines around the eyes, a slight build with narrow shoulders, wearing a charcoal black wool cote with a faded oxblood trimmed hem under a short faded oxblood wool shoulder cape with a hood, a woven faded oxblood girdle, dark wool hose, calf-high leather riding boots, tablet-woven trim at the neck, wearing a charcoal black wool hood thrown back`

```
[S], a 40-year-old man, a wide face with a heavy brow, weathered tan skin, a small rounded nose, alert amber-brown eyes, curly dark brown hair, a close-trimmed beard, visible fine forehead wrinkles and lines around the eyes, a slight build with narrow shoulders, wearing a charcoal black wool cote with a faded oxblood trimmed hem under a short faded oxblood wool shoulder cape with a hood, a woven faded oxblood girdle, dark wool hose, calf-high leather riding boots, tablet-woven trim at the neck, wearing a charcoal black wool hood thrown back, one standing figure with empty hands, [C-FULL]
```

#### `K-240` Rosamund Blackthorn

**角色 id**：`char_rosamund_blackthorn`

**外貌**：`a 41-year-old woman, a lean angular face with hollow cheeks, ruddy pale skin, a short upturned nose, large dark eyes, dark brown hair in two braids, visible fine forehead wrinkles and lines around the eyes, a broad sturdy build, wearing a charcoal black wool riding gown under a faded oxblood wool overgown open at the front, a broad leather belt with a brass buckle, dark wool hose, calf-high leather riding boots, a bone toggle at the throat, wearing a narrow faded oxblood fillet`

```
[S], a 41-year-old woman, a lean angular face with hollow cheeks, ruddy pale skin, a short upturned nose, large dark eyes, dark brown hair in two braids, visible fine forehead wrinkles and lines around the eyes, a broad sturdy build, wearing a charcoal black wool riding gown under a faded oxblood wool overgown open at the front, a broad leather belt with a brass buckle, dark wool hose, calf-high leather riding boots, a bone toggle at the throat, wearing a narrow faded oxblood fillet, one standing figure with empty hands, [C-FULL]
```

#### `K-241` Silas Blackthorn

**角色 id**：`char_silas_blackthorn`

**外貌**：`a 42-year-old man, a lean angular face with hollow cheeks, pale skin, a straight narrow nose, narrow dark brown eyes, ash blond hair cut short, smooth bare cheeks and chin, visible fine forehead wrinkles and lines around the eyes, a tall thin build with long limbs, wearing a charcoal black wool cote with fitted sleeves under a short faded oxblood wool shoulder cape with a hood, a broad leather belt with a brass buckle, dark wool hose, ankle boots, a bone toggle at the throat, bare-headed`

```
[S], a 42-year-old man, a lean angular face with hollow cheeks, pale skin, a straight narrow nose, narrow dark brown eyes, ash blond hair cut short, smooth bare cheeks and chin, visible fine forehead wrinkles and lines around the eyes, a tall thin build with long limbs, wearing a charcoal black wool cote with fitted sleeves under a short faded oxblood wool shoulder cape with a hood, a broad leather belt with a brass buckle, dark wool hose, ankle boots, a bone toggle at the throat, bare-headed, one standing figure with empty hands, [C-FULL]
```

#### `K-242` Tamsin Blackthorn

**角色 id**：`char_tamsin_blackthorn`

**外貌**：`a 43-year-old woman, a soft rounded face with a small chin, ruddy pale skin, a long aquiline nose, pale blue eyes, loose wavy auburn hair to the shoulders, visible fine forehead wrinkles and lines around the eyes, a tall thin build with long limbs, wearing a charcoal black wool gown with long tight sleeves under a sideless faded oxblood surcote, a plain leather belt, dark wool hose, knee-high riding boots, a plain bronze arm ring, bare-headed`

```
[S], a 43-year-old woman, a soft rounded face with a small chin, ruddy pale skin, a long aquiline nose, pale blue eyes, loose wavy auburn hair to the shoulders, visible fine forehead wrinkles and lines around the eyes, a tall thin build with long limbs, wearing a charcoal black wool gown with long tight sleeves under a sideless faded oxblood surcote, a plain leather belt, dark wool hose, knee-high riding boots, a plain bronze arm ring, bare-headed, one standing figure with empty hands, [C-FULL]
```

#### `K-243` Adela Redwater

**角色 id**：`char_adela_redwater`

**外貌**：`a 44-year-old woman, a heart-shaped face with a narrow chin, light brown skin, a slightly crooked nose, narrow dark brown eyes, dark brown hair in two braids, visible fine forehead wrinkles and lines around the eyes, a slight build with narrow shoulders, wearing a rust red wool gown with long tight sleeves under a short dark teal wool shoulder cape with a hood, a narrow belt with a pouch, dark wool hose, worn leather turnshoes, tablet-woven trim at the neck, wearing a linen hair net`

```
[S], a 44-year-old woman, a heart-shaped face with a narrow chin, light brown skin, a slightly crooked nose, narrow dark brown eyes, dark brown hair in two braids, visible fine forehead wrinkles and lines around the eyes, a slight build with narrow shoulders, wearing a rust red wool gown with long tight sleeves under a short dark teal wool shoulder cape with a hood, a narrow belt with a pouch, dark wool hose, worn leather turnshoes, tablet-woven trim at the neck, wearing a linen hair net, one standing figure with empty hands, [C-FULL]
```

#### `K-244` Baldwin Redwater

**角色 id**：`char_baldwin_redwater`

**外貌**：`a 45-year-old man, a soft rounded face with a small chin, olive skin, a slightly crooked nose, pale blue eyes, chestnut hair cut short, a moustache and stubble, visible fine forehead wrinkles and lines around the eyes, an athletic build, wearing a quilted rust red gambeson under a short dark teal wool shoulder cape with a hood, a plain leather belt, dark wool hose, worn leather turnshoes, a plain bronze arm ring, wearing a rust red wool hood thrown back`

```
[S], a 45-year-old man, a soft rounded face with a small chin, olive skin, a slightly crooked nose, pale blue eyes, chestnut hair cut short, a moustache and stubble, visible fine forehead wrinkles and lines around the eyes, an athletic build, wearing a quilted rust red gambeson under a short dark teal wool shoulder cape with a hood, a plain leather belt, dark wool hose, worn leather turnshoes, a plain bronze arm ring, wearing a rust red wool hood thrown back, one standing figure with empty hands, [C-FULL]
```

#### `K-245` Celia Redwater

**角色 id**：`char_celia_redwater`

**外貌**：`a 46-year-old woman, a heart-shaped face with a narrow chin, olive skin, a short upturned nose, narrow dark brown eyes, chestnut hair coiled at the nape, visible fine forehead wrinkles and lines around the eyes, a slight build with narrow shoulders, wearing a rust red wool riding gown, a broad leather belt with a brass buckle, dark wool hose, calf-high leather riding boots, stitched leather cuffs, bare-headed`

```
[S], a 46-year-old woman, a heart-shaped face with a narrow chin, olive skin, a short upturned nose, narrow dark brown eyes, chestnut hair coiled at the nape, visible fine forehead wrinkles and lines around the eyes, a slight build with narrow shoulders, wearing a rust red wool riding gown, a broad leather belt with a brass buckle, dark wool hose, calf-high leather riding boots, stitched leather cuffs, bare-headed, one standing figure with empty hands, [C-FULL]
```

#### `K-246` Dorian Redwater

**角色 id**：`char_dorian_redwater`

**外貌**：`a 47-year-old man, a heart-shaped face with a narrow chin, olive skin, a long aquiline nose, narrow dark brown eyes, close-cropped dark brown hair, smooth bare cheeks and chin, visible fine forehead wrinkles and lines around the eyes, a short stocky build, wearing a quilted rust red gambeson under a dark teal leather jerkin, a woven dark teal girdle, dark wool hose, knee-high riding boots, tablet-woven trim at the neck, wearing a rust red wool hood thrown back`

```
[S], a 47-year-old man, a heart-shaped face with a narrow chin, olive skin, a long aquiline nose, narrow dark brown eyes, close-cropped dark brown hair, smooth bare cheeks and chin, visible fine forehead wrinkles and lines around the eyes, a short stocky build, wearing a quilted rust red gambeson under a dark teal leather jerkin, a woven dark teal girdle, dark wool hose, knee-high riding boots, tablet-woven trim at the neck, wearing a rust red wool hood thrown back, one standing figure with empty hands, [C-FULL]
```

#### `K-247` Elin Redwater

**角色 id**：`char_elin_redwater`

**外貌**：`a 48-year-old woman, a broad round face with full cheeks, warm tan skin, a short upturned nose, narrow dark brown eyes, black hair in a single long braid, deep lines on the forehead and around the mouth, greying at the temples, an athletic build, wearing a rust red wool kirtle with fitted sleeves under a sideless dark teal surcote, a narrow belt with a pouch, dark wool hose, worn leather turnshoes, a bone toggle at the throat, wearing a plain white linen veil`

```
[S], a 48-year-old woman, a broad round face with full cheeks, warm tan skin, a short upturned nose, narrow dark brown eyes, black hair in a single long braid, deep lines on the forehead and around the mouth, greying at the temples, an athletic build, wearing a rust red wool kirtle with fitted sleeves under a sideless dark teal surcote, a narrow belt with a pouch, dark wool hose, worn leather turnshoes, a bone toggle at the throat, wearing a plain white linen veil, one standing figure with empty hands, [C-FULL]
```

#### `K-248` Florian Redwater

**角色 id**：`char_florian_redwater`

**外貌**：`a 49-year-old man, a square face with a strong jaw, light brown skin, a long aquiline nose, narrow dark brown eyes, curly dark brown hair, a moustache and stubble, deep lines on the forehead and around the mouth, greying at the temples, a lean wiry build, wearing a quilted rust red gambeson under a sleeveless dark teal wool surcote, a plain leather belt, dark wool hose, calf-high leather riding boots, a plain bronze arm ring, bare-headed`

```
[S], a 49-year-old man, a square face with a strong jaw, light brown skin, a long aquiline nose, narrow dark brown eyes, curly dark brown hair, a moustache and stubble, deep lines on the forehead and around the mouth, greying at the temples, a lean wiry build, wearing a quilted rust red gambeson under a sleeveless dark teal wool surcote, a plain leather belt, dark wool hose, calf-high leather riding boots, a plain bronze arm ring, bare-headed, one standing figure with empty hands, [C-FULL]
```

#### `K-249` Gareth Redwater

**角色 id**：`char_gareth_redwater`

**外貌**：`a 50-year-old man, a square face with a strong jaw, light brown skin, a broad blunt nose, heavy-lidded green eyes, curly black hair streaked with grey, a forked beard, deep lines on the forehead and around the mouth, greying at the temples, a tall thin build with long limbs, wearing a rust red wool tunic to the knee under a short dark teal wool shoulder cape with a hood, a narrow belt with a pouch, dark wool hose, worn leather turnshoes, a plain bronze arm ring, wearing a rust red wool hood thrown back`

```
[S], a 50-year-old man, a square face with a strong jaw, light brown skin, a broad blunt nose, heavy-lidded green eyes, curly black hair streaked with grey, a forked beard, deep lines on the forehead and around the mouth, greying at the temples, a tall thin build with long limbs, wearing a rust red wool tunic to the knee under a short dark teal wool shoulder cape with a hood, a narrow belt with a pouch, dark wool hose, worn leather turnshoes, a plain bronze arm ring, wearing a rust red wool hood thrown back, one standing figure with empty hands, [C-FULL]
```

#### `K-250` Helena Redwater

**角色 id**：`char_helena_redwater`

**外貌**：`a 51-year-old woman, a square face with a strong jaw, olive skin, a broad blunt nose, pale blue eyes, chestnut hair streaked with grey in a single long braid, deep lines on the forehead and around the mouth, greying at the temples, a short stocky build, wearing a rust red wool gown with long tight sleeves under a sideless dark teal surcote, a narrow belt with a pouch, dark wool hose, calf-high leather riding boots, a bone toggle at the throat, wearing a plain white linen veil`

```
[S], a 51-year-old woman, a square face with a strong jaw, olive skin, a broad blunt nose, pale blue eyes, chestnut hair streaked with grey in a single long braid, deep lines on the forehead and around the mouth, greying at the temples, a short stocky build, wearing a rust red wool gown with long tight sleeves under a sideless dark teal surcote, a narrow belt with a pouch, dark wool hose, calf-high leather riding boots, a bone toggle at the throat, wearing a plain white linen veil, one standing figure with empty hands, [C-FULL]
```

#### `K-251` Ivor Redwater

**角色 id**：`char_ivor_redwater`

**外貌**：`a 52-year-old man, a long narrow face with a pointed chin, warm tan skin, a broad blunt nose, deep-set grey eyes, dark brown hair streaked with grey cut short, a moustache and stubble, deep lines on the forehead and around the mouth, greying at the temples, a short stocky build, wearing a rust red wool cote with fitted sleeves under a sleeveless dark teal wool surcote, a woven dark teal girdle, dark wool hose, calf-high leather riding boots, stitched leather cuffs, wearing a soft dark teal wool cap`

```
[S], a 52-year-old man, a long narrow face with a pointed chin, warm tan skin, a broad blunt nose, deep-set grey eyes, dark brown hair streaked with grey cut short, a moustache and stubble, deep lines on the forehead and around the mouth, greying at the temples, a short stocky build, wearing a rust red wool cote with fitted sleeves under a sleeveless dark teal wool surcote, a woven dark teal girdle, dark wool hose, calf-high leather riding boots, stitched leather cuffs, wearing a soft dark teal wool cap, one standing figure with empty hands, [C-FULL]
```

#### `K-252` Joanna Redwater

**角色 id**：`char_joanna_redwater`

**外貌**：`a 53-year-old woman, a long narrow face with a pointed chin, light brown skin, a hooked nose, wide hazel eyes, chestnut hair in two braids, deep lines on the forehead and around the mouth, greying at the temples, a broad sturdy build, wearing a rust red wool kirtle with fitted sleeves under a short dark teal wool shoulder cape with a hood, a broad leather belt with a brass buckle, dark wool hose, knee-high riding boots, a bone toggle at the throat, wearing a narrow dark teal fillet`

```
[S], a 53-year-old woman, a long narrow face with a pointed chin, light brown skin, a hooked nose, wide hazel eyes, chestnut hair in two braids, deep lines on the forehead and around the mouth, greying at the temples, a broad sturdy build, wearing a rust red wool kirtle with fitted sleeves under a short dark teal wool shoulder cape with a hood, a broad leather belt with a brass buckle, dark wool hose, knee-high riding boots, a bone toggle at the throat, wearing a narrow dark teal fillet, one standing figure with empty hands, [C-FULL]
```

#### `K-253` Kieran Redwater

**角色 id**：`char_kieran_redwater`

**外貌**：`a 24-year-old man, a soft rounded face with a small chin, olive skin, a straight narrow nose, pale blue eyes, shoulder-length chestnut hair tied back, a close-trimmed beard, a youthful unlined complexion, a slight build with narrow shoulders, wearing a rust red wool tunic to the knee under a dark teal wool tabard split at the sides, a plain leather belt, dark wool hose, ankle boots, tablet-woven trim at the neck, bare-headed`

```
[S], a 24-year-old man, a soft rounded face with a small chin, olive skin, a straight narrow nose, pale blue eyes, shoulder-length chestnut hair tied back, a close-trimmed beard, a youthful unlined complexion, a slight build with narrow shoulders, wearing a rust red wool tunic to the knee under a dark teal wool tabard split at the sides, a plain leather belt, dark wool hose, ankle boots, tablet-woven trim at the neck, bare-headed, one standing figure with empty hands, [C-FULL]
```

#### `K-254` Lucia Redwater

**角色 id**：`char_lucia_redwater`

**外貌**：`a 25-year-old woman, a heart-shaped face with a narrow chin, warm tan skin, a hooked nose, wide hazel eyes, dark brown hair in a single long braid, a youthful unlined complexion, a heavyset build, wearing a rust red wool riding gown, a narrow belt with a pouch, dark wool hose, knee-high riding boots, a plain bronze arm ring, wearing a narrow dark teal fillet`

```
[S], a 25-year-old woman, a heart-shaped face with a narrow chin, warm tan skin, a hooked nose, wide hazel eyes, dark brown hair in a single long braid, a youthful unlined complexion, a heavyset build, wearing a rust red wool riding gown, a narrow belt with a pouch, dark wool hose, knee-high riding boots, a plain bronze arm ring, wearing a narrow dark teal fillet, one standing figure with empty hands, [C-FULL]
```

#### `K-255` Merek Redwater

**角色 id**：`char_merek_redwater`

**外貌**：`a 26-year-old man, a long narrow face with a pointed chin, warm tan skin, a hooked nose, pale blue eyes, chestnut hair cut short, smooth bare cheeks and chin, a youthful unlined complexion, a broad sturdy build, wearing a rust red wool cote with fitted sleeves under a dark teal wool tabard split at the sides, a plain leather belt, dark wool hose, calf-high leather riding boots, a plain bronze arm ring, wearing a soft dark teal wool cap`

```
[S], a 26-year-old man, a long narrow face with a pointed chin, warm tan skin, a hooked nose, pale blue eyes, chestnut hair cut short, smooth bare cheeks and chin, a youthful unlined complexion, a broad sturdy build, wearing a rust red wool cote with fitted sleeves under a dark teal wool tabard split at the sides, a plain leather belt, dark wool hose, calf-high leather riding boots, a plain bronze arm ring, wearing a soft dark teal wool cap, one standing figure with empty hands, [C-FULL]
```

#### `K-256` Nerida Redwater

**角色 id**：`char_nerida_redwater`

**外貌**：`a 27-year-old woman, a lean angular face with hollow cheeks, light brown skin, a hooked nose, wide hazel eyes, black hair braided close around the head, a youthful unlined complexion, a short stocky build, wearing a rust red wool riding gown under a short dark teal wool shoulder cape with a hood, a woven dark teal girdle, dark wool hose, knee-high riding boots, stitched leather cuffs, wearing a narrow dark teal fillet`

```
[S], a 27-year-old woman, a lean angular face with hollow cheeks, light brown skin, a hooked nose, wide hazel eyes, black hair braided close around the head, a youthful unlined complexion, a short stocky build, wearing a rust red wool riding gown under a short dark teal wool shoulder cape with a hood, a woven dark teal girdle, dark wool hose, knee-high riding boots, stitched leather cuffs, wearing a narrow dark teal fillet, one standing figure with empty hands, [C-FULL]
```

#### `K-257` Owen Redwater

**角色 id**：`char_owen_redwater`

**外貌**：`a 28-year-old man, a wide face with a heavy brow, warm tan skin, a slightly crooked nose, wide hazel eyes, shoulder-length black hair tied back, a forked beard, a youthful unlined complexion, a heavyset build, wearing a rust red wool tunic to the knee under a dark teal wool tabard split at the sides, a plain leather belt, dark wool hose, calf-high leather riding boots, tablet-woven trim at the neck, bare-headed`

```
[S], a 28-year-old man, a wide face with a heavy brow, warm tan skin, a slightly crooked nose, wide hazel eyes, shoulder-length black hair tied back, a forked beard, a youthful unlined complexion, a heavyset build, wearing a rust red wool tunic to the knee under a dark teal wool tabard split at the sides, a plain leather belt, dark wool hose, calf-high leather riding boots, tablet-woven trim at the neck, bare-headed, one standing figure with empty hands, [C-FULL]
```

#### `K-258` Philippa Redwater

**角色 id**：`char_philippa_redwater`

**外貌**：`a 29-year-old woman, a square face with a strong jaw, olive skin, a small rounded nose, alert amber-brown eyes, chestnut hair in a single long braid, a youthful unlined complexion, a lean wiry build, wearing a rust red wool gown with long tight sleeves under a dark teal wool overgown open at the front, a plain leather belt, dark wool hose, ankle boots, a plain bronze arm ring, bare-headed`

```
[S], a 29-year-old woman, a square face with a strong jaw, olive skin, a small rounded nose, alert amber-brown eyes, chestnut hair in a single long braid, a youthful unlined complexion, a lean wiry build, wearing a rust red wool gown with long tight sleeves under a dark teal wool overgown open at the front, a plain leather belt, dark wool hose, ankle boots, a plain bronze arm ring, bare-headed, one standing figure with empty hands, [C-FULL]
```

#### `K-259` Quentin Redwater

**角色 id**：`char_quentin_redwater`

**外貌**：`a 30-year-old man, a square face with a strong jaw, olive skin, a short upturned nose, large dark eyes, black hair to the jaw, smooth bare cheeks and chin, faint lines around the eyes, a broad sturdy build, wearing a rust red wool tunic to the knee under a dark teal wool tabard split at the sides, a broad leather belt with a brass buckle, dark wool hose, calf-high leather riding boots, a bone toggle at the throat, wearing a soft dark teal wool cap`

```
[S], a 30-year-old man, a square face with a strong jaw, olive skin, a short upturned nose, large dark eyes, black hair to the jaw, smooth bare cheeks and chin, faint lines around the eyes, a broad sturdy build, wearing a rust red wool tunic to the knee under a dark teal wool tabard split at the sides, a broad leather belt with a brass buckle, dark wool hose, calf-high leather riding boots, a bone toggle at the throat, wearing a soft dark teal wool cap, one standing figure with empty hands, [C-FULL]
```

#### `K-260` Rosamund Redwater

**角色 id**：`char_rosamund_redwater`

**外貌**：`a 31-year-old woman, a wide face with a heavy brow, light brown skin, a hooked nose, deep-set grey eyes, black hair braided close around the head, faint lines around the eyes, a lean wiry build, wearing a rust red wool gown with long tight sleeves under a sideless dark teal surcote, a narrow belt with a pouch, dark wool hose, worn leather turnshoes, tablet-woven trim at the neck, wearing a narrow dark teal fillet`

```
[S], a 31-year-old woman, a wide face with a heavy brow, light brown skin, a hooked nose, deep-set grey eyes, black hair braided close around the head, faint lines around the eyes, a lean wiry build, wearing a rust red wool gown with long tight sleeves under a sideless dark teal surcote, a narrow belt with a pouch, dark wool hose, worn leather turnshoes, tablet-woven trim at the neck, wearing a narrow dark teal fillet, one standing figure with empty hands, [C-FULL]
```

#### `K-261` Silas Redwater

**角色 id**：`char_silas_redwater`

**外貌**：`a 32-year-old man, a wide face with a heavy brow, light brown skin, a long aquiline nose, alert amber-brown eyes, chestnut hair to the jaw, a close-trimmed beard, faint lines around the eyes, a heavyset build, wearing a rust red wool cote with a dark teal trimmed hem under a dark teal leather jerkin, a plain leather belt, dark wool hose, calf-high leather riding boots, stitched leather cuffs, wearing a rust red wool hood thrown back`

```
[S], a 32-year-old man, a wide face with a heavy brow, light brown skin, a long aquiline nose, alert amber-brown eyes, chestnut hair to the jaw, a close-trimmed beard, faint lines around the eyes, a heavyset build, wearing a rust red wool cote with a dark teal trimmed hem under a dark teal leather jerkin, a plain leather belt, dark wool hose, calf-high leather riding boots, stitched leather cuffs, wearing a rust red wool hood thrown back, one standing figure with empty hands, [C-FULL]
```

#### `K-262` Tamsin Redwater

**角色 id**：`char_tamsin_redwater`

**外貌**：`a 33-year-old woman, a square face with a strong jaw, warm tan skin, a short upturned nose, large dark eyes, black hair braided close around the head, faint lines around the eyes, a heavyset build, wearing a rust red wool kirtle with fitted sleeves under a sideless dark teal surcote, a narrow belt with a pouch, dark wool hose, calf-high leather riding boots, tablet-woven trim at the neck, wearing a linen hair net`

```
[S], a 33-year-old woman, a square face with a strong jaw, warm tan skin, a short upturned nose, large dark eyes, black hair braided close around the head, faint lines around the eyes, a heavyset build, wearing a rust red wool kirtle with fitted sleeves under a sideless dark teal surcote, a narrow belt with a pouch, dark wool hose, calf-high leather riding boots, tablet-woven trim at the neck, wearing a linen hair net, one standing figure with empty hands, [C-FULL]
```

#### `K-263` Adela Stonehelm

**角色 id**：`char_adela_stonehelm`

**外貌**：`a 34-year-old woman, a lean angular face with hollow cheeks, weathered tan skin, a slightly crooked nose, deep-set grey eyes, copper red hair in two braids, faint lines around the eyes, a lean wiry build, wearing a stone grey wool kirtle with fitted sleeves under a deep brown wool overgown open at the front, a narrow belt with a pouch, dark wool hose, ankle boots, a plain bronze arm ring, bare-headed`

```
[S], a 34-year-old woman, a lean angular face with hollow cheeks, weathered tan skin, a slightly crooked nose, deep-set grey eyes, copper red hair in two braids, faint lines around the eyes, a lean wiry build, wearing a stone grey wool kirtle with fitted sleeves under a deep brown wool overgown open at the front, a narrow belt with a pouch, dark wool hose, ankle boots, a plain bronze arm ring, bare-headed, one standing figure with empty hands, [C-FULL]
```

#### `K-264` Baldwin Stonehelm

**角色 id**：`char_baldwin_stonehelm`

**外貌**：`a 35-year-old man, a lean angular face with hollow cheeks, light olive skin, a straight narrow nose, deep-set grey eyes, mouse brown hair to the jaw, a short pointed beard, faint lines around the eyes, a broad sturdy build, wearing a stone grey wool cote with a deep brown trimmed hem, a narrow belt with a pouch, dark wool hose, calf-high leather riding boots, a bone toggle at the throat, bare-headed`

```
[S], a 35-year-old man, a lean angular face with hollow cheeks, light olive skin, a straight narrow nose, deep-set grey eyes, mouse brown hair to the jaw, a short pointed beard, faint lines around the eyes, a broad sturdy build, wearing a stone grey wool cote with a deep brown trimmed hem, a narrow belt with a pouch, dark wool hose, calf-high leather riding boots, a bone toggle at the throat, bare-headed, one standing figure with empty hands, [C-FULL]
```

#### `K-265` Celia Stonehelm

**角色 id**：`char_celia_stonehelm`

**外貌**：`a 36-year-old woman, a long narrow face with a pointed chin, light olive skin, a straight narrow nose, heavy-lidded green eyes, loose wavy mouse brown hair to the shoulders, faint lines around the eyes, an athletic build, wearing a stone grey wool riding gown under a short deep brown wool shoulder cape with a hood, a plain leather belt, dark wool hose, ankle boots, stitched leather cuffs, bare-headed`

```
[S], a 36-year-old woman, a long narrow face with a pointed chin, light olive skin, a straight narrow nose, heavy-lidded green eyes, loose wavy mouse brown hair to the shoulders, faint lines around the eyes, an athletic build, wearing a stone grey wool riding gown under a short deep brown wool shoulder cape with a hood, a plain leather belt, dark wool hose, ankle boots, stitched leather cuffs, bare-headed, one standing figure with empty hands, [C-FULL]
```

#### `K-266` Dorian Stonehelm

**角色 id**：`char_dorian_stonehelm`

**外貌**：`a 37-year-old man, a heart-shaped face with a narrow chin, ruddy pale skin, a hooked nose, deep-set grey eyes, close-cropped dark brown hair, smooth bare cheeks and chin, faint lines around the eyes, a short stocky build, wearing a stone grey wool cote with fitted sleeves under a short deep brown wool shoulder cape with a hood, a broad leather belt with a brass buckle, dark wool hose, worn leather turnshoes, stitched leather cuffs, bare-headed`

```
[S], a 37-year-old man, a heart-shaped face with a narrow chin, ruddy pale skin, a hooked nose, deep-set grey eyes, close-cropped dark brown hair, smooth bare cheeks and chin, faint lines around the eyes, a short stocky build, wearing a stone grey wool cote with fitted sleeves under a short deep brown wool shoulder cape with a hood, a broad leather belt with a brass buckle, dark wool hose, worn leather turnshoes, stitched leather cuffs, bare-headed, one standing figure with empty hands, [C-FULL]
```

#### `K-267` Elin Stonehelm

**角色 id**：`char_elin_stonehelm`

**外貌**：`a 38-year-old woman, a lean angular face with hollow cheeks, ruddy pale skin, a short upturned nose, pale blue eyes, loose wavy ash blond hair to the shoulders, faint lines around the eyes, a slight build with narrow shoulders, wearing a stone grey wool riding gown under a short deep brown wool shoulder cape with a hood, a narrow belt with a pouch, dark wool hose, knee-high riding boots, a plain bronze arm ring, wearing a narrow deep brown fillet`

```
[S], a 38-year-old woman, a lean angular face with hollow cheeks, ruddy pale skin, a short upturned nose, pale blue eyes, loose wavy ash blond hair to the shoulders, faint lines around the eyes, a slight build with narrow shoulders, wearing a stone grey wool riding gown under a short deep brown wool shoulder cape with a hood, a narrow belt with a pouch, dark wool hose, knee-high riding boots, a plain bronze arm ring, wearing a narrow deep brown fillet, one standing figure with empty hands, [C-FULL]
```

#### `K-268` Florian Stonehelm

**角色 id**：`char_florian_stonehelm`

**外貌**：`a 39-year-old man, an oval face with high cheekbones, ruddy pale skin, a long aquiline nose, deep-set grey eyes, auburn hair to the jaw, a close-trimmed beard, faint lines around the eyes, a lean wiry build, wearing a stone grey wool cote with a deep brown trimmed hem under a sleeveless deep brown wool surcote, a plain leather belt, dark wool hose, knee-high riding boots, tablet-woven trim at the neck, wearing a stone grey wool hood thrown back`

```
[S], a 39-year-old man, an oval face with high cheekbones, ruddy pale skin, a long aquiline nose, deep-set grey eyes, auburn hair to the jaw, a close-trimmed beard, faint lines around the eyes, a lean wiry build, wearing a stone grey wool cote with a deep brown trimmed hem under a sleeveless deep brown wool surcote, a plain leather belt, dark wool hose, knee-high riding boots, tablet-woven trim at the neck, wearing a stone grey wool hood thrown back, one standing figure with empty hands, [C-FULL]
```

#### `K-269` Gareth Stonehelm

**角色 id**：`char_gareth_stonehelm`

**外貌**：`a 40-year-old man, a lean angular face with hollow cheeks, ruddy pale skin, a small rounded nose, deep-set grey eyes, dark blond hair to the jaw, a full short beard, visible fine forehead wrinkles and lines around the eyes, an athletic build, wearing a stone grey wool cote with a deep brown trimmed hem, a plain leather belt, dark wool hose, ankle boots, a plain bronze arm ring, wearing a soft deep brown wool cap`

```
[S], a 40-year-old man, a lean angular face with hollow cheeks, ruddy pale skin, a small rounded nose, deep-set grey eyes, dark blond hair to the jaw, a full short beard, visible fine forehead wrinkles and lines around the eyes, an athletic build, wearing a stone grey wool cote with a deep brown trimmed hem, a plain leather belt, dark wool hose, ankle boots, a plain bronze arm ring, wearing a soft deep brown wool cap, one standing figure with empty hands, [C-FULL]
```

#### `K-270` Helena Stonehelm

**角色 id**：`char_helena_stonehelm`

**外貌**：`a 41-year-old woman, a lean angular face with hollow cheeks, light olive skin, a short upturned nose, wide hazel eyes, chestnut hair in a single long braid, visible fine forehead wrinkles and lines around the eyes, a broad sturdy build, wearing a stone grey wool riding gown under a sideless deep brown surcote, a woven deep brown girdle, dark wool hose, calf-high leather riding boots, a bone toggle at the throat, bare-headed`

```
[S], a 41-year-old woman, a lean angular face with hollow cheeks, light olive skin, a short upturned nose, wide hazel eyes, chestnut hair in a single long braid, visible fine forehead wrinkles and lines around the eyes, a broad sturdy build, wearing a stone grey wool riding gown under a sideless deep brown surcote, a woven deep brown girdle, dark wool hose, calf-high leather riding boots, a bone toggle at the throat, bare-headed, one standing figure with empty hands, [C-FULL]
```

#### `K-271` Ivor Stonehelm

**角色 id**：`char_ivor_stonehelm`

**外貌**：`a 42-year-old man, a broad round face with full cheeks, ruddy pale skin, a short upturned nose, narrow dark brown eyes, thick dark brown hair swept back, a full short beard, visible fine forehead wrinkles and lines around the eyes, a slight build with narrow shoulders, wearing a stone grey wool cote with a deep brown trimmed hem under a deep brown wool tabard split at the sides, a plain leather belt, dark wool hose, worn leather turnshoes, tablet-woven trim at the neck, wearing a soft deep brown wool cap`

```
[S], a 42-year-old man, a broad round face with full cheeks, ruddy pale skin, a short upturned nose, narrow dark brown eyes, thick dark brown hair swept back, a full short beard, visible fine forehead wrinkles and lines around the eyes, a slight build with narrow shoulders, wearing a stone grey wool cote with a deep brown trimmed hem under a deep brown wool tabard split at the sides, a plain leather belt, dark wool hose, worn leather turnshoes, tablet-woven trim at the neck, wearing a soft deep brown wool cap, one standing figure with empty hands, [C-FULL]
```

#### `K-272` Joanna Stonehelm

**角色 id**：`char_joanna_stonehelm`

**外貌**：`a 43-year-old woman, a long narrow face with a pointed chin, ruddy pale skin, a slightly crooked nose, narrow dark brown eyes, black hair in two braids, visible fine forehead wrinkles and lines around the eyes, a short stocky build, wearing a stone grey wool riding gown, a narrow belt with a pouch, dark wool hose, knee-high riding boots, stitched leather cuffs, wearing a plain white linen veil`

```
[S], a 43-year-old woman, a long narrow face with a pointed chin, ruddy pale skin, a slightly crooked nose, narrow dark brown eyes, black hair in two braids, visible fine forehead wrinkles and lines around the eyes, a short stocky build, wearing a stone grey wool riding gown, a narrow belt with a pouch, dark wool hose, knee-high riding boots, stitched leather cuffs, wearing a plain white linen veil, one standing figure with empty hands, [C-FULL]
```

#### `K-273` Kieran Stonehelm

**角色 id**：`char_kieran_stonehelm`

**外貌**：`a 44-year-old man, a heart-shaped face with a narrow chin, weathered tan skin, a small rounded nose, heavy-lidded green eyes, close-cropped chestnut hair, smooth bare cheeks and chin, visible fine forehead wrinkles and lines around the eyes, a slight build with narrow shoulders, wearing a quilted stone grey gambeson under a sleeveless deep brown wool surcote, a narrow belt with a pouch, dark wool hose, ankle boots, a bone toggle at the throat, bare-headed`

```
[S], a 44-year-old man, a heart-shaped face with a narrow chin, weathered tan skin, a small rounded nose, heavy-lidded green eyes, close-cropped chestnut hair, smooth bare cheeks and chin, visible fine forehead wrinkles and lines around the eyes, a slight build with narrow shoulders, wearing a quilted stone grey gambeson under a sleeveless deep brown wool surcote, a narrow belt with a pouch, dark wool hose, ankle boots, a bone toggle at the throat, bare-headed, one standing figure with empty hands, [C-FULL]
```

#### `K-274` Lucia Stonehelm

**角色 id**：`char_lucia_stonehelm`

**外貌**：`a 45-year-old woman, a heart-shaped face with a narrow chin, light olive skin, a long aquiline nose, pale blue eyes, loose wavy auburn hair to the shoulders, visible fine forehead wrinkles and lines around the eyes, a broad sturdy build, wearing a stone grey wool riding gown under a deep brown wool overgown open at the front, a broad leather belt with a brass buckle, dark wool hose, calf-high leather riding boots, tablet-woven trim at the neck, bare-headed`

```
[S], a 45-year-old woman, a heart-shaped face with a narrow chin, light olive skin, a long aquiline nose, pale blue eyes, loose wavy auburn hair to the shoulders, visible fine forehead wrinkles and lines around the eyes, a broad sturdy build, wearing a stone grey wool riding gown under a deep brown wool overgown open at the front, a broad leather belt with a brass buckle, dark wool hose, calf-high leather riding boots, tablet-woven trim at the neck, bare-headed, one standing figure with empty hands, [C-FULL]
```

#### `K-275` Merek Stonehelm

**角色 id**：`char_merek_stonehelm`

**外貌**：`a 46-year-old man, a soft rounded face with a small chin, weathered tan skin, a broad blunt nose, deep-set grey eyes, close-cropped auburn hair, a short pointed beard, visible fine forehead wrinkles and lines around the eyes, a short stocky build, wearing a stone grey wool cote with a deep brown trimmed hem under a sleeveless deep brown wool surcote, a woven deep brown girdle, dark wool hose, worn leather turnshoes, stitched leather cuffs, bare-headed`

```
[S], a 46-year-old man, a soft rounded face with a small chin, weathered tan skin, a broad blunt nose, deep-set grey eyes, close-cropped auburn hair, a short pointed beard, visible fine forehead wrinkles and lines around the eyes, a short stocky build, wearing a stone grey wool cote with a deep brown trimmed hem under a sleeveless deep brown wool surcote, a woven deep brown girdle, dark wool hose, worn leather turnshoes, stitched leather cuffs, bare-headed, one standing figure with empty hands, [C-FULL]
```

#### `K-276` Nerida Stonehelm

**角色 id**：`char_nerida_stonehelm`

**外貌**：`a 47-year-old woman, a long narrow face with a pointed chin, ruddy pale skin, a broad blunt nose, alert amber-brown eyes, loose wavy dark brown hair to the shoulders, visible fine forehead wrinkles and lines around the eyes, a lean wiry build, wearing a stone grey wool riding gown under a sideless deep brown surcote, a woven deep brown girdle, dark wool hose, ankle boots, tablet-woven trim at the neck, wearing a plain white linen veil`

```
[S], a 47-year-old woman, a long narrow face with a pointed chin, ruddy pale skin, a broad blunt nose, alert amber-brown eyes, loose wavy dark brown hair to the shoulders, visible fine forehead wrinkles and lines around the eyes, a lean wiry build, wearing a stone grey wool riding gown under a sideless deep brown surcote, a woven deep brown girdle, dark wool hose, ankle boots, tablet-woven trim at the neck, wearing a plain white linen veil, one standing figure with empty hands, [C-FULL]
```

#### `K-277` Owen Stonehelm

**角色 id**：`char_owen_stonehelm`

**外貌**：`a 48-year-old man, a heart-shaped face with a narrow chin, weathered tan skin, a small rounded nose, alert amber-brown eyes, curly auburn hair, smooth bare cheeks and chin, deep lines on the forehead and around the mouth, greying at the temples, a slight build with narrow shoulders, wearing a stone grey wool cote with a deep brown trimmed hem under a deep brown wool tabard split at the sides, a narrow belt with a pouch, dark wool hose, calf-high leather riding boots, a plain bronze arm ring, bare-headed`

```
[S], a 48-year-old man, a heart-shaped face with a narrow chin, weathered tan skin, a small rounded nose, alert amber-brown eyes, curly auburn hair, smooth bare cheeks and chin, deep lines on the forehead and around the mouth, greying at the temples, a slight build with narrow shoulders, wearing a stone grey wool cote with a deep brown trimmed hem under a deep brown wool tabard split at the sides, a narrow belt with a pouch, dark wool hose, calf-high leather riding boots, a plain bronze arm ring, bare-headed, one standing figure with empty hands, [C-FULL]
```

#### `K-278` Philippa Stonehelm

**角色 id**：`char_philippa_stonehelm`

**外貌**：`a 49-year-old woman, a wide face with a heavy brow, weathered tan skin, a slightly crooked nose, pale blue eyes, mouse brown hair in two braids, deep lines on the forehead and around the mouth, greying at the temples, a slight build with narrow shoulders, wearing a stone grey wool kirtle with fitted sleeves under a deep brown wool overgown open at the front, a narrow belt with a pouch, dark wool hose, knee-high riding boots, a plain bronze arm ring, wearing a plain white linen veil`

```
[S], a 49-year-old woman, a wide face with a heavy brow, weathered tan skin, a slightly crooked nose, pale blue eyes, mouse brown hair in two braids, deep lines on the forehead and around the mouth, greying at the temples, a slight build with narrow shoulders, wearing a stone grey wool kirtle with fitted sleeves under a deep brown wool overgown open at the front, a narrow belt with a pouch, dark wool hose, knee-high riding boots, a plain bronze arm ring, wearing a plain white linen veil, one standing figure with empty hands, [C-FULL]
```

#### `K-279` Quentin Stonehelm

**角色 id**：`char_quentin_stonehelm`

**外貌**：`a 50-year-old man, a wide face with a heavy brow, light olive skin, a broad blunt nose, narrow dark brown eyes, mouse brown hair streaked with grey to the jaw, a close-trimmed beard, deep lines on the forehead and around the mouth, greying at the temples, an athletic build, wearing a stone grey wool cote with fitted sleeves under a deep brown wool tabard split at the sides, a broad leather belt with a brass buckle, dark wool hose, worn leather turnshoes, a plain bronze arm ring, wearing a stone grey wool hood thrown back`

```
[S], a 50-year-old man, a wide face with a heavy brow, light olive skin, a broad blunt nose, narrow dark brown eyes, mouse brown hair streaked with grey to the jaw, a close-trimmed beard, deep lines on the forehead and around the mouth, greying at the temples, an athletic build, wearing a stone grey wool cote with fitted sleeves under a deep brown wool tabard split at the sides, a broad leather belt with a brass buckle, dark wool hose, worn leather turnshoes, a plain bronze arm ring, wearing a stone grey wool hood thrown back, one standing figure with empty hands, [C-FULL]
```

#### `K-280` Rosamund Stonehelm

**角色 id**：`char_rosamund_stonehelm`

**外貌**：`a 51-year-old woman, a heart-shaped face with a narrow chin, weathered tan skin, a broad blunt nose, heavy-lidded green eyes, dark blond hair in a single long braid, deep lines on the forehead and around the mouth, greying at the temples, an athletic build, wearing a stone grey wool riding gown under a deep brown wool overgown open at the front, a plain leather belt, dark wool hose, worn leather turnshoes, a plain bronze arm ring, bare-headed`

```
[S], a 51-year-old woman, a heart-shaped face with a narrow chin, weathered tan skin, a broad blunt nose, heavy-lidded green eyes, dark blond hair in a single long braid, deep lines on the forehead and around the mouth, greying at the temples, an athletic build, wearing a stone grey wool riding gown under a deep brown wool overgown open at the front, a plain leather belt, dark wool hose, worn leather turnshoes, a plain bronze arm ring, bare-headed, one standing figure with empty hands, [C-FULL]
```

#### `K-281` Silas Stonehelm

**角色 id**：`char_silas_stonehelm`

**外貌**：`a 52-year-old man, a broad round face with full cheeks, weathered tan skin, a straight narrow nose, heavy-lidded green eyes, curly mouse brown hair streaked with grey, smooth bare cheeks and chin, deep lines on the forehead and around the mouth, greying at the temples, a tall thin build with long limbs, wearing a stone grey wool cote with a deep brown trimmed hem under a sleeveless deep brown wool surcote, a plain leather belt, dark wool hose, worn leather turnshoes, tablet-woven trim at the neck, bare-headed`

```
[S], a 52-year-old man, a broad round face with full cheeks, weathered tan skin, a straight narrow nose, heavy-lidded green eyes, curly mouse brown hair streaked with grey, smooth bare cheeks and chin, deep lines on the forehead and around the mouth, greying at the temples, a tall thin build with long limbs, wearing a stone grey wool cote with a deep brown trimmed hem under a sleeveless deep brown wool surcote, a plain leather belt, dark wool hose, worn leather turnshoes, tablet-woven trim at the neck, bare-headed, one standing figure with empty hands, [C-FULL]
```

#### `K-282` Tamsin Stonehelm

**角色 id**：`char_tamsin_stonehelm`

**外貌**：`a 53-year-old woman, a broad round face with full cheeks, weathered tan skin, a slightly crooked nose, pale blue eyes, loose wavy mouse brown hair streaked with grey to the shoulders, deep lines on the forehead and around the mouth, greying at the temples, a short stocky build, wearing a stone grey wool gown with long tight sleeves under a short deep brown wool shoulder cape with a hood, a narrow belt with a pouch, dark wool hose, worn leather turnshoes, stitched leather cuffs, wearing a narrow deep brown fillet`

```
[S], a 53-year-old woman, a broad round face with full cheeks, weathered tan skin, a slightly crooked nose, pale blue eyes, loose wavy mouse brown hair streaked with grey to the shoulders, deep lines on the forehead and around the mouth, greying at the temples, a short stocky build, wearing a stone grey wool gown with long tight sleeves under a short deep brown wool shoulder cape with a hood, a narrow belt with a pouch, dark wool hose, worn leather turnshoes, stitched leather cuffs, wearing a narrow deep brown fillet, one standing figure with empty hands, [C-FULL]
```

#### `K-283` Adela Wolfmere

**角色 id**：`char_adela_wolfmere`

**外貌**：`a 24-year-old woman, a broad round face with full cheeks, warm brown skin, a long aquiline nose, wide hazel eyes, loose wavy black hair to the shoulders, a youthful unlined complexion, a broad sturdy build, wearing a dark forest green wool gown with long tight sleeves under a sideless russet brown surcote, a woven russet brown girdle, dark wool hose, ankle boots, stitched leather cuffs, bare-headed`

```
[S], a 24-year-old woman, a broad round face with full cheeks, warm brown skin, a long aquiline nose, wide hazel eyes, loose wavy black hair to the shoulders, a youthful unlined complexion, a broad sturdy build, wearing a dark forest green wool gown with long tight sleeves under a sideless russet brown surcote, a woven russet brown girdle, dark wool hose, ankle boots, stitched leather cuffs, bare-headed, one standing figure with empty hands, [C-FULL]
```

#### `K-284` Baldwin Wolfmere

**角色 id**：`char_baldwin_wolfmere`

**外貌**：`a 25-year-old man, a wide face with a heavy brow, warm brown skin, a small rounded nose, narrow dark brown eyes, thick black hair swept back, a short pointed beard, a youthful unlined complexion, an athletic build, wearing a dark forest green wool tunic to the knee under a russet brown leather jerkin, a woven russet brown girdle, dark wool hose, ankle boots, tablet-woven trim at the neck, wearing a dark forest green wool hood thrown back`

```
[S], a 25-year-old man, a wide face with a heavy brow, warm brown skin, a small rounded nose, narrow dark brown eyes, thick black hair swept back, a short pointed beard, a youthful unlined complexion, an athletic build, wearing a dark forest green wool tunic to the knee under a russet brown leather jerkin, a woven russet brown girdle, dark wool hose, ankle boots, tablet-woven trim at the neck, wearing a dark forest green wool hood thrown back, one standing figure with empty hands, [C-FULL]
```

#### `K-285` Celia Wolfmere

**角色 id**：`char_celia_wolfmere`

**外貌**：`a 26-year-old woman, a lean angular face with hollow cheeks, light brown skin, a slightly crooked nose, large dark eyes, chestnut hair braided close around the head, a youthful unlined complexion, a heavyset build, wearing a dark forest green wool riding gown under a russet brown wool overgown open at the front, a woven russet brown girdle, dark wool hose, worn leather turnshoes, tablet-woven trim at the neck, wearing a linen hair net`

```
[S], a 26-year-old woman, a lean angular face with hollow cheeks, light brown skin, a slightly crooked nose, large dark eyes, chestnut hair braided close around the head, a youthful unlined complexion, a heavyset build, wearing a dark forest green wool riding gown under a russet brown wool overgown open at the front, a woven russet brown girdle, dark wool hose, worn leather turnshoes, tablet-woven trim at the neck, wearing a linen hair net, one standing figure with empty hands, [C-FULL]
```

#### `K-286` Dorian Wolfmere

**角色 id**：`char_dorian_wolfmere`

**外貌**：`a 27-year-old man, a broad round face with full cheeks, warm brown skin, a hooked nose, alert amber-brown eyes, close-cropped dark brown hair, a close-trimmed beard, a youthful unlined complexion, a short stocky build, wearing a dark forest green wool cote with fitted sleeves under a short russet brown wool shoulder cape with a hood, a plain leather belt, dark wool hose, calf-high leather riding boots, a bone toggle at the throat, wearing a soft russet brown wool cap`

```
[S], a 27-year-old man, a broad round face with full cheeks, warm brown skin, a hooked nose, alert amber-brown eyes, close-cropped dark brown hair, a close-trimmed beard, a youthful unlined complexion, a short stocky build, wearing a dark forest green wool cote with fitted sleeves under a short russet brown wool shoulder cape with a hood, a plain leather belt, dark wool hose, calf-high leather riding boots, a bone toggle at the throat, wearing a soft russet brown wool cap, one standing figure with empty hands, [C-FULL]
```

#### `K-287` Elin Wolfmere

**角色 id**：`char_elin_wolfmere`

**外貌**：`a 28-year-old woman, a lean angular face with hollow cheeks, very dark deep brown skin of African descent, a straight narrow nose, large dark eyes, loose wavy dark brown hair to the shoulders, a youthful unlined complexion, a broad sturdy build, wearing a dark forest green wool kirtle with fitted sleeves under a short russet brown wool shoulder cape with a hood, a narrow belt with a pouch, dark wool hose, calf-high leather riding boots, tablet-woven trim at the neck, wearing a linen hair net`

```
[S], a 28-year-old woman, a lean angular face with hollow cheeks, very dark deep brown skin of African descent, a straight narrow nose, large dark eyes, loose wavy dark brown hair to the shoulders, a youthful unlined complexion, a broad sturdy build, wearing a dark forest green wool kirtle with fitted sleeves under a short russet brown wool shoulder cape with a hood, a narrow belt with a pouch, dark wool hose, calf-high leather riding boots, tablet-woven trim at the neck, wearing a linen hair net, one standing figure with empty hands, [C-FULL]
```

#### `K-288` Florian Wolfmere

**角色 id**：`char_florian_wolfmere`

**外貌**：`a 29-year-old man, a soft rounded face with a small chin, very dark deep brown skin of African descent, a long aquiline nose, wide hazel eyes, shoulder-length black hair tied back, a full short beard, a youthful unlined complexion, an athletic build, wearing a dark forest green wool cote with fitted sleeves under a sleeveless russet brown wool surcote, a plain leather belt, dark wool hose, worn leather turnshoes, a bone toggle at the throat, wearing a soft russet brown wool cap`

```
[S], a 29-year-old man, a soft rounded face with a small chin, very dark deep brown skin of African descent, a long aquiline nose, wide hazel eyes, shoulder-length black hair tied back, a full short beard, a youthful unlined complexion, an athletic build, wearing a dark forest green wool cote with fitted sleeves under a sleeveless russet brown wool surcote, a plain leather belt, dark wool hose, worn leather turnshoes, a bone toggle at the throat, wearing a soft russet brown wool cap, one standing figure with empty hands, [C-FULL]
```

#### `K-289` Gareth Wolfmere

**角色 id**：`char_gareth_wolfmere`

**外貌**：`a 30-year-old man, a lean angular face with hollow cheeks, light brown skin, a broad blunt nose, heavy-lidded green eyes, thick black hair swept back, a short pointed beard, faint lines around the eyes, a short stocky build, wearing a dark forest green wool cote with fitted sleeves under a russet brown leather jerkin, a plain leather belt, dark wool hose, ankle boots, a plain bronze arm ring, wearing a soft russet brown wool cap`

```
[S], a 30-year-old man, a lean angular face with hollow cheeks, light brown skin, a broad blunt nose, heavy-lidded green eyes, thick black hair swept back, a short pointed beard, faint lines around the eyes, a short stocky build, wearing a dark forest green wool cote with fitted sleeves under a russet brown leather jerkin, a plain leather belt, dark wool hose, ankle boots, a plain bronze arm ring, wearing a soft russet brown wool cap, one standing figure with empty hands, [C-FULL]
```

#### `K-290` Helena Wolfmere

**角色 id**：`char_helena_wolfmere`

**外貌**：`a 31-year-old woman, a heart-shaped face with a narrow chin, very dark deep brown skin of African descent, a straight narrow nose, narrow dark brown eyes, loose wavy black hair to the shoulders, faint lines around the eyes, an athletic build, wearing a dark forest green wool kirtle with fitted sleeves under a short russet brown wool shoulder cape with a hood, a broad leather belt with a brass buckle, dark wool hose, knee-high riding boots, a plain bronze arm ring, wearing a narrow russet brown fillet`

```
[S], a 31-year-old woman, a heart-shaped face with a narrow chin, very dark deep brown skin of African descent, a straight narrow nose, narrow dark brown eyes, loose wavy black hair to the shoulders, faint lines around the eyes, an athletic build, wearing a dark forest green wool kirtle with fitted sleeves under a short russet brown wool shoulder cape with a hood, a broad leather belt with a brass buckle, dark wool hose, knee-high riding boots, a plain bronze arm ring, wearing a narrow russet brown fillet, one standing figure with empty hands, [C-FULL]
```

#### `K-291` Ivor Wolfmere

**角色 id**：`char_ivor_wolfmere`

**外貌**：`a 32-year-old man, a soft rounded face with a small chin, warm brown skin, a small rounded nose, pale blue eyes, black hair to the jaw, a full short beard, faint lines around the eyes, an athletic build, wearing a dark forest green wool cote with a russet brown trimmed hem under a russet brown wool tabard split at the sides, a broad leather belt with a brass buckle, dark wool hose, worn leather turnshoes, a bone toggle at the throat, wearing a dark forest green wool hood thrown back`

```
[S], a 32-year-old man, a soft rounded face with a small chin, warm brown skin, a small rounded nose, pale blue eyes, black hair to the jaw, a full short beard, faint lines around the eyes, an athletic build, wearing a dark forest green wool cote with a russet brown trimmed hem under a russet brown wool tabard split at the sides, a broad leather belt with a brass buckle, dark wool hose, worn leather turnshoes, a bone toggle at the throat, wearing a dark forest green wool hood thrown back, one standing figure with empty hands, [C-FULL]
```

#### `K-292` Joanna Wolfmere

**角色 id**：`char_joanna_wolfmere`

**外貌**：`a 33-year-old woman, an oval face with high cheekbones, light brown skin, a small rounded nose, wide hazel eyes, chestnut hair braided close around the head, faint lines around the eyes, a slight build with narrow shoulders, wearing a dark forest green wool gown with long tight sleeves under a short russet brown wool shoulder cape with a hood, a narrow belt with a pouch, dark wool hose, worn leather turnshoes, tablet-woven trim at the neck, bare-headed`

```
[S], a 33-year-old woman, an oval face with high cheekbones, light brown skin, a small rounded nose, wide hazel eyes, chestnut hair braided close around the head, faint lines around the eyes, a slight build with narrow shoulders, wearing a dark forest green wool gown with long tight sleeves under a short russet brown wool shoulder cape with a hood, a narrow belt with a pouch, dark wool hose, worn leather turnshoes, tablet-woven trim at the neck, bare-headed, one standing figure with empty hands, [C-FULL]
```

#### `K-293` Kieran Wolfmere

**角色 id**：`char_kieran_wolfmere`

**外貌**：`a 34-year-old man, a broad round face with full cheeks, warm brown skin, a broad straight nose, large dark eyes, curly dark brown hair, a short pointed beard, faint lines around the eyes, a slight build with narrow shoulders, wearing a quilted dark forest green gambeson under a short russet brown wool shoulder cape with a hood, a woven russet brown girdle, dark wool hose, ankle boots, stitched leather cuffs, wearing a dark forest green wool hood thrown back`

```
[S], a 34-year-old man, a broad round face with full cheeks, warm brown skin, a broad straight nose, large dark eyes, curly dark brown hair, a short pointed beard, faint lines around the eyes, a slight build with narrow shoulders, wearing a quilted dark forest green gambeson under a short russet brown wool shoulder cape with a hood, a woven russet brown girdle, dark wool hose, ankle boots, stitched leather cuffs, wearing a dark forest green wool hood thrown back, one standing figure with empty hands, [C-FULL]
```

#### `K-294` Lucia Wolfmere

**角色 id**：`char_lucia_wolfmere`

**外貌**：`a 35-year-old woman, an oval face with high cheekbones, very dark deep brown skin of African descent, a hooked nose, wide hazel eyes, black hair in a single long braid, faint lines around the eyes, a lean wiry build, wearing a dark forest green wool kirtle with fitted sleeves under a sideless russet brown surcote, a broad leather belt with a brass buckle, dark wool hose, worn leather turnshoes, tablet-woven trim at the neck, bare-headed`

```
[S], a 35-year-old woman, an oval face with high cheekbones, very dark deep brown skin of African descent, a hooked nose, wide hazel eyes, black hair in a single long braid, faint lines around the eyes, a lean wiry build, wearing a dark forest green wool kirtle with fitted sleeves under a sideless russet brown surcote, a broad leather belt with a brass buckle, dark wool hose, worn leather turnshoes, tablet-woven trim at the neck, bare-headed, one standing figure with empty hands, [C-FULL]
```

#### `K-295` Merek Wolfmere

**角色 id**：`char_merek_wolfmere`

**外貌**：`a 36-year-old man, a square face with a strong jaw, warm brown skin, a broad blunt nose, narrow dark brown eyes, chestnut hair to the jaw, smooth bare cheeks and chin, faint lines around the eyes, a slight build with narrow shoulders, wearing a dark forest green wool cote with a russet brown trimmed hem under a short russet brown wool shoulder cape with a hood, a broad leather belt with a brass buckle, dark wool hose, worn leather turnshoes, stitched leather cuffs, bare-headed`

```
[S], a 36-year-old man, a square face with a strong jaw, warm brown skin, a broad blunt nose, narrow dark brown eyes, chestnut hair to the jaw, smooth bare cheeks and chin, faint lines around the eyes, a slight build with narrow shoulders, wearing a dark forest green wool cote with a russet brown trimmed hem under a short russet brown wool shoulder cape with a hood, a broad leather belt with a brass buckle, dark wool hose, worn leather turnshoes, stitched leather cuffs, bare-headed, one standing figure with empty hands, [C-FULL]
```

#### `K-296` Nerida Wolfmere

**角色 id**：`char_nerida_wolfmere`

**外貌**：`a 37-year-old woman, a broad round face with full cheeks, very dark deep brown skin of African descent, a straight narrow nose, deep-set grey eyes, chestnut hair braided close around the head, faint lines around the eyes, an athletic build, wearing a dark forest green wool riding gown under a russet brown wool overgown open at the front, a broad leather belt with a brass buckle, dark wool hose, worn leather turnshoes, tablet-woven trim at the neck, wearing a linen hair net`

```
[S], a 37-year-old woman, a broad round face with full cheeks, very dark deep brown skin of African descent, a straight narrow nose, deep-set grey eyes, chestnut hair braided close around the head, faint lines around the eyes, an athletic build, wearing a dark forest green wool riding gown under a russet brown wool overgown open at the front, a broad leather belt with a brass buckle, dark wool hose, worn leather turnshoes, tablet-woven trim at the neck, wearing a linen hair net, one standing figure with empty hands, [C-FULL]
```

#### `K-297` Owen Wolfmere

**角色 id**：`char_owen_wolfmere`

**外貌**：`a 38-year-old man, a wide face with a heavy brow, warm brown skin, a long aquiline nose, wide hazel eyes, close-cropped black hair, a close-trimmed beard, faint lines around the eyes, a lean wiry build, wearing a dark forest green wool cote with a russet brown trimmed hem under a russet brown leather jerkin, a plain leather belt, dark wool hose, ankle boots, tablet-woven trim at the neck, bare-headed`

```
[S], a 38-year-old man, a wide face with a heavy brow, warm brown skin, a long aquiline nose, wide hazel eyes, close-cropped black hair, a close-trimmed beard, faint lines around the eyes, a lean wiry build, wearing a dark forest green wool cote with a russet brown trimmed hem under a russet brown leather jerkin, a plain leather belt, dark wool hose, ankle boots, tablet-woven trim at the neck, bare-headed, one standing figure with empty hands, [C-FULL]
```

#### `K-298` Philippa Wolfmere

**角色 id**：`char_philippa_wolfmere`

**外貌**：`a 39-year-old woman, a square face with a strong jaw, very dark deep brown skin of African descent, a long aquiline nose, pale blue eyes, loose wavy chestnut hair to the shoulders, faint lines around the eyes, a heavyset build, wearing a dark forest green wool riding gown under a russet brown wool overgown open at the front, a woven russet brown girdle, dark wool hose, calf-high leather riding boots, tablet-woven trim at the neck, bare-headed`

```
[S], a 39-year-old woman, a square face with a strong jaw, very dark deep brown skin of African descent, a long aquiline nose, pale blue eyes, loose wavy chestnut hair to the shoulders, faint lines around the eyes, a heavyset build, wearing a dark forest green wool riding gown under a russet brown wool overgown open at the front, a woven russet brown girdle, dark wool hose, calf-high leather riding boots, tablet-woven trim at the neck, bare-headed, one standing figure with empty hands, [C-FULL]
```

#### `K-299` Quentin Wolfmere

**角色 id**：`char_quentin_wolfmere`

**外貌**：`a 40-year-old man, an oval face with high cheekbones, light brown skin, a short upturned nose, alert amber-brown eyes, black hair cut short, a moustache and stubble, visible fine forehead wrinkles and lines around the eyes, a tall thin build with long limbs, wearing a quilted dark forest green gambeson under a russet brown wool tabard split at the sides, a plain leather belt, dark wool hose, calf-high leather riding boots, stitched leather cuffs, bare-headed`

```
[S], a 40-year-old man, an oval face with high cheekbones, light brown skin, a short upturned nose, alert amber-brown eyes, black hair cut short, a moustache and stubble, visible fine forehead wrinkles and lines around the eyes, a tall thin build with long limbs, wearing a quilted dark forest green gambeson under a russet brown wool tabard split at the sides, a plain leather belt, dark wool hose, calf-high leather riding boots, stitched leather cuffs, bare-headed, one standing figure with empty hands, [C-FULL]
```

#### `K-300` Rosamund Wolfmere

**角色 id**：`char_rosamund_wolfmere`

**外貌**：`a 41-year-old woman, a wide face with a heavy brow, light brown skin, a short upturned nose, pale blue eyes, chestnut hair coiled at the nape, visible fine forehead wrinkles and lines around the eyes, a lean wiry build, wearing a dark forest green wool kirtle with fitted sleeves under a short russet brown wool shoulder cape with a hood, a woven russet brown girdle, dark wool hose, knee-high riding boots, stitched leather cuffs, bare-headed`

```
[S], a 41-year-old woman, a wide face with a heavy brow, light brown skin, a short upturned nose, pale blue eyes, chestnut hair coiled at the nape, visible fine forehead wrinkles and lines around the eyes, a lean wiry build, wearing a dark forest green wool kirtle with fitted sleeves under a short russet brown wool shoulder cape with a hood, a woven russet brown girdle, dark wool hose, knee-high riding boots, stitched leather cuffs, bare-headed, one standing figure with empty hands, [C-FULL]
```

#### `K-301` Silas Wolfmere

**角色 id**：`char_silas_wolfmere`

**外貌**：`a 42-year-old man, an oval face with high cheekbones, warm brown skin, a long aquiline nose, deep-set grey eyes, thick chestnut hair swept back, a close-trimmed beard, visible fine forehead wrinkles and lines around the eyes, a heavyset build, wearing a dark forest green wool cote with a russet brown trimmed hem under a russet brown wool tabard split at the sides, a woven russet brown girdle, dark wool hose, calf-high leather riding boots, stitched leather cuffs, bare-headed`

```
[S], a 42-year-old man, an oval face with high cheekbones, warm brown skin, a long aquiline nose, deep-set grey eyes, thick chestnut hair swept back, a close-trimmed beard, visible fine forehead wrinkles and lines around the eyes, a heavyset build, wearing a dark forest green wool cote with a russet brown trimmed hem under a russet brown wool tabard split at the sides, a woven russet brown girdle, dark wool hose, calf-high leather riding boots, stitched leather cuffs, bare-headed, one standing figure with empty hands, [C-FULL]
```

#### `K-302` Tamsin Wolfmere

**角色 id**：`char_tamsin_wolfmere`

**外貌**：`a 43-year-old woman, an oval face with high cheekbones, light brown skin, a straight narrow nose, wide hazel eyes, loose wavy black hair to the shoulders, visible fine forehead wrinkles and lines around the eyes, a heavyset build, wearing a dark forest green wool gown with long tight sleeves, a narrow belt with a pouch, dark wool hose, ankle boots, tablet-woven trim at the neck, wearing a plain white linen veil`

```
[S], a 43-year-old woman, an oval face with high cheekbones, light brown skin, a straight narrow nose, wide hazel eyes, loose wavy black hair to the shoulders, visible fine forehead wrinkles and lines around the eyes, a heavyset build, wearing a dark forest green wool gown with long tight sleeves, a narrow belt with a pouch, dark wool hose, ankle boots, tablet-woven trim at the neck, wearing a plain white linen veil, one standing figure with empty hands, [C-FULL]
```

## 3. 表情与姿态差分 `E-` / `P-`

> **表情差分不要重新生成整张图**：拿已定稿的立绘去改（`generate.py --images <定稿图>`），指令写 `change only the facial expression to: [E-xx 片段], keep the clothing, hair, hands, lighting and background exactly unchanged`，seed 锁定。
>
> 用彩铅核直接出图时，片段由 `--expression` 和 `--pose` 接到人物的外貌后面。游戏里说话的姿势不用本章，见出图流程的 "People"。

### 3.1 表情片段 `E-`

| ID | 情绪 | 片段 |
|---|---|---|
| `E-01` | 中性 · Neutral | `a calm neutral expression, relaxed mouth, level gaze, eyebrows at rest` |
| `E-02` | 满意 · Content | `a small closed-mouth smile, eyes slightly crinkled at the corners, eyebrows relaxed and slightly raised` |
| `E-03` | 大喜 · Joyful | `a broad open-mouthed laugh, head tilted back slightly, deep smile lines, eyes nearly closed with mirth` |
| `E-04` | 震怒 · Wrathful | `teeth bared, brows slammed down and drawn together, nostrils flared, cords standing out on the neck, face flushed dark` |
| `E-05` | 冷怒 · Cold Anger | `jaw muscles visibly clenched, lips pressed into a bloodless line, eyes narrowed and utterly still, no other movement` |
| `E-06` | 悲痛 · Grief | `eyes reddened and wet, inner eyebrows pulled sharply up and together, mouth turned down and trembling at the corners` |
| `E-07` | 恐惧 · Fear | `eyes wide with white showing above the iris, eyebrows raised and drawn together, mouth slightly open, face drained of colour` |
| `E-08` | 多疑 · Suspicion | `one eyebrow raised and the other lowered, eyes narrowed and tracking sideways, mouth pulled slightly to one side` |
| `E-09` | 轻蔑 · Contempt | `one corner of the mouth pulled up and back in a unilateral sneer, eyelids lowered, chin lifted, looking down the nose` |
| `E-10` | 阴谋 · Scheming | `a slow closed-mouth smile that does not reach the eyes, eyes half-lidded and fixed, head tilted very slightly forward` |
| `E-11` | 疲惫 · Exhaustion | `heavy drooping eyelids, dark hollows beneath the eyes, slack unfocused gaze, mouth slightly parted, facial muscles gone loose` |
| `E-12` | 痛苦 · Pain | `eyes screwed shut, deep vertical furrow between the brows, lips drawn back from the teeth, sweat on the forehead` |
| `E-13` | 狂热 · Zeal | `eyes wide and fixed on something distant and above, pupils bright, mouth open mid-word, entire face lit from within` |
| `E-14` | 羞愧 · Shame | `eyes cast down and away from the viewer, head lowered, cheeks flushed, mouth pulled tight and small` |
| `E-15` | 惊讶 · Shock | `eyebrows shot high, forehead creased in horizontal lines, eyes fully round, jaw dropped open` |
| `E-16` | 决意 · Resolve | `eyes locked directly forward and unblinking, brows level and low, mouth firm and closed, chin set, whole face still` |

### 3.2 姿态片段 `P-`

| ID | 姿态 | 片段 |
|---|---|---|
| `P-01` | 端坐王座 | `seated upright on a carved wooden throne, both hands on the armrests, feet planted, frontal symmetrical` |
| `P-02` | 站立宣告 | `standing with weight on the back foot, one arm extended forward palm down in a declarative gesture` |
| `P-03` | 俯身指图 | `leaning forward over a table, one hand flat on a spread map and the other pointing at a location on it` |
| `P-04` | 单膝跪地 | `kneeling on one knee, head bowed, one hand over the heart and the other resting on a grounded sword hilt` |
| `P-05` | 背手踱步 | `walking in three-quarter profile, both hands clasped behind the back, head down in thought` |
| `P-06` | 骑马 | `mounted on a caparisoned destrier in three-quarter view, reins in the left hand, right hand raised` |
| `P-07` | 交谈倾听 | `standing in three-quarter view, head tilted toward an unseen speaker off-frame, one hand cupping the elbow of the other arm` |
| `P-08` | 拔剑起势 | `feet apart in a fighting stance, sword half-drawn from the scabbard, body coiled and turned` |
| `P-09` | 依墙沉思 | `leaning one shoulder against a stone wall, arms folded across the chest, ankles crossed` |
| `P-10` | 伏案书写 | `seated hunched at a sloped writing desk, quill in hand touching the parchment, other hand steadying the sheet` |
| `P-11` | 举杯 | `standing and raising a horn cup high with one arm, the other arm flung wide, body open` |
| `P-12` | 被押解 | `standing with the wrists bound in front, shoulders pulled back, head up in defiance or down in defeat` |

---

## 4. 地图图廓件 `M-`

> 地图的形状、地形和边界不由图片画：它们来自地图包和 3D 地形（`tools/map3d/README.md`）。这里只有比例尺，游戏用代码照它的样子画（`scripts/common/draw/scale_bar.gd`）。

#### `M-14` 比例尺 · Scale Bar
```
[S] an antique map scale bar drawn in colored pencil, a long narrow rectangle divided
into alternating filled and open segments in raw umber, with a fine bracketing line above
and small tick divisions, slight hand drawn irregularity, isolated on transparent
background, no numerals, no text [C-ICON]
```

---

## 5. 地形平铺贴图 `T-`

> 彩铅画的地表贴图，后接 `[C-TILE]`。3D 地图的地面不用它们，用航拍地面（`terrain_aerial_prompts.csv`、`ground_v2_prompts.csv`）。同一种地表用在大片区域时出几个变体（只改 seed），否则看得出重复。

| ID | 地形 | Prompt 主体（前接 `[S]`，后接 `[C-TILE]`） |
|---|---|---|
| `T-01` | 温带阔叶林 | `a seamless top-down forest canopy texture of rounded deciduous crowns in layered moss green and yellow ochre, each crown drawn with short curved pencil strokes and a soft umber shadow on its lower right, dense and evenly distributed` |
| `T-02` | 针叶林 | `a seamless top-down coniferous forest texture of small dark spired crowns in deep moss green and slate, sharper angular pencil strokes, tighter spacing, cool toned` |
| `T-03` | 疏林与灌木 | `a seamless top-down scattered woodland texture, isolated small tree crowns and low scrub clumps in muted moss green over bare ochre ground showing between them, roughly forty percent coverage` |
| `T-04` | 耕地条田 | `a seamless top-down medieval open field texture, long narrow strip fields in alternating pale ochre and warm sienna running in a consistent direction, separated by fine umber baulk lines, gentle ridge and furrow hatching` |
| `T-05` | 草地牧场 | `a seamless top-down pasture texture in soft moss green with a fine short vertical stipple, occasional darker tufts and a few thin hedge lines, low contrast and calm` |
| `T-06` | 荒原与石楠 | `a seamless top-down moorland texture, mottled dull olive and dusty purple grey stipple over exposed umber ground, scattered small rock outcrops, sparse and bleak` |
| `T-07` | 丘陵 | `a seamless top-down rolling hill texture, soft rounded landforms shown by directional brown hachure on the slopes with pale ochre on the crests, no hard outlines, gentle relief` |
| `T-08` | 山地 | `a seamless top-down mountain texture, sharp ridgelines and steep faces in dense raw umber hachure with pale grey blue on the shaded flanks and bare cream on the sunlit crests, angular and dramatic` |
| `T-09` | 高山雪线 | `a seamless top-down alpine texture, bare grey blue rock with white snowfields left as unmarked cream paper following the gullies, sparse hard hatching, very high contrast` |
| `T-10` | 沼泽湿地 | `a seamless top-down marshland texture, short horizontal dash marks in dull green grey over pale slate blue standing water, irregular reed clumps, soft blurred edges` |
| `T-11` | 干草原 | `a seamless top-down steppe texture, vast flat expanse of pale straw ochre with a very fine even horizontal stipple, almost no features, a few faint dry watercourse lines` |
| `T-12` | 沙漠 | `a seamless top-down desert texture, warm pale sienna and cream dune forms indicated by long soft parallel curves with delicate shadow hatching on one side of each ridge, no vegetation` |
| `T-13` | 苔原 | `a seamless top-down tundra texture, muted grey green and dusty ochre mottling with irregular pale patches of lichen and small dark thaw ponds, flat and cold toned` |
| `T-14` | 葡萄园 | `a seamless top-down vineyard texture, tight regular rows of small dark green dots on pale sienna terraced ground, strong directional order, warm toned` |
| `T-15` | 橄榄与果园 | `a seamless top-down orchard texture, a regular grid of evenly spaced small rounded grey green crowns each with a tiny umber trunk shadow, over dry ochre ground` |
| `T-16` | 浅海 | `a seamless top-down shallow sea texture, pale verdigris tinted water with fine horizontal hatching and faint stippled sandbanks showing through, very low contrast` |
| `T-17` | 深海 | `a seamless top-down deep ocean texture, uniform pale slate blue with fine even parallel horizontal hatching and nothing else, extremely low visual weight` |
| `T-18` | 河流与湖泊 | `a seamless top-down inland water texture, pale slate blue with a soft darker edge band and a few fine current lines, calm and flat` |
| `T-19` | 冰川与浮冰 | `a seamless top-down ice texture, near white cream paper with fine angular pale blue crevasse lines and sparse grey blue shadow, hard edged and sparse` |
| `T-20` | 焦土废墟 | `a seamless top-down burned land texture, blackened grey umber ground with irregular charcoal patches, a few skeletal dark stumps, ash grey stipple, desaturated and grim` |

---

## 6. 地图元素与图标 `I-`

> 前接 `[S]`，后接 `[C-ICON]`（正交俯视 3/4 角、无背景、无地面、无投影）。
>
> 64 px 的小图标加 `--small`，它追加 `extremely simplified, bold readable silhouette, minimal internal detail`：从大图缩下来，细节会变成噪点。
>
> 势力归属靠代码染色，不为每个势力单独生成图标。
>
> `I-01`~`I-46` 里只有 `I-40` 装进了游戏；`I-47` 起是界面图标（§6.7）。

### 6.1 聚落分级

| ID | 对象 | Prompt 主体 |
|---|---|---|
| `I-01` | 农庄（1 级） | `a single medieval timber-framed longhouse with a thatched roof and a small fenced croft beside it, one thin smoke line, drawn small and modest` |
| `I-02` | 村庄（2 级） | `a cluster of six medieval thatched cottages around a green with a small stone church tower and a well, surrounded by a low hedge` |
| `I-03` | 集镇（3 级） | `a compact medieval market town of twenty timber-framed and stone buildings along two crossing streets, a market cross at the junction, a church with a spire, a wooden palisade` |
| `I-04` | 城市（4 级） | `a walled medieval city with crenellated stone curtain walls, a gatehouse with twin drum towers, dense tiled rooftops, a cathedral rising above them, a river gate` |
| `I-05` | 大都会（5 级） | `a great medieval metropolis with a double ring of walls, many towers and spires, a cathedral and a citadel, a bridge lined with houses crossing a broad river, dense and sprawling` |

### 6.2 防御工事分级

| ID | 对象 | Prompt 主体 |
|---|---|---|
| `I-06` | 土木寨堡 | `a motte-and-bailey castle, an earthen mound topped by a wooden tower with a palisade and a ditched bailey below, raw and primitive` |
| `I-07` | 石造主塔 | `a square Norman stone keep with pilaster buttresses, small round-arched windows and a forebuilding, standing within a low curtain wall` |
| `I-08` | 同心城堡 | `a concentric stone castle with a high inner ward, round corner towers, a twin-towered gatehouse, a wet moat and a drawbridge` |
| `I-09` | 边境要塞 | `a stark frontier fortress of rough grey stone on a rock spur, a single massive tower, sloped talus base, minimal windows, purely military` |
| `I-10` | 城墙塔楼段 | `a short section of crenellated medieval curtain wall with one round mural tower and an arrow loop, drawn as a modular repeatable piece` |
| `I-11` | 瞭望烽火台 | `a slender stone watchtower on a rocky knoll with an iron fire basket on its roof and a small lean-to at its base` |

### 6.3 宗教建筑

| ID | 对象 | Prompt 主体 |
|---|---|---|
| `I-12` | 乡村教堂 | `a small Romanesque parish church of pale stone with a squat square tower, round-arched windows and a lych gate` |
| `I-13` | 大教堂 | `a great Gothic cathedral with twin west towers, flying buttresses, a rose window and a soaring nave roof, the dominant structure of its skyline` |
| `I-14` | 修道院 | `a Cistercian monastery complex, a plain aisleless church, a square cloister with an arcaded walk, a chapter house, barns and a fishpond` |
| `I-15` | 朝圣圣地 | `a pilgrimage shrine church with a reliquary chapel, an ambulatory, a stone cross in the forecourt and worn pilgrim paths converging on it` |
| `I-16` | 军事修会堡 | `a military order commandery, a fortified stone compound combining a round chapel, a hall and a defensive wall, austere and functional` |
| `I-17` | 清真寺 / 异邦圣所 | `a medieval mosque with a low domed prayer hall, a slender square minaret and an arcaded courtyard with a central fountain, pale stone` |

### 6.4 经济与生产

| ID | 对象 | Prompt 主体 |
|---|---|---|
| `I-18` | 集市 | `a medieval market square with striped awning stalls, a stone market cross, trestle tables and scattered barrels and crates` |
| `I-19` | 港口 | `a medieval harbour with a stone quay, a timber crane, two moored cogs with furled sails and stacked cargo barrels` |
| `I-20` | 水磨坊 | `a timber-framed watermill astride a leat with a large undershot wheel, a millpond and a sluice gate` |
| `I-21` | 风磨坊 | `a medieval post mill on a timber trestle with four latticed sails and a tail pole, standing on a low mound` |
| `I-22` | 矿井 | `a medieval mine head, a timbered adit mouth in a hillside with a windlass, spoil heaps and a wooden ore cart on rails` |
| `I-23` | 采石场 | `an open stone quarry with stepped cut faces, a treadwheel crane, stacked dressed blocks and a ramp` |
| `I-24` | 铁匠工坊 | `a village smithy, an open-fronted timber shed with a stone forge chimney, an anvil, a slack tub and a rack of tools` |
| `I-25` | 造船厂 | `a medieval shipyard slipway with a half-built clinker hull on stocks, timber stacks, a sawpit and a tar barrel` |
| `I-26` | 商栈货仓 | `a merchant staple warehouse, a tall stone-and-timber building with a hoist beam and loading door in the gable, bales stacked outside` |
| `I-27` | 盐田 | `coastal medieval salt pans, a grid of shallow evaporation ponds with low earth banks, wooden rakes and small white salt heaps` |

### 6.5 学术与特殊地点

| ID | 对象 | Prompt 主体 |
|---|---|---|
| `I-28` | 大学 | `a medieval university college, a stone quadrangle with an arcaded walk, a hall with a high oriel window and a small library range` |
| `I-29` | 医院 / 麻风院 | `a medieval hospital, a long stone infirmary hall with a chapel at one end, an arcaded porch and a walled herb garden` |
| `I-30` | 罗马遗迹 | `overgrown Roman ruins, a broken aqueduct arcade and a fallen column drum half buried in grass, weathered pale stone, ivy` |
| `I-31` | 古战场 | `an old battlefield site, a low grassed burial mound with a weathered stone marker cross and a few rusted spear points in the turf` |
| `I-32` | 异教圣所 | `a pre-Christian sacred site, a standing stone circle on open moorland with carved spirals, worn and lichen-covered` |
| `I-33` | 温泉浴场 | `a medieval bathhouse over a hot spring, a low stone vaulted building with steam rising from an open pool and a timber changing hut` |

### 6.6 地形特征点

| ID | 对象 | Prompt 主体 |
|---|---|---|
| `I-34` | 石桥 | `a medieval stone bridge of three pointed arches with cutwaters and a small chapel on the central pier` |
| `I-35` | 渡口 | `a river ford, a shallow gravelled crossing with worn approach tracks on both banks and a marker post` |
| `I-36` | 渡船 | `a medieval river ferry, a flat timber punt on a rope guided across the water, with a landing stage` |
| `I-37` | 山口 | `a mountain pass, a narrow track winding between two steep rock shoulders with a small stone refuge hut and a wayside cross` |
| `I-38` | 灯塔 | `a medieval lighthouse, a squat round stone tower on a headland with an open fire platform at the top` |
| `I-39` | 驿站客栈 | `a roadside medieval inn, a timber-framed building with a projecting upper floor, a hanging painted sign bracket with a blank board, a stable and a horse trough` |

### 6.8 地图标记（兴趣点）

> 地图包里的标记类型比 6.5、6.6 多出的几种。
>
> **没有怪物、地牢和冒险小队**：这是中世纪写实战略。`data/world/marker_types.csv` 列出这个世界承认的标记类型，导入器丢掉其余的，所以重新导出地图也带不回来。

| ID | 对象 | Prompt 主体 |
|---|---|---|
| `I-43` | 匪患之地 | `an outlaw camp in the woods, a lean-to of branches against a rock outcrop, a dead campfire, a plundered cart tipped on its side and a rope strung between two trees` |
| `I-44` | 纪念碑与墓地 | `a weathered stone monument, a tall carved cross on a stepped plinth beside a small walled graveyard with leaning headstones and a yew tree` |
| `I-45` | 自然奇观 | `a natural wonder, a waterfall dropping from a rock ledge into a clear pool beside a cave mouth, mist, ferns and wet stone` |
| `I-46` | 集会与庆典 | `a fairground gathering, striped canvas tents and pennants around a tilting field with a wooden grandstand and a small crowd` |

### 6.7 资源图标

> 这一组用于资源栏和贸易界面，画幅仍是 `[C-ICON]`，但**主体是静物而不是建筑**，追加片段：`arranged as a small still-life group on bare paper, no container beyond what is described`

| ID | 资源 | Prompt 主体 |
|---|---|---|
| `I-40` | 谷物 | `a bound sheaf of golden wheat with a few loose ears fallen beside it and a wooden measuring scoop` |
| `I-41` | 葡萄酒 | `an oak wine barrel on its side with an iron-banded rim, a wooden bung and a dark bunch of grapes on the vine leaf beside it` |
| `I-42` | 羊毛 | `a tied fleece of raw cream wool with a pair of iron shears and a wooden drop spindle wound with yarn` |

> **界面维度图标**：顶栏资源和国家卡的各个维度，与上面同一画幅、同一风格核、同一静物片段，一整套读起来是一家的。`assets/imagegen/ui_icon_art.csv` 把编号对应到图标的 key，装进 `assets/2D/icons/resources/<key>.png`。图标在界面里很小，主体要是**一眼可辨的大剪影**，配件不超过两三样。

| ID | 维度 | Prompt 主体 |
|---|---|---|
| `I-47` | 金库 · Treasury | `a small open leather purse spilling a heap of gold coins, three coins stacked beside it, arranged as a small still-life group on bare paper, no container beyond what is described` |
| `I-48` | 人口 · People | `three small painted wooden figures of townsfolk standing side by side, a man in a hood, a woman in a white wimple and a child, arranged as a small still-life group on bare paper, no container beyond what is described` |
| `I-49` | 军队 · Host | `a round wooden shield with an iron boss and two swords crossed behind it, arranged as a small still-life group on bare paper, no container beyond what is described` |
| `I-50` | 军队素质 · Drill | `a bright sword laid across a grey whetstone with a folded rag and a small oil flask, freshly sharpened, arranged as a small still-life group on bare paper, no container beyond what is described` |
| `I-51` | 动荡 · Unrest | `a burning torch and a wooden pitchfork crossed, a few sparks rising, arranged as a small still-life group on bare paper, no container beyond what is described` |
| `I-52` | 正统 · Legitimacy | `a golden crown resting on a red velvet cushion with gold tassels, arranged as a small still-life group on bare paper, no container beyond what is described` |
| `I-53` | 民心 · Contentment | `a round loaf of brown bread on a wooden board beside a wooden mug of ale and a wedge of cheese, arranged as a small still-life group on bare paper, no container beyond what is described` |
| `I-54` | 教会 · Church | `a gilded processional cross on a short staff beside a small bronze hand bell, arranged as a small still-life group on bare paper, no container beyond what is described` |
| `I-55` | 步兵 · Infantry | `a kettle helmet, a spear and a kite shield leaning together, arranged as a small still-life group on bare paper, no container beyond what is described` |
| `I-56` | 弓手 · Archers | `a strung longbow beside a leather quiver of grey-fletched arrows, arranged as a small still-life group on bare paper, no container beyond what is described` |
| `I-57` | 骑兵 · Cavalry | `a warhorse's head in a leather bridle with a steel chamfron, a lance with a pennant beside it, arranged as a small still-life group on bare paper, no container beyond what is described` |
| `I-58` | 炮兵 · Artillery | `a small bronze bombard cannon on a wooden carriage with three stone balls stacked beside it, arranged as a small still-life group on bare paper, no container beyond what is described` |
| `I-59` | 舰队 · Fleet | `a small medieval cog ship with one square sail and a pennant, seen from the side, on a short curl of water, arranged as a small still-life group on bare paper, no container beyond what is described` |
| `I-60` | 城镇 · Towns | `a cluster of three timber-framed town houses with steep red tile roofs behind a low stone wall` |
| `I-61` | 乡村 · Country | `a thatched farmhouse beside a small field of ripe wheat and an apple tree` |

> **庄园信息卡图标与罗盘**：信息卡上各属性的图标（`manor_*`），以及地图上的**木质罗盘**（`I-73`：做旧橡木、船舵、齿轮，一点立体感），由 `install_map_art.py compass` 装进 `assets/2D/ui/compass/compass.png`。

| ID | 维度 | Prompt 主体 |
|---|---|---|
| `I-62` | 领主家族 · Held by | `a tall heraldic banner on a wooden pole with a shield-shaped crest hung from it, arranged beside a small iron house key, arranged as a small still-life group on bare paper, no container beyond what is described` |
| `I-63` | 省份 · Province | `a rolled parchment map tied with a ribbon and sealed with red wax, beside a small carved boundary stone, arranged as a small still-life group on bare paper, no container beyond what is described` |
| `I-64` | 地形 · Terrain | `a clod of dark earth with a tuft of green grass, a small grey stone and a sprig of heather on it, arranged as a small still-life group on bare paper, no container beyond what is described` |
| `I-65` | 面积 · Area | `a surveyor's wooden measuring rod marked in bands beside a coiled iron measuring chain, arranged as a small still-life group on bare paper, no container beyond what is described` |
| `I-66` | 战略物资 · Strategic goods | `a bundle of three iron bars bound with cord, a horseshoe and a coil of hemp rope, arranged as a small still-life group on bare paper, no container beyond what is described` |
| `I-67` | 主业 · Chief good | `a woodland pick, an iron sickle and a small woven basket of produce laid together, arranged as a small still-life group on bare paper, no container beyond what is described` |
| `I-68` | 庄园规模 · Estate | `a small wooden model of a thatched farmhouse with a barn beside it on a board, arranged as a small still-life group on bare paper, no container beyond what is described` |
| `I-69` | 防御 · Defence | `a short section of crenellated stone wall with a heavy wooden gate bound in iron, arranged as a small still-life group on bare paper, no container beyond what is described` |
| `I-70` | 建筑槽位 · Building slots | `a mason's iron square and a wooden plank marked out into three plots with pegs and string, arranged as a small still-life group on bare paper, no container beyond what is described` |
| `I-71` | 价值 · Value | `a small open wooden chest of gold coins with one red gemstone resting on top, arranged as a small still-life group on bare paper, no container beyond what is described` |
| `I-72` | 价格 · Price | `a brass merchant's balance scale with a few gold coins in one pan, arranged as a small still-life group on bare paper, no container beyond what is described` |
| `I-73` | 罗盘 · Compass | `a round wooden compass rose set inside a carved wooden ship's steering wheel with eight turned spokes ending in handles, interlocking brass gear wheels showing behind the rose between the spokes, the rose painted with a sixteen-point star and a north mark, weathered aged oak with worn varnish, scratches and darkened edges, brass rim and pins, seen face-on from straight above with a little raised relief and a soft shadow under the rim, the whole wheel isolated on bare paper` |

> **顶栏、菜单、城镇特征与货物类别图标**：同一画幅、同一风格核、同一静物片段，由 `install_map_art.py ui` 安装。`I-100` 起的界面图标不在本库，在 `assets/imagegen/icons_round3_prompts.csv`。

| ID | 维度 | Prompt 主体 |
|---|---|---|
| `I-74` | 暂停 · Pause | `a brass-framed hourglass lying on its side with all the sand settled and still, arranged as a small still-life group on bare paper, no container beyond what is described` |
| `I-75` | 播放 · Play | `a brass-framed hourglass standing upright with a thin stream of sand running from the upper bulb, arranged as a small still-life group on bare paper, no container beyond what is described` |
| `I-76` | 快进 · Faster | `a small bronze figurine of a trotting horse on a round wooden base, arranged as a small still-life group on bare paper, no container beyond what is described` |
| `I-77` | 极速 · Fastest | `a small bronze figurine of a galloping horse with its mane and tail flying on a round wooden base, arranged as a small still-life group on bare paper, no container beyond what is described` |
| `I-78` | 菜单 · Menu | `a rolled parchment scroll tied with a red ribbon and sealed with red wax beside a white goose-quill pen, arranged as a small still-life group on bare paper, no container beyond what is described` |
| `I-79` | 堡垒 · Citadel | `a small squat square stone keep with crenellated battlements and a tiny pennant on its roof, arranged as a small still-life group on bare paper, no container beyond what is described` |
| `I-80` | 教堂 · Temple | `a small stone chapel with a square bell tower and a pointed slate spire, arranged as a small still-life group on bare paper, no container beyond what is described` |
| `I-81` | 集市 · Market | `a wooden market stall with a striped canvas awning and baskets of apples and cabbages on its counter, arranged as a small still-life group on bare paper, no container beyond what is described` |
| `I-82` | 棚户 · Shanty town | `a huddle of three crooked wooden shacks with patched thatch roofs leaning on each other, arranged as a small still-life group on bare paper, no container beyond what is described` |
| `I-83` | 港口 · Port | `a short wooden quay on posts with a moored rowing boat and an iron anchor lying on the planks, arranged as a small still-life group on bare paper, no container beyond what is described` |
| `I-84` | 食物 · Food | `a round loaf of brown bread, a wedge of yellow cheese and a bunch of carrots with their tops, arranged as a small still-life group on bare paper, no container beyond what is described` |
| `I-85` | 矿石 · Ore | `a small heap of rough rust-red iron ore lumps with a miner's iron pick leaning on it, arranged as a small still-life group on bare paper, no container beyond what is described` |
| `I-86` | 矿物 · Mineral | `a cut block of pale limestone and a split slab of grey slate with a mason's chisel, arranged as a small still-life group on bare paper, no container beyond what is described` |
| `I-87` | 建材 · Building | `a stack of three sawn oak beams resting on two dressed stone blocks, arranged as a small still-life group on bare paper, no container beyond what is described` |
| `I-88` | 奢侈品 · Luxury | `a small open jewel casket with a pearl necklace spilling out and a gold ring beside it, arranged as a small still-life group on bare paper, no container beyond what is described` |
| `I-89` | 军需 · Arms | `a bundle of three spears tied with cord beside a steel kettle helmet, arranged as a small still-life group on bare paper, no container beyond what is described` |
| `I-90` | 船具 · Naval | `a coil of tarred rope, a wooden ship's pulley block and a small furled canvas sail, arranged as a small still-life group on bare paper, no container beyond what is described` |
| `I-91` | 衣料 · Cloth | `a folded bolt of blue woollen cloth with a wooden spool of thread and iron shears, arranged as a small still-life group on bare paper, no container beyond what is described` |
| `I-92` | 燃料 · Fuel | `a small heap of black coal beside a tied bundle of split firewood, arranged as a small still-life group on bare paper, no container beyond what is described` |
| `I-93` | 钱币 · Coin | `two neat stacks of silver and gold coins beside a small iron coin die, arranged as a small still-life group on bare paper, no container beyond what is described` |
| `I-94` | 补给 · Supply | `a leather pack saddle with two tied grain sacks and a horseshoe, arranged as a small still-life group on bare paper, no container beyond what is described` |
| `I-95` | 防腐 · Preserving | `a glazed clay crock heaped with white salt beside a small salted ham and a little oak barrel, arranged as a small still-life group on bare paper, no container beyond what is described` |
| `I-96` | 圣物 · Ritual | `a tall beeswax candle in a brass holder beside a small bronze incense censer and a wooden rosary, arranged as a small still-life group on bare paper, no container beyond what is described` |
| `I-97` | 储存 · Storage | `two stacked oak barrels with iron hoops beside a lidded wicker basket, arranged as a small still-life group on bare paper, no container beyond what is described` |
| `I-98` | 渔获 · Fishing | `two silver fish on a wooden board beside a coiled fishing net with cork floats, arranged as a small still-life group on bare paper, no container beyond what is described` |
| `I-99` | 学识 · Learning | `a thick leather-bound book lying open beside an inkwell and a goose-quill pen, arranged as a small still-life group on bare paper, no container beyond what is described` |

> **补充资源图标**（同样格式，按需生成）：`铁 — a stack of rough iron blooms and a pair of tongs`；`盐 — a heaped cone of white salt on a coarse cloth with a wooden scoop`；`银 — a small pile of hammered silver pennies and an ingot`；`木材 — a stacked cord of split oak logs with a felling axe`；`战马 — a coiled leather bridle, a curb bit and a horseshoe`；`香料 — three small open sacks of saffron, pepper and cinnamon bark with a brass scale pan`；`毛皮 — a rolled bundle of marten and fox pelts tied with cord`；`蜂蜜与蜡 — a woven straw skep, a honeycomb section and a beeswax candle`。

### 6.9 庄园图例 `D-`

> 单色深褐的手绘故事书地图风：风格核 `STYLE_CORE_map_sepia.txt`（自带同名负面词），画幅 `[C-MAPMARK]`（平侧立面、纯白底），不是 `[C-ICON]` 的俯视 3/4 角。
>
> **纯白底是硬要求**：`post.py` 把白纸变成透明（`sepia_alpha_template.json`），底一带羊皮纸色或画框，去底就会连着底一起留下。
>
> 图例本身没有装进游戏，它们是 §6.11 庄园彩绘 `B-01`~`B-36` 的底稿，一一对应。每种主业（`data/economy/manor_focus.csv`）小、中、大三张，一张里画齐主宅和该产业的作业场。

| ID | 对象 | Prompt 主体 |
|---|---|---|
| `D-43` | 庄园·粮田·小 | `a small grain holding: a thatched cottage beside one narrow strip field of furrows, drawn as one map symbol in flat side elevation, everything joined into one compact group with nothing scattered, the ground of the holding lying flat in the foreground` |
| `D-44` | 庄园·粮田·中 | `a grain manor: a stone farmhouse with a barn, a windmill on a low mound, three strip fields of furrows in front, drawn as one map symbol in flat side elevation, everything joined into one compact group with nothing scattered, the ground of the holding lying flat in the foreground` |
| `D-45` | 庄园·粮田·大 | `a great grain estate: a manor hall with a tithe barn, two windmills, a hamlet of thatched cottages, wide strip fields of furrows bounded by hedges, drawn as one map symbol in flat side elevation, everything joined into one compact group with nothing scattered, the ground of the holding lying flat in the foreground` |
| `D-46` | 庄园·牧牛·小 | `a small cattle holding: a thatched cottage with a wattle-fenced paddock holding two cows, drawn as one map symbol in flat side elevation, everything joined into one compact group with nothing scattered, the ground of the holding lying flat in the foreground` |
| `D-47` | 庄园·牧牛·中 | `a cattle manor: a stone farmhouse with a long byre, a fenced pasture with a small herd of cattle and a water trough, drawn as one map symbol in flat side elevation, everything joined into one compact group with nothing scattered, the ground of the holding lying flat in the foreground` |
| `D-48` | 庄园·牧牛·大 | `a great cattle estate: a manor hall with two long byres, wide fenced pastures with herds of cattle, a hamlet of cottages and a haystack yard, drawn as one map symbol in flat side elevation, everything joined into one compact group with nothing scattered, the ground of the holding lying flat in the foreground` |
| `D-49` | 庄园·牧羊·小 | `a small sheep holding: a stone cottage with a dry-stone sheepfold holding a few sheep, drawn as one map symbol in flat side elevation, everything joined into one compact group with nothing scattered, the ground of the holding lying flat in the foreground` |
| `D-50` | 庄园·牧羊·中 | `a sheep manor: a farmhouse with a shearing shed, a large stone-walled fold, a flock of sheep grazing on a low slope, drawn as one map symbol in flat side elevation, everything joined into one compact group with nothing scattered, the ground of the holding lying flat in the foreground` |
| `D-51` | 庄园·牧羊·大 | `a great sheep estate: a manor hall with a wool barn and shearing sheds, many stone-walled folds, flocks across the slopes, a hamlet of cottages, drawn as one map symbol in flat side elevation, everything joined into one compact group with nothing scattered, the ground of the holding lying flat in the foreground` |
| `D-52` | 庄园·林场·小 | `a small timber holding: a woodcutter's cottage with a stack of cut logs and a few felled trunks, drawn as one map symbol in flat side elevation, everything joined into one compact group with nothing scattered, the ground of the holding lying flat in the foreground` |
| `D-53` | 庄园·林场·中 | `a timber manor: a farmhouse with a saw-pit shed, stacked timber, a coppice of broadleaf trees behind, drawn as one map symbol in flat side elevation, everything joined into one compact group with nothing scattered, the ground of the holding lying flat in the foreground` |
| `D-54` | 庄园·林场·大 | `a great timber estate: a manor hall with long timber sheds and a saw-pit, great stacks of logs, a woodland behind, a hamlet of cottages, drawn as one map symbol in flat side elevation, everything joined into one compact group with nothing scattered, the ground of the holding lying flat in the foreground` |
| `D-55` | 庄园·蜂场·小 | `a small bee holding: a thatched cottage with three straw bee skeps on a bench, drawn as one map symbol in flat side elevation, everything joined into one compact group with nothing scattered, the ground of the holding lying flat in the foreground` |
| `D-56` | 庄园·蜂场·中 | `a honey manor: a farmhouse with a row of straw bee skeps under a lean-to, a small orchard of round trees, drawn as one map symbol in flat side elevation, everything joined into one compact group with nothing scattered, the ground of the holding lying flat in the foreground` |
| `D-57` | 庄园·蜂场·大 | `a great honey estate: a manor hall with long benches of bee skeps under sheds, a large orchard of round trees, a hamlet of cottages, drawn as one map symbol in flat side elevation, everything joined into one compact group with nothing scattered, the ground of the holding lying flat in the foreground` |
| `D-58` | 庄园·葡萄园·小 | `a small wine holding: a stone cottage beside two rows of staked vines on a slope, drawn as one map symbol in flat side elevation, everything joined into one compact group with nothing scattered, the ground of the holding lying flat in the foreground` |
| `D-59` | 庄园·葡萄园·中 | `a wine manor: a stone farmhouse with a wine-press shed and barrels, terraces of staked vines on the slope, drawn as one map symbol in flat side elevation, everything joined into one compact group with nothing scattered, the ground of the holding lying flat in the foreground` |
| `D-60` | 庄园·葡萄园·大 | `a great wine estate: a manor hall with a large press house and rows of barrels, wide terraced vineyards of staked vines, a hamlet of cottages, drawn as one map symbol in flat side elevation, everything joined into one compact group with nothing scattered, the ground of the holding lying flat in the foreground` |
| `D-61` | 庄园·椰枣·小 | `a small date holding: a flat-roofed mud-brick cottage with three date palms, drawn as one map symbol in flat side elevation, everything joined into one compact group with nothing scattered, the ground of the holding lying flat in the foreground` |
| `D-62` | 庄园·椰枣·中 | `a date manor: a flat-roofed mud-brick house with a walled courtyard, a grove of date palms along an irrigation channel, drawn as one map symbol in flat side elevation, everything joined into one compact group with nothing scattered, the ground of the holding lying flat in the foreground` |
| `D-63` | 庄园·椰枣·大 | `a great date estate: a large flat-roofed mud-brick house with towers, a wide grove of date palms along irrigation channels, a cluster of mud-brick cottages, drawn as one map symbol in flat side elevation, everything joined into one compact group with nothing scattered, the ground of the holding lying flat in the foreground` |
| `D-64` | 庄园·皮毛·小 | `a small trapping holding: a log cabin with a frame of stretched pelts drying beside it, drawn as one map symbol in flat side elevation, everything joined into one compact group with nothing scattered, the ground of the holding lying flat in the foreground` |
| `D-65` | 庄园·皮毛·中 | `a fur manor: a timber lodge with drying frames of stretched pelts and a store hut, a dark conifer wood behind, drawn as one map symbol in flat side elevation, everything joined into one compact group with nothing scattered, the ground of the holding lying flat in the foreground` |
| `D-66` | 庄园·皮毛·大 | `a great fur estate: a timber hall with long rows of drying frames of pelts, store houses, a cluster of log cabins, a conifer forest behind, drawn as one map symbol in flat side elevation, everything joined into one compact group with nothing scattered, the ground of the holding lying flat in the foreground` |
| `D-67` | 庄园·渔业·小 | `a small fishing holding: a thatched cottage on the shore with one boat drawn up and a net drying on a rack, drawn as one map symbol in flat side elevation, everything joined into one compact group with nothing scattered, the ground of the holding lying flat in the foreground` |
| `D-68` | 庄园·渔业·中 | `a fishing manor: a stone house with a wooden jetty, three boats drawn up, racks of drying nets and fish, drawn as one map symbol in flat side elevation, everything joined into one compact group with nothing scattered, the ground of the holding lying flat in the foreground` |
| `D-69` | 庄园·渔业·大 | `a great fishing estate: a manor house on the shore with a long stone quay, many boats, smokehouses and drying racks, a row of fishermen's cottages, drawn as one map symbol in flat side elevation, everything joined into one compact group with nothing scattered, the ground of the holding lying flat in the foreground` |
| `D-70` | 庄园·盐田·小 | `a small salt holding: a cottage beside two rectangular salt pans of shallow water, drawn as one map symbol in flat side elevation, everything joined into one compact group with nothing scattered, the ground of the holding lying flat in the foreground` |
| `D-71` | 庄园·盐田·中 | `a salt manor: a stone house with a salt store, a grid of rectangular salt pans, a wooden rake and heaps of salt, drawn as one map symbol in flat side elevation, everything joined into one compact group with nothing scattered, the ground of the holding lying flat in the foreground` |
| `D-72` | 庄园·盐田·大 | `a great salt estate: a manor house with large salt stores, wide grids of rectangular salt pans, white heaps of salt, a row of workers' cottages, drawn as one map symbol in flat side elevation, everything joined into one compact group with nothing scattered, the ground of the holding lying flat in the foreground` |
| `D-73` | 庄园·采石·小 | `a small quarry holding: a cottage beside a small quarry face with a few cut stone blocks, drawn as one map symbol in flat side elevation, everything joined into one compact group with nothing scattered, the ground of the holding lying flat in the foreground` |
| `D-74` | 庄园·采石·中 | `a stone manor: a stone house with a masons' shed, a quarry face with a wooden hoist and stacked cut blocks, drawn as one map symbol in flat side elevation, everything joined into one compact group with nothing scattered, the ground of the holding lying flat in the foreground` |
| `D-75` | 庄园·采石·大 | `a great quarry estate: a manor house with masons' halls, a wide quarry face with hoists and cranes, great stacks of cut blocks, a hamlet of cottages, drawn as one map symbol in flat side elevation, everything joined into one compact group with nothing scattered, the ground of the holding lying flat in the foreground` |
| `D-76` | 庄园·铁矿·小 | `a small mine holding: a cottage beside a timbered mine adit into a hillside with an ore cart, drawn as one map symbol in flat side elevation, everything joined into one compact group with nothing scattered, the ground of the holding lying flat in the foreground` |
| `D-77` | 庄园·铁矿·中 | `an iron manor: a stone house with a bloomery furnace giving smoke, a timbered mine adit into the hill, ore carts and heaps of ore, drawn as one map symbol in flat side elevation, everything joined into one compact group with nothing scattered, the ground of the holding lying flat in the foreground` |
| `D-78` | 庄园·铁矿·大 | `a great iron estate: a manor house with several bloomery furnaces giving smoke, mine adits into the hill, ore carts on rails, heaps of ore, a hamlet of cottages, drawn as one map symbol in flat side elevation, everything joined into one compact group with nothing scattered, the ground of the holding lying flat in the foreground` |

### 6.10 经济产物图标 `G-`

> 地图包 `economy/production.csv` 里各种货物的图。`assets/imagegen/goods_art.csv` 把 `good_code` 对应到 `G-` 编号。
>
> 同一条目出两种：`STYLE_CORE_map_sepia.txt` + `[C-MAPMARK]` 的单色图去色成灰度，由游戏按货物类别染色（`data/screens/ui/goods_palette.csv`），装进 `assets/2D/goods/marks/`；彩铅核 + `[C-ICON]` 的彩色图装进 `assets/2D/icons/goods/`。所以主体只写形状和质感，不写颜色。
>
> **主体是静物**：条目只描述摆在一起的几样东西。

| ID | 货物 | Prompt 主体 |
|---|---|---|
| `G-01` | 腌制食品 | `a salted side of bacon hanging from a hook beside a crock of preserved meat sealed with cloth and cord` |
| `G-02` | 布匹 | `a bolt of woven woollen cloth partly unrolled, with a pair of shears laid across it` |
| `G-03` | 玻璃 | `three blown glass vessels of uneven thickness, a flask, a beaker and a small bottle, standing together` |
| `G-04` | 谷物 | `a bound sheaf of wheat with a few loose ears fallen beside it and a wooden measuring scoop` |
| `G-05` | 烈酒 | `a squat earthenware jar with a wooden stopper beside a small copper still with a coiled pipe` |
| `G-06` | 靴 | `a pair of turned leather ankle boots side by side, worn at the heel, with a cobbler's awl beside them` |
| `G-07` | 墨水 | `a stoppered ink bottle beside a cut quill pen and a small horn inkwell` |
| `G-08` | 大麻纤维 | `a bundle of raw hemp stalks tied at the middle beside a coil of laid rope` |
| `G-09` | 蜡烛 | `three tallow candles of different lengths standing in a simple iron pricket holder` |
| `G-10` | 蜂蜜 | `a woven straw skep beside a dripping honeycomb section and a small sealed pot` |
| `G-11` | 煤 | `a heaped basket of rough coal lumps with a short shovel leaning against it` |
| `G-12` | 铁 | `a stack of rough iron blooms with a pair of blacksmith's tongs laid across them` |
| `G-13` | 木材 | `a stacked cord of split oak logs with a felling axe struck into the top one` |
| `G-14` | 奶酪 | `a whole round cheese with a wedge cut from it, resting on a slatted wooden drying board` |
| `G-15` | 白银 | `a small pile of hammered silver pennies beside a cast ingot with an assay mark` |
| `G-16` | 染料 | `three small open sacks of ground dyestuff, madder red, woad blue and weld yellow, with a stirring stick` |
| `G-17` | 纸 | `a stack of cut rag paper sheets weighted by a smooth stone, with one sheet curling at the corner` |
| `G-18` | 奴隶 | `a set of heavy iron shackles and a coil of rope on bare ground, grim and plain, no figures` |
| `G-19` | 陶器 | `three unglazed earthenware pots of different sizes nested together beside a potter's rib` |
| `G-20` | 陶土 | `a heaped mound of wet clay on a plank with a wire cutter and the mark of a thumb pressed into it` |
| `G-21` | 宝石 | `four cut and uncut gemstones on a folded cloth beside a pair of small brass tweezers` |
| `G-22` | 牛 | `a standing ox in profile with a yoke resting against its shoulder` |
| `G-23` | 白砂 | `a conical heap of pale sand on a coarse cloth with a wooden scoop pushed into it` |
| `G-24` | 葡萄酒 | `an oak wine barrel on its side with an iron-banded rim and a dark bunch of grapes on the vine leaf beside it` |
| `G-25` | 皮革 | `a rolled hide of tanned leather tied with cord beside a curved paring knife` |
| `G-26` | 锡 | `a stack of cast tin ingots with one stood on end to show its dull sheen` |
| `G-27` | 甘蔗 | `a bundle of cut sugarcane stalks tied at both ends beside a shallow boiling pan` |
| `G-28` | 大理石 | `two squared blocks of veined marble, one part dressed, with a mason's point chisel and mallet` |
| `G-29` | 毛皮 | `a rolled bundle of marten and fox pelts tied with cord, the tails hanging free` |
| `G-30` | 象 | `a working elephant in profile wearing a plain harness, standing calmly` |
| `G-31` | 猎物 | `a brace of hares and a plucked wildfowl hung from a stick with a hunting horn beside them` |
| `G-32` | 皂 | `four cut blocks of hard soap stacked in a pyramid beside a wooden mould` |
| `G-33` | 挽具 | `a coiled leather bridle, a curb bit and a horseshoe laid together` |
| `G-34` | 琥珀 | `a handful of rough amber pieces of different sizes on a dark cloth, one with an insect inside` |
| `G-35` | 工具 | `a hammer, a pair of pincers and a hand saw laid in a fan on a workbench` |
| `G-36` | 首饰 | `a chased silver brooch, a ring and a short strand of beads laid on a folded cloth` |
| `G-37` | 铜 | `a coil of drawn copper wire beside a beaten copper sheet with a hammered surface` |
| `G-38` | 羊 | `a standing sheep in heavy fleece in profile, with a pair of iron shears beside it` |
| `G-39` | 鱼 · fish | `three silvery whole fish laid on a bed of wet green reeds beside a small wicker creel` |
| `G-40` | 盐 · salt | `a heaped cone of coarse white salt on a rough cloth with a wooden scoop` |
| `G-41` | 石料 · stone | `three squared blocks of pale building stone stacked with an iron mason's chisel and a wooden mallet` |
| `G-42` | 椰枣 · dates | `a cluster of glossy brown dates hanging from a cut palm stalk beside a small clay bowl of dates` |
| `G-43` | 兵器 · arms | `a sword, a spearhead and an iron kettle helmet laid together` |
| `G-44` | 麦酒 · beer | `a wooden ale cask on its side with a tap and a foaming wooden tankard beside it` |
| `G-45` | 书籍 · books | `two closed leather-bound books with brass clasps and a goose quill beside them` |
| `G-46` | 船只 · ships | `a small wooden model of a single-masted cog ship with a square sail on a little stand` |
| `G-47` | 火炮 · artillery | `a short bronze bombard barrel strapped with iron bands, lying on a low wooden sled, with two round stone shot beside it` |
| `G-48` | 成衣 · garments | `a neatly folded linen shirt under a folded wool tunic, a leather belt coiled on top and a pair of sewn cloth hose beside them` |
| `G-49` | 黄金 · gold | `a few small cast gold ingots stacked beside a little heap of gold nuggets on a folded cloth` |
| `G-50` | 橄榄 · olives | `a cut olive sprig with green and black olives beside a small glazed clay jar full of olives` |
| `G-51` | 马匹 · horses | `a standing bay horse in profile wearing a simple leather bridle` |
| `G-52` | 骆驼 · camels | `a standing one-humped camel in profile with a rope halter and a folded blanket on its back` |
| `G-53` | 珍珠 · pearls | `an opened oyster shell holding one pearl beside a short strand of pearls` |
| `G-54` | 乳香 · incense | `pale lumps of frankincense resin in a small wooden bowl beside a bronze censer with a thin curl of smoke` |
| `G-55` | 丝绸 · silk | `a bolt of lustrous deep red silk partly unrolled beside a skein of silk thread` |
| `G-56` | 香料 · spices | `three small open cloth sacks of peppercorns, cinnamon bark and nutmegs with a brass scoop` |
| `G-57` | 焦油 · tar | `a wooden bucket brimming with black pitch with a tar brush laid across its rim` |
| `G-58` | 硝石 · saltpeter | `a clay jar beside a small heap of white needle-like saltpetre crystals on a wooden board` |
| `G-59` | 油 · oil | `a tall clay amphora of oil beside a small burning clay oil lamp` |
| `G-60` | 桃花心木 · mahogany | `two sawn planks of deep red-brown mahogany showing their fine grain beside a short round log` |
| `G-61` | 鲸 · whales | `a great dark grey sperm whale with a huge blunt square head and a small lower jaw, seen whole from the side, lying on a low swell of sea, with a small cask of whale oil beside it` |
| `G-62` | 茶 · tea | `a small heap of dried tea leaves beside a plain round clay teapot and a small cup` |
| `G-63` | 烟草 · tobacco | `a bundle of dried brown tobacco leaves tied at the stems beside a long clay pipe` |
| `G-64` | 绳索 · ropes | `a thick coil of hemp rope with a knotted end` |
| `G-65` | 船帆 · sails | `a folded bundle of heavy canvas sail with rope lines and wooden rings` |
| `G-66` | 木桶 · barrels | `two oak barrels bound with iron hoops, one standing upright and one lying on its side` |
| `G-67` | 青铜 · bronze | `a small bronze bell beside two bronze ingots` |
| `G-68` | 火药 · gunpowder | `a small wooden keg of black powder with a spill of dark grains and a curved powder horn beside it` |
| `G-69` | 钱币 · coins | `a small leather purse spilling silver and gold coins onto a cloth` |
| `G-70` | 醋 · vinegar | `a stoneware jug stoppered with a cork beside a shallow bowl and a sprig of herbs` |
| `G-71` | 香水 · perfume | `a small ornate glass perfume bottle with a stopper beside a few scattered rose petals` |

---

### 6.11 庄园彩绘 `B-`

> **庄园信息卡顶部的彩绘**：与 §6.9 的 `D-` 一一对应（`assets/imagegen/estate_paint_art.csv`），彩铅核、`[C-ESTATE]`（边缘淡入奶油纸），不去底、保留颜色，装入 `assets/2D/paintings/estates/<key>.png`。
>
> 主体沿用 `D-` 的内容，改成一幅上了色的乡间小景，允许几个劳作的小人物；不写 "map symbol"、"flat side elevation" 那类地图词。

| ID | 对象 | Prompt 主体 |
|---|---|---|
| `B-01` | 庄园彩绘·粮田·小 | `a small grain holding: a thatched cottage beside one narrow strip field of ripening wheat, a wattle fence and a haystack, shown as one painted scene of the whole holding in its own countryside, a few small figures at work` |
| `B-02` | 庄园彩绘·粮田·中 | `a grain manor: a stone farmhouse with a thatched barn, a windmill on a low mound, three strip fields of golden wheat in front, shown as one painted scene of the whole holding in its own countryside, a few small figures at work` |
| `B-03` | 庄园彩绘·粮田·大 | `a great grain estate: a manor hall with a tithe barn, two windmills, a hamlet of thatched cottages, wide strip fields of golden wheat bounded by hedges, shown as one painted scene of the whole holding in its own countryside, a few small figures at work` |
| `B-04` | 庄园彩绘·牧牛·小 | `a small cattle holding: a thatched cottage with a wattle-fenced paddock holding two brown cows, shown as one painted scene of the whole holding in its own countryside, a few small figures at work` |
| `B-05` | 庄园彩绘·牧牛·中 | `a cattle manor: a stone farmhouse with a long byre, a fenced green pasture with a small herd of cattle and a wooden water trough, shown as one painted scene of the whole holding in its own countryside, a few small figures at work` |
| `B-06` | 庄园彩绘·牧牛·大 | `a great cattle estate: a manor hall with two long byres, wide fenced green pastures with herds of cattle, a hamlet of cottages and a haystack yard, shown as one painted scene of the whole holding in its own countryside, a few small figures at work` |
| `B-07` | 庄园彩绘·牧羊·小 | `a small sheep holding: a stone cottage with a dry-stone sheepfold holding a few white sheep on a grassy slope, shown as one painted scene of the whole holding in its own countryside, a few small figures at work` |
| `B-08` | 庄园彩绘·牧羊·中 | `a sheep manor: a farmhouse with a shearing shed, a large stone-walled fold and a flock of sheep grazing on a low hillside, shown as one painted scene of the whole holding in its own countryside, a few small figures at work` |
| `B-09` | 庄园彩绘·牧羊·大 | `a great sheep estate: a manor hall with a wool barn and shearing sheds, many stone-walled folds and flocks spread across rolling hills, a hamlet of cottages, shown as one painted scene of the whole holding in its own countryside, a few small figures at work` |
| `B-10` | 庄园彩绘·林场·小 | `a small timber holding: a woodcutter's cottage at the edge of an oak wood with a stack of cut logs and a few felled trunks, shown as one painted scene of the whole holding in its own countryside, a few small figures at work` |
| `B-11` | 庄园彩绘·林场·中 | `a timber manor: a farmhouse with a saw-pit shed, stacks of seasoned timber and a coppice of broadleaf trees behind, shown as one painted scene of the whole holding in its own countryside, a few small figures at work` |
| `B-12` | 庄园彩绘·林场·大 | `a great timber estate: a manor hall with long timber sheds and a saw-pit, great stacks of logs, carts of timber, a deep woodland behind and a hamlet of cottages, shown as one painted scene of the whole holding in its own countryside, a few small figures at work` |
| `B-13` | 庄园彩绘·蜂场·小 | `a small bee holding: a thatched cottage with three straw bee skeps on a wooden bench among wildflowers, shown as one painted scene of the whole holding in its own countryside, a few small figures at work` |
| `B-14` | 庄园彩绘·蜂场·中 | `a honey manor: a farmhouse with a row of straw bee skeps under a lean-to and a small blossoming orchard, shown as one painted scene of the whole holding in its own countryside, a few small figures at work` |
| `B-15` | 庄园彩绘·蜂场·大 | `a great honey estate: a manor hall with long benches of bee skeps under sheds, a large blossoming orchard and a hamlet of cottages, shown as one painted scene of the whole holding in its own countryside, a few small figures at work` |
| `B-16` | 庄园彩绘·葡萄园·小 | `a small wine holding: a stone cottage beside two rows of staked vines on a sunny slope, shown as one painted scene of the whole holding in its own countryside, a few small figures at work` |
| `B-17` | 庄园彩绘·葡萄园·中 | `a wine manor: a stone farmhouse with a wine-press shed and oak barrels, terraces of staked vines climbing the slope, shown as one painted scene of the whole holding in its own countryside, a few small figures at work` |
| `B-18` | 庄园彩绘·葡萄园·大 | `a great wine estate: a manor hall with a large press house and rows of oak barrels, wide terraced vineyards over the hills, a hamlet of cottages, shown as one painted scene of the whole holding in its own countryside, a few small figures at work` |
| `B-19` | 庄园彩绘·椰枣·小 | `a small date holding: a flat-roofed mud-brick cottage with three tall date palms in dry sandy country, shown as one painted scene of the whole holding in its own countryside, a few small figures at work` |
| `B-20` | 庄园彩绘·椰枣·中 | `a date manor: a flat-roofed mud-brick house with a walled courtyard and a grove of date palms along an irrigation channel, shown as one painted scene of the whole holding in its own countryside, a few small figures at work` |
| `B-21` | 庄园彩绘·椰枣·大 | `a great date estate: a large flat-roofed mud-brick house with towers, a wide grove of date palms along irrigation channels, a cluster of mud-brick cottages, shown as one painted scene of the whole holding in its own countryside, a few small figures at work` |
| `B-22` | 庄园彩绘·皮毛·小 | `a small trapping holding: a log cabin in a snowy clearing with a frame of stretched pelts drying beside it, shown as one painted scene of the whole holding in its own countryside, a few small figures at work` |
| `B-23` | 庄园彩绘·皮毛·中 | `a fur manor: a timber lodge with drying frames of stretched pelts and a store hut, a dark conifer forest behind, shown as one painted scene of the whole holding in its own countryside, a few small figures at work` |
| `B-24` | 庄园彩绘·皮毛·大 | `a great fur estate: a timber hall with long rows of drying frames of pelts, store houses and a cluster of log cabins before a conifer forest, shown as one painted scene of the whole holding in its own countryside, a few small figures at work` |
| `B-25` | 庄园彩绘·渔业·小 | `a small fishing holding: a thatched cottage on the shore with one boat drawn up on the shingle and a net drying on a rack, shown as one painted scene of the whole holding in its own countryside, a few small figures at work` |
| `B-26` | 庄园彩绘·渔业·中 | `a fishing manor: a stone house by a wooden jetty, three fishing boats drawn up, racks of drying nets and fish, the sea beyond, shown as one painted scene of the whole holding in its own countryside, a few small figures at work` |
| `B-27` | 庄园彩绘·渔业·大 | `a great fishing estate: a manor house on the shore with a long stone quay, many fishing boats, smokehouses and drying racks, a row of fishermen's cottages, shown as one painted scene of the whole holding in its own countryside, a few small figures at work` |
| `B-28` | 庄园彩绘·盐田·小 | `a small salt holding: a cottage beside two rectangular salt pans of shallow shining water on a flat coast, shown as one painted scene of the whole holding in its own countryside, a few small figures at work` |
| `B-29` | 庄园彩绘·盐田·中 | `a salt manor: a stone house with a salt store, a grid of rectangular salt pans, workers raking white heaps of salt, shown as one painted scene of the whole holding in its own countryside, a few small figures at work` |
| `B-30` | 庄园彩绘·盐田·大 | `a great salt estate: a manor house with large salt stores, wide grids of rectangular salt pans, white heaps of salt and a row of workers' cottages, shown as one painted scene of the whole holding in its own countryside, a few small figures at work` |
| `B-31` | 庄园彩绘·采石·小 | `a small quarry holding: a cottage beside a small pale quarry face with a few cut stone blocks, shown as one painted scene of the whole holding in its own countryside, a few small figures at work` |
| `B-32` | 庄园彩绘·采石·中 | `a stone manor: a stone house with a masons' shed, a quarry face with a wooden hoist and stacked cut blocks, shown as one painted scene of the whole holding in its own countryside, a few small figures at work` |
| `B-33` | 庄园彩绘·采石·大 | `a great quarry estate: a manor house with masons' halls, a wide pale quarry face with hoists and wooden cranes, great stacks of cut blocks, a hamlet of cottages, shown as one painted scene of the whole holding in its own countryside, a few small figures at work` |
| `B-34` | 庄园彩绘·铁矿·小 | `a small mine holding: a cottage beside a timbered mine adit into a hillside with an ore cart, shown as one painted scene of the whole holding in its own countryside, a few small figures at work` |
| `B-35` | 庄园彩绘·铁矿·中 | `an iron manor: a stone house with a bloomery furnace giving smoke, a timbered mine adit into the hill, ore carts and heaps of dark ore, shown as one painted scene of the whole holding in its own countryside, a few small figures at work` |
| `B-36` | 庄园彩绘·铁矿·大 | `a great iron estate: a manor house with several bloomery furnaces giving smoke, mine adits into the hill, ore carts on wooden rails, heaps of ore and a hamlet of cottages, shown as one painted scene of the whole holding in its own countryside, a few small figures at work` |

> **军队信息卡彩绘**：这支军队主兵种的一幅画，风格核和画幅与庄园彩绘相同，按 `assets/imagegen/army_paint_art.csv` 装进 `assets/2D/paintings/armies/`。

| ID | 主题 | Prompt 主体 |
|---|---|---|
| `B-37` | 军队彩绘·步兵 | `a company of medieval foot soldiers in blue tabards with spears and kite shields marching along a dirt road through green fields, a standard bearer at their head, shown as one painted scene in its own countryside` |
| `B-38` | 军队彩绘·弓手 | `a line of medieval longbowmen in blue tabards drawing their bows on a grassy rise, quivers of arrows planted in the turf before them, shown as one painted scene in its own countryside` |
| `B-39` | 军队彩绘·骑兵 | `a troop of mounted knights in mail with lances and blue pennants riding at a trot across a meadow, their horses in blue caparisons, shown as one painted scene in its own countryside` |
| `B-40` | 军队彩绘·炮兵 | `a medieval bronze bombard on a wooden carriage being loaded by its crew before a stone wall, stone balls stacked beside it and a blue banner planted nearby, shown as one painted scene in its own countryside` |
| `B-41` | 军队彩绘·舰队 | `a small fleet of medieval cogs with square sails and blue pennants sailing out of a harbour on a calm sea, shown as one painted scene on its own stretch of coast` |
| `B-42` | 军队彩绘·王军 | `the king's own guard on parade: a mounted commander in a blue surcoat beneath a large royal banner, ranks of spearmen behind him before a castle gate, shown as one painted scene in its own countryside` |

> **信使彩绘**：信使卡顶部按种类各一幅（`B-43`~`B-45`），恶劣天气（`B-46`），看板回执的阅读台（`B-47`）。彩铅核，`--canvas C-COURIER`；骑手的衣着与地图上的 3D 模型一致。按 `assets/imagegen/courier_paint_art.csv` 装进 `assets/2D/paintings/couriers/`。

| ID | 主题 | Prompt 主体 |
|---|---|---|
| `B-43` | 信使彩绘·普通信使 | `a herald messenger in a bright blue tabard with a gold cross on the chest, a soft brimmed hat with a white feather, white hose and tall dark riding boots, a brown leather dispatch case on a strap at his side, riding a white dappled horse with a blue gold-trimmed saddle cloth bearing a gold cross, a short pole fixed to his saddle carrying a small swallow-tailed blue pennon with a gold crown, galloping along a dirt road between green fields and hedgerows, the pennon streaming behind him, shown as one painted scene in its own countryside` |
| `B-44` | 信使彩绘·秘密信使 | `a messenger dressed like a herald in a bright blue tabard with a gold cross on the chest, a soft brimmed hat with a white feather, white hose and tall dark riding boots, a brown leather dispatch case on a strap at his side, riding a white dappled horse with a blue gold-trimmed saddle cloth bearing a gold cross, a short pole fixed to his saddle carrying a small swallow-tailed blue pennon with a gold crown, but wrapped in a plain dark hooded cloak that hides the tabard, the pennon pole bare and furled, riding at dusk along a quiet wooded track, a sealed letter tucked inside the cloak, shown as one painted scene in its own countryside` |
| `B-45` | 信使彩绘·间谍行商 | `a travelling merchant in a wide-brimmed felt hat and a plain grey-brown wool coat, riding a small shaggy dun pack pony loaded on both sides with bundles of cloth and a small wooden chest, a tin pot hanging from the load, riding along a road toward a walled town on a hill, an ordinary unremarkable traveller among the fields, shown as one painted scene in its own countryside` |
| `B-46` | 信使彩绘·恶劣天气 | `a herald messenger in a bright blue tabard with a gold cross on the chest, a soft brimmed hat with a white feather, white hose and tall dark riding boots, a brown leather dispatch case on a strap at his side, riding a white dappled horse with a blue gold-trimmed saddle cloth bearing a gold cross, a short pole fixed to his saddle carrying a small swallow-tailed blue pennon with a gold crown, on foot leading his horse by the reins through driving snow and deep mud on a hillside road, head bowed against the wind, shown as one painted scene in its own countryside` |
| `B-47` | 信使彩绘·送达军营 | `a herald messenger in a bright blue tabard with a gold cross on the chest, a soft brimmed hat with a white feather, white hose and tall dark riding boots, a brown leather dispatch case on a strap at his side, riding a white dappled horse with a blue gold-trimmed saddle cloth bearing a gold cross, a short pole fixed to his saddle carrying a small swallow-tailed blue pennon with a gold crown, reining in at an army camp of tents and banners, leaning down to hand a sealed letter to a soldier, shown as one painted scene in its own countryside` |

### 6.12 庄园建筑图标 `H-`

> 庄园建筑槽位与建造菜单里的图标：彩铅核、`[C-ICON]`，每条只画**一座**建筑的完整剪影。`post.py --tier icon` 去底后，按 `assets/imagegen/building_art.csv` 装进 `assets/2D/icons/buildings/bld_<code>.png`。建筑清单和地理约束见 `data/economy/manor_buildings.csv`。

| ID | 对象 | Prompt 主体 |
|---|---|---|
| `H-01` | 建筑·庄园主宅 | `a two-storey stone manor house with a steep slate roof, a tall chimney and an arched wooden door, a single small painted building shown whole with a little ground at its foot, one clear readable silhouette` |
| `H-02` | 建筑·礼拜堂 | `a small stone chapel with a pointed arched door, a round rose window and a little bell cote with one bell, a single small painted building shown whole with a little ground at its foot, one clear readable silhouette` |
| `H-03` | 建筑·木栅墙 | `a short run of sharpened timber palisade stakes with a plain wooden gate between two posts behind a shallow ditch, a single small painted building shown whole with a little ground at its foot, one clear readable silhouette` |
| `H-04` | 建筑·粮仓 | `a stone granary raised on mushroom-shaped staddle stones with a thatched roof and a wooden ladder to its door, a single small painted building shown whole with a little ground at its foot, one clear readable silhouette` |
| `H-05` | 建筑·磨坊 | `a timber post windmill with four canvas-covered sails and a small wooden stair up to its door, a single small painted building shown whole with a little ground at its foot, one clear readable silhouette` |
| `H-06` | 建筑·渔码头 | `a short wooden fishing jetty on stout piles with a small rowing boat tied alongside and a net hung to dry, a single small painted building shown whole with a little ground at its foot, one clear readable silhouette` |
| `H-07` | 建筑·盐场 | `a low boiling house with a smoking chimney beside two shallow rectangular salt pans and a heap of white salt, a single small painted building shown whole with a little ground at its foot, one clear readable silhouette` |
| `H-08` | 建筑·锯木场 | `an open-sided timber saw-pit shed with a long two-man saw resting on a log and a stack of sawn planks, a single small painted building shown whole with a little ground at its foot, one clear readable silhouette` |
| `H-09` | 建筑·石匠场 | `a masons' lodge of rough stone with a wooden lifting crane and a few squared stone blocks before it, a single small painted building shown whole with a little ground at its foot, one clear readable silhouette` |
| `H-10` | 建筑·矿井 | `a timbered mine entrance cut into a rocky hillside with a wooden headframe, a pulley and an ore cart on rails, a single small painted building shown whole with a little ground at its foot, one clear readable silhouette` |
| `H-11` | 建筑·蜂场 | `a row of straw bee skeps on a wooden bench under a small thatched lean-to shelter, a single small painted building shown whole with a little ground at its foot, one clear readable silhouette` |
| `H-12` | 建筑·葡萄压榨坊 | `a stone press house with an open front showing a great wooden screw wine press and two oak barrels, a single small painted building shown whole with a little ground at its foot, one clear readable silhouette` |
| `H-13` | 建筑·制革坊 | `a timber workshop with hides stretched on wooden frames outside and a stone soaking vat, a single small painted building shown whole with a little ground at its foot, one clear readable silhouette` |
| `H-14` | 建筑·织布坊 | `a weaver's timber cottage with an open shutter showing a wooden hand loom and bolts of cloth stacked by the door, a single small painted building shown whole with a little ground at its foot, one clear readable silhouette` |
| `H-15` | 建筑·集市 | `a covered market hall of timber on open arches over a stone floor with a few stalls and baskets of goods, a single small painted building shown whole with a little ground at its foot, one clear readable silhouette` |
| `H-16` | 建筑·铁匠铺 | `a stone smithy with a glowing forge inside the open front, an anvil and a bellows, smoke rising from its chimney, a single small painted building shown whole with a little ground at its foot, one clear readable silhouette` |
| `H-17` | 建筑·酿酒坊 | `a timber brewhouse with a copper kettle chimney, stacked ale casks and a hanging sign bush over the door, a single small painted building shown whole with a little ground at its foot, one clear readable silhouette` |
| `H-18` | 建筑·造船坊 | `a shipwright's slipway with the ribs of a half-built wooden ship on a cradle and a timber shed beside it, a single small painted building shown whole with a little ground at its foot, one clear readable silhouette` |
| `H-19` | 建筑·修道院 | `a small stone abbey church with a square tower and a cloister arcade beside it, a single small painted building shown whole with a little ground at its foot, one clear readable silhouette` |
| `H-20` | 建筑·城堡 | `a compact stone castle keep with crenellated battlements, two round corner towers and a gatehouse with a portcullis, a single small painted building shown whole with a little ground at its foot, one clear readable silhouette` |
| `H-21` | 建筑·港口 | `a stone harbour quay with a small crane, a lighthouse tower at its end and a merchant cog moored alongside, a single small painted building shown whole with a little ground at its foot, one clear readable silhouette` |
| `H-22` | 建筑·军械库 | `a stout stone armoury with an iron-studded door, racks of spears and shields and a stack of helmets outside, a single small painted building shown whole with a little ground at its foot, one clear readable silhouette` |

## 7. 战术地图元素 `W-`

> **风格设定**：这一层是「一个中世纪军事参谋在羊皮纸地图上画的作战标绘」。所以它比地图底层**更粗、更急、更手绘**——线条有起笔收笔的压力变化、有轻微抖动、颜色只用 oxblood（敌）/ verdigris（我）/ raw umber（中立）三色。
>
> **统一追加片段**（接在 `[S]` 之后、主体之前）：
> ```
> drawn hastily by hand directly onto a campaign map with a coloured pencil, visible
> pressure variation with heavier start and lighter release, slight tremor in the line,
> semi-transparent so the map beneath still reads,
> ```
> 全部使用 `[C-SYMBOL]` 收尾（透明背景、无场景、无透视）。
>
> **⚠️ 关于势力配色**：只生成 **umber 中性版本**，己方 verdigris / 敌方 oxblood 由代码染色。一个箭头生成三次三种颜色，是让风格飘掉的最快方式。

### 7.1 箭头类

| ID | 对象 | Prompt 主体 |
|---|---|---|
| `W-01` | 进军箭头 | `a thick confident sweeping arrow curving from lower left to upper right, solid tapering shaft, a broad filled triangular head` |
| `W-02` | 快速突进 | `a long narrow arrow with a sharply raked barbed head and three short speed strokes trailing behind the tail, drawn fast and lightly` |
| `W-03` | 迂回包抄 | `a wide crescent arrow sweeping outward and then hooking sharply back inward, the head turning almost 180 degrees to point back at the origin side` |
| `W-04` | 钳形攻势 | `a matched pair of mirrored curving arrows converging from opposite sides toward a single point between them, heads nearly touching` |
| `W-05` | 佯攻 | `a dashed hollow arrow, the shaft made of short broken segments and the head drawn as an unfilled outline only, deliberately tentative` |
| `W-06` | 撤退 | `an arrow with a straight shaft and an open V-shaped head, drawn in thin uncertain line with the tail fading out into nothing` |
| `W-07` | 溃退 | `a ragged arrow breaking apart along its length into scattered disconnected strokes, the head fragmented, chaotic and falling apart` |
| `W-08` | 补给线 | `a long thin arrow whose shaft is a chain of small evenly spaced circles connected by a hairline, with a tiny open head` |
| `W-09` | 海军航线 | `a smoothly undulating arrow following a shallow S-curve, the shaft drawn as a double hairline with the space between left open, a slender swallowtail head` |
| `W-10` | 增援 | `a short straight arrow with a doubled chevron head and two parallel bars crossing the shaft near the tail` |

### 7.2 战线与区域

| ID | 对象 | Prompt 主体 |
|---|---|---|
| `W-11` | 战线 | `a long irregular hand-drawn frontier line with a row of short perpendicular ticks along one side, like a military front marked on a staff map` |
| `W-12` | 推进的战线 | `a bulging frontier line pushed forward into a salient, with short forward-pointing ticks along the convex side and hatching filling the gained ground` |
| `W-13` | 控制区填充 | `an irregular closed region filled with sparse loose diagonal hatching, the boundary a wavering hand-drawn line, the hatching thinning out toward the edges` |
| `W-14` | 争夺区 | `an irregular region filled with two sets of hatching crossing at right angles from opposite directions, creating a dense contested lattice` |
| `W-15` | 包围圈 | `a closed irregular ring of short inward-pointing arrow strokes surrounding an empty centre, tightening and overlapping at the top` |
| `W-16` | 封锁线 | `a straight double line with a row of small solid squares strung along it at even intervals, drawn firmly` |
| `W-17` | 设防阵地 | `a line of small repeated bastion shapes, alternating triangular points and short crenellations, forming a defensive earthwork symbol` |
| `W-18` | 行军路线 | `a long meandering dotted route line following terrain, with small tick marks at intervals and a tiny open circle at each end` |

### 7.3 单位棋子

> **画幅调整**：单位棋子用 `[C-ICON]` 而非 `[C-SYMBOL]`（它们是有体积的小物件，不是平面符号）。
>
> **统一追加**：`rendered as a small carved and painted wooden campaign-table gaming piece standing upright on a round base, seen at a low three-quarter angle`

| ID | 单位 | Prompt 主体 |
|---|---|---|
| `W-19` | 重骑兵 | `a mounted knight in mail with a couched lance and a kite shield, the horse in caparison at a walk` |
| `W-20` | 轻骑兵 | `a light horseman without armour holding a javelin, the horse lean and unbarded, alert posture` |
| `W-21` | 重步兵 | `a foot soldier in mail hauberk and kettle hat with a large shield and a spear held upright` |
| `W-22` | 长枪方阵 | `three foot soldiers packed shoulder to shoulder behind a hedge of long pikes angled forward at the same rake` |
| `W-23` | 长弓手 | `an unarmoured archer standing with a tall unstrung warbow grounded beside him and a quiver at the hip` |
| `W-24` | 弩手与大盾 | `a crossbowman standing behind a tall rectangular pavise shield propped on the ground, crossbow held across the body` |
| `W-25` | 攻城器 | `a small trebuchet with its counterweight raised and its throwing arm cocked, on a timber frame` |
| `W-26` | 辎重队 | `a two-wheeled ox cart piled with barrels and sacks under a lashed cover, one ox in the traces` |
| `W-27` | 战船 | `a single-masted clinker-built cog with a furled square sail, fore and after castles and a steering oar` |
| `W-28` | 征召民兵 | `two poorly equipped peasant levies with a spear and a bill hook, no armour, one wearing only a padded jack, ragged and uneven` |

### 7.4 事件与状态标记

| ID | 对象 | Prompt 主体 |
|---|---|---|
| `W-29` | 会战地点 | `two short crossed swords drawn boldly with a small burst of radiating strokes behind them` |
| `W-30` | 围城 | `a small crenellated tower outline encircled by a ring of short inward strokes, with one wall segment drawn broken` |
| `W-31` | 扎营 | `a simple conical campaign tent with a guy rope and a pennon on its peak, and a small ring of stones with three smoke strokes beside it` |
| `W-32` | 集结点 | `a plain vertical staff with a small triangular pennon, its base marked by a ring of short converging strokes` |
| `W-33` | 伏击 | `a hooked barbed shape half-concealed behind three short screening strokes, drawn faintly as if partly erased, ambiguous` |
| `W-34` | 战略目标 | `a hand-drawn ring with a small solid dot at its centre and four short radiating ticks at the cardinal points` |
| `W-35` | 要害隘口 | `two short opposed bracket strokes with a narrow gap between them and a small X marked in the gap` |
| `W-36` | 减员 | `a small cluster of three short crossed strokes forming rough X marks of decreasing size, scattered irregularly` |
| `W-37` | 胜利 | `a laurel sprig curving upward with a small pennon flying from its tip, drawn in a single confident stroke` |
| `W-38` | 败北 | `a broken staff snapped at the middle with a torn pennon hanging limp from the upper fragment` |

### 7.5 WAR ROOM 工具卷与决议卷轴 `W-61` ~ `W-68`、`U-61`

> **用途**：WAR ROOM 工具卷（`WarToolSlot`）每个槽位的墨线图标，和决议卷起时的按钮（`WarDeployScroll`）。出图读的是 `assets/imagegen/war_tool_prompts.csv`（`--prompts-file`），`install_map_art.py war_tools` 按 `war_tool_install.csv` 装进 `assets/2D/war_room/tools/`。
>
> **风格核**：图标用 `STYLE_CORE_war_tool.txt`（单色深 umber 墨、粗钢笔线、一个大剪影、无框）和画幅 `C-GLYPH`（纯白底、平视、无场景）；卷轴 `U-61` 是实物，用 `STYLE_CORE_table_prop.txt` 和 `[C-ICON]`。
>
> **不能出现的词**：brush 会画成一支毛笔，tool bar 会画成一圈外框；map symbol、campaign map、staff map 会让模型画出整张地图，把符号缩成角落一小块，所以也不用 `STYLE_CORE_map_sepia.txt`、`[C-MAPMARK]` 和 `[C-SYMBOL]`。
>
> **图标的颜色在代码里上**，所以蜡笔只出一张中性的；卷轴不上色。

| ID | key | 对象 | Prompt 主体 |
|---|---|---|---|
| `W-61` | `hand` | 手（选择与拖动） | `a manicule, a medieval pointing hand in a ruffled sleeve cuff, the index finger extended straight to the upper right, the other fingers folded, drawn large and simple` |
| `W-62` | `crayon` | 蜡笔（红/蓝由代码染） | `one single crayon: a short thick cylinder with a conical sharpened tip, lying diagonally from lower left to upper right, the paper wrapper's torn edge drawn as a jagged ring around it near the tip, nothing else in the picture` |
| `W-63` | `arrow` | 进军箭头 | `one thick sweeping arrow curving from lower left to upper right, a solid tapering shaft and a broad filled triangular head` |
| `W-64` | `front` | 防线 | `a fortified line: one long low horizontal bar, much wider than tall, with a row of five bold solid triangular teeth standing up along its top edge, nothing else` |
| `W-65` | `phase` | 阶段线（**裁切**：两个模型都不肯画一条光秃秃的虚线，每个 seed 都给它套一个盒子或人像；取 Z-Image 盒子里那排短划，`PIL` 量出短划的范围裁出来再垫白成方图，再过 `post.py`）| `five dashes of morse code written in one horizontal row across the middle, thick short strokes evenly spaced, like a dashed line, no dots, nothing else on the page` |
| `W-66` | `objective` | 目标 | `a bold freehand double ring: a thick outer circle and a thinner inner circle sharing one centre, the centre left empty` |
| `W-67` | `piece` | 假想敌棋子 | `a small carved wooden gaming piece of a foot soldier with a spear and a shield standing upright on a round plinth, seen from straight ahead` |
| `W-68` | `scrape` | 刮刀 | `a scraper knife lying diagonally from lower left to upper right: a short broad curved steel blade at the upper right and a turned wooden handle at the lower left` |
| `U-61` | `scroll` | 卷起的决议卷轴 | `a parchment scroll rolled tight around two turned dark wooden rods with small knobbed ends, one rod at each end, the roll lying horizontally and seen from straight above, the cream parchment showing between the rods, tied shut across its middle by a thin cord under one round blob of deep oxblood sealing wax pressed with a plain blank device, nothing written anywhere, the whole object filling the width of the frame` |

---

## 8. 事件插图 `V-`

> 事件插图是手绘风格的画，画法以出图流程的 "Painted event art" 为准：条目动手画时在 `assets/imagegen/event_painted_prompts.csv` 有自己的一行，在那之前以本章的文字起稿。`data/story/event_art.csv` 把编号对应到 `event_id`。
>
> `V-01`~`V-34`（§8.1~§8.4）是泛型场景，写给 3:2 的 `[C-SCENE]`；游戏里用的是 §8.6 和 §8.7 的，写给宽带 `[C-EVENT]`。
>
> **画面中绝对不能出现文字**：旗帜、书页、账簿、请愿书、招牌最容易诱发，出图后专门检查。

### 8.1 阴谋与暗杀

#### `V-01` 暗杀 · Assassination
```
[S] a night interior of a stone bedchamber lit only by one guttering candle, a hooded
figure standing over a canopied bed with a narrow dagger already descending, the sleeping
victim's hand flung out across the coverlet, a heavy tapestry still swinging where the
killer entered, deep raw umber shadows swallowing three quarters of the frame, a single
warm ochre pool of light on the bed, extreme tonal contrast, tension held in the moment
before contact [C-SCENE]
```

#### `V-02` 密谋 · The Conspiracy
```
[S] five cloaked figures leaning inward around a small table in a low vaulted undercroft,
a single candle at the centre uplighting their faces from below so the eye sockets fall
into shadow, one hand pointing at a folded document on the table, another hand gripping a
wrist to silence someone, one figure half turned watching the door, hunched conspiratorial
body language, cold slate shadows against the one warm light source [C-SCENE]
```

#### `V-03` 下毒 · The Poisoned Cup
```
[S] a crowded feast hall seen past a foreground shoulder, in the mid ground a servant's
hand tipping a tiny phial over a silver goblet on a tray, everyone else in the hall
laughing and turned away, the poisoner's face utterly calm and looking straight ahead,
warm ochre torchlight throughout, the single act of poisoning rendered slightly sharper
and more contrasted than everything around it [C-SCENE]
```

#### `V-04` 背叛败露 · The Betrayal Revealed
```
[S] a great hall interior, a lord standing frozen at the centre holding an intercepted
letter with a broken seal, his face going white, a ring of courtiers drawn back from him
leaving a circle of empty floor, two guards already stepping in from the edges of the
frame, everyone's eyes on the man, cold grey daylight from high windows, the composition
isolating him in the middle of a widening gap [C-SCENE]
```

#### `V-05` 囚禁 · Imprisonment
```
[S] a cramped circular tower cell, a single high barred window casting one hard shaft of
pale slate light onto a straw covered floor, a gaunt prisoner sitting against the curved
wall with wrists chained and knees drawn up, head tilted back against the stone, a
untouched wooden bowl beside him, the rest of the cell in deep umber gloom, silence and
stillness [C-SCENE]
```

#### `V-06` 私通败露 · The Discovered Affair
```
[S] a bedchamber door flung open, the figure in the doorway silhouetted black against
bright corridor light, inside two figures caught turning toward the door in disarray, one
half risen from the bed clutching a robe, faces stricken, an overturned stool, strong
backlight from the door and dim warm interior light, the composition split hard between
the lit doorway and the dark room [C-SCENE]
```

### 8.2 战争

#### `V-07` 会战 · The Pitched Battle
```
[S] a mass medieval battle at the moment of collision seen from a slight elevation, two
armies interpenetrating in a churning line across the middle third of the frame, a hedge
of levelled spears, banners tilting, a fallen horse, dust and smoke rising to flatten the
background into pale grey, individual figures readable only in the foreground and
dissolving into massed hatching further back, chaotic but with a clear left-right
compositional axis [C-SCENE]
```

#### `V-08` 部队列阵 · The Army Arrayed
```
[S] a medieval army drawn up in formation before battle seen from the flank, three
distinct blocks in depth, a solid front rank of shields, a bristling forest of upright
spears above them, mounted knights massed on the wing, banners hanging still in the
windless air, a mounted commander in the foreground with his back to the viewer looking
down the line, early morning mist in the low ground, absolute order and stillness
[C-SCENE]
```

#### `V-09` 进军 · The March
```
[S] a long medieval column on the move receding into distance along a rutted track, foot
soldiers with spears sloped over shoulders in loose ranks, baggage carts and pack mules,
a mounted vanguard cresting a low rise, the column narrowing to a thin line at the horizon,
churned mud, grey overcast light, a strong diagonal recession from lower left to upper
right, weariness in every posture [C-SCENE]
```

#### `V-10` 骑兵冲锋 · The Cavalry Charge
```
[S] a wedge of armoured knights at full gallop coming almost directly at the viewer,
lances couched and levelled, horses at full stretch with clods flying, caparisons
streaming, the front rank in sharp detail and the ranks behind dissolving into speed
strokes and dust, low camera angle from just above ground level, tremendous forward
momentum, the frame filled with converging diagonals [C-SCENE]
```

#### `V-11` 攻城 · The Assault
```
[S] a medieval castle wall under escalade assault, three siege ladders against the
crenellations crowded with climbing men-at-arms, a defender toppling backward off the
parapet, stones and burning bundles falling, a siege tower being pushed into position at
the left, arrows in flight rendered as fine hard strokes, smoke rolling across the wall
top, seen from an angle low and outside the wall so the wall looms [C-SCENE]
```

#### `V-12` 围城营地 · The Siege Camp
```
[S] a besieging army encamped before a distant walled town at dusk, ordered rows of
conical tents with cooking fires and smoke columns, a trebuchet standing silhouetted, men
sitting idle around fires, a supply cart arriving, the town wall a thin grey line on the
horizon, long low shadows, a mood of patient grinding boredom rather than action [C-SCENE]
```

#### `V-13` 城破 · The Sack
```
[S] a medieval town street after the walls have fallen, buildings burning in the mid
ground throwing hard orange light, figures fleeing across the foreground, soldiers
carrying off bundles, a broken door hanging from one hinge, smoke blotting out the upper
third of the frame, the light source low and violent, deep oxblood and umber palette,
composed so the viewer's eye is led down the street into the fire [C-SCENE]
```

#### `V-14` 敌军进犯 · The Enemy Approaches
```
[S] a view from atop a castle wall looking out over the countryside, two watchmen in the
foreground seen from behind gripping the parapet, one pointing, and on the far horizon a
long dark line of an approaching army with a haze of dust above it and a scatter of
banners, burning farmsteads sending up thin smoke columns closer in, cold grey blue light,
the threat kept small and distant to make it worse [C-SCENE]
```

#### `V-15` 海战 · The Sea Battle
```
[S] two medieval cogs grappled together in a heavy grey sea, boarding planks thrown
across, men fighting hand to hand along the gunwales and in the fore castles, an archer
in the fighting top, a broken mast, spray and slate blue water crowding the lower frame,
overcast sky, the two hulls forming a strong X composition [C-SCENE]
```

#### `V-16` 劫掠 · The Raid
```
[S] mounted raiders sweeping through an undefended village, a thatched roof already
alight, livestock being driven off, a rider leaning from the saddle with a torch, peasants
scattering toward the treeline in the foreground, everything in motion and nothing
resisting, harsh diagonal composition, warm fire light against a cold dawn sky [C-SCENE]
```

#### `V-17` 决斗 · The Judicial Duel
```
[S] two armoured men fighting on foot inside a roped and staked lists, one driven to one
knee with his shield split, the other bringing an axe down, a marshal with a raised staff
at the edge ready to stop it, a tight ring of silent spectators pressed against the ropes
all around, flat overcast light, the two fighters isolated in an empty trampled circle of
earth [C-SCENE]
```

#### `V-18` 比武大会 · The Tournament
```
[S] a medieval tournament, two knights meeting at the tilt barrier with lances shattering
into flying splinters, horses at full stride, a crowded gallery of nobles under striped
awnings on one side and standing commons on the other, banners and caparisons in muted
heraldic colours, dust kicked up along the barrier, bright but overcast day, festive
energy [C-SCENE]
```

### 8.3 统治与内政

#### `V-19` 收税 · The Tax Collection
```
[S] a village green with a tax official seated behind a trestle table under a bare tree,
a wax tablet and a tally stick before him, a queue of peasants waiting with sacks and
coins, one man at the table turning out an empty purse with both hands while the official
looks away unmoved, two armed serjeants standing behind the table with hands on their
belts, flat grey daylight, quiet humiliation rather than violence [C-SCENE]
```

#### `V-20` 百姓暴动 · The Peasant Revolt
```
[S] a mob of peasants surging up a village street armed with billhooks, threshing flails,
scythe blades lashed to poles and one stolen sword, faces contorted with shouting, a
rough banner of a plain cloth on a pole, a manor gate ahead of them already smoking, the
crowd rendered as a dense mass of raised implements against a pale sky, strong upward
diagonal, ugly and unstoppable [C-SCENE]
```

#### `V-21` 游行示威 · The Procession of Grievance
```
[S] a long orderly crowd of townspeople moving through a market square, not violent but
grimly determined, walking in a mass with linked arms at the front rank, guild banners of
plain cloth held up, women and children among them, a line of nervous serjeants with
spears held horizontally holding a line across the square ahead, the two groups not yet
touching, flat grey light, the tension entirely in the gap between them [C-SCENE]
```

#### `V-22` 加冕 · The Coronation
```
[S] a cathedral interior interior at the moment of crowning, a kneeling figure at the
centre with a bishop lowering a crown onto the head with both hands, ranks of clergy and
nobles receding into the aisles, tall candles, censer smoke catching a shaft of coloured
light from a high window, deep architectural perspective converging on the crown, solemn
and vertical [C-SCENE]
```

#### `V-23` 封臣宣誓 · The Oath of Fealty
```
[S] a great hall interior, a kneeling vassal with both hands placed together between the
seated lord's two hands in the gesture of immixtio manuum, their eyes locked on each
other, a ring of witnesses standing back at a respectful distance, a clerk recording at a
side table, cool light from high windows falling on the joined hands at the exact centre
of the frame [C-SCENE]
```

#### `V-24` 贵族会议 · The Council
```
[S] a council chamber with eight nobles and clerics seated around a long table, one
standing and leaning forward with both fists on the table arguing, two others turned
toward each other in private conference, one sitting back with arms folded and eyes
closed, a map and rolls spread across the table, cold north light from a tall window,
every figure with a distinct posture and allegiance readable from body language [C-SCENE]
```

#### `V-25` 审判 · The Trial
```
[S] a hall of justice, a lord seated elevated on a dais under a canopy, a bound accused
standing below flanked by two serjeants, a clerk reading from a roll, a small crowd of
onlookers packed at the back, the composition strongly vertical with the judge high and
the accused low, hard light from one side, the accused rendered slightly smaller in scale
than the perspective strictly warrants [C-SCENE]
```

#### `V-26` 处决 · The Execution
```
[S] a public execution in a town square at dawn, a low timber scaffold with a block, a
kneeling condemned figure and an executioner with a raised axe, a priest holding a cross
at the edge of the platform, a dense silent crowd filling the square below with a few
faces turned away, thin cold light, the crowd rendered as massed grey hatching and the
scaffold left as the only clearly lit element [C-SCENE]
```

#### `V-27` 出使谈判 · The Embassy
```
[S] a formal reception, an envoy in travelling dress standing and presenting a sealed
document held out on both palms, a seated ruler receiving it with visible reluctance,
their respective retinues arranged in two opposing blocks behind them with a clear empty
aisle between, mirrored composition, cool even light, mutual distrust legible in every
face [C-SCENE]
```

#### `V-28` 签订和约 · The Treaty
```
[S] two parties at a long table in a tent, each principal setting a seal matrix into
warm wax on a document, clerks steadying the parchment, the retinues standing behind in
two blocks, one man on each side watching the other's hands rather than the document,
warm filtered light through canvas, an outwardly ceremonial and inwardly cold mood
[C-SCENE]
```

### 8.4 灾变与社会

#### `V-29` 瘟疫 · The Pestilence
```
[S] a narrow town street during plague, a cart of shrouded bodies being pulled away, a
door marked with a rough cross, a hooded figure with a cloth over the face carrying a
censer, one collapsed figure against a wall, shuttered windows all along the street, a
dog the only thing moving freely, drained desaturated palette leaning grey green, empty
and silent [C-SCENE]
```

#### `V-30` 饥荒 · The Famine
```
[S] a bare winter field with a failed crop, a gaunt family standing in the furrows, a
mother holding a listless child, a father staring at the empty ground with a spade hanging
from one hand, a bare tree with the bark stripped off at head height, crows on the branches,
low flat grey light, the horizon high in the frame pressing down on the figures [C-SCENE]
```

#### `V-31` 丰收 · The Harvest
```
[S] a harvest field in full late summer, reapers moving through standing wheat with
sickles, women binding sheaves behind them, stooks already standing in rows, a cart being
loaded, a jug being passed, children gleaning, warm golden ochre throughout with deep
umber shadows, a low sun raking across from the left, the one genuinely warm and generous
composition in the set [C-SCENE]
```

#### `V-32` 朝圣 · The Pilgrimage
```
[S] a line of pilgrims on a road with staffs and scrips, a scallop badge on one hat,
several barefoot, one being helped along, cresting a rise from which a distant cathedral
is visible small on the horizon, dust on everything, long shadows of late afternoon, the
road forming a strong receding diagonal toward the far spire [C-SCENE]
```

#### `V-33` 火灾 · The Great Fire
```
[S] a medieval town quarter burning at night, a bucket chain of townspeople running from
a well toward the flames, a timber-framed house collapsing inward with sparks fountaining
up, silhouetted figures against the fire, the upper half of the frame filled with rolling
smoke lit orange from beneath, the foreground figures in near silhouette, violent light
[C-SCENE]
```

#### `V-34` 天象异兆 · The Omen
```
[S] a night sky over a sleeping medieval town with a great comet hanging above it, its
tail drawn as long fine converging pencil strokes, townspeople in the street below in
nightclothes staring upward, one kneeling, one pointing, one covering a child's eyes, the
town rendered dark and small at the bottom fifth of the frame and the sky given everything
above, cold slate blue with the comet in pale ochre [C-SCENE]
```

---

### 8.6 第零章 · 卢顿之约（`V-35` 起）

> 序章与战事的节拍（`game_story/chapter_0/chapter_0_events.md`、`war_events.md`）。哪些 `event_id` 用哪一幅，见 `data/story/event_art.csv`。
>
> **几个变体共用一幅时，只画每个变体里都成立的东西**：
>
> - `V-61` 又一次青黄不接：只画河谷里等粮的人。
> - `V-62` 集镇里的布道：台阶上的人只见侧影，有一个变体里念布道的不是 Cassian。
> - `V-64` 葬礼：不画马、旗帜和 Ysolde。
> - `V-65` 高街上的挽歌：人群只站着听，唱与不唱各变体不同。
> - `V-66` 长矛来了：画边境上的来军，不画议会里的 Nora 和缎带。
> - `V-67` 边境失陷：只画边境上的敌军哨兵和回不去的人，不画失守的城（有一个变体里一座城也没丢），旗上不画纹章。`V-68` 边境焚毁：只画空谷仓。
> - `V-69` 长矛折返：不画任何一位指挥者，也不画打赢的战场（有一个变体里谁也没有打赢一场仗），只画守着的人和远去的敌军。
> - `V-70` 他们没有动手：对岸空无一人；面包是闲着的士兵吃掉的，不是没人吃。
> - `V-71` 战争的钱箱：不画认得出的元帅和总管（两个职位都可能已经换了人），只画关门的背影和围着钱箱的人。
> - `V-72` 北方来信：封蜡朝下，不画钱箱。
> - `V-73` 正式请愿：纸上的字看不清。`V-74` 公开阻挠：不画敌军。
> - `V-75` 王后的账房：几个变体共用一幅，画王后开门的一刻，屋里的账本、炉火和管账的人都不入画。
> - `V-76` 密谋：画阴谋本身，不画揭发的人；几个变体共用一幅，不画科琳娜夫人。
> - `V-77` 兄弟之间：桌上只有一支蜡烛，不画刀；国王拉起兜帽，看不到脸。
> - `V-78` 孤身的公爵：画他自家的空席，不画两位领主。
> - `V-79` 河谷的回答：从开着门的粮仓里往外看；台阶空着，长桌也空着，不画 Cassian，也看不出人们吃没吃饱。
> - `V-80` 章终：纸页都扣着，椅子空着，看不出这一朝结局如何。
> - `V-81` 堂姐弟：只画 Aymer 一个人，有一个变体里 Nora 已经走了。
> - `V-82` 空着的位置：只画 Nora、契约和那处没有蜡印的空位。
> - `V-84` 他们留下的东西：六个变体共用一幅，只画桌上的权杖、清单和裹着的剑，不画任何人。
> - `V-85` 儿子：来接人的有时是 Edgar，有时是老仆人，所以只画背影，看不到脸。
> - `V-86` 白布之下：桌边没有人，桌上只有一支没点的蜡烛；羊毛长袜只在一个变体里有，不画。
> - `V-87` 一双靴子：只画脱下的靴子和门外背对着的士兵，不画公爵，也不画 Aymer。
> - `V-88` 回来的人：回来的有时是王后，有时是 Brandt，有时是 Nora，所以看不到脸；只有 Nora 牵着马，不画马。
> - `V-89` 废黜：椅子空着，不画国王和公爵，也不画 Nora（有一个变体里她在窗边）。
> - `V-90` 两副马掌：鞍袋里要看得到另一副新马掌；马队旁边没有人，不画 Hale。
>
> **构图是宽带**：图画在会见窗顶端的横幅里，主体居中，上下留空。
>
> **人物外貌照抄 §2.6 的 `**外貌**` 行**（这里为长度做了压缩，但发色、年龄、衣着颜色一个都不能改），否则同一个人在立绘和事件图里会是两个人。
>
> **纹章是地图包自己的**（`assets/imagegen/arms_prompts.csv`）：本国是**红底金浑天仪**，北方女王是**红底银镰刀**，兄弟会的记号是**一捆麦子**。不要画"蓝底银塔"或"红底白鹿"，那是外来设定。

#### `V-35` 石厅的第一次御前会议 · The First Council
```
[S] the head of a long oak table in a stone hall by daylight, seen at a slight angle: a
gaunt stooped lord of seventy-one in a heavy dark brown furred gown standing at the
table's near end with his back three-quarters to the viewer, one hand flat on the oak to
carry his weight, speaking; a bearded European king of forty with short dark hair greying
at the temples, a close-trimmed dark beard, a plain gold circlet and a deep blue mantle
seated at the far head listening with both hands out of sight below the table edge; one
narrow-faced chancellor of fifty-eight in a fur-collared green gown seated between them in
profile; the rest of the council small and soft along the table behind, banners of a red
field with a gold armillary sphere hanging still in the background, quiet formal tension
[C-EVENT]
```

#### `V-36` 麦捆兄弟会 · The Brotherhood of the Sheaf
```
[S] a stone council hall lit from one tall window: a wiry sharp-featured spymaster of
thirty-seven with lank black hair in a plain brown hooded cloak leaning over the near end
of the oak table, one hand flat on a letter folded face down with a broken red wax seal on
it, the seal stamped with a bound sheaf of wheat, nothing written anywhere in the picture;
at the far end one handsome sharp-boned nobleman of forty-four in a long black gown with a broad
gold-embroidered band down the front and at the cuffs, a jewelled belt slung low and no
shoulder ornament of any kind seated back in his chair turning a ring on his finger with a
faint unconcerned smile; two other councillors small and soft between them; the long empty
table running away between the two men [C-EVENT]
```

#### `V-37` 卢顿河上的灰烬 · Ashes on the Louthton
```
[S] a small river town at dawn after a raid, two timber watermills burned down to black
skeletons with smoke rising into a pale sky, a collapsed waterwheel lying half in the
icy river, mounted soldiers riding away along the bank with hacked-out doorposts tied
behind their saddles, villagers standing silent in the mud at a distance, a bound sheaf
of wheat carved into a charred doorpost in the foreground, no bodies, no blood, cold
grey morning light [C-EVENT]
```

#### `V-38` 密探带回来的东西 · What the Spy Brought Back
```
[S] a stone study in winter light from one tall window, seen from behind the king's
shoulder so that the back of his head, his plain gold circlet and his deep blue mantle
fill the near left of the frame and his hands are out of shot: a wiry sharp-featured
spymaster of thirty-seven with lank black hair in a plain brown hooded cloak standing
before him with his head bowed low, holding out a thick ledger bound in cracked leather,
closed, in both hands so no page shows; behind them a writing desk with an inkhorn, an
iron-bound chest, a hanging on the stone wall and a cold hearth, honest and penitent
[C-EVENT]
```

#### `V-39` 奎尔的提议 · Quill's Offer
```
[S] a narrow stone corridor by low candlelight, a wiry sharp-featured spymaster of
thirty-seven with lank black hair in a plain brown hooded cloak speaking with a composed
half-smile, half his face in shadow, one open hand gesturing toward a brazier of glowing
coals as if suggesting something be burned, a bearded European king of forty with a close-trimmed dark beard and a
plain gold circlet standing in the dark at the edge of the frame listening, ambiguous and
untrustworthy [C-EVENT]
```

#### `V-40` 门口的赤足者 · The Preacher at the Door
```
[S] a small stone side chamber lit by one candle, rough masonry walls, a plank floor, a
shuttered window and a woven hanging: a lean sun-blackened man of thirty-three with wild
dark hair to the shoulders, an untrimmed beard and a coarse undyed woollen robe belted
with rope, standing barefoot at a plain table and setting down a worn ledger with one
hand, the book closed and its cover up so no page shows; a thickset grey-haired soldier of
fifty-two in a leather brigandine watching from the doorway; in the near foreground, seen
from behind, the shoulder and deep blue mantle of the seated king, his face and hands out
of shot, quiet recognition [C-EVENT]
```

#### `V-41` 偏厅里的刀 · The Knife in the Side Chamber
```
[S] sudden movement frozen in a small stone chamber, a lean sun-blackened barefoot preacher
of thirty-three with wild dark hair in a coarse undyed robe caught mid-lunge with both hands
closed around the wrist of a man in road-dirt peasant clothes, the short knife still held
high above them, a chair gone over and a candle guttering on the flagstones, a thick ledger
fallen shut beside it, men-at-arms in mail hauberks and open-faced helmets, with kite
shields, bursting in through the far door, and at the very edge of the frame the blue
sleeve and gold-banded cuff of the king's arm with the hand itself out of shot, dynamic
diagonal composition, no blood, no wounds [C-EVENT]
```

#### `V-42` 账簿 · The Ledger
```
[S] a dim study seen from across a dark oak table, a thick leather-bound ledger lying
open under one candle with a bearded European king of forty leaning over it on both
fists, his face lit from below, the pages seen at a steep raking angle so the ruled
columns read only as soft unreadable marks with no letters and no numerals anywhere, a
small blood-red wax seal bearing a silver sickle lying beside the book, a woman's fine
gold hair net beside the seal, the rest of the room lost in deep umber shadow [C-EVENT]
```

#### `V-43` 公爵的提议 · The Duke's Offer
```
[S] a vaulted stone council hall in cold grey daylight: a handsome sharp-boned nobleman of
forty-four with dark hair swept back, in a long black gown with a broad gold-embroidered band down the front and at the cuffs,
a jewelled belt slung low and no shoulder ornament of any kind,
standing at the middle of the table addressing the room with one hand closed on the high back of a chair and the other hidden
in his sleeve; in the near foreground, seen from behind over
his shoulder, the back of a bearded king's head with a plain gold circlet and a deep blue
mantle; a gaunt stooped lord of seventy-one writing with great effort at the table's far
end; the rest of the council small and soft behind, the duke holding the centre of the
composition [C-EVENT]
```

#### `V-44` 青黄不接 · The Hungry Gap
```
[S] a river valley in the last weeks before harvest, a standing green wheat field of tall thin stalks with bearded ears stretching away
under a hot pale sky, a group of thin villagers in worn wool waiting at the edge of the
field with empty sacks and a handcart, a woman holding a letter folded shut with nothing written showing, a lean
sun-blackened man in a coarse undyed robe standing barefoot among them, burned mill ruins
small in the far distance, heat haze, no maize anywhere, a mood of patience worn very
thin [C-EVENT]
```

#### `V-45` 织工的特许状 · The Weavers' Charter
```
[S] a stone audience chamber in late summer light: a lean sun-blackened man of thirty-three
in a coarse undyed woollen robe kneeling on one knee in the middle of the floor, holding up
with both hands a long parchment petition that hangs half rolled so only rows of inked
crosses and dark thumbprints show and no words at all, a bound sheaf of wheat laid on the
flagstones beside his knee; a bearded European king of forty with a close-trimmed dark
beard, a plain gold circlet and a deep blue mantle seated on a modest wooden throne facing
him with both hands on the arms of the chair; behind the kneeling man a line of millers and
weavers in plain tunics and aprons, small and soft, caps in their hands [C-EVENT]
```

#### `V-46` 囚室里的名单 · The Prisoner
```
[S] a damp stone cell lit by one hard shaft of light from a small barred window, a lean
sun-blackened man of thirty-three with wild dark hair and a coarse undyed robe sitting
barefoot on straw, writing on a sheet of cheap paper braced on his knee and turned away from the viewer so
nothing written can be seen, many finished sheets stacked face down beside him, a round-faced priest of sixty-three in an undyed habit standing
just inside the door with his hands folded, quiet and dignified, no legible writing
[C-EVENT]
```

#### `V-47` 北方的婚约 · The Northern Betrothal
```
[S] night in a king's private chamber, exactly three people in the picture and nobody else:
an olive-skinned woman of thirty-eight in a floor-length medieval gown of dark teal wool
with tight buttoned sleeves, a short fur-lined mantle clasped at the shoulder and her hair
pinned under a small embroidered cap, standing composed beside an open coffer of coin; a
bearded European king of forty with a close-trimmed dark beard and a plain gold circlet
standing over a treaty rolled shut on the table with only its heavy wax seal showing, a
silver sickle on a red field, no writing visible anywhere; and one fair-haired woman of
twenty-seven in a floor-length medieval gown of pale rose wool with long trailing sleeves,
her hair in two coiled braids under a fine gold net, alone in the open doorway behind them
with candlelight on her face, restrained emotion [C-EVENT]
```

#### `V-48` 扣下的税粮 · The Withheld Grain
```
[S] late summer at the gate of a provincial castle, a line of loaded grain carts standing
motionless in the road with the oxen unharnessed and the drivers sitting idle in the
shade, spearmen in mail hauberks and open-faced helmets over black and gold surcoats, with kite
shields, barring the road out with levelled spears, dust
hanging in the heat, long shadows, ominous stillness, no violence [C-EVENT]
```

#### `V-49` 秋收之日 · Harvest Day
```
[S] a river valley at golden hour in full harvest, ripe golden wheat being cut by a long line of
reapers with sickles, bound sheaves standing in stooks, loaded carts on the track,
watermills turning on the river in the middle distance, a small town with smoke from its
chimneys beyond, warm earned light, no maize anywhere, a crowded busy landscape [C-EVENT]
```

#### `V-50` 薄收之日 · A Thin Harvest
```
[S] a river valley in flat grey autumn light, a wide field of overripe wheat left standing
and going down in patches, three reapers working alone in a very large field, one empty
cart on the track, an idle watermill on the river, gulls on the stubble, a small town
beyond with few chimneys smoking, cold air, no maize anywhere, a landscape with too few people in it
[C-EVENT]
```

#### `V-51` 最后的清算 · The Last Reckoning
```
[S] a hands-and-candle shot across a small table in a dim study at night, the top edge of
the frame at chest height so that no face is anywhere in the picture: one bare hand
resting flat with the fingers together on a closed leather ledger, and opposite it across
the boards the hand and black-and-gold sleeve of another man with a jewelled ring, lying
still with the fingers slightly tense; a single candle in a brass stick between them; deep
umber shadow all around, no writing anywhere [C-EVENT]
```

#### `V-52` 明君之始 · A Just Beginning
```
[S] a vaulted stone council hall in bright morning light, seen down the length of the long
oak table from behind the ministers so that only their backs and fur-collared shoulders
frame the near edge: at the far end one handsome sharp-boned nobleman of forty-four in a
long black gown with a gold-embroidered band and no shoulder ornament of any kind sits
alone and rigid behind a leather ledger lying open on the oak, its pages seen at a raking
angle so the ruled columns read as unreadable marks with no letters and no numerals, his
chain of office unclasped on the table in front of him and both hands below the table edge;
two guards in mail hauberks at the door behind him; half behind a stone pillar a young man
in the same black gown watching with a still cold face, hard clear light [C-EVENT]
```

#### `V-53` 妥协之王 · The Compromising King
```
[S] an almost empty audience hall in late winter afternoon light, a lean sun-blackened
man of thirty-three in a coarse undyed robe standing upright without bowing and looking
directly at a bearded European king of forty with a close-trimmed dark beard and a plain gold
circlet seated on a modest throne, a woman from the valley beside him holding a guild book closed under her arm, nothing
written visible, dead leaves blown across the
flagstones through the open door, the two figures small in a very large room [C-EVENT]
```

#### `V-54` 铁腕之冠 · The Iron Crown
```
[S] a quiet street in a river town under an overcast sky, a column of mounted men-at-arms in mail hauberks and open-faced helmets over surcoats,
riding past newly rebuilt stone mills under banners of a red field with a gold armillary
sphere, every door and shutter along the street closed, a small child watching from
behind a half-open shutter and being pulled back by a hand on the shoulder, on the wall a
bound sheaf of wheat scratched out and a fresh one cut low down near the ground, cold
grey light [C-EVENT]
```

#### `V-55` 空库之冬 · The Empty Winter
```
[S] night and heavy falling snow before the gate of a great nobleman's town house, three
cloaked riders waiting under hanging lanterns with a different noble colour on each
saddle cloth, their breath and the horses' breath showing, one upper window glowing warm
with a figure standing black against it, deep blue and umber snow light, cold and
foreboding [C-EVENT]
```

#### `V-56` 失城 · A Town Lost
```
[S] a vaulted stone council hall at dusk, a mud-spattered dispatch rider standing at the
foot of a long oak table with his helmet under his arm, a map of a river valley spread
across the table with one small walled town on it pinned by a dagger driven into the oak,
nothing written anywhere on the map, a weather-beaten European marshal of forty-five with
iron-grey cropped hair and beard and an old white scar through one eyebrow, in a padded
oxblood arming coat over mail, leaning on his fists over the map, the other councillors
seated in shadow and turned towards the rider, a tall arched window behind them showing
a far column of smoke rising on the horizon, no banners, no bodies, no blood, cold blue
evening light as the first candles are lit [C-EVENT]
```

#### `V-57` 西境的骑兵 · Riders in the West
```
[S] a wide rolling barley country in early summer seen from a low hill, a loose band of
some thirty light horsemen in plain steel caps and travel-stained padded jacks crossing
the standing green corn at a trot towards a small timber-framed manor and its chapel
among trees in the middle distance, trampled tracks in the barley behind them, two farm
people seen from behind in the near foreground running for the cover of a hedge, empty
saddlebags and no baggage, no banners, no bodies, no blood, high pale morning light with
long cloud shadows on the fields, uneasy and still [C-EVENT]
```

#### `V-58` 新年议会 · The New Year's Council
```
[S] a vaulted stone council hall on a cold bright morning in early spring, a long oak table
with one tall chair standing empty, a European queen of thirty-six in a close-fitted deep red
gown, her hair entirely hidden under a white linen wimple with a narrow gold fillet, just
come in at a small side door with a closed account book under her arm, composed and
standing very still, at the near end of the table a gaunt stooped lord of seventy-one in a
long dark brown furred gown and a soft cap, one hand flat on the oak, the other councillors
seated and turning their heads towards the door, nothing written anywhere, pale slanting
window light, formal and uncertain [C-EVENT]
```

#### `V-59` 西境集结 · The Muster in the West
```
[S] a close view across a long oak council table by candlelight, five plain ribbons of five
different colours laid side by side on the wood, a wiry sallow man of thirty-seven with lank
black hair to the jaw, in an unremarkable brown hooded cloak over a grey doublet, setting
down the last of them, a weather-beaten knight of forty-five with short iron-grey hair, a
cropped beard and an old white scar through one eyebrow, in a padded oxblood arming coat
over mail, leaning in with his fists on the table, a few new blank silver coins beside the
ribbons, nothing written anywhere, no map, deep shadow behind them, quiet and grave [C-EVENT]
```

#### `V-60` 公主归来 · The Princess Comes Home
```
[S] a stone war room with tall windows at the end of a grey spring day, a young white
European woman of nineteen with fair sun-touched skin and close-cropped black curls, in a
short dark green riding cotehardie over hose and muddy calf boots, standing at a table with
a painted map of hills and rivers on it, pulling on her gloves and looking straight at the
viewer, behind her a gaunt stooped lord of seventy-one in a long dark brown furred gown,
seated in a carrying chair with his eyes lowered away from her, the other chairs already
empty and pushed back, nothing written anywhere, cool window light, unspoken grief [C-EVENT]
```

#### `V-61` 又一次青黄不接 · The Hungry Gap Again
```
[S] a stone watermill on a small river in high summer, tall green unripe corn standing right
up to the wall of its yard, some twenty country people waiting in the yard in a quiet line
that does not move, women in plain wool gowns, linen aprons and linen kerchiefs, old men in
short belted tunics and hoods, two children sitting on a folded empty sack, every sack in
the line empty and hanging flat, one loaded handcart covered with coarse cloth just come in
at the gate and nobody reaching for it, nobody looking at the viewer, no soldiers, no
banners, nothing written anywhere, hot white midday light with short shadows, patient and
tense [C-EVENT]
```

#### `V-62` 集镇里的布道 · Sermons in the Market Towns
```
[S] the market square of a small walled town seen from the back of a crowd, timber-framed
houses round it and a church porch at one side, a plain stone market cross on four worn
steps, on the top step a thin barefoot figure in a coarse undyed woollen robe belted with
rope, seen from the side at a distance, one arm half raised, the crowd in wool hoods, linen
coifs and kerchiefs standing quite still among baskets of corn and empty stalls, near the
viewer at the very back one stout elderly man in a dark cloak with the hood drawn up, turned
away, nothing written anywhere, no banners, no soldiers, grey morning light, hushed
[C-EVENT]
```

#### `V-63` 老人的最后一夜 · The Old Man's Last Night
```
[S] a sickroom in a stone castle in the last dark before sunrise, seen close from the side
of the bed, on the right a gaunt lord of seventy-one with thin white hair and white
stubble, in a loose white linen shirt, propped on linen pillows against a plain oak
headboard under a brown wool blanket and an old fur, his face turned to an open window at
the left, a plain wooden shutter standing wide on an empty cold sky, between window and
bed a heavy oak armchair drawn close and empty, a dark fur-edged cloak left over its arm,
a tallow candle burned nearly to the end, nobody else in the room, nothing written
anywhere, quiet cold blue dawn against one warm flame, a confession already made
[C-EVENT]
```

#### `V-64` 葬礼 · The Funeral
```
[S] a walled churchyard beside a plain stone church in bare early spring, one open grave
with a mound of fresh earth, a closed plain wooden coffin on two trestles beside it, a
stout elderly priest in a long dark cloak over a white linen surplice holding a closed
book, at the head of the grave a young white European woman of nineteen with close-cropped
black curls, in a dark green wool cotehardie and a black cloak, her hands at her sides,
looking down at the lid, across the grave from her a tall well-dressed nobleman in a black
fur-lined houppelande holding his hat, looking at her and not at the coffin, a dozen court
people in dark cloaks standing apart from one another behind them, a stone lychgate with a
small tiled roof far off at the wall, no banners, no horses, nothing written anywhere,
flat grey light, restrained and watchful
[C-EVENT]
```

#### `V-65` 挽歌 · The Lament
```
[S] a narrow medieval high street of timber-framed houses in cold mist packed from wall to
wall with townspeople standing still, in the middle a European man of thirty-one raised
above them on a cooper's block, chestnut hair curling to the collar, a neat moustache and
a soft brown feathered cap, in a parti-coloured doublet of blue and saffron, playing a
small round-backed lute, head bowed over it, close to the viewer and dark a broad
red-bearded cooper in a scorched leather apron, a small old woman in a linen kerchief with
her eyes shut, a heavy balding man with his hands closed at his chest and a tired young
mother with a sleeping child on her shoulder, every mouth closed and each looking
somewhere else, nothing written anywhere, no banners, pale late afternoon light, hushed
[C-EVENT]
```

#### `V-66` 长矛来了 · The Spears Come
```
[S] a wide autumn valley of bare stubble fields under a low grey sky, a long column of
fifteenth century infantry coming down the road towards the viewer, small in the middle
distance, men in padded linen jacks and plain steel kettle hats and sallets carrying a
dense forest of upright ash spears, archers with unstrung bows on the flank, a few riders
in plain harness at the head, canvas-covered bread carts far behind them, two plain dark
red pennons with nothing painted on them, in the near foreground a shepherd boy in a grey
wool hood standing still with his back to the viewer and his dog against his leg, dry
grass, breath in the cold air, dread without any fighting
[C-EVENT]
```

#### `V-67` 边境失陷 · The Border Lost
```
[S] dusk in early winter at a small half-frozen river, close to the viewer at the right
and seen from behind an old farmer in a patched brown wool cloak with a bundle on his
back, a small girl in a white hood holding his hand and a thin brown cow beside them,
looking across at an old low stone bridge closed with sharpened stakes and an overturned
cart, behind a small fire four foreign foot soldiers in iron kettle hats and quilted linen
jacks on watch, one plain dark red pennon with nothing painted on it, a few canvas tents,
no town in sight, no bodies, no blood, cold quiet, a thing that is over for now and not
finished
[C-EVENT]
```

#### `V-68` 边境焚毁 · The Border Burned
```
[S] the inside of a great old timber barn after a raid, seen across the whole width of the
threshing floor, quite empty, bare trodden earth and bare plank walls, at the left the
thatch gone so that pale winter daylight falls through blackened rafters, a woman in a
long grey wool gown and a white kerchief sweeping the last small handful of grain together
with a birch broom, an old farmer in a brown wool tunic and hood and close-fitting hose
sitting on a barrel with his empty hands on his knees, between them the tall open doors
and a frozen road with the ruts of carts leading away to low hills, no bodies, no fire,
quiet loss
[C-EVENT]
```

#### `V-69` 长矛折返 · The Spears Turned
```
[S] five foot soldiers of very different age and build seen close from the waist up at a
fence of sharpened stakes in early winter, an old grey-bearded man with his forehead laid
against the shaft of his spear and his eyes shut, a red-bearded man in a brown hood
laughing, a boy in an iron kettle hat looking round and not yet believing it, a man with a
bandaged head drinking from a round leather bottle, one in a kettle hat with his back to
the viewer looking out over a half-frozen river, where far off a long dark column of men
and covered carts goes away over the low hills, quilted linen jacks and wool hoods, no
battlefield, no banner, no commander, no blood, tired relief
[C-EVENT]
```

#### `V-70` 他们没有动手 · They Never Came On
```
[S] three bored foot soldiers sitting on the ground against an unused fence of sharpened
stakes in early winter, a bearded man in an iron kettle hat, a thin lad in a brown wool
hood eating, a man in a hood half asleep on his hand, dark rye bread in their hands, clean
spears leaning beside them, a grey goose walking past, at the right one last soldier seen
from behind leaning on the stakes and looking across a half-frozen river at a wide bare
hill where there is nobody at all, quilted linen jacks, close-fitting wool hose, no enemy
in sight, no weapons raised, anticlimax and stillness
[C-EVENT]
```

#### `V-71` 战争的钱箱 · The War Chest
```
[S] a dim stone council hall at night, at the left and seen from behind a broad man in a
long dark wool cloak pushing a heavy iron-studded oak door shut, farther in by the light of
one candle a small iron-bound oak chest lying on its side on a bare oak table, two plain
wavy lines burned black into its plank bottom, one round red wax seal over its lock, four
people of a royal council standing round it and looking down, a woman in a white linen
veil, a bareheaded grey-haired man, a man in a dark red wool cap with a chain of office, a
man in a plain brown gown, a horse blanket on the flagstones, nothing written anywhere, a
secret in a shut room
[C-EVENT]
```

#### `V-72` 北方来信 · A Letter from the North
```
[S] a small room panelled in dark oak in a stone castle on a grey late autumn afternoon,
its ends lost in shadow, a European woman envoy of thirty-eight, olive-skinned, with smooth
black hair pinned in a low knot under a small round embroidered grey-green cap, in a dark
teal wool gown and a short grey mantle edged with brown fur, standing with folded hands and
looking down into a low fire at the right, on the table behind her one open letter with a
broken red wax seal turned face down beside it and a candle burned down to a stub, an empty
chair, through a wide window at the left a courtyard where two servants in wool hoods rope a
wooden trunk on a cart under bare trees, nothing legible on the page, no banners, a polite
and final goodbye
[C-EVENT]
```

#### `V-73` 正式请愿 · The Formal Petition
```
[S] a stone council hall in cool spring daylight from a high window at the left, its ends in
shadow, a long bare oak table and in the middle of it on a dark red cushion one sheet of
parchment with two red wax seals set far apart at its foot, a thin nervous clerk in a plain
black gown and a white linen cap drawing back his hands, at the left a European nobleman of
forty-four with collar-length dark hair, moustache and short chin beard in a black and gold
gown leaning back with a pleasant smile, right of the clerk a noblewoman of forty-three in a
deep violet gown and brown fur with a gold net over her dark hair, her hands folded and her
eyes lowered, and at the far right a square ruddy lord of forty-nine with a sandy beard in
heavy russet wool, his arms crossed, looking away from her, nothing legible on the sheet,
everybody perfectly polite
[C-EVENT]
```

#### `V-74` 公开阻挠 · Open Obstruction
```
[S] five labourers of different ages and faces sitting in a row at the near end of a
sound old stone bridge over a brook, spades between their knees, a grey-bearded man with
a round pale floury loaf, a fair-haired boy with a piece of cheese, all bareheaded in
plain worn wool tunics, a young officer in a blue wool tunic standing on the bridge and
scratching his head over an open letter, ten more bareheaded men leaning on the parapet
with fishing lines, and at the right in the middle distance the bridge that is really
broken, a gap in the middle, fallen blocks in the water and an empty white road leading
up to it, dark trees, a willow and brown-green country under a dull late summer sky,
nothing legible on the letter, a wasted day
[C-EVENT]
```

#### `V-75` 王后的账房 · The Queen's Counting-House
```
[S] a dark cobbled street of timber houses at night, a European queen of thirty-six in a
white padded headdress with a narrow gold band and a white wimple, a plain deep red gown
with a plaited gold cord and a dark cloak, standing on the step of her family's house,
holding up the only lantern and pushing open a heavy oak door with an iron ring, her
steady face turned back over her shoulder to the man who follows her, of whom only the
hooded back is seen at the left edge, the room behind the door quite dark, no writing
anywhere, quiet and secret
[C-EVENT]
```

#### `V-76` 密谋 · The Conspiracy
```
[S] a frosty manor yard at first light on a cold clear morning, a long travelling wagon
with an arched black leather roof and its leather curtains tied down, harnessed dark
horses whose breath smokes, two bareheaded young grooms looking at the ground, a thin
old white-bearded physician in a long black gown and a black cloth cap waiting beside
the wagon with a small flat wooden case held in both hands, and at the right through an
open door a dim hall with a laid table, candles, bread and one empty chair, nobody
hurrying, nothing legible anywhere, very orderly and very cold
[C-EVENT]
```

#### `V-77` 兄弟之间 · Between Brothers
```
[S] a small bare stone chamber late at night, a heavy wooden door standing open on a
black passage, two men sitting across a worn oak table from each other, one candle in a
low iron holder between them and no other light, at the right a sharp-boned nobleman of
forty-four with lank dark hair combed back to the collar and a short dark beard, in a
tunic of black and dull gold, leaning forward with both his empty hands open on the
wood, at the left his brother in a dark blue wool gown with the hood drawn up, his face
quite hidden, a narrow gold circlet laid down on the table, quiet and unhurried
[C-EVENT]
```

#### `V-78` 孤身的公爵 · The Duke Alone
```
[S] a long dark panelled dining hall in the evening, one very long table with a creased
white linen cloth laid for twenty, wooden trenchers and pewter beakers at every place,
candles burning along the whole length of it, a long row of high-backed oak chairs, all
empty, and at the right end a sharp-boned nobleman of forty-four with lank dark hair and
a short dark beard, in a tunic parted black and dull gold, sitting alone with one hand
round a beaker and his eyes lowered, a boy in a brown wool tunic standing beside him
with a big pewter wine jug and nobody to pour for, nothing broken and nobody angry, very
quiet
[C-EVENT]
```

#### `V-79` 河谷的回答 · The Valley's Answer
```
[S] the square of a small valley market town in grey early spring light, seen from
inside a dark stone grain store through its big heavy oak door that stands open, iron
bands and an old key on the door's inner side, a rough stone wall going into the dark at
the right, outside an old stone market cross on worn steps, quite empty, a bare trestle
table beside it with nothing on it, a few poor townspeople in plain belted wool gowns,
the women's down to the ankle, with hoods and linen kerchiefs, standing by the cross and
looking toward the door, low crooked timber houses and bare trees, nobody speaking,
still and undecided
[C-EVENT]
```

#### `V-80` 章终 · The Chapter's Close
```
[S] a long heavy dark oak table in a bare stone room in low grey morning light from one
tall narrow window, five sheets of old parchment laid side by side on it, blank sides
up, a bone needle and a ball of waxed thread and a coil of dark red linen tape beside
them, a candle end and an ink pot with two quills, one high-backed oak chair behind the
table, empty, nobody in the room, orderly and quiet, the end of a long piece of work
[C-EVENT]
```

#### `V-81` 堂姐弟 · Cousins
```
[S] a big bare stone council chamber in cold grey morning light, seen across the end of
a long bare oak table with empty chairs, a slight pale young man of eighteen in a plain
dark russet wool gown standing alone in the middle of the floor, very straight, his
hands clasped hard before his belt, frightened and trying not to show it, a tall heavy
door standing open on a passage behind him, no guards, nobody else in the room, tense
and quiet
[C-EVENT]
```

#### `V-82` 空着的位置 · The Empty Place
```
[S] exactly one woman in the picture, nobody else, seen at the level of a table top in a dim
stone council room by soft grey daylight from a window on the left: a young woman of nineteen
with very fair skin and faint freckles, light grey eyes, straight dark brows and short loose
tousled black hair with a ragged fringe, bare-headed, in a dark green wool tunic with a small
standing collar and a row of small round buttons, her chin on her folded arm on the table, her
eyes on the row of seals before her. Along the table in front of her, right across the picture,
lies the foot of a long old cream parchment, and on it a row of round wax seals, dark red, dull
green and brown, each as big as a walnut, on short plaited cords. In the middle of the row one
place is empty, a wide gap where no seal and no cord lies, and her forefinger rests on the bare
parchment in it. No writing. The background loose brown shadow. Quiet and intent
[C-EVENT]
```

#### `V-83` 公开叛乱 · Open Revolt
```
[S] a plain bedchamber of a great house at first light, close to us a dark oak table
with one candle burning in an iron holder, a sheet of parchment covered in close writing
and a clean white quill laid across it, behind it an oak bed with the covers thrown back
and a dark blanket half fallen to the floor, nobody in it, an empty oak chair with a
rush seat drawn up close to the pillow, pale summer clouds painted on the ceiling and
the upper wall, nothing legible on the sheet, still and uneasy
[C-EVENT]
```

#### `V-84` 他们留下的东西 · The Things They Left
```
[S] a long heavy dark oak council table in a bare stone room in grey morning light, seen
from its side, lying far apart on it a short turned wooden baton with brass ends across
a folded sheet, a household list on old parchment, and a sword wrapped from end to end
in a plain undyed cloth tied with cord, three high-backed oak chairs behind the table
pushed in close and empty, one more at each end, a small old window with leaded panes
deep in the wall at the left, nobody in the room, quiet and orderly
[C-EVENT]
```

#### `V-85` 儿子 · The Son
```
[S] a wide walled castle yard on a cold grey day, an old servant in a plain brown wool
gown and a hood standing with a saddled brown horse that has no rider, a dark fur cloak
hanging folded over his arm, seen from behind so that his face is hidden, one small
upper window of the tower before him lit by a dim warm candle, wet cobbles and trodden
earth, nobody else in the yard, waiting
[C-EVENT]
```

#### `V-86` 白布之下 · Under a White Cloth
```
[S] a wide wet meadow under a low grey sky, a small folding table and two low wooden
stools standing alone in the wind-bent grass, one unlit candle lying on its side on the
table, a plain white cloth tied to a rough pole beside them and blown hard sideways, far
off on a low ridge the small round tents and upright spears of an army, nobody at the
table, damp and hushed
[C-EVENT]
```

#### `V-87` 一双靴子 · A Pair of Boots
```
[S] the inside of an old dark timber barn in cold morning light, a big open grain sack
on the straw and beside it a pair of worn soft brown leather boots standing side by
side, nobody there, the door wide open on a pale grey field where three soldiers in
plain iron kettle hats, belted tunics and tight hose stand with their spears and their
backs turned, quiet
[C-EVENT]
```

#### `V-88` 回来的人 · Those Who Came Back
```
[S] the gate of an old stone castle on a grey evening, one person in a long plain hooded
robe coming in through the open arch alone and on foot, small in the middle of the
picture, the face hidden in the shadow of the hood and the hands empty, a muddy road and
bare trees behind, a sentry in a quilted jacket and an iron kettle hat standing very
straight beside the gate with his spear upright, no horse, quiet
[C-EVENT]
```

#### `V-89` 废黜 · Deposition
```
[S] a bare stone council chamber in pale noon light, a high-backed oak chair standing
empty in the middle behind a bare dark oak table, a plain thin gold circlet lying on the
table before it, three men on either side in long plain wool cloaks, all on their feet
with folded hands and bent heads, looking at the floor, a heavy oak door standing open
at the right on a stone stair and grey daylight, silent and ashamed
[C-EVENT]
```

#### `V-90` 两副马掌 · Two Sets of Shoes
```
[S] an open timber forge with a thatched roof at dusk, a coal fire glowing red inside
it, a bearded smith in a linen cap and a leather apron holding the lifted front hoof of
a saddled brown horse and nailing on a shoe, more new iron horseshoes sticking out of
the leather bag behind its saddle, a long row of fine riding horses tied to a rough
wooden rail beside it and going out of the picture, nobody with them, dull fields and
low dark hills under a heavy sky, no arms and no badges, quiet and uneasy
[C-EVENT]
```

### 8.7 随机事件（`V-91` 起）

> 每月随机事件和派系请愿的图。场景原文在 `game_story/RANDOM_EVENTS.md`，触发和选项在 `data/story/events.csv`、`event_choices.csv`。一件事件一幅，四份请愿（EV-37 到 EV-40）合用 `V-109`。画法、宽带构图、不出现文字和纹章，都照 §8.6 的头注。
>
> **只画国王回答之前的那一刻，而且要对每个选项都成立**。这些事件一朝里会反复出现，所以取安静的一刻，不取最热闹的一刻：
>
> - **坐在某个职位上的人可以换，所以认不出是谁**：`V-92` 的总管、`V-94` 的元帅、`V-95` 的大法官、`V-109` 的请愿人，只给背影、一只手臂或阴影里的脸，不照抄 §2.6 任何人的外貌。
> - **国王不入画**：他就是看画的人。`V-105` 里有一个选项是他根本没去打猎，所以也不画他的随从和坐骑。
> - `V-91` 送来的鹅：两只都活着，还没有人接。
> - `V-93` 黎明的决斗：决斗还没有打，也可能不会打，只画前一天傍晚量场地和下注的人，不画决斗的两个人。
> - `V-96` 盐路上的强盗：强盗不露面，只有横在路上的树。
> - `V-97` 双头小牛：活着，是一头温顺的小牛，不是怪物。
> - `V-98` 塌了的桥：没有淹死的人；淹死的牛不入画，只见轭的一边空着。
> - `V-99` 无主的货：东西都还在滩上，既没有归国王，也没有还给失主。
> - `V-101` 神父的手稿：不画神父，也看不出写的是虔诚还是异见。
> - `V-102` 提亲：不画要结婚的人，信里没说是谁。
> - `V-103` 国王的替身：他学的是国王，所以一身都是假的：草编的冠，马毯做的披风。
> - `V-106` 愚人节：节还没有办，也可能取消，所以宝座空着，小丑坐在台阶上。
> - `V-107` 学者使团：印刷机裹在油布里，没有拆开。使者只见背影。
> - `V-108` 战酋的传令官：罩袍是借来的，不合身，上面没有任何图案。
> - `V-109` 四份请愿：有的带来一张纸，有的是一只篮子，有的是一本旧书，所以什么都不画出来，只画议事厅门外等着的人。
>
> **十九幅的对照**。画法一栏："历史"是 `STYLE_CORE_event_history.txt`，"粗"是给破旧衣着的 `STYLE_CORE_event_rough.txt`（出图流程，"Acts II and III"）。

| 编号 | 事件 | 地点 | 时辰与光 | 人数 | 画法 |
|---|---|---|---|---|---|
| `V-91` | EV-01 | 大厅，从侧面的低廊看 | 正午，一道日光横在地上 | 1 人和远处约 30 人 | 历史 |
| `V-92` | EV-02 | 议事厅，从门口看 | 下雨的灰色上午，窗光 | 6 | 历史 |
| `V-93` | EV-03 | 城堡墙下的草地 | 日落以后的天光 | 5 | 历史 |
| `V-94` | EV-04 | 议事桌的一头，近景 | 晴天，一小块阳光 | 4 和一只手臂 | 历史 |
| `V-95` | EV-05 | 宝座脚下，低视角 | 午后的侧窗光 | 3 | 历史 |
| `V-96` | EV-07 | 海崖上的路 | 夕阳贴着海面 | 3 | 历史 |
| `V-97` | EV-08 | 农家牛棚 | 夜里，一盏角灯 | 4 | 粗 |
| `V-98` | EV-09 | 河上的新木桥 | 雨后的清晨 | 2 人和远处几人 | 粗 |
| `V-99` | EV-11 | 冬天的海滩 | 乌云下的一线低日 | 3 | 历史 |
| `V-100` | EV-12 | 矿井深处 | 一盏油脂灯 | 3 | 粗 |
| `V-101` | EV-13 | 修院回廊 | 清早的冷光 | 3 | 历史 |
| `V-102` | EV-14 | 木板墙的小厅 | 傍晚前的斜光 | 2 | 历史 |
| `V-103` | EV-15 | 酒馆 | 夜里，台边一排脂烛 | 1 人和约 15 人 | 粗 |
| `V-104` | EV-16 | 都城的城墙上 | 深夜，彗星 | 7 | 历史 |
| `V-105` | EV-17 | 秋天的树林 | 晨雾里的一束光 | 5 | 历史 |
| `V-106` | EV-20 | 宝座的台阶 | 冬夜，炉火 | 1 | 历史 |
| `V-107` | EV-29 | 城堡院子 | 雨天，平光 | 5 | 历史 |
| `V-108` | EV-30 | 荒原上的边境哨所 | 大风的白天，云影 | 3 | 历史 |
| `V-109` | EV-37 到 EV-40 | 议事厅门外的过道 | 门缝里漏出的一道光 | 6 | 历史 |

> `V-58`~`V-70` 用过的：议事厅的白天和烛光、地图室、磨坊院子、集市、病房、墓地、雾里的高街、山谷里的行军、结冰的河、谷仓、战后的田、空营地。这里只有 `V-92` 和 `V-94` 又进了议事厅，一幅只看斗篷，一幅只看鸟。

#### `V-91` 送来的鹅 · A Gift of Geese
```
[S] the great hall of a castle at noon, seen from the side from a low gallery, very long and
almost bare, one farmer alone in the middle of the stone floor walking up the length of it from
left to right, half the height of the picture, with empty floor all round him, a stocky man of
fifty in a mended undyed wool tunic pulled on over the head and belted with rope, no buttons,
no collar, wool hose and muddy ankle shoes, his wool hood pushed back, one large white living
goose held firmly under each arm, a single broad bar of sunlight from a high window at the left
lying across the floor just where he walks and catching the two white birds, along the far wall
some thirty court people in long dark gowns, small and only loose shapes in the brown
half-dark, standing still with their heads turned to him, a few pale straws and wet footprints
behind him on the flags, both ends of the hall lost in shadow, no banners, nothing written
anywhere, a held breath, comic and touching
[C-EVENT]
```

#### `V-92` 总管的新斗篷 · The Steward's New Cloak
```
[S] a council room on a grey rainy morning, seen from just inside the door, in the middle of
the picture a person standing with their back to us and the hood up so that neither face nor
hair is seen, in a new floor-length cloak of heavy dark green wool, one side of it thrown back
over the shoulder to show a whole lining of pale grey and white squirrel fur, the one light
from a window at the left falling on that fur and on little else, beyond at a plain oak table
five councillors in worn dark wool gowns, a lean old man holding the hem of the cloak between
two fingers and bending to look at it, a stout man studying the frayed edge of his own sleeve,
a tall man looking down at the table with his lips pressed together, two others in the shadow
leaning towards each other, a squat pewter inkwell and closed account books on the table,
nobody looking at the viewer, no jewels, no badges, nothing written anywhere, polite silence
[C-EVENT]
```

#### `V-93` 黎明的决斗 · Duel at Dawn
```
[S] a close-mown green under a high castle wall just after sunset, four short wooden stakes
marking out a square in the grass with a cord run between three of them, a groom in a plain
brown wool tunic and hood kneeling to knock in the last stake with a mallet, a single long
leather glove lying in the grass in the middle of the empty square, at the left by a low stone
wall four courtiers of different ages in long wool gowns and soft hats standing close together,
one counting small silver coins into the upturned hat another holds out, the third looking over
his shoulder towards the castle, the fourth, elderly, with his arms folded, watching the groom,
the last light of the sky pale and cold on the glove and on the coins, the wall and one dark
yew behind them almost black, no swords, nobody fighting, no banners, nothing written anywhere,
idle and a little ashamed
[C-EVENT]
```

#### `V-94` 元帅的鹦鹉 · The Marshal's Parrot
```
[S] a close view across the end of an oak council table on a clear day, one small patch of sun
from a window at the left, and in it a bright green ring-necked parakeet with a red bill
perched on a thick leather hawking glove, the arm in a plain padded brown wool sleeve coming in
from the right edge of the picture and the person it belongs to out of the frame, the bird with
its head on one side and its bill a little open, beyond the table in the half-dark three
councillors, a heavy bald man leaning forward with his chin on his fist and delighted, a
long-faced grey man sitting quite still as if he had just heard his own words, a young clerk
biting back a smile, and apart from them against the wall somebody in a plain dark hooded cloak
with the face in shadow, a few nutshells on the bare wood, no cage, nothing written anywhere,
funny and slightly dangerous
[C-EVENT]
```

#### `V-95` 只有一个人的请愿 · A Petition of One
```
[S] the foot of a throne seen from low down beside it, only the end of its dark carved oak arm
showing at the right border of the picture, on the lowest stone step in the middle a very small
old widow of seventy on her knees, in a patched black wool gown gone brown with age and a clean
white linen kerchief pinned under the chin, bare chapped hands, holding up two short notched
hazel tally sticks side by side, her face lifted and stubborn, the afternoon light of one side
window falling on the kerchief and the sticks, two paces behind her a young herald in a plain
dark tunic stopped in mid-step with one hand half out, come too late, at the left edge the back
and shoulder of an official in a long black gown and a flat cap, standing very stiff, face not
seen, the hall behind them brown shadow with no one clear in it, no guards, no arms, nothing
written anywhere, quiet and stubborn
[C-EVENT]
```

#### `V-96` 盐路上的强盗 · The Salt Road Bandits
```
[S] a narrow cart road along the top of a sea cliff at sundown, a freshly cut pine trunk lying
right across it with its boughs still on, in front of the tree three merchants come to a halt
with a string of five laden packhorses, tied head to tail and carrying canvas panniers crusted
white at the seams, the foremost merchant, a broad man of fifty in a long rust-coloured wool
gown tucked up into his belt and a travelling hat, on foot with one hand raised to stop the
others, the second holding the lead horse by its halter and looking up at the empty bracken
slope above the road, the third, the youngest, already looking back the way they came, a low
red-gold sun over the sea at the left lighting the white canvas and the pale cut end of the
trunk, the slope above in deep shadow and nobody to be seen on it, no weapons, no ship, nothing
written anywhere, wind, a silence that is too long
[C-EVENT]
```

#### `V-97` 双头小牛 · The Two-Headed Calf
```
[S] the inside of a low timber byre at night, lit by one small horn lantern, a newborn brown
and white calf lying folded in the straw with two heads side by side on one broad neck, both
small and perfectly gentle, one asleep and one with its dark eyes open, wet curled hair, an
ordinary living animal and no monster, a farm wife of forty kneeling beside it with her arm
along its back, in a coarse grey wool gown with the sleeves pushed up, a sacking apron and a
stained linen kerchief, no buttons, no collar, a barefoot boy of eight in an undyed wool tunic
holding the lantern close in both hands and staring, the mother cow a big warm shape behind
them turning her head, over the half-door in the dark two old neighbours in patched wool hoods,
one crossing himself and one only curious, everything beyond the lantern black, no blood,
nothing written anywhere, tender and uneasy
[C-EVENT]
```

#### `V-98` 塌了的桥 · The Bridge That Fell
```
[S] a brown river running high on a clear morning after rain, a new bridge of pale raw timber
across it with its middle gone, both broken ends hanging over the water, a two-wheeled cart
lying nose down in the shallows below the gap with fat sacks of raw wool still roped to it and
one sack drifting away, on the near bank a carter soaked to the chest, a gaunt man of sixty in
a torn undyed wool tunic pulled on over the head, barefoot, no buttons, no collar, standing
with his arm over the neck of one wet red ox that still wears a double yoke, the other half of
the yoke empty, above him on the broken end of the bridge the builder alone, a square man of
forty in a leather apron over a grey wool tunic and a linen coif, a roll of parchment hanging
in his hand, looking at the split end of a beam that is much too thin, the early sun from the
left on the pale new wood, a few country people small and dim on the far bank, no bodies,
nothing written anywhere, an awkward question
[C-EVENT]
```

#### `V-99` 无主的货 · The Unclaimed Cargo
```
[S] a wide grey winter beach at low tide after a storm, a round-bellied two-masted merchant
ship of the fifteenth century lying over on her side far down the sand with her rigging
hanging, nearer to us above the line of weed a row of salvaged goods, bales sewn in waxed
canvas and two small iron-bound chests with their lids shut, one bale burst open and a long
fold of crimson silk spilled from it on to the wet sand, in front of it a merchant of
fifty-five on his knees, in a long blue wool gown that was once a good one, torn and stiff with
salt, bareheaded, his open hands lying on his thighs, not touching the silk, two coast watchmen
in plain quilted linen jacks and wool hoods standing a little way off, one leaning on a staff
and looking at him with pity, one looking out to sea, one low streak of sun under heavy cloud
from the left touching the silk and the kneeling man, no bodies, no flags, nothing written
anywhere, cold and very still
[C-EVENT]
```

#### `V-100` 一脉白银 · A Vein of Silver
```
[S] deep in a narrow mine working hacked by hand, three miners crowded at the end of it round a
hole just broken in the rock, one small open tallow lamp held up by the oldest, a wiry man of
sixty with a grey stubbled face, and in its light a crooked vein of raw silver as wide as a
hand running up the broken wall, dull white and grey threads in dark stone that catch the
flame, not glowing, no crystals, a thick-set man of thirty with an iron hammer hanging
forgotten in his fist, a thin lad of sixteen touching the vein with two fingertips, all three
in short filthy undyed wool tunics with tight pointed wool hoods and a leather apron tied on
behind over the seat, no buttons, no collar, no helmets, rock dust on their faces, a short iron
pick and a wicker basket of rubble at their feet, rough pit props going back into complete
blackness, nobody speaking, nobody smiling yet, nothing written anywhere
[C-EVENT]
```

#### `V-101` 神父的手稿 · The Chaplain's Manuscript
```
[S] the corner of a plain stone cloister in the first cold light of a morning, three young
students for the priesthood in long black wool gowns and close black caps, two sitting pressed
together on the stone bench under the arcade over a thin unbound booklet of sewn sheets, one of
them a big fair fellow following the lines with a finger and his lips moving, the other small
and dark with a hand over his mouth, shocked or laughing, the third, tall and freckled,
standing at the pillar with his back half to them and keeping watch down the long empty walk, a
breviary shut under his arm, pale light from the open garth at the left on the pages and on two
of the faces, the vaulted walk behind them going away into shadow, the pages only grey strokes
that cannot be read, no older priest, nothing written that can be read, whispering
[C-EVENT]
```

#### `V-102` 提亲 · An Offer of Marriage
```
[S] a small panelled chamber late in the afternoon, exactly two people in it, at a table in the
middle a merchant's man of sixty, stout and patient, in a good plain mulberry wool gown edged
with brown fur and a black draped hood, lifting a linen cloth away from a table ship of wrought
silver, a hand's length high with a silver mast and sail, beside it four fat leather money bags
with their necks tied, at the far right a noble in a long black gown standing at the window
with his back to the table and to us, one hand closed hard round a pair of gloves behind him,
his face not seen, long low sun from the left on the silver ship and on the merchant's careful
hands, the panelling behind gone brown and dark, an empty chair pushed between the two of them,
no women, no papers, nothing written anywhere, very civil and quite hopeless
[C-EVENT]
```

#### `V-103` 国王的替身 · The King's Double
```
[S] a crowded low-beamed tavern at night, a row of tallow candles along the edge of three
planks laid on barrels, on the planks one actor sitting on an upturned tub as if it were a
throne, a lean man of forty with a false black beard of horsehair tied on with string, a crown
plaited out of straw and an old blue horse blanket for a mantle, his back very straight and his
face grave, slowly rubbing a brass curtain ring on his finger, below him some fifteen people
from behind and from the side, a fat alewife with a jug on her hip, a toothless old porter
wheezing with laughter, a weaver standing on a bench to see, a carter wiping his eyes, in
patched wool tunics, hoods and linen kerchiefs, no buttons, no collars, and at the very back by
the door two men in much too good dark cloaks with the hoods pulled forward, one of them
shaking with laughter, the candles lighting the actor from below and the nearest faces, the
rest smoky black, no real crown, nothing written anywhere, fond mockery
[C-EVENT]
```

#### `V-104` 彗星之夜 · Night of the Comet
```
[S] the walk on top of a town wall in the middle of a clear night, below it the crowded slate
roofs and one square church tower of a sleeping town, low in the sky a single comet, a small
white head with a long faint curved tail, still and not falling, along the parapet seven people
come up in cloaks thrown over their linen shifts, seen from behind and from the side, an old
man in a linen coif counting on his fingers, a mother with a baby wrapped in her shawl, a
watchman in a kettle hat who has put his lantern down on the stones, a priest with his hood up,
two boys leaning far out over the wall, and one woman who has turned from the sky to look at
the others, the comet's thin cold light on the tops of the heads and on the wall, the one warm
spot the lantern on the ground, everything else deep blue-black, no lightning, no fire, nothing
written anywhere, small and quiet under it
[C-EVENT]
```

#### `V-105` 出了事的围猎 · The Hunt Gone Wrong
```
[S] an old oak wood in autumn mist early in the morning, a ragged line of five huntsmen across
a clearing deep in brown bracken, in short dark green and brown wool tunics, hoods and long
plain leather boots, each with a stout boar spear with a crossbar, and in the middle of the
line a gap where one man has been knocked sitting into the bracken with his spear lying beside
him, in that gap a great black wild boar standing alone with its head low and steam rising from
its back, for this one moment not moving, a single shaft of pale sun from the left falling on
the wet bristles and the breath, the nearest huntsman turning with his mouth open, another
holding two straining hounds by the collar, the farthest only a shape in the mist, no horses,
no nobles, no crown, no blood, nothing written anywhere, one long second
[C-EVENT]
```

#### `V-106` 愚人节 · The Feast of Fools
```
[S] the end of a great hall late on a winter night, exactly one person in it, a jester of about
forty-five sitting on the lowest step below an empty throne, thin and tired-eyed, in a worn
parti-coloured tunic of faded red and yellow wool, one leg of his hose of each colour, his hood
with its two ass's ears and little bells pushed back off cropped grey hair, his elbow on his
knee and his chin on his fist, looking up sideways at the tall plain oak chair as a man looks
at a horse he may be asked to ride, a big pewter wine jug standing on the step by his foot, an
old grey hound asleep against him, the light of a low fire from the left on his face, the bells
and the jug, the throne above him half in the dark, a little snow lying on the sill of a high
black window, no crown, no guests, nothing written anywhere, wry and warm
[C-EVENT]
```

#### `V-107` 学者使团 · An Embassy of Learned Men
```
[S] a cobbled castle yard in steady rain, a train of three covered carts drawn up in it, at the
tail of the first cart three carters in soaked wool hoods and tunics easing a tall heavy thing
down two planks, taller than a man and wrapped all round in dark dripping oilcloth and cord,
one corner of the cloth blown back from the foot of a massive oak post and the end of a great
wooden screw, a bearded scholar in a long black gown and flat cap hurrying beside it with both
hands held out for fear they should drop it, to the right a second learned envoy in a long grey
travelling gown seen from behind, bowing very correctly towards a dark doorway in which nobody
can be made out, the even light of the wet sky shining on the oilcloth and the puddles, castle
walls going up into the rain, no soldiers, no banners, nothing written anywhere, courteous and
curious
[C-EVENT]
```

#### `V-108` 战酋的传令官 · A Herald from the Warchief
```
[S] a small timber gatehouse with a palisade on a bare brown moor, a windy day with cloud
shadows running over wide empty hills, a single rider stopped before the closed bar of the
gate, a big raw-boned young man with long red-brown plaits, sitting very upright on a shaggy
hill pony, over his rough wool tunic a herald's tabard made for somebody much smaller, faded
blue and buff cloth in plain halves with nothing painted on it, pulled tight across the
shoulders and flapping, holding out in front of him in both hands a rolled letter with a plain
wax seal, two border guards in dented kettle hats and patched quilted linen jacks behind the
bar, the elder scratching his neck and looking at the tabard, the younger looking past the
rider at the empty road, one patch of sun from the left on the rider and the letter, the hills
behind dark, no army, no flag, nothing written anywhere, solemn and slightly absurd
[C-EVENT]
```

#### `V-109` 请愿 · A Petition
```
[S] a vaulted stone passage outside a council chamber, almost dark, one heavy oak door in the
middle standing a hand's breadth open and a single blade of cold daylight falling through the
gap across the flagstones, six people of the court waiting before it, seen from behind and from
the side and none of their faces clear, a broad old lord in a long furred gown, a slight man in
a merchant's plain dark gown with a purse at the girdle, a tall woman in a white linen veil, a
young knight in a short dark wool tunic without sword or armour, a clerk in black, and in front
of them all somebody in a dark mantle with one hand lifted to the door and not yet knocking,
two of them sharing a glance, one looking at the floor, the light touching only the raised
hand, the veil and the edge of a sleeve, nobody carrying anything that can be seen, no guards,
no badges, nothing written anywhere, resolved and uneasy
[C-EVENT]
```

## 9. UI 框架件 `U-`

> `U-01`~`U-19` 是一套羊皮纸界面件的描述，没有一件进了游戏：战争桌的皮革、羊皮纸和布在 `ui_material_prompts.csv`，标题画面的画框在 `title_frame_prompts.csv`，蜡封在 `table_prop_prompts.csv`。装进游戏的是 §9.1。
>
> **可拉伸的件做成九宫格**：四角能互换，中间能无痕重复。所以条目里不能出现 `irregular hand-cut edges`、`deckled edge`、`hand-drawn edge` 这类词。
>
> **底色是中性灰，不是纸色**：界面件本身就是一张纸，底色再是纸色就抠不出来。
>
> | 类 | 条目 | 怎么跑 |
> |---|---|---|
> | 可拉伸 · 方 | `U-01` `U-02` `U-12` | `--style-file STYLE_CORE_ui_vellum.txt`，画幅取默认的 `[C-UIPIECE]` |
> | 可拉伸 · 长条 | `U-03` `U-04` `U-07` | 同上，加 `--canvas C-UIWIDE`：方画幅里长条没有可打斜面的边 |
> | 独立物件，不拉伸 | `U-09` `U-15` `U-16` `U-17` | 彩铅核，`--canvas C-ICON`（`U-15`、`U-17` 用 `C-UIWIDE`）：`ui_vellum` 核会把它们压成平板 |
> | 满屏画框 | `U-19` | 彩铅核，`--canvas C-FRAME`，出完过 `post.py --tone`；中间画满，不留黑 |
> | 不出图 | `U-05` `U-06` `U-08` `U-10` `U-11` `U-13` `U-14` `U-18` | 几何形由代码画，又准又能随时改色（纹章盾是 `scripts/ui/heraldic_shield.gd`）；按钮的按下和禁用由常态调色得到，模型分不出这种差别 |

| ID | 对象 | Prompt 主体（前接 `[S]`，后接 `[C-UIPIECE]`） |
|---|---|---|
| `U-01` | 主面板 | `a rectangular panel of pale vellum with straight true edges, a fine double-ruled umber border inset evenly from the edge, small matching foliate ornaments at the four corners only, the entire centre left as plain empty vellum` |
| `U-02` | 次级面板 | `a smaller plain vellum panel with a single thin ruled border set evenly inside a straight clean edge, no ornament at all, the centre completely empty` |
| `U-03` | 卷轴条 | `a horizontal strip of vellum with both ends rolled into tight scrolls around thin turned wooden rods, the long flat centre span left blank and perfectly even in height` |
| `U-04` | 按钮 · 常态 | `a rectangular tab of stiff vellum with a fine ruled edge and a raised bevel indicated by even shading along the top and left, straight edges, centre plain` |
| `U-05` | 按钮 · 按下 | `the same rectangular vellum tab pressed inward, the bevel shading inverted to the bottom and right, slightly darker overall, straight edges, centre plain` |
| `U-06` | 按钮 · 禁用 | `the same rectangular vellum tab in flat pale grey umber with no bevel shading and a faded edge, straight edges, centre plain` |
| `U-07` | 标签页 | `a vellum index tab with straight sides, a squared outer edge, a fine ruled outline and a small leather lacing hole at one side, blank face` |
| `U-08` | 分隔线 · **代码绘制** | `a slender horizontal rule consisting of a fine umber line with a small centred diamond lozenge and two tiny opposing leaf forms, symmetrical` |
| `U-09` | 角饰 | `a single foliate corner ornament of curling acanthus in raw umber with one verdigris accent leaf, drawn for the top-left corner, its two straight outer edges meeting at a true right angle` |
| `U-10` | 头像框 · 平民 · **代码绘制** | `a plain circular frame of a single thin umber ruled line, the interior empty` |
| `U-11` | 头像框 · 贵族 · **代码绘制** | `a circular frame of a double ruled line with a narrow band of evenly repeating foliate scroll between the rules and four small bosses at the cardinal points, interior empty` |
| `U-12` | 头像框 · 王室 | `an ornate circular frame drawn as flat inked vellum ornament, a double rule enclosing a dense band of evenly repeating interlaced foliage, four small jewelled bosses and a small open crown cresting the top, interior empty` |
| `U-13` | 进度条 · **代码绘制** | `a long narrow horizontal trough drawn as a double ruled channel with evenly spaced tick divisions along its length, the interior left entirely empty` |
| `U-14` | 滚动条 · **代码绘制** | `a slender vertical channel with a small oval sliding thumb rendered as a polished bone bead, drawn simply` |
| `U-15` | 提示气泡 | `a small vellum slip with one softly torn edge and a slight curl at one corner, the face completely blank` |
| `U-16` | 蜡封印章 | `a round blob of deep oxblood sealing wax with irregular squeezed edges and a pressed intaglio device of a blank shield` |
| `U-17` | 缎带标题条 | `a horizontal banderole ribbon of vellum, each end folded sharply back on itself and cut into a deep V-notched swallowtail point, the broad flat centre band between the folds left completely blank and even in height` |
| `U-19` | 主菜单画框 | `a deliberately asymmetric illuminated border. A handsome middle-aged crowned king occupies the BOTTOM LEFT corner alone — a strong-jawed man of about forty-five, short dark hair greying at the temples under a gold circlet, a close-trimmed beard, seated and turned three-quarters, his head tilted up and back so that he looks UP the diagonal, one small carved chess piece held between finger and thumb at chin height, brow drawn, deep in thought — his head reaching no higher than the middle of the frame. A much older grey-bearded lord occupies the TOP RIGHT corner alone, seated high with his chin resting on his hand, his head close to the top edge, looking back down at the younger man. There is no table, no board, no chessboard anywhere in the frame — only the two men, the single piece in the king's hand, and the ornament. The top left corner and the bottom right corner hold nothing but vine scrollwork and a heraldic lion. A small open crown at the top centre` | 主菜单画框 | `a deliberately asymmetric illuminated border. A young clean-shaven crowned lord occupies the BOTTOM LEFT corner alone, seated low and leaning forward on one elbow, his head reaching no higher than the middle of the frame. A much older grey-bearded lord occupies the TOP RIGHT corner alone, seated high with his chin resting on his hand, his head close to the top edge. The two look steadily at each other along the diagonal across the empty middle, two players caught between moves. There is no table, no board, no chessboard and no game pieces of any kind anywhere in the frame — only the two men and the ornament. The top left corner and the bottom right corner hold nothing but vine scrollwork and a heraldic lion. A small open crown at the top centre` | 主菜单画框 | `a deliberately asymmetric illuminated border. A young clean-shaven crowned lord occupies the BOTTOM LEFT corner alone, seated low over a chessboard on the table in front of him, his head reaching no higher than the middle of the frame. A much older grey-bearded lord occupies the TOP RIGHT corner alone, seated high with his own carved pieces before him, his head close to the top edge. The two look at each other along the diagonal across the empty middle. The top left corner and the bottom right corner hold nothing but vine scrollwork, a heraldic lion and a few scattered carved chess pieces. A small open crown at the top centre` | 主菜单画框 | `a young crowned lord seated in the LOWER LEFT corner and a much older bearded lord seated in the UPPER RIGHT corner, the two of them playing one long game of chess against each other diagonally across the empty middle of the frame, each leaning over the chessboard on the small table before him and looking toward the other, the young one clean-shaven in a bright mantle and the old one grey-bearded and heavy-browed, both worked into the border ornament rather than staged as a scene, the rails between them filled with running vine scrollwork, a heraldic lion in the upper left corner and another in the lower right, a small open crown at the top centre` | 主菜单画框 | `two seated medieval lords facing one another across one single chessboard standing in the middle of the bottom rail, one lord to the left of that board and one to its right and no other board anywhere, both drawn small and absorbed into the border ornament rather than staged as a scene, the side rails filled with running vine scrollwork, a heraldic lion at each of the two top corners, a small open crown at the top centre` |
| `U-18` | 空白纹章盾 · **代码绘制** | `an empty heraldic shield of classic heater shape with a fine umber outline and a very subtle interior shading suggesting slight convexity, the field left entirely blank for programmatic colouring` |

### 9.1 密函板 · Missive board

> **用途**：MISSIVE 标签打开的信件板（`MissiveScreen`）和飞向它的蜡封信封（`EnvelopeFlight`）。`install_map_art.py missive` 按 `assets/imagegen/missive_art_install.csv` 裁切、抠图、缩放进 `assets/2D/ui/missive_board/<key>.png`；安装尺寸以那张表为准。`U-23` 信纸不在表里，阅读台用的是 `letter_aged.png`（`tools/art/ui_material_art.py`）。
>
> **风格核**：这些是有材质的实物，不用 `STYLE_CORE_ui_vellum.txt`；每件选中的那张用的核和模型写在安装表的 `seed` 列。要九宫格拉伸的几件（`U-20`、`U-22`、`U-23`、`U-26`）主体里写死直边和空白中心，不许出现毛边词。
>
> **纸上一定会长出假字**：便笺、信纸、信封的主体都明写 `completely blank, no writing, no letters, no marks of any kind`；字全部由游戏画在上面。

| ID | key | 对象 | 画幅 | 安装尺寸（设计像素 → 文件） | Prompt 主体（前接 `[S]`，后接画幅） |
|---|---|---|---|---|---|
| `U-20` | `frame` | 信件板木框（九宫格） | `[C-UIPIECE]` | 边框带约 24 设计 px，满屏拉伸 → 512×512，九宫格边距 72 px | `a rectangular picture frame of dark waxed oak with a plain moulded profile and small carved rosettes at the four corners only, straight true edges, every side of the moulding identical so the corners are interchangeable, the whole opening inside the frame left empty as plain flat neutral grey` |
| `U-21` | `board` | 软木板底（平铺） | `[C-TILE]` | 平铺重复约 170 设计 px → 512×512 无缝 | `a seamless cork board surface of fine warm brown granules, a few faint old pin holes scattered evenly, even soft light, no frame, no pins, no paper, nothing lying on it` |
| `U-22` | `note` | 钉住的羊皮便笺（九宫格） | `[C-UIPIECE]` | 便笺约 180×90 设计 px → 512×256，九宫格边距 40 px | `a small rectangular slip of pale cream parchment with straight clean edges and very slightly softened corners, a faint even shadow of a thin fold across its upper third, the face completely blank, no writing, no letters, no marks of any kind` |
| `U-23` | `letter` | 阅读台信纸（九宫格） | `[C-UIPIECE]` | 阅读台约 390×600 设计 px → 512×768，九宫格边距 64 px | `a single unfolded sheet of cream parchment lying flat and face-on, straight true edges, two faint crease lines where it was folded in three, a thin ruled margin line in pale umber inset evenly from all four edges, the face completely blank, no writing, no letters, no marks of any kind` |
| `U-24` | `envelope` | 蜡封信封 | `[C-ICON]` | 飞行时 36×26 设计 px，封缄时从对话框大小缩下来 → 384×288（飞行中缩到 108×78 仍清晰） | `a folded parchment letter packet seen from the back, the four flaps meeting under a round blob of deep oxblood sealing wax pressed with a plain blank device, a thin tied cord crossing it, the paper completely blank, no writing, no letters, no address` |
| `U-25` | `pin` | 图钉 | `[C-ICON]` | 便笺上约 14 设计 px → 48×48 | `a single medieval brass tack with a round domed head and a short square shank, seen from straight above at a slight angle, a tiny soft highlight on the dome` |
| `U-26` | `plaque` | 列标题铭牌（字由游戏画上） | `[C-UIWIDE]` | 列头约 192×48 设计 px → 576×144，九宫格边距 48 px | `a horizontal carved wooden name plaque of dark oak with a raised bevelled edge and a small brass nail at each end, straight true edges, the long flat centre face left completely blank and even, no writing, no letters, no carving in the centre` |

---

## 10. 质检

### 10.5 风格一致性（彩铅画，每批图过一遍）

- [ ] `[S]` 逐字来自风格核文件，没有人手改过
- [ ] 纸底色统一为 Cream Laid `#EDE3CE`：把整批图并排铺开看。不同风格核之间飘得很厉害，`post.py --tone` 量出源图的纸底，白平衡到这个颜色
- [ ] 没有 §1.4 调色板之外的主色相
- [ ] 铅笔颗粒感还在（放大器最容易把它抹平）
- [ ] 光照方向一致：**柔和阴天顶光偏左**
- [ ] 和已经装进游戏的图并排，像不像一套

### 10.6 历史考据

- [ ] **年代**：游戏是 1450 年前后。风格核和旧条目写着 12 到 14 世纪，新条目按 1450 年写，并点明物件当时的形制
- [ ] **服饰**：逐件对照当时的真实衣物，查领口、扣合、腿和帽子
- [ ] **武备**：**绝不能出现角盔**（19 世纪的虚构）
- [ ] **建筑**：罗马式圆拱和哥特式尖拱不要混在同一座建筑上
- [ ] **作物与物产**：**没有**辣椒、玉米、番茄、土豆、烟草、向日葵（全是 1492 年后的美洲作物）
- [ ] **文字**：AI 生成的任何文字都是乱码。旗帜、书页、招牌、地图标注上的字全部由游戏画
- [ ] **族群刻画**：异邦角色（`C-51`~`C-55`）一律按有尊严的专业人士刻画，避免脸谱化

### 10.7 技术规格

出图尺寸按画幅，是 `generate.py` 的 `CANVAS_SIZE`；装进游戏的尺寸按用途，是 `install_map_art.py` 里各章的常数，算法见出图流程的 "Install"。缩放和去底由脚本做，不手工。

### 10.8 三条会毁掉项目的做法

1. **绕过 `[S]` 直接写 prompt**：自己编风格描述，那批资源就废了。风格核文件是唯一来源，由代码读取，不手抄。
2. **为每个势力单独生成一套彩色图标或箭头**：生成三次三种颜色，笔触、纸纹、颗粒都会不同。生成中性版本，用代码染色。
3. **让 AI 画地图的地理形状**：海岸线、河流、山脉和疆界来自地图包。

---

## 附录 A · 风格核

风格核是 `assets/imagegen/STYLE_CORE*.txt`，只写在那里。本库用到的：

| 文件 | 用在 |
|---|---|
| `STYLE_CORE.txt` | 彩铅核：没有另外说明的条目 |
| `STYLE_CORE_commanders_fp2.txt` | `K-` 人物 |
| `STYLE_CORE_event_painted.txt` 及其 `_wide`、`_women`，`STYLE_CORE_event_history.txt` | `V-` 事件插图 |
| `STYLE_CORE_map_sepia.txt` | `D-`，`G-` 的单色图，以及任何用 `[C-MAPMARK]` 重出的 `I-` |
| `STYLE_CORE_war_tool.txt`、`STYLE_CORE_table_prop.txt` | §7.5 |
| `STYLE_CORE_ui_vellum.txt` | §9 可拉伸的界面件：彩铅核禁做旧，也不为九宫格留直边 |

## 附录 B · 负面词

负面词是 `assets/imagegen/NEGATIVE*.txt`，与风格核同名的自动配对，没有同名文件的用 `NEGATIVE.txt`。

- `NEGATIVE_map_sepia.txt` 必须另立一份：通用那份禁了 `sepia`、`aged paper`、`antique print`，正是 `D-` 要的东西；它改禁彩色、透视、地台和画框。
- `NEGATIVE_ui_vellum.txt` 禁三样：做旧和毛边、镀金立体画框、纸色背景。
