# 土地

庄园、省份、建筑、道路和城墙；地怎么买、怎么卖、怎么打下来、怎么彻底丢掉、怎么烧成焦土。地里的税和货物归谁见[经济](../economy/README.md)；城怎么围见[围城](../siege/README.md)。

**现在做成的样子：** [MANOR_SYSTEM.md](../../../MANOR_SYSTEM.md)；[ECONOMY_SYSTEM.md](../../../ECONOMY_SYSTEM.md) §3 的 “Land taken by arms”；[GAME_RULES.md](../../../GAME_RULES.md) 的 “Laying land waste” 和 “Walling an open town”。**数据：** `data/economy/`、`data/realm/held_land_shares.csv`。

## 为什么要有它

打仗就是为了地。一个抢地盘的游戏，抢来的地没有好处，也永远变不成自己的，那就没有意义。*说过，issue 里只留下英文转述，[#1944](https://github.com/rebelliongamestudio/game_design/issues/1944)。*

> *太平的时候玩家为什么要在意土地，还没说过：**LAND-1**。*

## 玩家该有什么感觉

> *还没说过：**LAND-1**。*

## 从头到尾走一遍

> *还没说过：**LAND-2**。回答以后按[模板](../templates/play.md)写成 `play.md`。*

## 想要，和不想要

**打下来的地。** 国王和敌人用同一套规矩。

- **占得越久，拿得越多。** *说过，[#1944](https://github.com/rebelliongamestudio/game_design/issues/1944)：「前2个月30%， 3-4 个月60%，5-6个月80%，之后100%」。*
- **丢了地的一方什么也拿不到。** 敌人占着庄园，王室却还在收货物：*说过，[#1912](https://github.com/rebelliongamestudio/game_design/issues/1912#issuecomment-8154339561)：「不合理」；规矩见 [#1944](https://github.com/rebelliongamestudio/game_design/issues/1944)。*
- **满六个月就彻底归他。** *说过，[#1944](https://github.com/rebelliongamestudio/game_design/issues/1944)：「6个月完全易主ok」。*
- **按城算**：归他的是「城和周边乡下」，不带走别的城。*说过，[#1944](https://github.com/rebelliongamestudio/game_design/issues/1944#issuecomment-8173102461)。*
- **要和占领者自己的地连上才算数。** 连上以前他照样占着城，只是等着；边界上不会出现飞地。*同意过，[#1944](https://github.com/rebelliongamestudio/game_design/issues/1944#issuecomment-8173102461)。*
- **一个省最后一座城易主，整个省跟着走。** *说过，[#1944](https://github.com/rebelliongamestudio/game_design/issues/1944#issuecomment-8179044424)：「整个省换主」。*
- **家族的城彻底丢了以后再打回来，「归国王」。** 六个月没满就夺回来的，还是还给那个家族。*说过，[#1944](https://github.com/rebelliongamestudio/game_design/issues/1944#issuecomment-8173102461)。*

**国王修的东西**

- **修了路，那个省的庄园多产金。** *选过，[#1656](https://github.com/rebelliongamestudio/game_design/issues/1656)：「该省庄园多产金」。一年回本，用国王的私库付：同意过，[「两个默认值都可以」](https://github.com/rebelliongamestudio/game_design/issues/1656#issuecomment-8092599481)。*
- **建筑让市场变宽**，经纪能多收货。*选过，[#1566](https://github.com/rebelliongamestudio/game_design/issues/1566)：“Widen the market”。*
- **粮仓要真的能省下粮食**，而且游戏里只有一种粮仓，就是庄园里的那座建筑。*同意过，[#1868](https://github.com/rebelliongamestudio/game_design/issues/1868#issuecomment-8149883203)：「都按建议」。* 荒年里，有粮仓的庄园还有一半收成。*说过，[#1868](https://github.com/rebelliongamestudio/game_design/issues/1868#issuecomment-8151958294)：「行」。*
- **花钱可以给没有城墙的城修墙。** 国王得挑救哪几座，钱不够全修。*选过，[#1634](https://github.com/rebelliongamestudio/game_design/issues/1634)。*

**焦土**

- **光靠饿也能打赢一场战争，但比打仗慢，自己的地也伤得更重。** *说过，[#1757](https://github.com/rebelliongamestudio/game_design/issues/1757)。*
- **公开对抗国王的家族可以不执行**，下令之前就会告诉国王。*说过，[#1777](https://github.com/rebelliongamestudio/game_design/issues/1777#issuecomment-8174782048)：「可以不理」。*

## 怎么算做好了

> *还没说过：**LAND-1**、**LAND-3**。*

## 这个模块最后该有哪几篇

全部列在这里，按该先写哪篇的顺序排。下一篇写 `taken-land.md`：里面的事你差不多都说过了，只是散在各处，要合到一起。

| 文档 | 回答什么问题 | 现在 |
|---|---|---|
| `taken-land.md` | 一座城丢了，从那天到它换主那天，城、百姓和领主各会怎样？ | 还没有，上面说过的已经够开头；LAND-6 补上缺口 |
| `play.md` | 国王的一座庄园，从第一眼看见它到它回本那天，是什么样？ | 还没有，先答 LAND-1、LAND-2 |
| `buildings.md` | 玩家想要哪座建筑、建在哪里，建好以后看到什么变了？ | 还没有，先答 LAND-3 |
| `buying-land.md` | 国王为什么要买庄园？家族为什么不肯卖？ | 还没有，先答 LAND-4 |
| `seizing-land.md` | 国王能不能强夺臣下的地？夺了会怎样？ | 还没有，先答 LAND-5 |
| `roads-and-walls.md` | 国王花钱修哪些一劳永逸的东西？到什么时候再动手就晚了？ | 还没有，上面说过的已经够开头 |
| `waste.md` | 什么时候该烧自己的地？烧过的样子要留多久？ | 还没有，上面说过的已经够开头；画面已经在游戏里（[#2020](https://github.com/rebelliongamestudio/game_design/issues/2020)） |

## 问题单

最重要的排在前面。回一个字母就够；“无所谓”和“你替我选，做出来给我看”也都算回答。

1. **LAND-1** 太平的时候，土地好玩在哪里？
   A：我自己的家业一点点变大，是我做出来的。 B：看谁占着什么，每座庄园都是对某个家族走的一步棋。 C：都不太重要，地是打仗时才争的东西。
   *这决定力气花在庄园的卡片上、家族上，还是边界上。*
2. **LAND-2** 玩家多久回来看一次自己的地？愿意的话，再讲一件他在庄园上做了会高兴的事。
   A：每个月。 B：一年几次，有钱有货可花的时候。 C：偶尔，它自己会转。
   *现在有 23 种建筑，每座庄园还能选主产什么。这里面有多少该让他操心，哪里都没写过。*
3. **LAND-3** 是不是每座建筑都要让玩家感觉得到？
   A：是，建了没有感觉的就拿掉。 B：有几座重要就行，其余可以只是点缀。 C：建筑少一些，每座都是真的取舍。
   *测试里盖过 24 座，国王几乎什么也感觉不到（[#1566](https://github.com/rebelliongamestudio/game_design/issues/1566)）。后来粮仓、市场、港口能让市场变宽。城堡和木栅会提高庄园的“防御”，卡片上说这是“庄园有多难打下来”，可是没有一条规则用到它。*
4. **LAND-4** 谁控制一个省，那个省的兵就归谁。国王能不能一座一座买庄园，把军队也买到手？
   A：能，这是一条和平掌权的路，只是很贵。 B：可以试，但各家族会看出来，联合起来挡他。 C：不能，家族的兵就该是家族的。
   *现在的规矩是：卖了就会丢掉整个省的那座庄园，家族不卖，除非很喜欢国王，或者欠他太多。别的家族不会有什么动作。*
5. **LAND-5** 国王能不能强夺臣下的庄园？
   A：能，只要他敢，每个家族都会记着。 B：只能夺造反的、定了罪的人的。 C：不能。
   *这道命令已经在游戏里，但一直关着，代价只是先猜了个数。*
6. **LAND-6** 国王打下一座外国的城，那里的人马上就听话吗？
   A：是，慢慢涨到 100% 已经是全部代价。 B：不，会闹，要驻军，或者要好好对待。 C：看怎么拿下的，谈下来的和强攻下来的不一样。
   *你定的是这块地给多少钱，没说到那里的人怎么想。现在满六个月以后，连驻军都不用留了。*
