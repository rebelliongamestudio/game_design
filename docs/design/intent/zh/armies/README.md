# 军队

国王的军团：每个兵种干什么用，怎么征兵、训练、扎营，谁来带，怎么奖赏。怎么打仗见[战斗](../battle/README.md)；怎么走路、吃饭见[行军和补给](../march-and-supply/README.md)；军饷、贵族家的兵、雇佣兵见[经济](../economy/README.md)。

**现在做成的样子：** [GAME_RULES.md](../../../GAME_RULES.md) 的 “Regiments and the march” 和 “Drill”；军饷和征兵在 [ECONOMY_SYSTEM.md](../../../ECONOMY_SYSTEM.md) §5。**数据：** `data/army/`。

## 为什么要有它，玩家该有什么感觉

> *还没说过：**ARMY-2**。*

## 从头到尾走一遍

> *还没说过：**ARMY-2**。回答以后写成 `play.md`。*

## 想要，和不想要

**兵种。** 下面是每个兵种说过的话，其余的在 **ARMY-1**。

| 兵种 | 干什么用 | 出处 |
|---|---|---|
| 枪兵 | 克骑兵 | *说过，[#1306](https://github.com/rebelliongamestudio/game_design/issues/1306#issuecomment-8148283953)：「枪兵克骑兵」* |
| 步兵 | 普通的剑盾一线 | *同时选的，#1306* |
| 长戟兵 | 独立的兵种，对付重甲 | *说过，[#1901](https://github.com/rebelliongamestudio/game_design/issues/1901)：「独立的新兵种」；角色和数值也在那里同意过：「照这版做」* |
| 斧头兵 | 独立的兵种：破盾墙，怕骑兵，擅长林地和攻城门 | *选过，也同意过（早期），[斧头兵设计稿](https://github.com/rebelliongamestudio/game_design/blob/5eda242017156bea5af03e9de4a2341a9adb2040/docs/superpowers/specs/2026-11-18-axemen-arm-design.md)* |
| 民兵 | 比步兵弱，每国在主要城市附近放几支 | *说过（早期），[民兵设计稿](https://github.com/rebelliongamestudio/game_design/blob/1e06bb25ec1053a0cd4777748d4ad4ef3f860e2f/docs/superpowers/specs/2026-11-26-militia-arm-design.md)：「新增 militia 兵种，数值弱于步兵」* |
| 重步兵 | 每国三四支，驻在大城市里或附近；干什么用没说过 | *说过（早期），[重步兵设计稿](https://github.com/rebelliongamestudio/game_design/blob/c313da1d7741dc0e6d845c57e67d569c62223252/docs/superpowers/specs/2026-11-20-heavy-infantry-arm-design.md)：「每个国家新增3-4个单位，500 - 1000 人不等，初始驻扎于大城市附近或者大城市内部」* |
| 弓兵、骑兵、炮兵 | 没说过 | |

**军团和指挥官**

- **一个军团只有一个兵种，有多少人就是多少人**，人少也不合并。*说过（早期），[拆分军队的设计稿](https://github.com/rebelliongamestudio/game_design/blob/5eda242017156bea5af03e9de4a2341a9adb2040/docs/superpowers/specs/2026-10-07-army-split-and-ground-design.md)：「有多少人就是多少人，不要因为不到300就合为一队。只要纯兵种部队，所有单位在地图上不要重叠，就近放在一起即可」*
- **“军”只是方便一起选中的编组。** 每个军团照样各走各的、各吃各的、各打各的。*说过（早期），[#407](https://github.com/rebelliongamestudio/game_design/pull/407)。*
- **拆出来的军团马上有指挥官**，只要还有合适又空着的人。*选过（早期），[#443](https://github.com/rebelliongamestudio/game_design/pull/443)：「引擎自动任命」*
- **军团没了指挥官，新兵照样加入。** *说过，[#1096](https://github.com/rebelliongamestudio/game_design/issues/1096)：“Let them join”。*

**训练**

- **训练要真的让兵变强**，不练会慢慢退步。*选过，[#1717](https://github.com/rebelliongamestudio/game_design/issues/1717#issuecomment-8119977508)：「真的提高训练」；多少，[#1717](https://github.com/rebelliongamestudio/game_design/issues/1717#issuecomment-8133866154)：「用中档，每 3 个月降 1 点。」*

**兵营**

- **兵营是一个概念，不按真实比例。** 有训练、补给、防御加成；点开可以训练、出阵、拆除；建和拆各半天。*说过，[#1896](https://github.com/rebelliongamestudio/game_design/issues/1896)；整段原话在[写法说明](../GUIDE.md)里。*
- **不拆就走，谁都可以住进来。** *说过，#1896：「如果兵营不拆除就离开，则变更为废弃兵营，移除所有人物。但是任何军队都可以进入占领并享受加成。」*

## 怎么算做好了

> *还没说过：**ARMY-2**、**ARMY-3**。*

## 这个模块最后该有哪几篇

全部列在这里，按该先写哪篇的顺序排。下一篇写 `arms.md`：一半已经说过了，战斗那边也在等它。

| 文档 | 回答什么问题 | 现在 |
|---|---|---|
| `arms.md` | 什么时候该征哪个兵种？它最怕什么？ | 还没有，先答 ARMY-1 |
| `play.md` | 拥有一个军团是什么体验，从征兵到它的最后一仗？ | 还没有，先答 ARMY-2 |
| `camps.md` | 明明可以继续走，玩家为什么要停下来扎营？ | 还没有，#1896 里说过的已经够开头 |
| `training.md` | 一支新兵怎么变成好兵？最好能到什么程度？ | 还没有，先答 ARMY-3 |
| `commanders.md` | 谁来带一个军团？玩家能感觉到他什么？ | 还没有，先答 ARMY-4 |
| `raising.md` | 征一支新军团，还是补满老的，玩家在权衡什么？ | 还没有，先答 ARMY-1、ARMY-2 |
| `reward.md` | 仗打得好，国王能为他们做什么？他们会记得什么？ | 还没有，先答 ARMY-5 |

## 问题单

最重要的排在前面。回一个字母就够；“无所谓”和“你替我选，做出来给我看”也都算回答。

1. **ARMY-1** 每个兵种是干什么用的？各用一句话。还缺四个：弓兵、骑兵、炮兵、重步兵。上面表里其他几个写得不对，也请直接改。
   *可以照这个填：“____的时候我会征他们，我最怕他们碰上____。”按现在的数值，弓兵打没有大盾和重甲的都不错，被骑兵贴近就很弱；骑兵擅长打弓兵、斧头兵、炮兵和民兵；炮兵最克重甲和密集的枪阵；重步兵对谁都不吃亏，差不多如此。这是不是你要的，没有人说过（[`army_matchups.csv`](../../../../../data/army/army_matchups.csv)）。战术、大臣的建议和画面都要靠它。*
2. **ARMY-2** 一个军团对玩家来说是什么？挑一支，从征兵那天讲起。
   A：棋盘上的一颗棋子，要紧的是站在哪里。 B：一群有名字、有过去的人，舍不得他们死。 C：自己一手带出来的，从新兵练到引以为傲。
   *这决定力气花在命令上、花在名字和故事上，还是花在成长上。*
3. **ARMY-3** 国王自己的兵，有没有可能练成精锐？
   A：能，靠一场场仗活下来。 B：能，靠常年训练。 C：不能，最好的兵是雇来的，或者是别人的。
   *训练的上限是你选的：满分 100，最多练到 30。可是军团卡片上 30 仍然显示“新兵”这一档，50 才算训练有素，80 才算精锐（[`army_training_grades.csv`](../../../../../data/army/army_training_grades.csv)）。打仗不长经验，只有小部队死战并守住战场那一次例外。*
4. **ARMY-4** 军团建好以后，国王能不能换指挥官？
   A：随时能换，被换下的人会不高兴。 B：只有新征或者指挥官没了的时候才选，像现在这样。 C：国王不管，由贵族家或者军队自己定。
   *现在指挥官死了，要等下一次征兵才可能带来新的；没有任命或撤换的命令。*
5. **ARMY-5** 打赢以后，国王应该能为将士做什么？
   A：给军团发钱。 B：给一个能留下来的荣誉，比如名号或旗帜。 C：给指挥官土地或头衔。 D：不用专门做。
   *现在仗打到一半可以赏，开战前有仪式，平时可以赏赐廷臣；仗打完以后，对打赢的那个军团却什么都做不了。*
