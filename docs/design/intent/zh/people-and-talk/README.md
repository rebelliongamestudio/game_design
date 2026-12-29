# 人物与对话

朝中有哪些人，他们长什么样、怎么说话，其中一个站到国王面前时会发生什么。大臣提议什么见[议会](../council/README.md)；主线的场景见[剧情](../story/README.md)；窗口整体的样子见[界面](../screens/README.md)。

**现在做成的样子：** 他们是谁、语言模型知道些什么，在 [role_player.md](../../../role_player.md)；怎么说话在 [role_voices.md](../../../role_voices.md)；[ART_DIRECTION.md](../../../ART_DIRECTION.md) 的 “The talk”；[GAME_RULES.md](../../../GAME_RULES.md) 的 “The talk”。**数据：** `data/council/`，姿势在 `data/screens/ui/`。

## 为什么要有它

> *还没说过：**PEOP-1**。*

## 玩家该有什么感觉

> *还没说过：**PEOP-1**。*

## 从头到尾走一遍

> *还没说过：**PEOP-1**。回答以后写成 `play.md`。*

## 想要，和不想要

**场面**

- **人站在对话框外面、框的上方**；文字在屏幕底部；人物的表情和姿势随着事情、随着玩家的选择变化。*说过，[#760](https://github.com/rebelliongamestudio/game_design/issues/760)。*
- **对话框是一页纸，镶压花皮革的边**，不要占满整个下半屏。*选过，[#1435](https://github.com/rebelliongamestudio/game_design/issues/1435)。*
- **不同的回答，要换来不同的表情**，表情和动作也要比原来丰富。*说过，[#1598](https://github.com/rebelliongamestudio/game_design/issues/1598)。* 为此加了五种：惊讶、担忧、觉得好笑、悲伤、骄傲。*同意过，#1598。*
- **姿势先只给主角做**；贵族里只有要开口说话的才做。*说过，#760：「先只做主角」。*
- **叛乱那几场大戏，本人在场就由本人来讲。** *说过，[#1763](https://github.com/rebelliongamestudio/game_design/issues/1763#issuecomment-8173017791)：「本人在场就本人讲」。*

**说的话**

- **英文用现代英语，一看就懂。** 时代感放在他们谈的事情里，不放在古词里。*说过，[#1601](https://github.com/rebelliongamestudio/game_design/pull/1601)。*
- **没有语言模型的密钥，对话里也不要处处碰到“这个用不了”**：可以写字的那一行不出现，设置里说一次密钥是干什么用的。*同意过，[#1874](https://github.com/rebelliongamestudio/game_design/issues/1874#issuecomment-8140749171)：「都按建议」。* 没事要说的大臣，用一句陈述句收尾，不要用问句。*选过，[#1874](https://github.com/rebelliongamestudio/game_design/issues/1874#issuecomment-8173015927)：「改成陈述句」。*
- **会议简报、请愿、叛乱前后的场面，都不让模型来写。** 简报以后要不要，问过新玩家再说。*同意过，[#1771](https://github.com/rebelliongamestudio/game_design/issues/1771#issuecomment-8119685741)：「都按建议」。*

**样子**

- **衣着符合时代，而且有贵气。** Isabeau 女王头上的羊角就是为此换掉的。*说过，[#1430](https://github.com/rebelliongamestudio/game_design/pull/1430)：「符合历史且高贵有气质」。*
- **Nora 公主要更英气、更真实。** *说过，[#891](https://github.com/rebelliongamestudio/game_design/issues/891)。*

## 怎么算做好了

- 如果一看就是机器做的，就是做错了。*说过，#760 和 #1435。*

> *一场好的对话该给玩家留下什么，还没说过：**PEOP-1**、**PEOP-4**。*

## 这个模块最后该有哪几篇

全部列在这里，按该先写哪篇的顺序排。先写 `play.md`：玩家和一个人相处，大半时间都在对话里，而且只要先答 PEOP-1。

| 文档 | 回答什么问题 | 现在 |
|---|---|---|
| `play.md` | 一场好的对话，从这个人走进来到离开，是什么样？ | 还没有，先答 PEOP-1 |
| `the-cast.md` | 哪些人玩家必须记得住？靠什么记住？ | 还没有，先答 PEOP-4 |
| `voices.md` | 把名字遮住，怎么听得出是谁在说话？ | 还没有，先答 PEOP-1、PEOP-4 |
| `faces.md` | 谁有哪些表情和姿势？脸什么时候变？ | 还没有，上面说过的已经够开头 |
| `trust.md` | 谁知道什么？谁对国王说真话？国王可以骗他们吗？ | 还没有，先答 PEOP-3 |

## 问题单

最重要的排在前面。回一个字母就够；“无所谓”和“你替我选，做出来给我看”也都算回答。

1. **PEOP-1** 讲一场好的对话。它是什么样的？
   A：觐见：短，有分量，做一个决定。 B：和一个熟人说话，不是句句都有用处。 C：讨价还价：两边都有所图，谁也不直说。
   *这决定他们说多长、没事的时候来不来，以及接下来写什么。*
2. **PEOP-2** 赏赐、私下谈话、许诺，现在都只能打字。没有密钥的国王也该有吗？
   A：该有，在对话里做成按钮。 B：不用，打字就是干这个的。 C：前两样做成按钮，许诺只能用话说。
   *按计划，失信是国王对一个人能做的最严重的事（[PRD.md](../../../PRD.md)，CS-2.3），可是没有密钥的玩家一次诺言也许不了。*
3. **PEOP-3** 国王可以对人说谎，并且有可能被拆穿吗？
   A：可以，这本来就是治国的一部分。 B：不要，要记的东西太多。 C：以后再说，序章里不要。
   *规则已经做好、也测过，但游戏里还没有地方用到（[role_player.md](../../../role_player.md) 的 “What they know”）。*
4. **PEOP-4** 过了一个星期，玩家还必须叫得出名字的五个人是谁？
   *一共二十多个人。选中的五个先写戏，表情最多，声音最鲜明。现在剧情最倚重的是公爵，而 Nora 公主要到第 15 个月才有第一场戏。*
