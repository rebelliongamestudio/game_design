# 围城

一座城和围着它的人：封锁、破墙、强攻、断粮、劝降，双方都算。围城的军队怎么吃饭见[行军与补给](../march-and-supply/README.md)；敌人往哪里去见[敌人](../enemy/README.md)；打下的土地交多少、什么时候易主见[土地](../land/README.md)。

**现在做成的样子：** [GAME_RULES.md](../../../GAME_RULES.md) 的 “Sieges and raids”。**数据：** `data/battle/`（`siege_*` 的表和行），`data/army/army_town_defence.csv`。

## 为什么要有它

- **玩家自己的军队也能围城、强攻、夺下敌人的城**，不是只有挨打的份。*同意过（早期），[围城设计稿](https://github.com/rebelliongamestudio/game_design/blob/5eda242017156bea5af03e9de4a2341a9adb2040/docs/superpowers/specs/2026-11-18-player-siege-design.md) §1。*

## 玩家该有什么感觉，从头到尾走一遍

> *还没说过：**SIEGE-1**。回答以后写成 `play.md`。*

## 想要，和不想要

**整体**

- **双方用同一套围城**：敌人和玩家规则一样。*说过（早期），围城设计稿 §1 第 2 条。*
- **五种办法都要能用**：挖地道、轰击、云梯、劝降、封锁。*说过（早期），同上第 1 条。先做能玩的部分：说过，[#1336](https://github.com/rebelliongamestudio/game_design/issues/1336) 的 “The order of the steps”。*
- **空城也不是白拿的。** 没有守军，城里人会拿起武器，不管城是谁的。*说过（早期），同上第 3 条。*
- **不能靠计时取胜**：在城外站得够久，城并不会因此归你。*同意过（早期），同上 “Anti-goals”。*
- **指挥官不能自作主张强攻。** *同意过（早期），同上。*
- **不能走一路、收一路空城。** *同意过（早期），同上。*

**强攻**

- **几支纵队一起上**，扎在城外的守军在路上就要打掉。*说过，[#717](https://github.com/rebelliongamestudio/game_design/issues/717#issuecomment-7951200957)。*
- **要死人。** *说过，[#717](https://github.com/rebelliongamestudio/game_design/issues/717#issuecomment-7952643248)。*
- **饿着肚子不能强攻**：命令会被拒绝并说明原因；正在准备的强攻，断粮那天取消。*同意过，[#1852](https://github.com/rebelliongamestudio/game_design/issues/1852#issuecomment-8140749161)：「都按建议」*

**城墙、火炮和地道**

- **一座城同时最多十门炮开火；堡垒只有炮能打破。** *同意过，[#1638](https://github.com/rebelliongamestudio/game_design/issues/1638#issuecomment-8115473989)：「都按建议」*
- **炮火之下，守军不能把墙全修好。** *同意过，[#1871](https://github.com/rebelliongamestudio/game_design/issues/1871#issuecomment-8140749181)：「都按建议」*
- **地道对堡垒没用，大约要 15 天、150 金，还可能塌。** *同意过，[#1336](https://github.com/rebelliongamestudio/game_design/issues/1336#issuecomment-8119685760)：「都按建议」*
- **国王可以花钱给没有墙的城筑墙**：大约 4000 金、三个月，而且不够每座城都修。*选过，[#1634](https://github.com/rebelliongamestudio/game_design/issues/1634)。*

**劝降**

- **墙没破、粮没断，城不会投降。** 墙破了，或者粮少了一半又没有援军，可以带着武器离开；快饿死了才肯当俘虏。*同意过，[#1336](https://github.com/rebelliongamestudio/game_design/issues/1336#issuecomment-8119685760)：「都按建议」*
- **劝降的七条小规则照旧**，其中一条：围城页面不说城里还有多少粮。*同意过，[#1336](https://github.com/rebelliongamestudio/game_design/issues/1336#issuecomment-8173025700)：「照旧」*

**地图上**

- **全都要看得见**：围着城的军队、云梯和器械、缺口、地道口。先出参考图。*说过，[#1336](https://github.com/rebelliongamestudio/game_design/issues/1336#issuecomment-8173025700)：「全都做」。正在做。*
- **军队排成一个个方阵，四面都有，隔开一段距离，面对着城；帐篷和器械在后面。不要木栅栏，也不要太整齐。** 靠海的一面不站人。*说过，[#1896](https://github.com/rebelliongamestudio/game_design/issues/1896)：「围城图不对，去掉木栅栏。军队排成一个个方阵集结在城堡下方，四面八方都有，且保持一定距离，面对城堡，军队后方是帐篷，攻城器械。」；对第一批图：「不对，太整齐了」；地图上试摆以后：「就这样定」。正在做。*

## 怎么算做好了

- 如果城是因为日子到了才破的，或者玩家一路走过去就能收城，就是做错了。*同意过（早期），围城设计稿 “Anti-goals”。*

> *该多久攻下一座城、守住一座城，还没说过：**SIEGE-2**、**SIEGE-3**。*

## 这个模块最后该有哪几篇

全部列在这里，按该先写哪篇的顺序排。下一篇写 `play.md`：规则都有了，但没有一处说它们合起来该是什么感觉。

| 文档 | 回答什么问题 | 现在 |
|---|---|---|
| `play.md` | 一场好的围城，从扎下第一座营到城门打开，是什么样？ | 还没有，先答 SIEGE-1 |
| `ways-in.md` | 五种办法，各在什么时候是聪明的选择？ | 还没有，先答 SIEGE-2 |
| `under-siege.md` | 我的城被围了，我能做什么，又只能看着什么？ | 还没有，先答 SIEGE-3 |
| `terms.md` | 什么时候谈下来比打下来更划算？ | 还没有，上面说过的已经够开头 |
| `after-the-fall.md` | 城门开了，百姓、守军和我的名声会怎样？ | 还没有，先答 SIEGE-4 |
| `raids.md` | 国王的兵能不能只烧只抢、不占城？为什么要这么做？ | 还没有，先答 SIEGE-5 |

## 问题单

最重要的排在前面。回一个字母就够；“无所谓”和“你替我选，做出来给我看”也都算回答。

1. **SIEGE-1** 一场好的围城，军队在城外等着的那几个星期，靠什么让人玩得下去？
   A：解谜，这座城该用哪种办法。 B：赛跑，是他们先饿死，还是我先断粮，还是援军先到。 C：等待，中间有几个难熬的时刻：一封信、一个条件、一条要塌的地道。
   *这决定力气花在破城的办法上、花在粮食和援军上，还是花在场面上。东西都做好了，但没有人说过它该是什么感觉。*
2. **SIEGE-2** 五种办法，是不是每一种都该在某个地方最好用？
   A：是，哪一种都不能没用。 B：不是，常用的有一两种就行，其他留给少见的情况。 C：慢的便宜，快的贵，这样就够了。
   *试玩测过：云梯大约 7 天能打开一座城，器械 10 天，饿降 56 到 100 天。国王的炮要 26 天，大半花在路上（[#1336](https://github.com/rebelliongamestudio/game_design/issues/1336#issuecomment-8110206110)），而学会射石炮要 3000 金。地道是后来才有的，那次没测。*
3. **SIEGE-3** 四个军团守在城墙后面，外面是敌军主力，双方都有粮。这座城该守住几成？
   A：一半左右。 B：几乎都守得住，城墙就是干这个的。 C：很少守住，城墙只是拖时间等援军。
   *测过：有城墙 20 次守住 8 次，有堡垒 10 次，没有墙一次都守不住（[#717](https://github.com/rebelliongamestudio/game_design/issues/717#issuecomment-7997827589)）。城墙该有多强，是做的人先定的，留给你来推翻。*
4. **SIEGE-4** 城被强攻打下来以后，城里怎么处置，由谁决定？
   A：每次都问国王。 B：按他定下的劫掠法令办，像现在这样。 C：指挥官按自己的性子来，后果国王担着。
   *现在洗劫一座城，就是拿走半个月的产出，没有别的：没有场面，城里也没有人记得。*
5. **SIEGE-5** 玩家能不能派兵去劫掠或破坏，而不占城？
   A：两样都要，像以前设计的那样。 B：只要劫掠。 C：都不要，那是敌人干的事。
   *你同意过的一份设计里两样都有（[战斗系统设计稿](https://github.com/rebelliongamestudio/game_design/blob/5eda242017156bea5af03e9de4a2341a9adb2040/docs/superpowers/specs/2026-10-16-battle-system-design.md) §13.3、§13.4），一直没做；现在游戏会拒绝这两种命令，也没有文档写过还要不要。*
