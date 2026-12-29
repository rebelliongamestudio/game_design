# 派系

朝中的人结成一伙反对国王：一个派系怎么形成、怎么壮大，国王怎么跟它讨价还价，以及它真的起兵以后的那场战争。派系里的人见[人物与对话](../people-and-talk/README.md)；逮捕和流放见[御前会议](../council/README.md)；公爵的那些场景见[剧情](../story/README.md)；仗有多难打，归[难度与结局](../difficulty-and-endings/README.md)。

**现在做成的样子：** [COUNCIL_SYSTEM.md](../../../COUNCIL_SYSTEM.md) 的 “Factions” 和 “Open revolt”；月份安排在 [PROLOGUE_ACTS.md](../../../PROLOGUE_ACTS.md) §5。**数据：** `data/council/` 里以 `faction` 和 `revolt` 开头的文件。

## 为什么要有它

> *还没说过：**FAC-1**。*

## 玩家该有什么感觉

> *还没说过：**FAC-1**。*

## 从头到尾走一遍

> *还没说过：**FAC-1**、**FAC-2**。回答以后写成 `play.md`。*

## 想要，和不想要

**打起来之前**

- **国王没查到的事，就不显示给他看。** 有人告诉过他，编年史里才会出现密谋。*选过，[#1338](https://github.com/rebelliongamestudio/game_design/issues/1338)。*
- **每个阶段的那一页，写现在是什么情形、他能做什么**，不写接下来会怎样。*选过，#1338。*
- **公爵的派系还在时，Corina 和 Edgar 只在剧情还用得着的那段时间不能抓。** *同意过，[#1625](https://github.com/rebelliongamestudio/game_design/issues/1625)：「都按建议」。*
- **扣住公爵的儿子要有用处**：换来一个月，然后国王得决定这个儿子怎么办。*同意过，[#1568](https://github.com/rebelliongamestudio/game_design/issues/1568)；之前你先问了：「换来一个月的时间，然后呢？儿子怎么处理？」*

**战争**

- **叛乱在地图上打**，不是算一个数了事。*选过，[#709](https://github.com/rebelliongamestudio/game_design/issues/709#issuecomment-7948231475)。*
- **时间对国王不利。** *说过，[#1232](https://github.com/rebelliongamestudio/game_design/issues/1232)：「对国王不利」。* 他有 180 天。*说过，[#1232](https://github.com/rebelliongamestudio/game_design/issues/1232#issuecomment-8173026640)：「保持 180 天」。*
- **王后和 Brandt 爵士如果公开站在派系里，就跟着走**，各有一场戏。*说过，#1232：「跟着走，各补一场」。* 战争结束以后，两人再各有一小场。*选过，[#1233](https://github.com/rebelliongamestudio/game_design/issues/1233)。*
- **都城有危险，要提醒国王三次**：起兵之前，都城被围的第一天，叛军拔营的时候。*同意过，[#1232](https://github.com/rebelliongamestudio/game_design/issues/1232#issuecomment-8149883202)：「都按建议」。*
- **剧情等战争**：仗没打完，这一章就不收尾，最晚等到第 40 个月。*同意过，[#1232](https://github.com/rebelliongamestudio/game_design/issues/1232#issuecomment-8115473651)：「都按建议」。*
- **叛军有自己的旗**：王室的狮子掉个头，白色、戴冠，梅紫底。*选过，[#1232](https://github.com/rebelliongamestudio/game_design/issues/1232#issuecomment-8185574341)：「旗用 B」。*

## 怎么算做好了

> *还没说过：**FAC-2**、**END-3**。*

## 这个模块最后该有哪几篇

全部列在这里，按该先写哪篇的顺序排。先写 `play.md`：派系对玩家来说到底是什么，决定了其他几篇；先答 FAC-1 和 FAC-2 就能写。

| 文档 | 回答什么问题 | 现在 |
|---|---|---|
| `play.md` | 看着一个派系从第一句闲话长到最后收场，是什么样？ | 还没有，先答 FAC-1、FAC-2 |
| `ways-out.md` | 跟派系讲和、把它拆散、把它打垮，各要做到什么？各值多少？ | 还没有，先答 END-3 |
| `signs.md` | 国王什么时候、从谁那里知道什么？哪些事可以让他措手不及？ | 还没有，先答 FAC-1 |
| `revolt.md` | 跟公爵的这场仗，从起兵到最后一天该怎么走？ | 还没有，上面说过的已经够开头 |
| `defeat.md` | 国王怎样算输掉这场仗？他会觉得是自己造成的吗？ | 还没有，先答 FAC-3 |
| `small-parties.md` | 公爵以外的那些派系是干什么用的？能闹到多大？ | 还没有，先答 FAC-4 |

## 问题单

最重要的排在前面。回一个字母就够；“无所谓”和“你替我选，做出来给我看”也都算回答。

1. **FAC-1** 公爵的旗竖起来了。那一刻玩家心里该想什么？
   A：“我早看出来了，本来拦得住。” B：“真没想到他会这么做。” C：“也好，这下可以了结了。”
   *这决定之前的征兆要多明显。现在密探总管不得力，国王可能完全不知道有密谋；而且第 26 个月到开战之间原来什么都没讲，后来才补了一个征兆（[#1763](https://github.com/rebelliongamestudio/game_design/issues/1763)）。*
2. **FAC-2** 十个人第一次玩，该有几局打到公开叛乱？
   A：八局以上，它就是序章的高潮。 B：一半左右。 C：两三局，只有放任不管的国王才会碰上。
   *从第 33 个月起，一个一直硬顶着的派系就算不强，剧情也会让它起兵。十局试玩里有四局是这样（[#1763](https://github.com/rebelliongamestudio/game_design/issues/1763#issuecomment-8141830749)）。*
3. **FAC-3** 180 天到了，可是都城还在国王手里，军队也还在。会怎样？
   A：照样被废黜，像现在这样。 B：贵族们来谈条件，他可以拒绝一次。 C：损失很大，但王冠还在。
   *试打了 32 场，一个每次警告都听的国王输了 16 场，全是因为天数用完，没有一场是因为丢了都城（[#1232](https://github.com/rebelliongamestudio/game_design/issues/1232#issuecomment-8178379230)）。*
4. **FAC-4** 国王自己的决定还会引出四个小派系。它们该闹到什么程度？
   A：递请愿、扣着该交的税不交，像现在这样。 B：到后面的章节也可以起兵。 C：该再少一点，好让公爵那一派更突出。
   *计划里，序章以后所有派系都能起兵（[PRD.md](../../../PRD.md) §10）。四份请愿的文字你都看过、放行了（[#1697](https://github.com/rebelliongamestudio/game_design/pull/1697)），但没有写过要它们来干什么。*
