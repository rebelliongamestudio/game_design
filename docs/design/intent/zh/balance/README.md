# 平衡

所有模块的数字怎么定，怎么判断定得对不对。某个模块自己的数字写在那个模块里；一局该有多难、怎么收场见[难度与结局](../difficulty-and-endings/README.md)。

**现在做成的样子：** [ECONOMY_SYSTEM.md](../../../ECONOMY_SYSTEM.md) §12；[PROLOGUE_ACTS.md](../../../PROLOGUE_ACTS.md) §3.4；机器代玩的结果在 [#1343](https://github.com/rebelliongamestudio/game_design/issues/1343)。**工具：** `tools/balance/`，几种国王各按一种固定的办法治国，由机器玩满三年。**数据：** `data/` 各文件夹里的 `balance.csv`。

## 为什么要有它

> *机器代玩到底要证明什么，还没说过：**BAL-1**。现在用的标准（“太容易”“太难”“只有一个正确答案”）是一个 session 先写来用的，你随时可以推翻。*

## 玩家该有什么感觉

> *还没说过：**BAL-2**。*

## 想要，和不想要

**一个数字怎么定下来**

- **会改变玩法的规则，先量，把数字给你看过，再定。** *加税（[#1996](https://github.com/rebelliongamestudio/game_design/issues/1996)）和烧营地（[#1777](https://github.com/rebelliongamestudio/game_design/issues/1777#issuecomment-8174782048)）这两件，你都这样说过：「先合并，再试加长」。*
- **先有人玩过，再加新东西。** 亲手玩完一整局、结果出来以前，不开新系统。*同意过，[#1770](https://github.com/rebelliongamestudio/game_design/issues/1770#issuecomment-8183843031)：「三条都同意」。*
- **大功能先做能玩的最小一版**，你点头了再往下做。*同意过，同一处。*

**已经权衡过的**

- **挨打的敌军学会了全军一起回应，战争因此变难，就保持这么难。** *看过数字以后选的，[#1513](https://github.com/rebelliongamestudio/game_design/pull/1513)：「保留并合并」。*
- **早早到边境迎敌是最好的办法，但它换来的是一年，不是整场战争。** *同意过，[#1562](https://github.com/rebelliongamestudio/game_design/issues/1562)：「都按建议」。*
- **事件里的一个回答，可以只让某个人对国王的看法变差。** 有两件小事，还有公爵儿子那件事，代价加重了；其余照旧。*选过，[#1568](https://github.com/rebelliongamestudio/game_design/issues/1568)。*

## 怎么算做好了

> *还没说过：**BAL-1**、**BAL-2**、**BAL-3**。*

## 这个模块最后该有哪几篇

全部列在这里，按该先写哪篇的顺序排。下一篇写 `kings.md`：以后每张表都要拿它来对照。

| 文档 | 回答什么问题 | 现在 |
|---|---|---|
| `kings.md` | 哪几种治国的办法必须行得通？每一种最后该得到什么、失去什么？ | 还没有，先答 BAL-1、BAL-2、BAL-4 |
| `luck.md` | 玩法一样的两局，最多可以差多远？ | 还没有，先答 BAL-3 |
| `settling-a-number.md` | 哪些数字由你来选，哪些靠量，什么时候玩家一句话比表格更算数？ | 还没有，上面说过的已经够开头 |

## 问题单

最重要的排在前面。回一个字母就够；“无所谓”和“你替我选，做出来给我看”也都算回答。

1. **BAL-1** 爱打仗的、爱盖房子的、爱攒钱的、爱讲价的，四个国王各治国三年，放在一起比，该是什么样？
   A：都能赢，各在别处付出代价。 B：样样都做一点的最好。 C：可以有一种最好，只要它得靠本事才找得到。
   *每张表最先问的就是这个，还没有人答过。同一个习惯，入侵前先把自己的军团摆到边境，几乎不费什么命令就少丢 3.6 座城（[#1343](https://github.com/rebelliongamestudio/game_design/issues/1343#issuecomment-8127561132)）；到了叛乱里，20 局有 14 局因此丢了都城（[#1343](https://github.com/rebelliongamestudio/game_design/issues/1343#issuecomment-8138194068)）。*
2. **BAL-2** 一个三年里什么命令都不下的国王，最后该看到什么？
   A：王冠没了。 B：国家变穷变小，但他还是国王。 C：没什么特别的，国家照转，他也什么都没赢到。
   *现在他很有钱；税率没动过，第二年民心就快到 0 了（[#1343](https://github.com/rebelliongamestudio/game_design/issues/1343#issuecomment-8183935370)）；叛乱 20 局输 20 局（[#1343](https://github.com/rebelliongamestudio/game_design/issues/1343#issuecomment-8138194068)）。*
3. **BAL-3** 两个玩家做的事一样，两局该有多像？
   A：几乎一样，我做了什么才算数。 B：太平时差不多，打起仗来可以因为一仗而不同。 C：可以很不一样，意外也是乐趣。
   *只把敌军挪开几百米，同一局就能从 11 场战斗变成 79 场（[#1343](https://github.com/rebelliongamestudio/game_design/issues/1343#issuecomment-8108625484)）。*
4. **BAL-4** 严酷的统治该不该划算？
   A：划算一阵子，然后一下子崩掉。 B：也是一种正当的办法，每个月都有它自己的代价。 C：不该，它就应该比较差。
   *叛乱还没做进游戏的时候，机器扮演的严酷国王几乎是最有钱的，民心一点不剩，正统性却比什么都不做的国王还高（[#1343](https://github.com/rebelliongamestudio/game_design/issues/1343#issuecomment-8101438508)）。那以后还没有重新玩过他。*
