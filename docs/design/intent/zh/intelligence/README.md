# 情报

国王知道什么，又是怎么知道的：视野、敌人最后出现的地方、间谍、传闻，还有作为消息的信。宫里的人各自知道什么见[人物和谈话](../people-and-talk/README.md)；派间谍总管查某个人见[御前会议](../council/README.md)；敌人打算做什么见[敌人](../enemy/README.md)。

**现在做成的样子：** [GAME_RULES.md](../../../GAME_RULES.md) 的 “Sight, intelligence and the fog of knowledge”。**数据：** `data/intel/`，`data/army/army_scouting.csv`。

## 为什么要有它，玩家该有什么感觉

> *还没说过：**INTEL-1**。*

## 从头到尾走一遍

> *还没说过：**INTEL-1**。回答以后写成 `play.md`。*

## 想要，和不想要

**看见**

- **自己的兵或城看得见敌人，他就在地图上；看不见以后，留下一个影子**，站在最后知道的地方。*选过（早期），[视野设计稿](https://github.com/rebelliongamestudio/game_design/blob/5eda242017156bea5af03e9de4a2341a9adb2040/docs/superpowers/specs/2026-10-10-player-sight-and-ghosts-design.md)：视野加影子（“sight + scouting ghosts”）。*
- **行军中的部队会往前探路**，骑兵探得最远。发现什么，地图上看得到，也会来信。*说过（早期），[侦察设计稿](https://github.com/rebelliongamestudio/game_design/blob/5eda242017156bea5af03e9de4a2341a9adb2040/docs/superpowers/specs/2026-10-14-unit-clearance-and-scouting-design.md)。*
- **他在哪里、是什么兵、在干什么，都是准的；人数永远是估计**，走到跟前也一样。*说过（早期），同上。*
- **地图、菜单和预估，都不能泄露国王还没看见的敌人。** *同意过（早期），[战斗系统设计稿](https://github.com/rebelliongamestudio/game_design/blob/5eda242017156bea5af03e9de4a2341a9adb2040/docs/superpowers/specs/2026-10-16-battle-system-design.md) §4.1。*

**间谍**

- **可以派去任何地方**，点地面或点卡片都行。*说过（早期），[信件设计稿](https://github.com/rebelliongamestudio/game_design/blob/5eda242017156bea5af03e9de4a2341a9adb2040/docs/superpowers/specs/2026-09-28-missive-board-and-spies-design.md)。*
- **报告准不准，看地方**：国外、城墙后面、坏天气里都更差。这决定数字的范围有多宽、偏得有多远。*说过（早期），同上。*
- **他一到，时间停下，报告打开。** *说过（早期），同上。*

**信件**

- **按可信程度分四栏**：确定、很可信、值得参考、传闻。国王自己做的事永远算确定。*说过（早期），同上：「补给出发，信使送到信息让军队出发，行动什么的，都是ground truth」*
- **回执和每月的报告从不打断玩家。** *说过（早期），同上。*
- **看过的信就不算新的。** *说过（早期），同上：「玩家看过了信息就不算新的了」*
- **敌人进了国境，由元帅来说**，不停时间。*选过，[#1518](https://github.com/rebelliongamestudio/game_design/pull/1518)：「用这段」*

**信使**

- **去同一个地方的消息，一个信使全带上。** *说过（早期），[信使设计稿](https://github.com/rebelliongamestudio/game_design/blob/5eda242017156bea5af03e9de4a2341a9adb2040/docs/superpowers/specs/2026-09-27-courier-core-design.md)：「如果信息传递的target是同一个object，只需要一个信使即可以传达多个信息」*
- **信使用不完。** 他们沿着路走，天气只会让他们变慢。*说过（早期），同上。*

**不想要**

- **围城页面不说城里还有多少粮。** *同意过，[#1336](https://github.com/rebelliongamestudio/game_design/issues/1336#issuecomment-8173025700)：「照旧」*

## 怎么算做好了

> *还没说过：**INTEL-1**、**INTEL-2**。*

## 这个模块最后该有哪几篇

全部列在这里，按该先写哪篇的顺序排。下一篇写 `spies.md`：规则说过了，缺的是风险。

| 文档 | 回答什么问题 | 现在 |
|---|---|---|
| `spies.md` | 派一个间谍，玩家冒什么险，又能得到什么？ | 还没有，先答 INTEL-2 |
| `play.md` | 国王是怎么一步步知道大事不妙的，从第一个传闻到第一眼看见？ | 还没有，先答 INTEL-1、INTEL-4 |
| `sight.md` | 敌人在眼前、在远处、不见了，玩家各能知道些什么？ | 还没有，上面说过的已经够开头 |
| `letters.md` | 哪些消息必须马上送到玩家眼前，哪些可以等他自己来看？ | 还没有，先答[各个界面](../screens/README.md#问题单)的 SCR-5 |
| `couriers.md` | 一封信在路上会遇到什么？ | 还没有，先答 INTEL-3 |

## 问题单

最重要的排在前面。回一个字母就够；“无所谓”和“你替我选，做出来给我看”也都算回答。

1. **INTEL-1** 讲一次国王“不知道某件事”，而游戏因此更好玩的情形。不知道，该是什么感觉？
   A：威胁，外面有什么东西。 B：谜题，线索都在，看谁拼得起来。 C：代价，想知道就得付出点什么。
   *这个模块写的都是藏多少，没有一处写过为什么要藏。*
2. **INTEL-2** 间谍会出什么事？
   A：数字不准，没有更糟的，像现在这样。 B：可能被抓，对方就知道你在打探。 C：可能被收买，回来骗你。
   *现在没有人抓得到他、拦得住他，只是数字可能很宽或者偏了。所以派间谍只花一点钱，不用多想。*
3. **INTEL-3** 信件和命令在路上被截获，这个还要吗？
   A：要，双方都有，看运气。 B：要，但只有敌军正好挡在路上的时候。 C：不要了。
   *你当时说等有了会行动的敌人再做，现在有了（信使设计稿的 C 部分）。信件板上“值得参考”那一栏和一种秘密信使一直在等它，那一栏到现在永远是空的。选 C，这两样就去掉。*
4. **INTEL-4** 一个没有特别打探的玩家，该多早知道大入侵要来、来哪里？
   A：提前几个月知道要来；来哪里，得自己去探。 B：提前一周，两样都知道。 C：越过边境以前，什么都不能确定。
   *现在大约提前半年，御前会议会听说敌人在集结；点明哪里危险的传闻，在越境前 7 天才到。测试里打得好的那个国王，敌军一扎营就知道营地在哪里（[#1562](https://github.com/rebelliongamestudio/game_design/issues/1562)）。*
5. **INTEL-5** 敌人能看见周围 40 公里，国王的兵只有 12 公里，行军时往前最多 30 公里。是故意让他看得更远吗？
   A：是，他有备而来。 B：不是，两边该一样。 C：无所谓。
   *“双方都有迷雾”是你同意过的，这两个数是做的时候定的（[敌军设计稿](https://github.com/rebelliongamestudio/game_design/blob/5eda242017156bea5af03e9de4a2341a9adb2040/docs/superpowers/specs/2026-10-07-enemy-ai-and-battle-design.md) §2）。劫掠队的视线你说过不变（[#1780](https://github.com/rebelliongamestudio/game_design/issues/1780)）。*
