# 《王冠与议会》数据架构、Schema 与数据血缘

一个数值从哪里来，存在哪里，改了它会牵动什么。内核怎么调用见 [KERNEL_INTERFACE.md](../architecture/KERNEL_INTERFACE.md)；表怎么读进来、状态、存档、事务、一天和一个月的顺序，见 [KERNEL_INTERNALS.md](../architecture/KERNEL_INTERNALS.md)。

| 章节 | 什么时候看 |
| --- | --- |
| §0 | 先看这张总图 |
| §1 | 五层数据：各在哪里，谁写，改了要做什么 |
| §2 | 有哪些表：§2.1 规则和画面的表，§2.2 地图包，§2.3 状态，§2.4 存档 |
| §3 | 数据怎么流：§3.1 构建期，§3.2 一天和一个月，§3.3 一个庄园的一个月，§3.4 一道命令，§3.5 真相和国王所知 |
| §4 | 十个例子：改一处，一路传到哪里 |
| §5 | 改数据时的检查清单 |

## 0. 一页看懂

上游原料经过**构建**变成定义层；内核在运行时读定义层和**状态层**，算出**派生层**，最后呈现到界面和存档。

```mermaid
flowchart TB
  L0["L0 上游原料（不进游戏）<br/>Azgaar 地图 JSON · 美术提示词库 · Z-Image / Qwen 出图 · Tripo 模型"]
  L1["L1 定义层（静态，git 管理）<br/>data/ 的表 · 地图包 data/maps/{id}/ · 数据位图 · 故事文本 · 美术资源 · 3D 世界（构建产物）"]
  ENG(["内核<br/>TickEngine · ActionSystem · WorldLedger"])
  L2["L2 状态层<br/>GameState：只存和定义不一样的部分"]
  L3["L3 派生层（可随时重算）<br/>RealmEconomy 缓存 · Intel 认知 · Ledger._galaxy 星图 · 3D 地图图层"]
  L4["L4 输出<br/>卡片 · 地图 · 新闻条 · 信件 · TickReport 月报 · 存档 JSON"]
  L0 -->|"导入、烘焙、出图安装、build_pack.sh"| L1
  L1 -->|"只读"| ENG
  ENG <-->|"读写，每笔带理由"| L2
  ENG --> L3 --> L4
  L2 -->|"SaveLoad：整份写成一个 JSON"| L4
```

贯穿全局的三条，都是 `CLAUDE.md` 的不变量：

1. **定义和状态分开。** 定义层只读；没动过的省份、庄园、世界字段在状态里不出现，读的时候回落到定义层（不变量 6、13）。
2. **每一次改动都带理由**（不变量 4）。
3. **确定、整数、一次取整。** 一个种子化的随机流；经济只在庄园一级取整，省和王国都是整数相加（不变量 2、11）。

## 1. 五层数据

| 层 | 是什么 | 在哪 | 谁写 | 改了要做什么 |
| --- | --- | --- | --- | --- |
| L0 上游原料 | Azgaar 地图 JSON、提示词库、生成的原图、Tripo 原始模型 | `assets/maps/model_wip/<id>/*Full*.json`、`docs/references/`、各 `model_wip/`（git 忽略，`.gitignore` 列着例外） | 人和外部工具 | 重新导入或重新安装 |
| L1 定义层 | 规则和内容：所有数值、表、地图包、故事文本、美术 | `data/`、`data/maps/<id>/`、`assets/`、`game_story/` | 人、导入器、安装脚本、构建脚本 | 多数只要重启游戏；3D 外观的一部分要重建世界（§5） |
| L2 状态层 | 一局游戏此刻的样子 | `GameState`（`scripts/kernel/base/game_state.gd`）和它的记录 | 只有内核 | 新字段要进存档（§5） |
| L3 派生层 | 由 L1 + L2 算出来、可丢弃的结果 | `state.cache`、`Intel`、`Ledger._galaxy`、`RealmBorders` 的边界线、3D 图层 | 内核和视图 | 不用管，输入变了自动重算 |
| L4 输出 | 玩家看到的和存下来的 | 界面、3D 地图、新闻条、信件、存档 JSON、`TickReport` | 界面和信件；存档由 `SaveLoad` | — |

## 2. Schema

### 2.1 定义层：`data/` 的表

`data/tables.csv` 列出每张表在哪个文件夹。每个文件夹另有一张 `balance.csv`，放这一块的单个数值：规则的用 `repo.bal(key)` 读，`screens/` 下面的用 `LookTables.number(key)` 读，内核不读后者，两边也没有同名的键。设计数值只放在这里（不变量 13）。`data/` 下有 `.gdignore`，Godot 不会把它们当翻译文件导入。

| 文件夹 | 管什么 |
| --- | --- |
| `army` | 兵种、征募、训练、行军、地形、编制、兵营、补给、佣兵团、指挥官、灾害、军议厅的作战计划 |
| `battle` | 战斗、战术、战前仪式、围城、战俘、敌军的打算、战场事件 |
| `council` | 大臣、席位、特质、人际关系、议会操心的事、派系和叛乱、剧情还需要的人、对白模板、议会的命令 |
| `economy` | 庄园的产业和建筑、货物和价格、军工坊、路上的速度 |
| `intel` | 密探、信使的种类、国王能知道哪些事实、世界的常识 |
| `ledger` | 账簿的星、线、合并、谁能管哪条账目 |
| `realm` | 法律、命令的代价和签名、发展与技艺、家族应召、外国的态度、占领地的收成、模型能改哪些世界字段 |
| `story` | 主线和随机事件、分支、三条故事线、章节卡片、地点、事件用哪幅图 |
| `world` | 天气、高度、地标和地名、地图包的登记（`maps.csv`） |
| `words` | 哪些表里的文字要翻译（`words.csv`，见 [I18N.md](I18N.md) §4） |
| `screens/ui` | 界面的颜色、字体、图标、卡片分节、会谈姿态、配乐、界面音、典籍、画质档 |
| `screens/map3d` | 3D 地图的外观和烘焙：地面、田、树、房屋、聚落、兵人和动作 |
| `screens/war_room`、`screens/ledger` | 军议厅、账簿的外观 |

**一列是什么意思**，写在读它的类里：在 `scripts/` 里搜表名就能找到。规则读的表经 `DataRepository`，几个画面共用的外观表经 `LookTables`，只有 3D 地图用的经 `Map3DTables`（`KERNEL_INTERNALS.md` §2）；只有构建脚本读的在 `tools/` 里搜。表里没有代码读的列是写给填表人看的说明，多半叫 `notes`。

`data/` 放设计数值和数据行的名称。按键查的玩家文字（界面用语、拒绝的话、事件和理由的措辞）不在这里，在 `locale/<lang>.po`，规则见 [I18N.md](I18N.md)。

### 2.2 定义层：地图包 `data/maps/<id>/`

由 `tools/map_import/import_azgaar.gd` 从 Azgaar JSON 生成，坐标就是 JSON 自己的像素坐标；庄园表由 `tools/bake_manors.gd` 生成。每张表有哪些列，写在导入器的开头。

```mermaid
erDiagram
  KINGDOMS ||--o{ PROVINCES : "kingdom_code"
  PROVINCES ||--o{ BURGS : "province_code"
  PROVINCES ||--o{ MANORS : "province_code"
  CELLS ||--|| MANORS : "cell_id"
  CELLS }o--o{ VERTICES : "vertex_ids"
  BURGS ||--o| MANORS : "burg_code（有城镇的庄园）"
  BURGS ||--o{ PRODUCTION : "burg_code"
  MARKETS ||--o{ MARKET_GOODS : "market_id"
  BURGS ||--o{ DEALS : "seller / buyer"
  KINGDOMS ||--o{ REGIMENTS : "kingdom_code"
  PROVINCES ||--o{ PROVINCE_BORDERS : "province_code"
  REALM_BINDINGS }o--|| KINGDOMS : "slot → kingdom_code"
  HOUSE_BINDINGS }o--o{ PROVINCES : "family → province_codes"
```

| 域 | 内容 |
| --- | --- |
| `geography/` | 地形本身：格子、顶点、生物群系、海岸、河、路、地标 |
| `political/` | **开局**的王国、省、城镇、庄园、边界、外交。之后的变化在状态层 |
| `economy/` | 人口、城镇产出、市场、贸易流 |
| `military/` | 开局的兵力，入侵的几支大军（`raid_hosts`） |
| `society/` | 文化、宗教、灾害区域 |
| 根目录 | 把故事绑到这张地图上的表 |

**导入器从不写的，由人维护**：`realm_bindings`（故事里的 `{player_realm}` 等是哪个王国）、`house_bindings`（宫廷家族在哪些省）、`command_bindings`（故事里的一片军区是哪几个省）、可选的 `arms_bindings`、`realm_name_styles`（各国地名的风格）、`place_name_overrides`（手写的地名，最后生效）、`political/landless_realms`（开局没有土地、导出里也没有的王国）、`military/raid_hosts`。`place_names` 由 `tools/map_import/name_places.py` 按风格生成。

配套的数据位图在 `assets/maps/<id>/`，路径登记在 `data/world/maps.csv`。它们是**数据**，必须无损导入（`.import` 里 `compress/mode=0`）。

### 2.3 状态层：`GameState`

每个字段是什么，写在 `game_state.gd` 里字段的上方；一条记录有哪些字段，写在记录的类里。只存和地图包不一样的部分、记录怎么写、哪些表是记录，见 `KERNEL_INTERNALS.md` §3、§4。

各省的市场在 `state.market`（`MarketData`）：按省代码一条 `ProvinceMarket`，民用物资和战略物资各一个货架（`MarketShelf`），记着存量（单位）、价格和上个月的价格（基价的千分数），以及近来改变了存量的原因（`causes`，一条 `MarketCause` 记一个代码和多少千分之一单位，代码和衰减见 `scripts/kernel/market/market_causes.gd`）；另记着这个省放在战略物资上的人手（平常的千分数）。经纪仓里还没转手的货（两类各一个整数，单位）在 `state.market.factor_civil`、`factor_strategic`，只经 `GoodsFactor`（`scripts/kernel/market/goods_factor.gd`）读写。上个月走过货的路在 `state.market.roads`（`MarketRoad`：两端省代码和每类货的单位数，正数是从前者运往后者）。一个价格为什么高或低（每车多少金，分几项）由 `MarketCauses.of` 现算，不存；庄园的月账（`ManorEconomy.line_of`）另记灾害拿走的货值 `lost_civil`、`lost_strategic`。需求、价格和走价的算法在 `scripts/kernel/market/market_price.gd`（一个省在当地法律下的需求是 `ProvinceMarkets.need_of`，不只是 `MarketPrice._need`），开市、撤市和一个月里的产出、消费与走价在 `scripts/kernel/market/province_markets.gd`，国王在市场上买卖的价钱和对货架的增减在 `scripts/kernel/market/crown_trade.gd`（`CrownTrade`），人手跟着两种价格走、又反过来改变两种货的产出在 `scripts/kernel/market/market_hands.gd`，相邻省份之间货物从贱处运往贵处在 `scripts/kernel/market/market_trade.gd`，数值在 `data/economy/balance.csv` 的 `market_*`。

模型的回答只有三种东西能动状态：校验过的命令、截过幅度的语气、`data/realm/world_schema.csv` 列出的世界字段（不变量 1、2）。其余的它都改不了。货物（粮和物资）在给模型的提示里和模型的回答里按车计，`ResponseValidator` 在截幅度之前换回单位（[role_player.md](role_player.md)）。

### 2.4 存档

一个 JSON 文件，就是 `GameState.to_dict()`（不变量 7）；格式见 `KERNEL_INTERNALS.md` §3.2。存档只由写它的那一版读，不升级旧存档。

## 3. 数据血缘

### 3.1 构建期：原料怎么变成游戏能读的定义

```mermaid
flowchart TD
  AZ["Azgaar *Full*.json"] -->|tools/map_import/import_azgaar.gd| PT["地图包 CSV<br/>data/maps/{id}/"]
  AZ -->|import_azgaar.gd| IDX["world_state_index / province_index<br/>biome_index / sea_distance .png"]
  PT --> BK["烘焙：bake_manors → bake_sea_distance → bake_relief<br/>（bake_relief 连生物群系权重一起烘）"]
  BK --> WP["political/manors.csv<br/>world_cell_index / sea_distance / relief / biome_weights_N .png"]
  WP & PT & M3["data/screens/map3d/"] -->|"tools/map3d/build_pack.sh"| W["assets/3D/terrain/{id}/<br/>Terrain3D + 房屋 + 树 + 河/路/桥网格 + manifest.json"]
  LIB["art_prompt_library.md"] -->|generate.py --build-csv| PR["prompts.csv"]
  PR & STY["STYLE_CORE*.txt + canvas.json"] -->|generate.py / 美术锁定工作流| OUT["assets/imagegen/out/ 原图"]
  OUT -->|install_map_art.py| A2["assets/2D/..."]
  REF["参考图"] --> TR["Tripo"] -->|"Blender + cc_art_check 插件"| A3["assets/3D/buildings、units"]
  A3 --> MH["map3d_houses.csv / army_art.csv 的尺寸、步幅"]
  MH --> W
```

- 新地图按 `tools/map_import/NEW_MAP.md` 的顺序做。`build_pack.sh` 跑哪几步，写在它的开头。
- **地面上的田地图案是构建期按庄园的开局默认产业烘焙的**（`export_manor_land.gd`，`ManorFocus._default_focus`）。玩家后来改产业，经济会变，地面不会变。

### 3.2 运行期：一天和一个月

一天有哪些阶段、月末按什么顺序结算，见 `KERNEL_INTERNALS.md` §6；每一步为什么排在那里，写在 `TickEngine.__month_pieces` 的注释里。**顺序本身就是规则。**

和数据流有关的只有一点：一个月的庄园账不是月末一次算完，而是每天算一部分省份（`RealmEconomy.step_day`），月末只补算还不对的。

### 3.3 一个庄园的一个月：经济血缘

经济的唯一取整点是 `ManorEconomy.line_of`（一个庄园一个月的账）。往上全是整数加法。

```mermaid
flowchart LR
  subgraph IN["输入"]
    P1["provinces.csv 人口<br/>（可被 world 账本改写）"] -->|"MapManors.people_table<br/>分到各庄园，总和不变"| PPL["庄园人口（整数）"]
    CELL["cells.csv 地形、biome"] -->|"manor_focus.csv default_on"| FOC["产业（或 Manor.focus）"]
    PROD["production.csv（城镇产出）"]
    GE["goods_economy.csv 价格、增长"]
    BLD["Manor.buildings + manor_buildings.csv 加成"]
    RATE["该省在行的税率、关税<br/>（LawSystem.value）"]
    MORE["省里的路、停工的建筑、灾害"]
    BAL["balance.csv manor_tax_per_1000、tax_rate_base…"]
  end
  PPL & FOC & PROD & GE & BLD & RATE & MORE & BAL --> LINE["ManorEconomy.line_of<br/>★ 唯一取整"]
  LINE --> PROV["RealmEconomy 省份合计<br/>（缓存，键 = province_key）"]
  PROV --> PURSE["RealmEconomy.purses<br/>税按庄园持有家族分，物资按谁控制省份分"]
  PURSE --> HOUSES["state.realm.houses：各家族的钱袋、欠税"]
  PURSE --> MET["metrics：lord_* / treasury / strategic / grain"]
  MET --> DOWN["城镇库存 → 补给线 → 存粮天数 → 士气<br/>建筑、买地、命令费用"]
  MET --> UI2["顶栏钱袋、庄园卡、账簿星图"]
```

谁得多少（王室和家族怎么分、扣留、占领地）见 [ECONOMY_SYSTEM.md](ECONOMY_SYSTEM.md) §3、§4。税的公式：

```text
tax = round(people / 1000 × manor_tax_per_1000 × tax_rate / tax_rate_base × (1 + Σ tax_bonus))
```

省份缓存的键（`RealmEconomy._province_key`）把一省的账所依赖的一切拼成一个字符串：月份、该省在行的税率和关税、城乡人口、有没有路，以及省内每个庄园的主人、建筑、产业、停工和灾害。**任何一项变了，只有这个省重算。**

### 3.4 命令血缘：玩家的一句话怎么变成状态

```mermaid
flowchart LR
  T["玩家打字或点按钮"] --> L{"打字？"}
  L -- 是 --> M["一次模型调用<br/>返回 {narrative, impacts}"]
  L -- 点按钮 --> AR
  M -->|"ResponseValidator：只认已有的 action_code"| AR["ActionRequest"]
  M -->|"ResponseValidator：只认 world_schema 的 path，<br/>幅度截到 llm_cap"| WL["WorldLedger.apply<br/>截到字段的范围、必须带理由"]
  AR --> V["ActionSystem.validate"]
  V -->|通过| X["ActionSystem.execute<br/>效果 + order_costs.csv 成本"]
  V -->|拒绝| REJ["写进拒绝列表"]
  X & WL --> ST["GameState"]
  ST --> OUT2["屏幕：先印叙述，再印实际生效的账目行"]
```

打字的命令走 `OrderPipeline.apply_order`。界面最后印的是实际生效的账目，所以模型叙述里夸大的部分一眼就能看出来（不变量 8）。

### 3.5 认知血缘：真相和国王所知

状态层存的是**真相**。玩家看到的经过 `Intel`（`Intel.known_level`）：

- `full`：自己控制的省份、自己的部队、自己的兵占着的城，精确数字；
- `general`：王国内其他省份，只有文字（“数千人”，富 / 中 / 穷）；
- `basic`：国外，只有归属、态度、贫富。

国王控制不到的地方，最新的一份报告会盖过文字档，显示估计区间并注明来源和日期（`Intel.estimate`）。

DEV MODE 把国王不知道的也显示出来，只改变显示什么，不改变发生什么（`DevMode`、`DevTruth`）。规则、信件和存档里的东西一律按国王所知来算。

账簿的星图（`Ledger._galaxy`）同样只画国王所知：官员报的数字和审计查出来的不一致时，画成两股线。

## 4. 变更影响示例

每个例子写：改了什么 → 怎么传导 → 最后看到什么。没写“额外操作”的，就是不用。

### 例 1：提高税率（运行时状态）

- **改了什么**：命令 `LAW_SET` 颁布法律 `tax_rate`。王国的数字 `tax_rate` 读的是颁布的值；一个省按哪个税率收税，要等信使把法令送到。
- **怎么传导**：在行的税率是省份缓存键的一部分，所以信使到一个省，就只有这个省重算。月末，王室家族所持庄园的税进领主钱袋，其他家族的进各自的钱袋，再按贡赋交给国库（§3.3）。
- **最后看到**：两个钱袋的月增量、庄园卡的税额、账簿上缴税一线的数字。

### 例 2：跨境买下一个庄园（运行时状态，牵动最广）

- **改了什么**：`MANOR_BUY` 买下一个外国庄园，它的格子要挨着本国。`state.land` 里它改挂到新省份（存档记在 `manor_province`；并入接壤省份中月税最高的那个，`Annexation`）和 `manor_log`。庄园归那个省的家族；这本来就是没动过的庄园的默认主人，所以只有它以前易过主时才写 `Manor.house`。钱从**国库**付；本国境内的庄园从领主钱袋付。
- **怎么传导**：
  1. 它的人口从原省份移到新省份（`Annexation.join`）；格子上有城的，城也跟着走（`state.land.province_of_town`：问一座城归哪个省，都问它，不读地图包那一行）。
  2. `RealmBorders.province_loops` 把格子并进省界，国界、省界和王国的颜色都重画。
  3. 两个省的庄园都变了，两省的缓存键都变，两省重算。
  4. 如果某个家族因此在该省持有的庄园最多，`MapManors.controller_of` 会翻转，物资归领主还是归王室也跟着变。
  5. 受控的省份在 `Intel` 里升为 `full`。
  6. 下次月末重算各省的贫富档（`Intel.settle_wealth_tiers`）。
- **最后看到**：边界移动、庄园换颜色、两个钱袋的月收入变化、省卡变得精确。领土就是状态（不变量 6），不需要新美术。

### 例 3：把一个庄园的产业从谷物改成铁矿（运行时状态）

- **改了什么**：`MANOR_FOCUS` 写入那座庄园的 `focus`（`state.land.set_focus`，存档记在 `manor_focus`）。
- **怎么传导**：新产业按 `manor_focus.csv` 的 `transition_ticks` 逐月爬升；产出从民用物资转到战略物资（`goods_economy.csv` 决定归哪一类）。月末战略物资存进各城镇的库存（`TownStores.deposit_month`）。部队从**指定的补给点**或所在的城镇取粮，所以多出来的物资只在那座城原本不够供时，才会一路变成存粮天数和士气；库存本来就够，多出来的只是存着。
- **最后看到**：庄园卡的产出、账簿的物资流。地面的田地图案不变（§3.1）。

### 例 4：撤换补给线的主管（运行时状态，治理链）

- **改了什么**：`GOVERNOR_SET` 把补给线交给一个技能低、品行贪婪的大臣，写入 `governors`。
- **怎么传导**：`Governance.factors` 按他的技能（对比 `ledger_governance.csv` 的 `skill_mid`）和他对国王的好感算出效率；`Governance._skim_of` 按特质和操守给出**固定**的克扣比例，没有随机，每月记进 `skims`。送到部队的补给变少，存粮天数和士气随之下降。
- **最后看到**：账簿上主管报的数字看起来正常，部队却在掉存粮。`LEDGER_AUDIT` 把真相写成一封审计信，抓到的记进 `caught` 和 `records`，账簿上的线分成两股。

### 例 5：改 `balance.csv` 的一个数（定义层，纯数值）

- **改了什么**：`data/army/balance.csv` 的 `army_supply_gold_permille`（一个补给单位值多少金）。
- **怎么传导**：这一行的说明列着读它的地方：战略物资的金额、向家族买存粮的价钱、账簿和元帅的数字。补给线的运费另按 `supply_cart_milligold_per_unit_km` 算，不受影响。
- **额外操作**：重启游戏。写死了期望值的测试要更新。

### 例 6：改房屋表 `data/screens/map3d/map3d_houses.csv`（定义层，3D 外观）

- **改了什么**：一种房屋的高度，或者换了一个新的 GLB。
- **怎么传导**：`test_map3d_houses_meshes.gd` 断言网格的高度、占地和表里一致，没有看得穿的洞；房屋表参与 3D 世界的烘焙；美术插件的 `specs.json` 里存着尺寸和面数上限的副本，不更新就按旧规格检查。
- **额外操作**：§5 的“房屋表”一行。

### 例 7：改 2D 风格文字 `assets/imagegen/STYLE_CORE.txt`（美术定义）

- **怎么传导**：只影响**以后**生成的图：`generate.py` 拼提示词时读它，美术锁定工作流里存着它的拷贝。已经装进游戏的图不会变，所以新旧图的风格可能不一致。
- **额外操作**：§5 的“风格文字”一行；通知美术换新工作流；必要时重出旧图。

### 例 8：模型在对话里让某省的农村人口增加（世界账本）

- **改了什么**：模型返回一条世界改动 `economy.provinces.<code>.rural_population`。路径要在 `world_schema.csv` 里、`llm_cap` 大于 0、在玩家的王国内、带理由；幅度超过 `llm_cap` 就截到它（`ResponseValidator`）。写进 `world` 和 `world_log`。
- **怎么传导**：读人口的地方先看 `world` 里的覆盖值（`WorldFigures`），所以这个省的缓存键变了，庄园人口重新分配，税和产出跟着变。
- **最后看到**：屏幕在叙述后面印出这条实际生效的账目行；省卡人口变化。

### 例 9：一个省被征服（运行时状态，领土）

- **改了什么**：`MapOwnership.set_owner`（必须带理由）把省挂到新王国之下（`state.land`，存档记在 `province_owner`），并写 `territory_log`。
- **怎么传导**：王国的轮廓是它持有的各省省界的合并，所以边界、王国名字的位置和颜色都重算；`MapEconomy` 按**当前**归属把产出算到新主人名下；`MarketSystem` 的贸易路线按当前归属重算；点击先读省份位图，再查当前主人。

### 例 10：Azgaar 重新导出地图、王国改了名（地图包）

- **怎么传导**：故事文本只写 `{player_realm}` 这类槽位，`DataRepository.fill_realms` 替换成绑定的王国的名字，所以改名只要更新 `realm_bindings.csv`（必要时 `house_bindings.csv`）。
- **风险**：状态层按 `province_code`、`cell_id` 记录。重新导出后编号变了，旧存档里的易主记录会对到别的格子上，所以旧存档视为不兼容。
- **额外操作**：按 `tools/map_import/NEW_MAP.md` 从头做一遍。

## 5. 改数据时的检查清单

| 你改了 | 还要做 |
| --- | --- |
| 一张表的数值或新行 | 重启游戏；跑读它的测试 |
| 一张新表 | 在 `data/tables.csv` 里加一行；行的类和读法见 `KERNEL_INTERNALS.md` §2 |
| `GameState` 或一条记录加字段 | 按 `KERNEL_INTERNALS.md` §3.2、§4：进存档，并提高 `SAVE_VERSION`；不为旧存档写转换 |
| 一种新的状态变化 | 写一本带理由的日志（`Array[Change.Entry]`，见 `ChangeLog`），或复用现有的 |
| 庄园账的一个新输入 | 必须进 `RealmEconomy._province_key`，否则缓存不会失效。`economy_check_full` 设为 1，每月全量核对缓存 |
| 动到钱袋的月末新步骤 | 也要进 `MonthAhead`（`KERNEL_INTERNALS.md` §6） |
| 3D 世界烘焙所读的表和位图 | `tools/map3d/build_pack.sh`。哪一步读什么，由 `tools/map3d/bake_inputs.py` 记着 |
| 烘焙几何的脚本（列在 `Map3DLayerBake.FORMAT` 的注释里） | 会改变烘焙顶点时提高 `FORMAT`，重跑 `tools/map3d/bake_layers.gd` |
| 风格文字：`STYLE_CORE*`、`NEGATIVE*`、`canvas.json`、`generate.py` 的预设 | `python3 tools/art_kit/build_kit.py` |
| 房屋表 `map3d_houses.csv`、兵种 GLB 的骨架 | `python3 tools/art_kit/extract_specs.py`，再 `build_kit.py`；房屋表另要 `build_pack.sh` |
| 地图包 | 按 `tools/map_import/NEW_MAP.md`；旧存档视为不兼容 |
| `data/words/words.csv` 列出的文字（如 `templates.csv` 的 `text`） | `python3 tools/words/data_words.py`（[I18N.md](I18N.md) §4） |
| 让模型能改一个新的世界字段 | 在 `world_schema.csv` 加一行（类型、范围、`llm_cap`），不要在代码里开口子 |
