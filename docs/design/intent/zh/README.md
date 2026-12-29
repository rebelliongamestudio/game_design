# 游戏应该是什么样

上一层的那些文档，写的是游戏**现在做成了什么样**。这个文件夹写的是每一部分**本来该是什么样**：为什么要有它，玩家该有什么感觉，一局里怎么发生，想要什么、不想要什么，怎么算做好了。内容由 Samuel 定。写到这个程度：做的人不用再来问，也能自己判断做得对不对。

英文版在[上一层](../README.md)，文件名一一对应。

## 从这里开始

1. [GUIDE.md](GUIDE.md)：五个问题，把“我想要这个”变成一篇文档。
2. [battle/](battle/README.md)：写好的示范模块，只用了 Samuel 自己说过的话。
3. 下面这十个问题。

## 先答这十题

按编号回答就行，中文英文都可以，写在 [issue](https://github.com/rebelliongamestudio/game_design/issues/2066) 里，或者在 session 里说。回一个字母就够。前两题有工作正等着；后面几题能给最多的模块定方向。

| | 问题 | 为什么先答它 |
|---|---|---|
| [STORY-3](story/README.md#问题单) | 还没画的插图，由谁来挑？ | 有三张正等着放进游戏 |
| [SUP-3](march-and-supply/README.md#问题单) | 地图上的粮车队，有多少归玩家亲手管？ | 马上就要做了 |
| [GAME-1](whole-game/README.md#问题单) | 玩家跟朋友说起这个游戏，先说什么？ | 两个部分抢时间的时候，谁优先 |
| [GAME-2](whole-game/README.md#问题单) | 早先的设想，哪几条现在还算数？ | 很多东西建在它上面 |
| [COUN-1](council/README.md#问题单) | 三年以后，五位大臣对玩家来说是什么人？ | 把力气花在建议、动机，还是对话上 |
| [KING-2](king-and-orders/README.md#问题单) | 在做完的游戏里，自己写字下令算什么？ | 其中一个选项每个月都要花钱 |
| [END-2](difficulty-and-endings/README.md#问题单) | 十个新玩家，几个能保住王冠？ | 战争的每个数值都要朝它调 |
| [ENEMY-1](enemy/README.md#问题单) | 这一章里的敌人是什么：一场风暴、一个对手，还是一个人？ | 三种要做的事完全不同 |
| [BAT-1](battle/README.md#问题单) | 一仗打完，玩家该是什么感觉？ | 答了就能写示范模块的下一篇 |
| [ECO-1](economy/README.md#问题单) | 国王治理得不错，钱对他是什么感觉？ | 决定金子到底用来做什么 |

## 全部模块

每个文件夹都从 `README.md` 开始：你说过想要什么（带出处）；这个模块最后该有哪几篇，现在有了哪些；还有问题单，最重要的排在前面。编号前面的字母就是模块，比如 `BAT` 在战斗里。

| | 模块 | 管什么 | 最后几篇 | 问题 |
|---|---|---|---|---|
| 整体 | [整个游戏](whole-game/README.md) | 是什么，给谁玩，不是什么 | 6 | [GAME-1 到 6](whole-game/README.md#问题单) |
|  | [难度与结局](difficulty-and-endings/README.md) | 有多难，怎么输，结束以后怎样 | 6 | [END-1 到 6](difficulty-and-endings/README.md#问题单) |
|  | [平衡](balance/README.md) | 数值怎么定，怎么算对 | 3 | [BAL-1 到 4](balance/README.md#问题单) |
|  | [教学](tutorial/README.md) | 第一个月、第一年、典籍 | 6 | [TUT-1 到 4](tutorial/README.md#问题单) |
| 国王和他的人 | [国王与命令](king-and-orders/README.md) | 点击和写字下令，代价，信使 | 6 | [KING-1 到 6](king-and-orders/README.md#问题单) |
|  | [内阁](council/README.md) | 建议、争执、席位、逮捕 | 7 | [COUN-1 到 6](council/README.md#问题单) |
|  | [派系](factions/README.md) | 反对国王的人，公开叛乱 | 6 | [FAC-1 到 4](factions/README.md#问题单) |
|  | [人物与对话](people-and-talk/README.md) | 他们是谁，怎么说话，对话画面 | 5 | [PEOP-1 到 4](people-and-talk/README.md#问题单) |
|  | [剧情与事件](story/README.md) | 三幕、随机事件、插图 | 9 | [STORY-1 到 6](story/README.md#问题单) |
| 王国 | [经济](economy/README.md) | 两个钱袋、各家族、借钱、贸易 | 8 | [ECO-1 到 7](economy/README.md#问题单) |
|  | [土地](land/README.md) | 庄园、建筑、买地、占地、焦土 | 7 | [LAND-1 到 6](land/README.md#问题单) |
|  | [法律与学识](laws-and-learning/README.md) | 法令、两条路线、学什么 | 6 | [LAW-1 到 5](laws-and-learning/README.md#问题单) |
|  | [外交](diplomacy/README.md) | 外国、送礼、战与和 | 3 | [DIP-1 到 4](diplomacy/README.md#问题单) |
| 战争 | [军队](armies/README.md) | 兵种、训练、兵营、指挥官 | 7 | [ARMY-1 到 5](armies/README.md#问题单) |
|  | [行军与补给](march-and-supply/README.md) | 道路、粮食、拿饥饿当武器 | 7 | [SUP-1 到 6](march-and-supply/README.md#问题单) |
|  | [战斗](battle/README.md) | **示范模块**，已经写好四篇 | 11 | [BAT-1 到 7](battle/README.md#问题单) |
|  | [围城](siege/README.md) | 五种进城的办法、谈条件、城墙 | 6 | [SIEGE-1 到 5](siege/README.md#问题单) |
|  | [敌人](enemy/README.md) | 几支敌军，想要什么，何时放弃 | 7 | [ENEMY-1 到 5](enemy/README.md#问题单) |
|  | [情报](intelligence/README.md) | 视野、间谍、消息 | 5 | [INTEL-1 到 5](intelligence/README.md#问题单) |
| 玩家看到和听到的 | [时间与操作](time-and-controls/README.md) | 时钟，什么会让它停，存档 | 5 | [TIME-1 到 5](time-and-controls/README.md#问题单) |
|  | [各个界面](screens/README.md) | 书桌、各个页面、信件 | 7 | [SCR-1 到 6](screens/README.md#问题单) |
|  | [地图画面](map/README.md) | 远看近看，各要看得出什么 | 7 | [MAP-1 到 6](map/README.md#问题单) |
|  | [音乐与音效](sound/README.md) | 音乐、地图上的声音、点击的声音 | 3 | [SND-1 到 4](sound/README.md#问题单) |

## 一个模块里放什么

| 文件 | 回答什么 | 什么时候写 |
|---|---|---|
| `README.md` | 为什么要有它，该是什么感觉，想要什么，怎么算做好？还有什么没定？ | 一定有；小模块有这一篇就够 |
| `play.md` | 从头到尾走一遍是什么样？ | 讲起来超过半页的时候 |
| `<主题>.md` | 把一件事说到底：想要、不想要、万一、怎么算做好 | 这件事有自己的“万一”，或者第一篇已经超过两屏 |

[模板](templates/module.md)里有这些标题：[模块](templates/module.md)、[走一遍](templates/play.md)、[单个主题](templates/subject.md)。用不上的删掉。不留空标题：没定的事放进问题单。

## 和规则文档怎么分工

| | 这里 | `GAME_RULES.md` 和旁边那些 |
|---|---|---|
| 写什么 | 想要什么，为什么 | 游戏现在到底怎么运行 |
| 什么时候改 | Samuel 改主意的时候 | 改代码的时候，在同一个 PR 里 |
| 数字 | 只写他自己点名要的 | 写规则怎么用它；数值在 `data/` |
| 怎样算对 | Samuel 说对 | 和代码一致 |

- **同一件事只写一处。** 这里只指出规则在哪篇文档、哪个标题下，不重讲一遍。
- **新想法先写在这里**，再去做；规则跟着代码写进规则文档。
- **两边对不上的时候**，要么是还没做，要么是做出了没人要的东西。写上“还没做”和 issue 号，或者变成一个问题。不会悄悄改一边去迁就另一边。
- 现有的规则文档不改名、不搬家、不拆开。

## 出处

每一条“想要”都写明从哪里来、有多确定：

| 写法 | 意思 |
|---|---|
| *说过* | Samuel 自己的话，或者他自己定的 |
| *选过* | 给了几个选项，他挑的 |
| *同意过* | 别人写的提议，他点了头 |
| *补上的* | 做的人先定的，他随时可以推翻 |

他的话大多是当时问他的 session 记在 issue 里的。如果记错了，或者主意变了，就改这里。没人说过的事只能是问题，不能写成一条“想要”。

**“（早期）”** 是最初几个月的话。当时的文档和 PR 里只写了 “owner”，没有写名字。它们记在 Samuel 的账号下，所以先当成他的话。如果哪条不是，或者已经不算数了，说一声就删。

问题答完就从问题单里拿掉，编号不再重复使用。
