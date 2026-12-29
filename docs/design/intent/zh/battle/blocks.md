# 战斗：部队怎么打，每个兵种干什么用

现在做成的样子：[GAME_RULES.md](../../../GAME_RULES.md) 的 “The lines”“A day of fighting”“What the map shows of a battle”；画面：[ART_DIRECTION.md](../../../ART_DIRECTION.md) 的 “A battle”。兵种之间谁克谁的数值在 `data/army/army_matchups.csv`。

## 重点是什么

两军以方阵相遇，单位对单位，玩家看方阵就知道战况。*说过，[#890](https://github.com/rebelliongamestudio/game_design/issues/890#issuecomment-7952515837)。*

## 想要

- **每个单位占一样大的地方**，不管什么兵种、多少人；大小相等的单位互相攻击。*说过，#890 和 [#908](https://github.com/rebelliongamestudio/game_design/issues/908)。*
- **方阵分前、中、后排，各做各的。** 步兵：前排蹲下，举盾平枪；中排持枪站着；后排把枪指向两侧。*说过，#890。*
- **骑兵打完要回来**：要么两列高速冲击两翼，要么正面冲穿再折返。*说过，#890。*
- **指挥官站得离自己的部队近。** *说过，#890。*
- **兵力多少，看倒下的人，也看一条小小的兵力条。** *说过，[#890](https://github.com/rebelliongamestudio/game_design/issues/890#issuecomment-7952598858)。*
- **战斗内外，兵人数量一样。** *说过，[#1520](https://github.com/rebelliongamestudio/game_design/issues/1520)：「一直保持原有的兵人数量。战斗和非战斗的兵人数量一致，不要压缩」。*
- **枪兵克骑兵。** 这个角色归枪兵，步兵变成普通的剑盾兵。*说过，[#1306](https://github.com/rebelliongamestudio/game_design/issues/1306#issuecomment-8148283953)：「枪兵克骑兵」。*
- **骑兵冲枪阵，要看得出来，也要付代价。** 枪兵和长戟兵跪下抵住，不让路；骑兵多死一半。*同意过，[#1306](https://github.com/rebelliongamestudio/game_design/issues/1306#issuecomment-8173026185)：「A+B」；多少，[#2044](https://github.com/rebelliongamestudio/game_design/pull/2044)：「多 50%」。正在审。*
- **两军合上以后，每一列都打**，哪怕两边都想守。*选过，[#1519](https://github.com/rebelliongamestudio/game_design/issues/1519)：「每一列都打」。*

## 不想要

- **不要混战成一团。** *说过，#890。*

## 怎么算做好了

- 两军实力相等时，主动进攻是值得的，但不会光靠进攻就定胜负。*同意过，[#1627](https://github.com/rebelliongamestudio/game_design/issues/1627)：「#1627 按建议改」，当时测出来是进攻方 77 : 56。*

## 还没定的

- **ARMY-1**，每个兵种各用一句话说是干什么用的：见[军队的问题单](../armies/README.md#问题单)。每个兵种说过什么，都在那里的表里。
