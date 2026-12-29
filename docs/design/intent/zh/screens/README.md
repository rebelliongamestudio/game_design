# 界面

地图以外玩家看到的东西：顶栏，左边的事实、右边的人，信件，账簿（LEDGER），军议厅（WAR ROOM），典籍，菜单，以及它们的样子。地图本身见[地图](../map/README.md)；对话框里说什么，见[人物与对话](../people-and-talk/README.md)；打开哪一页时间会停，是[时间与操作](../time-and-controls/README.md#问题单)里的 **TIME-3**。

**现在做成的样子：** [how_to_play.md](../../../how_to_play.md) 的 “The screen” 和 “The tabs”；[GAME_RULES.md](../../../GAME_RULES.md) 的 “The screens” 和 “Letters and the news bar”；[REFERENCE_BOOK.md](../../../REFERENCE_BOOK.md)。**什么样才好看：** [ART_DIRECTION.md](../../../ART_DIRECTION.md) 的 “The table and its objects” 和 “Words and information”。**数据：** `data/screens/`。

## 为什么要有它

> *还没说过：**SCR-1**。*

## 玩家该有什么感觉

- **不能一看就像机器做的。** 要真材实料：纸像纸，对话框有边，书签是好料子的布。*说过，转述在 [#1435](https://github.com/rebelliongamestudio/game_design/issues/1435) 和 [#760](https://github.com/rebelliongamestudio/game_design/issues/760)。由此定下的规矩写在 ART_DIRECTION.md 里。*

> *整张桌子合起来该是什么感觉，还没说过：**SCR-1**。*

## 从头到尾走一遍

> *还没说过：**SCR-2**。回答以后写成 `play.md`。*

## 想要，和不想要

- **进游戏先看到整张大地图。** 左边的信息栏藏起来，玩家点了什么才显示什么。*说过（早期），[#403](https://github.com/rebelliongamestudio/game_design/pull/403)：「进入游戏后，左边的信息栏隐藏不要显示，要显示出整个一个大地图。然后信息栏根据玩家点选的内容显示出来」。*
- **选中军团，卡片的标题就是军团的名字。** *说过（早期），[#411](https://github.com/rebelliongamestudio/game_design/pull/411)：「选中军团时把军团名做成卡片标题」。*
- **说话的人站在文字框外面、框的上方**，表情和姿势跟着事情变。*说过，转述在 #760。* 文字框镶压花皮边，四周留得出地图。*选过，#1435。*
- **一幕太长，要让人看得出后面还有。** *同意过，[#1829](https://github.com/rebelliongamestudio/game_design/pull/1829)：「都按建议」。*
- **账簿里没做好的东西不显示**，连影子都不留。*说过，[#1621](https://github.com/rebelliongamestudio/game_design/issues/1621)：「没做好的卡片先隐藏」。*
- **在账簿里点一样东西，它的来路和去路全部亮起来，同类的邻居不亮。** *说过（早期），[#35](https://github.com/rebelliongamestudio/game_design/pull/35)：「点击node后还是应该完全显示所有上下游，但是如果上游node连接了其他同类node（siblings），则不应该显示siblings。」*
- **要有一本可以查的书。** 每一条先用大白话讲规则，再引一两句游戏世界里的书。*选过，[#1684](https://github.com/rebelliongamestudio/game_design/issues/1684)；语气也同意过，[#1755](https://github.com/rebelliongamestudio/game_design/pull/1755)：「可以，写其余三十条」。*
- **“技艺”有自己的书签，放在“法律”旁边**，画成一棵树、两根大枝；后面几级先不显示。*同意过，[#1638](https://github.com/rebelliongamestudio/game_design/issues/1638#issuecomment-8116444274)：「按草图」。*
- **章节的几张卡片，现在先不带图。** *说过，[#1767](https://github.com/rebelliongamestudio/game_design/issues/1767)：「先不带图显示」。*

## 怎么算做好了

> *还没说过。**SCR-1** 和 **SCR-2** 回答以后，才有尺子可量。*

## 这个模块最后该有哪几篇

全部列在这里，按该先写哪篇的顺序排。先写 `play.md`：界面有十几个，没有一处写过它们合起来是怎么用的。

| 文档 | 回答什么问题 | 现在 |
|---|---|---|
| `play.md` | 平常的一个月，玩家会打开哪些页面，按什么顺序，为什么？ | 还没有，先答 SCR-1、SCR-2 |
| `at-a-glance.md` | 什么都不打开，玩家就该知道哪些事？ | 还没有，先答 SCR-6 |
| `war-room.md` | 在这张桌子上能做什么地图上做不到的事？ | 还没有，先答 SCR-3 |
| `ledger.md` | 玩家带着什么问题打开账簿，多快能找到答案？ | 还没有，上面说过的已经够开头；然后答 SCR-4 |
| `cards.md` | 城镇、庄园、军队、家族的卡片，第一眼说什么，什么等人问了再说？ | 还没有，先答 SCR-6 |
| `books.md` | 玩家什么时候会去查一个词，查到什么？ | 还没有，上面说过的已经够开头 |
| `menus.md` | 第一页之前、最后一页之后，玩家看到什么：标题、设置、卡片、结局？ | 还没有；卡片在等图（[#1767](https://github.com/rebelliongamestudio/game_design/issues/1767)） |

## 问题单

最重要的排在前面。回一个字母就够；“无所谓”和“你替我选，做出来给我看”也都算回答。

1. **SCR-1** 玩一个晚上，玩家的眼睛该在哪里停得最久？
   A：地图，别的都是打开看一眼。 B：人，地图是他们谈论的东西。 C：书桌，信、书和计划，像一个在办公的国王。
   *这决定什么摊开、什么收起来，也决定新做的东西放哪里。没有一处写过。*
2. **SCR-2** 讲一讲太平时候普通的一个月：玩家会打开什么，什么一直不去碰？
   *现在有十一个书签，另外还有左右两栏。你没讲到的那一页，可能是多余的，也可能是放错了地方。*
3. **SCR-3** 军议厅是用来做什么的？
   A：先把整场战役规划好，再下令。 B：看全局，看气氛；命令在地图上下。 C：该去掉，或者并进地图。
   *围城的命令原来只能在那里下，后来在地图上也能下了（[#1786](https://github.com/rebelliongamestudio/game_design/issues/1786)、[#1886](https://github.com/rebelliongamestudio/game_design/pull/1886)）。只有这个房间才做得到的是什么，没有写过。*
4. **SCR-4** 谁会打开账簿，什么时候打开？
   A：人人都会，看到数字变了，想知道为什么。 B：好奇的人，偶尔看看。 C：它是个漂亮的展示，卡片已经讲得够清楚了。
   *这也决定派系和敌军要不要在里面有自己的星；[#1621](https://github.com/rebelliongamestudio/game_design/issues/1621#issuecomment-8094999290) 把这件事留给了你。*
5. **SCR-5** 什么事该写成信？
   A：只有要他回答的事。 B：值得留底的都写，要回答的那些得显眼。 C：越少越好，让人当面来说。
   *有一局输掉的，一共来了大约 160 封信，告诉他战争已经输了的那一封就混在里面（[#1767](https://github.com/rebelliongamestudio/game_design/issues/1767#issuecomment-8121967665)）。*
6. **SCR-6** 什么都不点的时候，屏幕上必须一直看得到什么？
   A：日期和国王的家底，像现在这样。 B：再加上民心，以及敌人有没有进来。 C：比现在还少，想知道自己去问。
   *左边那一栏照你的意思，点了才出现。所以像民怨这样的事，玩家不去找就看不到。*
