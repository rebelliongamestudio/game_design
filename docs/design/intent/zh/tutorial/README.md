# 教学

一个从没见过这个游戏的人，怎么学会玩：第一个月，第一年，命令被拒绝时说什么，还有典籍。这些场景作为故事，见[剧情](../story/README.md)；大臣的帮忙怎么慢慢减少，见[议会](../council/README.md)；第一年有多难，归[难度与结局](../difficulty-and-endings/README.md)。

**现在做成的样子：** 第一个月在 [PROLOGUE_ACTS.md](../../../PROLOGUE_ACTS.md) §3.8；第一幕每一场教什么在 [CHAPTER_0.md](../../../CHAPTER_0.md) §8；[COUNCIL_SYSTEM.md](../../../COUNCIL_SYSTEM.md) 的 “Scaffolding decay”；[REFERENCE_BOOK.md](../../../REFERENCE_BOOK.md)。**数据：** `data/story/`、`data/council/order_lessons.csv`、`data/screens/ui/book_entries.csv`。

## 为什么要有它

第一个月是为了教会玩家经济和军事的基本操作，而且用主线的事件来教，不是在旁边随便添两件小事。*说过，[#1991](https://github.com/rebelliongamestudio/game_design/issues/1991)：「不是简单加两个小事，而要加上主线教学流程事件，主要教玩家经济和军事的基本操作。」*

## 玩家该有什么感觉

> *还没说过：**TUT-1**。*

## 从头到尾走一遍

第一个月照同意过的设计走，表格在 [#1991](https://github.com/rebelliongamestudio/game_design/issues/1991) 的 “Design” 一节：国王盖一座粮仓，没有人相信它会不上锁；派人过去，路通了；最后问钥匙归谁。

> *第一年剩下的部分还没说过：**TUT-1**。*

## 想要，和不想要

**第一个月** *（同意过，[#1991](https://github.com/rebelliongamestudio/game_design/issues/1991)：「照提议做」）*

- **不打仗。**
- **国王第一次派兵，是走向挨饿的人**，而且有一个不派兵的选项。
- **每一课都有三种答法**：自己动手，交给大臣，或者拒绝。
- **门柱上的麦捆、公爵想要钥匙，早早就露出来。**

**第一年**

- **大臣用按钮提议具体的命令**，一年过完就停。想一直有人帮的玩家，可以一直留着。*选过，[#1337](https://github.com/rebelliongamestudio/game_design/issues/1337)。*
- **不划算的提议，要连后果一起说。** *说过，[#1516](https://github.com/rebelliongamestudio/game_design/pull/1516)：「提议，但说明后果」。*

- **新玩家在第 4 个月那次劫掠里学打仗**：像第一个月那样，一步步带着打。*选过，[#2066](https://github.com/rebelliongamestudio/game_design/issues/2066#issuecomment-8211557071)，TUT-2。还没做。*

**典籍**

- **一个可以查游戏里各种说法的地方**：兵种和装备、战斗和围城、法律、庄园，还有中世纪特有的东西。*说过，[#1684](https://github.com/rebelliongamestudio/game_design/issues/1684)。*
- **每一条先用大白话讲规则**，再引一两句游戏世界里某本书的话。不要只有规则，也不要通篇都用古人的口气。*选过，#1684。*

## 怎么算做好了

- 到第 30 天，这些玩家都碰过了：建造、颁布法律、看月底的账；行军、补给、扎营。*同意过，[#1991](https://github.com/rebelliongamestudio/game_design/issues/1991)。*

> *一年以后玩家该会什么，还没说过：**TUT-1**、**END-4**。*

## 这个模块最后该有哪几篇

全部列在这里，按该先写哪篇的顺序排。先写 `first-month.md`：设计已经同意过，只差收拢成一篇。

| 文档 | 回答什么问题 | 现在 |
|---|---|---|
| `first-month.md` | 玩家哪一天做什么？他不肯做又怎样？ | 还没有，上面说过的已经够开头 |
| `first-year.md` | 第一个月以后再学什么？先后怎么排？哪些留到以后？ | 还没有，先答 TUT-1、END-4 |
| `learning-war.md` | 没人教过打仗，玩家怎么撑过第一场战斗？ | 还没有，上面说过的已经够开头 |
| `after-an-order.md` | 命令下了以后、命令被拒绝的时候，游戏说什么？ | 还没有，先答 TUT-3 |
| `the-books.md` | 玩家会查什么？一条怎么写才值得读？ | 还没有，上面说过的已经够开头 |
| `second-time.md` | 已经都会了的人，会碰到什么？ | 还没有，先答 TUT-4 |

## 问题单

最重要的排在前面。回一个字母就够；“无所谓”和“你替我选，做出来给我看”也都算回答。

1. **TUT-1** 第一年过完，大臣不再提议命令了。这时一个新玩家该说得出哪句话？
   A：“这个国家我自己管得了。” B：“这些人我认识了，也知道他们要什么；别的以后慢慢学。” C：“我搞砸过一次，而且知道为什么。”
   *第一个月要教什么，已经列清楚了。后面十一个月，每场戏各教一点，但没有写过加起来该学会什么。*
2. **TUT-3** 第一年里，大臣什么时候该解释一道命令带来了什么？
   A：每种命令的第一次，像现在这样。 B：每道命令之后。 C：只在结果出乎玩家意料的时候。
   *A 是做的人先定的，留给你改（[#1695](https://github.com/rebelliongamestudio/game_design/issues/1695)）。*
3. **TUT-4** 有人开始玩第二局。这些课怎么办？
   A：一个设置，全部关掉。 B：留着，它们本来就是剧情的一部分。 C：玩家自己做过了，那一课就不再出现。
   *现在有一部分是 C：已经造过粮仓、改过税的国王，不会再碰到那两场。没有设置能把这些课关掉。*
