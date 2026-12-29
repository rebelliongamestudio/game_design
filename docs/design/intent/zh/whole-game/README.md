# 整个游戏

这是个什么游戏，做给谁玩，坐下来玩一晚上是什么样，以及它不是什么。其他模块都为这一页服务；某一部分该是什么样，写在那一部分自己的页面里。

**现在做成的样子：** 早先写过一份设想，在 [PRD.md](../../../PRD.md) §1 “Vision” 到 §4 “Core loop”，以及 §9 “Success metrics and kill criteria”。这里不重复它的内容，它现在还算不算数，见 **GAME-2**。**数据：** 没有自己的。

## 为什么要有它

> *还没说过：**GAME-1**。*

## 玩家该有什么感觉

> *还没说过：**GAME-1**。*

## 从头到尾走一遍

> *还没说过：**GAME-3**。回答以后写成 `play.md`。现在一个月是怎么转的，见 PRD.md §4。*

## 想要，和不想要

- **玩家就是国王，但国王不是棋盘上的一枚棋子。** 他不是一个在地图上挪来挪去的单位。*说过，[#1909](https://github.com/rebelliongamestudio/game_design/issues/1909)：「我希望删掉国王这个单位，不要作为可操控性单位了。」*
- **时间一直在走。** 命令下了就发出去；有事要禀报，就由那位大臣等着国王。不要攒着一起下的命令，不要命令记录，也不要月底的固定会议。*说过，[#715](https://github.com/rebelliongamestudio/game_design/issues/715#issuecomment-7947652959)。*
- **备战就是玩家在地图上做的那些事。** 不要专门一个“提高战备”的命令。*说过，[#714](https://github.com/rebelliongamestudio/game_design/issues/714#issuecomment-7947655845)。*
- **要让人相信真有这么一个国家。** 机器编的地名、奇怪的酒馆都要去掉。*说过，[#1599](https://github.com/rebelliongamestudio/game_design/issues/1599)。*
- **每年的大事要自己找上玩家。** *说过，[#1337](https://github.com/rebelliongamestudio/game_design/issues/1337)：「每一年的主线剧情大事要强行自动弹出。」其余的在[剧情](../story/README.md)里。*
- **做的人先玩，玩过再加。** 你完整玩过一局、问题收齐之前，不开新系统；大的功能先做一个最小的、能玩的版本。*同意过，[#1770](https://github.com/rebelliongamestudio/game_design/issues/1770#issuecomment-8183843031)：「三条都同意」。*

> *它绝对不能变成什么，还没说过：**GAME-6**。*

## 怎么算做好了

> *你还没说过。PRD.md §9 写了拿五个新玩家来检验的办法，那些标准对不对：**GAME-2**。*

## 这个模块最后该有哪几篇

全部列在这里，按该先写哪篇的顺序排。先写 `promise.md`：只有半页，其他每个模块都可以拿它来对照，而且只要先答 GAME-1 和 GAME-6。

| 文档 | 回答什么问题 | 现在 |
|---|---|---|
| `promise.md` | 这个游戏能给玩家什么别处没有的东西？它又不是什么？ | 还没有，先答 GAME-1、GAME-6 |
| `play.md` | 玩一个晚上，从坐下来到存档起身，是什么样？ | 还没有，先答 GAME-3 |
| `player.md` | 谁会玩它？他们已经懂什么，我们又不能指望他们懂什么？ | 还没有，先答 GAME-4 |
| `balance-of-parts.md` | 一个晚上里，朝堂、战争、土地、剧情各占多少？ | 还没有，先答 GAME-1 |
| `first-release.md` | 第一次给别人玩的版本，什么必须有，什么可以先缺？ | 还没有，先答 GAME-5 |
| `after-the-prologue.md` | 整场战役有多大？序章结束以后玩家还能做什么？ | 还没有，先答 END-6 |

## 问题单

最重要的排在前面。回一个字母就够；“无所谓”和“你替我选，做出来给我看”也都算回答。

1. **GAME-1** 玩家打完序章，去跟朋友讲。他最先讲的是什么？
   A：朝堂上的那些人。 B：他打的那场仗。 C：他喂饱、建起来的国家。 D：兄弟俩的恩怨。
   *两个部分抢同一段时间的时候，这决定谁让谁。让机器代玩数过：36 个月里，战斗和围城大约要问国王 160 次（[#1988](https://github.com/rebelliongamestudio/game_design/issues/1988)）。*
2. **GAME-2** 早先那份设想里有三句话，哪几句现在还算数？
   A：游戏的核心是议会和那些大臣。 B：一场战役大约六十年，分章节讲。 C：国王用自己的话下命令，或者点大臣的建议。
   *很多东西是照这三句做的（[PRD.md](../../../PRD.md) §1），可是没有一处写着它们是你的意思。第三句已经变了：没有语言模型的密钥，就没有可以写字的那一行（[#1874](https://github.com/rebelliongamestudio/game_design/issues/1874#issuecomment-8140749171)）。*
3. **GAME-3** 整个序章，坐在电脑前一共玩多久？愿意的话，再讲一个玩得过瘾的晚上。
   A：两三个小时，一两个晚上。 B：五到八个小时。 C：十个小时以上。
   *早先的设想写的是 A。36 个月一次都不停，最慢速要 2 小时 24 分，最快速 36 分钟。还没有人亲手玩完一整局并计时（[#1770](https://github.com/rebelliongamestudio/game_design/issues/1770)），你也可以等自己玩过再回答。*
4. **GAME-4** 首先是做给谁玩的？
   A：玩惯大战略、想要更好的人物的人。 B：喜欢故事、从没碰过这类游戏的人。 C：冲着打仗来的人。
   *这决定要解释多少、一段剧情可以多长、仗该有多难。*
5. **GAME-5** 给外面的人玩序章之前，什么必须齐？
   A：全部，一张图都不能少。 B：剧情场景的图要齐；章节卡片、Aymer 的立绘、开场动画可以先没有。 C：只要能从头玩到尾，缺一些也可以先拿出去。
   *计划里写的是什么都不能缺（[PRD.md](../../../PRD.md) §2）。后来你把卡片的图「先不带图显示」（[#1767](https://github.com/rebelliongamestudio/game_design/issues/1767)），Aymer 「先不画」（[#1769](https://github.com/rebelliongamestudio/game_design/issues/1769)），开场动画「先不做」（[#1300](https://github.com/rebelliongamestudio/game_design/issues/1300#issuecomment-8173024730)）。*
6. **GAME-6** 这个游戏最怕变成下面哪一种？
   A：打仗的游戏，朝堂只是摆设。 B：一本带几个按钮的小说。 C：一堆表格，数字最大的赢。 D：什么都不讲、随便玩的沙盒。
   *以后有了新主意，就拿这个答案来对照。*
