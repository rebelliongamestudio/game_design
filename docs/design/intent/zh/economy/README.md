# 经济

王室的金子和货物从哪里来、花到哪里去，家族在钱和兵上欠国王什么。土地本身见[土地](../land/README.md)；一条法律管什么见[法律与技艺](../laws-and-learning/README.md)；军队怎么吃饭见[行军与补给](../march-and-supply/README.md)。

**现在做成的样子：** [ECONOMY_SYSTEM.md](../../../ECONOMY_SYSTEM.md) §3 到 §6、§8 到 §11；[GAME_RULES.md](../../../GAME_RULES.md) 的 “Economy”。**数据：** `data/economy/`、`data/realm/`、`data/army/companies.csv`。

## 为什么要有它

现在做成的用意在 [ECONOMY_SYSTEM.md](../../../ECONOMY_SYSTEM.md) §1：国王缺钱缺兵，就得和各家族讨价还价。

> *这是不是 Samuel 想要的，还没说过。*

## 玩家该有什么感觉

- **治理得不错的国王，钱开头难、后来宽裕，然后有更大的东西想要；他最需要的东西买不到。** *选过，「B+C」，[#2066](https://github.com/rebelliongamestudio/game_design/issues/2066#issuecomment-8204916051)，ECO-1。现在做出来的正好相反：一道命令都不下的国王，一年后大约有 25,700 金（[#1343](https://github.com/rebelliongamestudio/game_design/issues/1343#issuecomment-8127561132)）。*

## 从头到尾走一遍

> *还没说过：**ECO-2**。回答以后按[模板](../templates/play.md)写成 `play.md`。*

## 想要，和不想要

**金子用来干什么**

- **有钱的王室有三个花钱的地方**：给没有城墙的城修墙、雇佣兵团、赈济百姓。*选过，给你看的三个你全要了，[#1170](https://github.com/rebelliongamestudio/game_design/issues/1170)。*
- **雇佣兵买的是时间。** 十天之内到，军饷是普通士兵的三倍，欠饷就走人。*说过，[#1635](https://github.com/rebelliongamestudio/game_design/issues/1635)。价钱测过以后不改：同意过，[「都按建议」](https://github.com/rebelliongamestudio/game_design/issues/1635#issuecomment-8140777381)。*
- **赈济买的是民心**，大约 3,000 金，一年一次。*说过，[#1636](https://github.com/rebelliongamestudio/game_design/issues/1636)。*

**两个钱袋**

- **国王可以把自己的金子给国库**，什么时候都行，给多少都行。这是送，没有收回来的命令。代价是他本来可以买的地。*说过，[#1637](https://github.com/rebelliongamestudio/game_design/issues/1637)。*

**没有掏不空的钱袋**

- **卖得多，市场就满了。** 每卖一次价钱就跌一点，过几个月再涨回来；每月卖一点划算，一次全抛不划算。*同意过，[#1565](https://github.com/rebelliongamestudio/game_design/issues/1565)：「都按建议」。*
- **惯例之外向家族要钱，一年只能一次**；三年内再要，得罪人的程度翻倍。*同意过，[#1564](https://github.com/rebelliongamestudio/game_design/issues/1564)：「都按建议」。*

**没钱的时候**

- **要让国王知道为什么，也要让他翻得了身。** 元帅来信，写明哪些军团待在野外、附近又没有敌人，在外面要花多少，回家要花多少。一道命令就能让他们回家，不花金子。*同意过，[#1567](https://github.com/rebelliongamestudio/game_design/issues/1567)：「用 A，文字通过」。*

**怎么学会**

- **第一个月用主线教会经济和军事的基本操作**，不是在旁边加几件小事。*说过，[#1991](https://github.com/rebelliongamestudio/game_design/issues/1991)：「不是简单加两个小事，而要加上主线教学流程事件，主要教玩家经济和军事的基本操作。」*

## 怎么算做好了

> *还没说过：**ECO-2**。*

## 这个模块最后该有哪几篇

全部列在这里，按该先写哪篇的顺序排。下一篇写 `play.md`：把坐在电脑前的一个月讲清楚，才知道其他几篇里有多少该让玩家动手。

| 文档 | 回答什么问题 | 现在 |
|---|---|---|
| `play.md` | 平常的一个月和难熬的一个月，玩家在钱上看什么、决定什么？ | 还没有，先答 ECO-2 |
| `gold.md` | 什么值得攒钱去买？有钱的王室还缺什么？ | 还没有，上面说过的已经够开头 |
| `two-purses.md` | 国王和王室分开算钱，玩家什么时候会在意？ | 还没有，先答 ECO-3 |
| `houses.md` | 家族和国王互相欠什么？一个冷了心的家族怎么拉回来？ | 还没有，先答 ECO-4 |
| `summons.md` | 国王召集家族出兵：会等来什么？答复不好，他还能做什么？ | 还没有，先答 ECO-4 |
| `empty-treasury.md` | 金子没了：先出什么事，最后出什么事，谁来告诉他？ | 还没有，先答 ECO-5 |
| `loans.md` | 谁肯借钱给国王？到期那天他怕什么？ | 还没有，先答 ECO-6 |
| `trade.md` | 货物和贸易，哪些归玩家管，哪些自己会转？ | 还没有，先答 ECO-7 |

## 问题单

最重要的排在前面。回一个字母就够；“无所谓”和“你替我选，做出来给我看”也都算回答。

1. **ECO-2** 讲一个平常的月份：玩家在钱上做些什么？
   A：月底看一眼，基本让它自己转。 B：每月有一个真正的决定。 C：隔几天就有一件小事。
   *这决定多少事自动结算，多少事要写信来问。*
2. **ECO-3** 国库和国王的私库分开，是为了什么？
   A：真的两难：顾我家的地，还是顾这个国家。 B：符合那个年代，但挪钱要方便，不能卡住人。 C：其实一个钱袋就够了。
   *有一次国库是 −51，什么命令都下不了，国王的私库里却有 12,145；现在拒绝的时候会告诉他可以从私库里拿（[#1846](https://github.com/rebelliongamestudio/game_design/issues/1846)）。他当时到底该不该被卡住，没有写过。*
3. **ECO-4** 敌人打进来了，有一个家族一个兵也不派。玩家该怎么想？
   A：“是我平时冷落了他们。” B：“他们想要点什么，开个价吧。” C：“这是叛徒，我记住了。”
   *现在是 A 和 B：答复按平时待他们好不好算出来，国王可以加一次价。C 还没有专门的东西。*
4. **ECO-5** 国王会不会光因为没钱就完蛋？
   A：不会，没钱只是让他变弱，最后动手的是别人。 B：会，如果他对每次警告都不理。 C：只有欠了债才会，抵押的东西被人拿走。
   *现在是 A，写在 [ECONOMY_SYSTEM.md](../../../ECONOMY_SYSTEM.md) §1。那不是你说的话。*
5. **ECO-6** 国王什么情况下会去借钱？
   A：走投无路的国王，最后一招。 B：胆子大的国王，提前做一件大事。 C：基本没人借，序章里可以没有。
   *向家族、行会、外国借钱都做好了，有抵押，也会违约；但议会从来不提，机器代玩的国王大多数到最后钱都有剩（[#1343](https://github.com/rebelliongamestudio/game_design/issues/1343#issuecomment-8101438508)）。*
6. **ECO-7** 贸易有多少该归玩家管？
   A：自己转，他看到收成就行。 B：他决定和谁做生意，会因此得罪人。 C：再多一些，贸易应该是一种治国的路子。
   *现在他只能关掉一条商路，或者重新打开。*
