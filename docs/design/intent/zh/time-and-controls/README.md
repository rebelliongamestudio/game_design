# 时间与操作

时钟怎么走、有几档速度、什么会让它停下，鼠标和键盘怎么用，还有存档。窗口长什么样见[界面](../screens/README.md)；多少场战斗该停下来问，是[战斗](../battle/README.md#问题单)里的 **BAT-3**。

**现在做成的样子：** [GAME_RULES.md](../../../GAME_RULES.md) 的 “Time” 和 “The start of a battle”；[how_to_play.md](../../../how_to_play.md) 的 “Time”、“The map”、“Other keys”。**数据：** `data/screens/ui/balance.csv` 里 `time_*` 开头的行。

## 为什么要有它

> *还没说过：**TIME-1**。*

## 玩家该有什么感觉

> *还没说过：**TIME-1**。一局该玩多久：**GAME-3**。*

## 从头到尾走一遍

> *还没说过。**TIME-1** 和 **GAME-3** 回答以后，就可以开始写 `play.md`。*

## 想要，和不想要

- **主线的大事自己弹出来**，不用玩家去找。*说过，[#1633](https://github.com/rebelliongamestudio/game_design/issues/1633)：「不再少，并且每一年的主线剧情大事要强行自动弹出。」*
- **指的是主线的每一个事件**，不只是最大的那几件。时钟停住，等玩家答完，再照原来的样子继续。*选过，#1633 “Decided by Samuel”。*
- **不属于主线的小事件，等玩家来点。** *选过，#1633。* 如果一直没人听，就先让位给主线，以后再来。*同意过，#1633 “Status”。*
- **上一个回答带来了什么，先让玩家看完。** 主线的下一个事件最多等 20 秒；玩家自己往下走，就不用等满。*同意过，#1633 “Status”。*
- **遇到敌人弹出的窗口，点过以后，游戏不要停在那里。** 哪些遇敌会弹，看下一条。*说过（早期），[#459](https://github.com/rebelliongamestudio/game_design/pull/459)：「对峙界面照常弹出，点击后不要暂停游戏」。*
- **不是每次遇敌都停。** 只有一连串交战的第一次，或者胜算不好的时候才停，其余的记进日志。*同意过，[#1796](https://github.com/rebelliongamestudio/game_design/issues/1796#issuecomment-8140749139)：「都按建议」。*
- **打开任何一页，时间都停**；关上以后恢复原来的样子。*选过，[#2066](https://github.com/rebelliongamestudio/game_design/issues/2066#issuecomment-8211557071)，TIME-3。法律、信件、技艺、编年史、典籍还没这样做。*
- **剧情和遇敌之后，时间自己接着走；坏消息之后停着，等玩家来按。** *选过，[#2066](https://github.com/rebelliongamestudio/game_design/issues/2066#issuecomment-8211557071)，TIME-4。*
- **暂停要看得见。** 地图上所有会动的都冻结，风和待机的士兵也停；地图上出现一个淡淡的罗盘，一边变透明一边慢慢停住，最后留下很淡的一层，中间是暂停的形状。*说过，[#2066](https://github.com/rebelliongamestudio/game_design/issues/2066#issuecomment-8211557071)：「我希望游戏时间暂停的话，所有动画全部冻结，包括风，士兵待机全部冻结，整个游戏地图画面出现一个淡淡的逐步透明的罗盘缓缓暂停的动画，最后定格在非常淡的一层罗盘，中间是一个暂停的形状」。已经做好，[#2272](https://github.com/rebelliongamestudio/game_design/issues/2272)。* 罗盘是细长指针的星芒。*选过，[#2291](https://github.com/rebelliongamestudio/game_design/pull/2291)：「用星芒」。*
- **一幕还开着，别的窗口不能盖上来。** *同意过，#1796。*
- **敌人越过边境的消息，不停时钟。** *选过，[#1359](https://github.com/rebelliongamestudio/game_design/issues/1359#issuecomment-8065811326)。*

## 怎么算做好了

- 很多场战斗同时打，游戏也不会卡住。*说过（早期），是你自己碰到的毛病，[#472](https://github.com/rebelliongamestudio/game_design/pull/472)：「玩游戏到第三十天混战一多怎么卡死了」。*

> *现在停得算不算太多，等你亲手玩完一整局再说（[#1770](https://github.com/rebelliongamestudio/game_design/issues/1770)：「我先玩」；[#1988](https://github.com/rebelliongamestudio/game_design/issues/1988)）。*

## 这个模块最后该有哪几篇

全部列在这里，按该先写哪篇的顺序排。先写 `stops.md`：说过的话大多是关于它的，而且每做一个新窗口都要用到。

| 文档 | 回答什么问题 | 现在 |
|---|---|---|
| `stops.md` | 什么可以让时钟停下，什么不可以？停过以后自己接着走吗？ | 还没有，上面说过的已经够开头 |
| `play.md` | 平静的一个月，坐在电脑前是什么样？打仗的一个月呢？ | 还没有，先答 TIME-1、GAME-3 |
| `pace.md` | 一天、一个月、一局各要多久？没人来问的日子，用什么填？ | 还没有，先答 GAME-3 |
| `hand.md` | 每一种点击、拖动、按键做什么？时间在走的时候，玩家能做哪些事？ | 还没有，先答 TIME-2 |
| `saving.md` | 读档能让玩家反悔什么？游戏突然关掉，他会丢掉什么？ | 还没有，先答 TIME-5 |

## 问题单

最重要的排在前面。回一个字母就够；“无所谓”和“你替我选，做出来给我看”也都算回答。

1. **TIME-1** 时钟在走，没有人来问什么。这时候玩家该在做什么？
   A：看着地图上的动静。 B：读东西，准备下一步。 C：几乎不该有这种时候，总有事找上门。
   *这决定平静的日子是要填满、缩短，还是就这样。有一局亲手玩的，从第 5 天到第 17 天没有一件事要决定（[#1991](https://github.com/rebelliongamestudio/game_design/issues/1991)）；第一个月的新剧情只解决了那一个月。*
2. **TIME-2** 下令行军之前，玩家一定要先暂停吗？
   A：要，像现在这样。 B：不用，什么时候都能下令。 C：不用自己按，他一开始规划，游戏就自动暂停。
   *现在时钟在走，行军那一行就是灰的；可是颁布法令却可以。为什么不一样，没有写过。*
3. **TIME-5** 存档该是什么样？
   A：只有一个，玩家自己存，像现在这样。 B：可以有好几个，游戏也会自动存。 C：只有一个，由游戏自动写，做过的决定不能反悔。
   *这决定玩家能不能把一个选择重来一遍。现在只有一个手动存档，忘了存，游戏一意外关掉，这一局就没了。*
