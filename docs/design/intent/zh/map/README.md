# 地图

立体的王国：它必须告诉玩家什么；土地、城镇、士兵、兵营、天气和地名，远看近看各是什么样。战斗怎么画，见[战斗](../battle/README.md)；国王对敌人知道多少，见[情报](../intelligence/README.md)；点一下打开什么，见[界面](../screens/README.md)。

**现在做成的样子：** [GAME_RULES.md](../../../GAME_RULES.md) 的 “Armies on the map”、“Weather”、“Height and the land”；[how_to_play.md](../../../how_to_play.md) 的 “The map”；[MAP3D.md](../../../../architecture/MAP3D.md)。**什么样才好看：** [ART_DIRECTION.md](../../../ART_DIRECTION.md)，那里定过的，这里不重复。**数据：** `data/screens/map3d/`、`data/world/`、`data/maps/`。

## 为什么要有它

> *还没说过：**MAP-1**。*

## 玩家该有什么感觉

> *还没说过：**MAP-1**。*

## 从头到尾走一遍

> *还没说过。**MAP-1** 和 **MAP-2** 回答以后，就可以开始写 `play.md`。*

## 想要，和不想要

- **先看到整张地图**，再谈两边的栏。*说过（早期），[#403](https://github.com/rebelliongamestudio/game_design/pull/403)：「要显示出整个一个大地图」。*
- **从远处看，国都和自己的王国要突出**：国都的名字更醒目，疆域有一圈淡淡的亮边。*说过（早期），[#47](https://github.com/rebelliongamestudio/game_design/pull/47)：「远景时让国都名字更突出，王国疆域加一圈淡淡的亮边」。*
- **人比房子和树优先。** 重叠的时候，人要完整地看得见。*说过（早期），[#454](https://github.com/rebelliongamestudio/game_design/pull/454)：「人物和建筑重叠时，人物应该完全覆盖建筑之上，同理，人物遇上植被也是，显示人物优先」。*
- **一支部队的兵人数量永远一样**，打不打仗都一样；只有下一条的兵营例外。*说过，[#1520](https://github.com/rebelliongamestudio/game_design/issues/1520)：「我的意思是一直保持原有的兵人数量。战斗和非战斗的兵人数量一致，不要压缩」。*
- **兵营是一个标志，不照真实比例**：分三种大小，里面三到六个小兵在休息、训练；修建和拆除的时候，上面有会动的标记。*说过，[#1896](https://github.com/rebelliongamestudio/game_design/issues/1896)：「兵营同样只是一个概念，不需要真实比例。」*
- **围城和营地里的生活要看得见**：围着城的军队（[怎么站](../siege/README.md)）、梯子和器械、城墙的缺口、地道口、火堆边的士兵、烟、冬营。序章里全都要有。*说过，[#1896](https://github.com/rebelliongamestudio/game_design/issues/1896#issuecomment-8173025172)：「全都做」。还没做完（[#1336](https://github.com/rebelliongamestudio/game_design/issues/1336)）。*
- **从远处看，军队的标志要说得出是什么兵种、是谁的**，而且像成品。*你提的要求，转述在 [#2050](https://github.com/rebelliongamestudio/game_design/issues/2050)；[#2052](https://github.com/rebelliongamestudio/game_design/pull/2052) 起已经在游戏里。*
- **被占的城挂占领者的旗**，从城丢的那天起，到夺回来为止。*说过，[#2130](https://github.com/rebelliongamestudio/game_design/issues/2130#issuecomment-8202437750)：「挂占领者的旗」。*
- **城墙要显眼。** *说过（早期），[#69](https://github.com/rebelliongamestudio/game_design/pull/69)：「城墙加厚一倍，并加高一点，更加显眼」。*
- **不要有一看就知道是机器生成的地名和说明。** *说过，转述在 [#1599](https://github.com/rebelliongamestudio/game_design/issues/1599)。*
- **阴影和军服的颜色，就照现在这样。** *同意过，[#1743](https://github.com/rebelliongamestudio/game_design/issues/1743#issuecomment-8113406660)：「都合并」，指 #1723 的阴影，和各国军服都加深。*

## 怎么算做好了

- 士兵走在斜坡上不飘，走路不滑步。*说过（早期），是你自己碰到的毛病，[#41](https://github.com/rebelliongamestudio/game_design/pull/41)：「走在斜坡上飘」；[#451](https://github.com/rebelliongamestudio/game_design/pull/451)：「有的时候有兵人滑步平移的问题」。*

> *玩家必须能从地图上看出什么，还没说过：**MAP-2**。*

## 这个模块最后该有哪几篇

全部列在这里，按该先写哪篇的顺序排。先写 `at-a-glance.md`：先知道地图要说什么，才判断得了画得好不好。

| 文档 | 回答什么问题 | 现在 |
|---|---|---|
| `at-a-glance.md` | 在每个高度上，玩家不点任何东西，必须看出什么？ | 还没有，先答 MAP-1、MAP-2 |
| `camps-and-sieges.md` | 玩家怎么看出这里住着兵，或者一座城正在被攻打？ | 还没有，上面说过的已经够开头 |
| `names.md` | 地图上写哪些字，从多高开始写？地名按什么风格起？ | 还没有，先答 MAP-3、MAP-4 |
| `the-land-remembers.md` | 国王做过的事、打过的仗，哪些会在土地上留下痕迹？ | 还没有，先答 MAP-5 |
| `seasons-and-weather.md` | 冬天、多雨的春天、暴风雪，让画面和计划有什么不同？ | 还没有，先答 MAP-6 |
| `towns.md` | 富的城和穷的城，坚固的和虚弱的，玩家怎么分得出来？ | 还没有；画面在 [ART_DIRECTION.md](../../../ART_DIRECTION.md) 的 “Towns and buildings” 开了头 |
| `play.md` | 一个晚上，玩家在地图上做些什么，从最远的全景到一扇城门？ | 还没有，先答 MAP-1 |

## 问题单

最重要的排在前面。回一个字母就够；“无所谓”和“你替我选，做出来给我看”也都算回答。

1. **MAP-1** 地图首先是用来做什么的？
   A：一张用来谋划的桌子，看得快比好看重要。 B：一个活着的国家，让人喜欢看着它。 C：证明他做的事有用：他看得见王国在变。
   *标志、地名、房子互相挡住的时候，靠这个答案决定谁让谁。*
2. **MAP-2** 玩家看十秒钟地图，什么都不点。这时候他必须知道什么？可以多选。
   A：每支军队在哪里，是谁的。 B：哪块地是谁的。 C：哪些城出了事：被围、挨饿、动荡。 D：和上次看的时候比，什么变了。
   *没选上的，就可以留在卡片里。*
3. **MAP-3** 城镇的名字要不要写在地图上？
   A：要，到了一定的高度全都写。 B：只写眼下要紧的：选中的、受威胁的、信里提到的。 C：不写，只在卡片上，像现在这样。
   *现在只写各王国和自己国都的名字，而且只有远看才有。信和命令里提到一座城，玩家得自己去找。*
4. **MAP-4** 现在每个民族的地名各有风格：玩家的王国是英格兰式的，其他几国是法兰西、德意志、北欧、尼德兰、斯拉夫和草原式的。中文版里也写拉丁字母。要改吗？
   A：不改。 B：风格不改，中文版写成汉字。 C：风格要换，请你说换成什么。
   *原来的计划写着，用什么风格要先问你（[#1599](https://github.com/rebelliongamestudio/game_design/issues/1599)）。现在已经做好了，那里却没有记着你的回答。*
5. **MAP-5** 国王建了一座粮仓，或者一座城在挨饿，地图上看得出来吗？
   A：看得出，凡是他花了钱的、受了苦的，都该看得见。 B：只有大事看得出：城墙、大火、被烧光的土地。 C：看不出，卡片会说。
   *他出钱修的城墙，会在他眼前一段段长起来；他出钱建的粮仓，地图上却什么都不变。*
6. **MAP-6** 季节和天气该起什么作用？
   A：影响计划，玩家出兵前会先看一眼。 B：是气氛。 C：季节该长在土地上：绿的、金黄的、光秃的，不管当天是什么天气。
   *现在天气会拖慢行军和信使，也让刺探更难。雪和泥跟着当天的天气来，土地本身没有四季的样子。*
