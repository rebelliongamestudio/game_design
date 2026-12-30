# 行军与补给

军队怎么走到一个地方，路上吃什么：道路、携带的粮、补给线、挨饿、就地征粮，以及把饥饿当武器。敌人想要什么见[敌人](../enemy/README.md)；兵营见[军队](../armies/README.md)；收成归谁见[经济](../economy/README.md)。

**现在做成的样子：** [GAME_RULES.md](../../../GAME_RULES.md) 的 “The march” 和 “Supply, hunger and conduct”。**数据：** `data/army/`，敌军那一边在 `data/battle/`。

## 为什么要有它

- **光靠饥饿也能赢下一场战争**，只是比打仗慢，自己的土地受的伤害也更大。*说过，[#1757](https://github.com/rebelliongamestudio/game_design/issues/1757) 的 “Decided by Samuel”。*
- **赢的那一刻，对方的国王来求和。** *选过，[#2066](https://github.com/rebelliongamestudio/game_design/issues/2066#issuecomment-8211557071)，SUP-2。还没做：现在饿回去的敌军过一季还会再来。游戏里还没有议和，Samuel 玩完一整局之前也不开新系统（[#1770](https://github.com/rebelliongamestudio/game_design/issues/1770)）。*

## 玩家该有什么感觉

> *还没说过：**SUP-1**。*

## 从头到尾走一遍

> *还没有从头讲过。结尾是对方国王来求和；其余的写进 `play.md`。*

## 想要，和不想要

**行军**

- **先选去哪里，再问带多少粮。** 定好终点以后，游戏才问带多少，并算出够吃几天。可以加途经点，也可以用鼠标把路线拉弯。*说过（早期），[行军路线设计稿](https://github.com/rebelliongamestudio/game_design/blob/5eda242017156bea5af03e9de4a2341a9adb2040/docs/superpowers/specs/2026-10-07-march-waypoints-design.md)第 7、9、10 条。*
- **坡太陡，军队就绕最近的路。** *说过（早期），[山坡设计稿](https://github.com/rebelliongamestudio/game_design/blob/5eda242017156bea5af03e9de4a2341a9adb2040/docs/superpowers/specs/2026-10-10-march-slope-detour-design.md)：「如果山坡斜度超过一定限制，军队必须走最近的绕道」*
- **走得快慢看地。** *说过（早期），[军队位置设计稿](https://github.com/rebelliongamestudio/game_design/blob/5eda242017156bea5af03e9de4a2341a9adb2040/docs/superpowers/specs/2026-10-06-army-location-and-town-defence-design.md)：「根据地形/有路没路区分快慢加成」*

**自己的兵怎么吃**

- **最多带 30 天的粮，出发前由玩家决定带多少。** *说过（早期），[补给设计稿](https://github.com/rebelliongamestudio/game_design/blob/5eda242017156bea5af03e9de4a2341a9adb2040/docs/superpowers/specs/2026-10-07-army-supply-lines-design.md)第 1 条。*
- **由玩家指定的城镇沿着道路供粮**，每天扣粮、花钱；地图上有一条淡淡的线，直到被敌军截断。*说过（早期），补给设计稿第 2、3 条。*
- **不到五天的粮，士气就受影响。** *说过（早期），第 7 条：「军队补给低于5天则会影响士气」。后来加了一句：当天吃饱的军团不掉。同意过，[#1730](https://github.com/rebelliongamestudio/game_design/pull/1730)：「都按建议」*
- **下令带多少，送到的就是多少。** *一起同意的，#1730。*
- **在自己的国土上行军，沿路城镇自动供粮，地图上看得见。** *说过，[#1782](https://github.com/rebelliongamestudio/game_design/issues/1782)：「自动领粮，相应动画逻辑要有」*
- **补给的消息很重要，要写进信里。** *说过（早期），补给设计稿第 6 条：「军队补给信息很重要，要反映在missive上」。写多少：**SUP-6**。*

**饿肚子的兵**

- **在敌国，他们会就地征粮；实在不行，没有国王点头也会动手。** 能补粮、涨士气，但有代价。**在本国，他们会逃。** *说过（早期），[征粮设计稿](https://github.com/rebelliongamestudio/game_design/blob/5eda242017156bea5af03e9de4a2341a9adb2040/docs/superpowers/specs/2026-10-10-foraging-and-desertion-design.md)；代价是在那里从提案里选的：训练、被刮干净的土地、受伤的人、国王的名声。*

**把饥饿当武器**

- **粮草用看得见的车队运，双方都一样**，可以抢走、烧掉。**玩家守住或者切断一段路，车队自己走**，不用给哪一支车队下命令。先做敌人的补给路，车队是下一步，还没做。*说过，#1757；玩家管多少：选过，[#2066](https://github.com/rebelliongamestudio/game_design/issues/2066#issuecomment-8204916051)，SUP-3。*
- **只有一种物资，不另设第二种粮。** *说过，#1757。*
- **敌人靠一条从营地来的路吃饭，路断了就一步步挨饿；玩家可以烧他的营地，也可以把自己的一个省清野。** *同意过，[#1777](https://github.com/rebelliongamestudio/game_design/issues/1777)。*

## 怎么算做好了

> *还没说过：**SUP-1**。测到的：补给路一直断着，12 局里有 10 局敌军在 50 到 55 天后回家（[#1777](https://github.com/rebelliongamestudio/game_design/issues/1777) 的 “Status”）。*

## 这个模块最后该有哪几篇

全部列在这里，按该先写哪篇的顺序排。下一篇写 `trains.md`：它是接下来就要做的东西，而“万一”的情况一条都还没写。

| 文档 | 回答什么问题 | 现在 |
|---|---|---|
| `trains.md` | 一支车队上了路，玩家能为它做什么，它会遇到什么？ | 还没有，上面说过的已经够开头 |
| `play.md` | 一场靠饥饿赢下的战争是什么样，从切断道路到敌人回家？ | 还没有，上面说过的已经够开头 |
| `feeding.md` | 要让军队吃饱，玩家得想到什么？哪些事自己就会发生？ | 还没有，上面说过的已经够开头 |
| `hungry-men.md` | 粮吃完了，自己的兵会怎么做？这算谁的错？ | 还没有，先答 SUP-4 |
| `scorched-land.md` | 国王什么时候会烧自己的土地？谁永远不会原谅他？ | 还没有，先答 SUP-5 |
| `marching.md` | 两条路，玩家凭什么选这一条？ | 还没有，上面说过的已经够开头 |
| `food-news.md` | 关于粮食，玩家必须知道什么，什么时候知道？ | 还没有，先答 SUP-6 |

## 问题单

最重要的排在前面。回一个字母就够；“无所谓”和“你替我选，做出来给我看”也都算回答。

1. **SUP-1** 一场战争的大部分时间里，粮食对玩家来说该是什么？
   A：出发前做的计划，计划做得好就不用再管。 B：一条要一直盯着、守着的战线。 C：主要是对付敌人的武器，自己的兵很少要操心。
   *三个答案，车队的做法都不一样。测试国王攻城的时候，送粮的数量已经修对了，他的兵每 100 天仍有 58 天在挨饿（[#1724](https://github.com/rebelliongamestudio/game_design/issues/1724#issuecomment-8110185839)）。*
2. **SUP-4** 一支军队在敌国被切断了，粮也吃完了，国王还能做什么？
   A：只能杀出来，出发前提醒过他。 B：付出代价，靠当地撑到把事办完。 C：打下一座城，吃城里的存粮。
   *现在是 A，带一点 B。玩家打下的城，彻底归他以前不供自己的军队吃，敌人打下的城却供敌人吃（[GAME_RULES.md](../../../GAME_RULES.md) 的 “A siege” 和 “A town the enemy has taken”）。*
3. **SUP-5** 烧自己的土地，是多重的一步？
   A：最后的办法，一辈子一次，大家会说很多年。 B：狠，但也是打仗的寻常手段。 C：无所谓，有用就行。
   *现在是当场掉一些民心和好感，十个月后土地复原。能不能更快打赢，还没有测过（#1777）。*
4. **SUP-6** 粮食出问题，什么时候该让时间停下来？
   A：不停，写信就够了。 B：有军团一点粮都不剩的时候。 C：再早几天，趁还来得及。
   *你说过补给的消息要写进信里。有一阵子，头 32 封信里有 17 封讲补给（[#1268](https://github.com/rebelliongamestudio/game_design/issues/1268)），后来合并了。现在第一批逃兵出现时，时间不停；开到最快，信还没打开，军队就没了（[#1789](https://github.com/rebelliongamestudio/game_design/issues/1789)）。*
