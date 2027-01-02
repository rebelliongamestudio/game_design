# 国王与命令

玩家就是国王，但地图上没有他这个人。这里讲他怎么下令（点击，或者自己写字），要付什么代价，命令在路上走多久，什么时候会被拒绝，怎么收回。大臣听了说什么，见[人物与对话](../people-and-talk/README.md)；议会给什么建议，见[议会](../council/README.md)。

**现在做成的样子：** [GAME_RULES.md](../../../GAME_RULES.md) 的 “The king and his orders” 和 “Laws”；[COUNCIL_SYSTEM.md](../../../COUNCIL_SYSTEM.md) 的 “Every order has a place of its own” 和 “Council debates”；[how_to_play.md](../../../how_to_play.md) 的 “Speaking and giving orders”。**数据：** `data/realm/order_costs.csv`、`data/realm/laws.csv`、`data/intel/balance.csv`。

## 为什么要有它

> *还没说过：**KING-1**。*

## 玩家该有什么感觉

> *还没说过：**KING-1**；信使在路上的时候：**KING-3**。*

## 从头到尾走一遍

> *还没说过。**KING-1** 到 **KING-3** 回答以后，就可以开始写 `play.md`。*

## 想要，和不想要

- **国王不是玩家调动的单位。** 以前他在场才有的东西，现在到处都有，包括开战前的仪式和选战术。*说过，[#1909](https://github.com/rebelliongamestudio/game_design/issues/1909)：「我希望删掉国王这个单位，不要作为可操控性单位了。国王单位相应的战略特征请更改为普遍的特征，包括对峙时的仪式，战术的处理等。」*
- **“我亲自去军中”留作剧情里的选择**，代价也留着，地图上什么都不动。*选过，#1909 “Decided by Samuel”。*
- **法令可以收回**：两位大臣为它吵起来的时候，付一道新法令的价钱就行。*说过，[#1992](https://github.com/rebelliongamestudio/game_design/issues/1992)：「能收回」；看过以后同意，[#1992](https://github.com/rebelliongamestudio/game_design/issues/1992#issuecomment-8186901584)：「可以，合并」。*
- **那场争执里的其他回答，要写明法令仍然有效。** *说过，#1992 “Decided by Samuel”。*
- **原来只能靠大臣的按钮或打字才能下的命令，都要有自己的位置**：派人打听、补空缺的席位、练兵、修路。*选过，[#1337](https://github.com/rebelliongamestudio/game_design/issues/1337) “Decided by Samuel”。*
- **命令全靠点击。写字的那一行暂时去掉，有没有 AI 密钥都一样**，对话里也不写。*说过，[#2177](https://github.com/rebelliongamestudio/game_design/issues/2177)：「暂时去掉吧，以后看情况再决定加不加」；对话里：选过，[#2066](https://github.com/rebelliongamestudio/game_design/issues/2066#issuecomment-8211557071)。还没做。*
- **行军的终点点在岸边的水上，就改到最近的岸边**，而且下令之前地图上就看得到。*选过，[#1281](https://github.com/rebelliongamestudio/game_design/issues/1281#issuecomment-8030783432)：「改到最近岸边」。*

## 怎么算做好了

- 自己的每一支军队都点得中、下得了令，紧挨着城镇的也一样。*说过（早期），是你自己碰到的毛病，[#376](https://github.com/rebelliongamestudio/game_design/pull/376)：「有时候我无法选择一个我方军队对其进行下令，特别是城镇边上的那些」。*

- 现在不能下的命令，变灰并写明原因，照[所有窗口共用的那条规矩](../battle/choices.md#想要)。

> *别的还没说过。*

## 这个模块最后该有哪几篇

全部列在这里，按该先写哪篇的顺序排。先写 `own-words.md`：打字有多重要，决定了其他命令都得从哪里下。

| 文档 | 回答什么问题 | 现在 |
|---|---|---|
| `own-words.md` | 自己写字能做到什么按钮做不到的事？写完得到什么回应？ | 先放着：写字暂时去掉了 |
| `play.md` | 下一道命令，从起念头到听说办成了，是什么样？ | 还没有，先答 KING-1、KING-3 |
| `couriers.md` | 国王的话要走几天才到，这对玩家意味着什么？ | 还没有，先答 KING-3 |
| `second-thoughts.md` | 国王能收回什么，到什么时候为止，付什么代价？ | 还没有，上面说过的已经够开头；然后答 KING-4 |
| `price.md` | 除了金子，一道命令还要付出什么？玩家什么时候感觉得到？ | 还没有，先答 KING-5 |
| `the-king.md` | 这位国王是谁：别人看得到他什么，他身上会发生什么事？ | 还没有，先答 KING-6 |

## 问题单

最重要的排在前面。回一个字母就够；“无所谓”和“你替我选，做出来给我看”也都算回答。

1. **KING-1** 当国王，最该是哪一种感觉？
   A：“我的话就是法律，只是传得慢。” B：“人人都想从我这里要点什么。” C：“整盘棋我都看得见，我在往前算。”
   *这决定力气花在哪里：命令和它走的路，桌边的人，还是纵观全局。*
2. **KING-3** 命令要走几天才到。这该给游戏带来什么？
   A：风险。可能到得太晚，玩家得提前想。 B：一点时代的味道，几乎感觉不到。 C：边境上有风险，都城附近几乎感觉不到。
   *现在战斗中的部队和船立刻听令，其他人都要等信使。为什么要等，没有一处写过。*
3. **KING-4** 玩家刚下了令，马上就后悔了。怎么办？
   A：时间还没往前走，就免费收回。 B：再付一次钱，和下新命令一样。 C：军队可以免费叫回来，法令不行。
   *收回这件事，只在议会争执里定过。别处都是新命令顶掉旧的，照样付钱；法令还得等一段时间才能再改。*
4. **KING-5** 每一道命令都必须有代价吗？
   A：都要有，哪怕只是两块金子。 B：只有会让他犹豫的才收，零碎的手续费去掉。 C：小事不收金子，但会损失某个人的好感。
   *现在行军收 2 金，买地的公证费也是 2 金；而一个不怎么折腾的国王，第 11 个月手里大约有 24,000 金（[#1564](https://github.com/rebelliongamestudio/game_design/issues/1564)）。*
5. **KING-6** 国王不在地图上了。玩家在哪里见得到他本人？
   A：哪里都见不到，坐在桌前的那个人就是国王。 B：在画面和剧情里。 C：他有自己的一页，身上也会出事。
   *这决定以后的画里能画什么，也决定能不能写他生病、受伤、出远门。*
