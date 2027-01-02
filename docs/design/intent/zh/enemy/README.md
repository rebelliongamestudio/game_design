# 敌人

入侵：谁来，什么时候来，每支敌军想要什么，怎么挑目标，什么时候放弃。谁会接战、走了付什么代价见[战斗：离开](../battle/leaving.md)；敌军吃什么见[行军与补给](../march-and-supply/README.md)；怎么攻城见[围城](../siege/README.md)；自己国家的叛军见[派系](../factions/README.md)。

**现在做成的样子：** [GAME_RULES.md](../../../GAME_RULES.md) 的 “The enemy”；日期和场面在 [PROLOGUE_ACTS.md](../../../PROLOGUE_ACTS.md) §3.5、§4.1。**数据：** `data/battle/ai_doctrines.csv`，`data/maps/beria/military/raid_hosts.csv`。

## 为什么要有它

- **开篇这一章里的一次压力，不是一套通用的战争**：敌军越境，玩家隔着慢吞吞的信使和迷雾组织防御。*同意过（早期），[敌军设计稿](https://github.com/rebelliongamestudio/game_design/blob/5eda242017156bea5af03e9de4a2341a9adb2040/docs/superpowers/specs/2026-10-07-enemy-ai-and-battle-design.md) §1：「教程章节里的一次性压力事件,不是通用战争框架」。这句话留着：「早期的都留着」，[#2066](https://github.com/rebelliongamestudio/game_design/issues/2066#issuecomment-8211557071)。*
- **一场要熬过去的风暴，也是一个有面孔、有理由的人，军队是他的。** *选过，「A+C」，[#2066](https://github.com/rebelliongamestudio/game_design/issues/2066#issuecomment-8204916051)，ENEMY-1。人还没做：剧情里还没有一个那一国的人物。*

## 玩家该有什么感觉，从头到尾走一遍

> *还没说过：**ENEMY-2**。回答以后写成 `play.md`。*

## 想要，和不想要

**他会做什么**

- **几支敌军，各有各的习惯**：主力找富裕的城，劫掠队找没人守的地，后队跟着主力。*同意过（早期），敌军设计稿 §2。*
- **双方都隔着迷雾**：他只知道自己看得见的，玩家对他也只有估计。*同意过（早期），同上。*
- **他留在国内的兵，碰上了会打，但不会自己找上门。** *同意过，[#1605](https://github.com/rebelliongamestudio/game_design/issues/1605)：「都按建议」*
- **他靠一条从营地来的路吃饭，这条路可以切断。** *同意过，[#1777](https://github.com/rebelliongamestudio/game_design/issues/1777)。*
- **劫掠队先看兵力，五成胜算就打。** *说过，[#1780](https://github.com/rebelliongamestudio/game_design/issues/1780)；完整的在[战斗：离开](../battle/leaving.md)。*

**他什么时候放弃**

- **在边境受挫，丢的是时间，不是整场战争**：主力回家，集结一季再来，最多两次，死掉的人不补。*同意过，[#1562](https://github.com/rebelliongamestudio/game_design/issues/1562)：「都按建议」* *这算同一场风暴的后几阵，不是另一场战争：选过，[#2066](https://github.com/rebelliongamestudio/game_design/issues/2066#issuecomment-8211557071)。饿垮的时候他来求和，不再来，见[行军与补给](../march-and-supply/README.md)。*
- **输掉的纵队占到全军三分之一，敌军才回家**；难度就按这样来。*说过，[#1513](https://github.com/rebelliongamestudio/game_design/pull/1513)：「保留并合并」*
- **觉得没有东西值得拿的敌军，不会再来**，等重新测过再说。*同意过，#1562：「按建议，先不改」*

**他能把玩家怎么样**

- **丢一座城会痛，但游戏不会就此结束。** *同意过（早期），敌军设计稿 §1：「不 Game Over」*
- **人数要可信。** 这句说的是一张画：「敌人的数量多的太夸张了，中世纪战争也没有那么多人数参战，改的真实一点」*（说过，[#1639](https://github.com/rebelliongamestudio/game_design/issues/1639#issuecomment-8148406172)）。地图上的敌军是不是也一样：**ENEMY-4**。*

## 怎么算做好了

- 玩家读得懂他：从传闻和斥候猜得到他想打哪里，而且来得及应对。*同意过（早期），敌军设计稿 §1。*

> *好的应对办法该有几种，还没说过：**ENEMY-3**。*

## 这个模块最后该有哪几篇

全部列在这里，按该先写哪篇的顺序排。下一篇写 `play.md`：先答 ENEMY-2，这场战争的每个数字都要靠它。

| 文档 | 回答什么问题 | 现在 |
|---|---|---|
| `play.md` | 整场入侵是什么样，从第一个传闻到最后一个敌人离开？ | 还没有，先答 ENEMY-2 |
| `main-host.md` | 敌军主力想要什么，玩家怎么让他落空？ | 还没有，先答 ENEMY-3 |
| `raiders.md` | 第一个夏天的劫掠是来教什么的，可以让玩家损失多少？ | 还没有，先答 ENEMY-5 |
| `signs.md` | 玩家凭哪些迹象看出敌人下一步要干什么？ | 还没有，上面说过的已经够开头 |
| `strength.md` | 来多少人，带什么兵种，打着打着会怎么变？ | 还没有，先答 ENEMY-4 |
| `who-they-are.md` | 对面那个人是谁，他为什么要来？ | 还没有，先定他是谁、为什么来 |
| `how-it-ends.md` | 除了他自己回家，这场战争还能怎么结束？ | 还没有，先答 DIP-3 |

## 问题单

最重要的排在前面。回一个字母就够；“无所谓”和“你替我选，做出来给我看”也都算回答。

1. **ENEMY-2** 入侵最难的那一周，玩家在做什么？能从头到尾讲一遍更好。
   *敌军在营地待了大约八个月，第 20 个月底越境。日期和场面都定了，该是什么感觉还没有。*
2. **ENEMY-3** 玩家早早把自己的兵放在边境那座城，战争就差不多结束了。这样对吗？
   A：对，看得远的人应得的。 B：这一次救得了他，下一次敌人该换条路。 C：有帮助，但光靠这一招不能够。
   *试玩五局，这样做的国王一座城都没丢，其中四局敌军没有再来（[#1343](https://github.com/rebelliongamestudio/game_design/issues/1343#issuecomment-8096290011)，那时敌人的补给路还没做）。当时也给过你“第一座目标城不固定”这个选项，你选的是过一季再来（#1562）。*
3. **ENEMY-4** 入侵该来多少人？
   A：就像现在，主力一万人左右。 B：少一些，在那个年代几千人已经是大军。 C：数字无所谓，只要让人觉得太多了。
   *数过，主力有 10270 人（[#717](https://github.com/rebelliongamestudio/game_design/issues/717#issuecomment-7997827589)）；地图上一个兵人代表一百人。要是减少，粮食、城镇、战斗都会一起变，所以早点知道比较好。*
4. **ENEMY-5** 玩家完全不理第一个夏天的劫掠，会怎样？
   A：几乎没事，只是个警告。 B：烧掉一些地，让他学会应对。 C：伤得不轻，一整年都缓不过来。
   *全交给家族去挡，24 场里有 17 场赢（[#1931](https://github.com/rebelliongamestudio/game_design/pull/1931#issuecomment-8153036769)），所以国王不来也行。*
