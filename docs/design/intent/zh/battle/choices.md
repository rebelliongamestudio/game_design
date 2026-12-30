# 战斗：玩家决定什么

一场战斗里玩家决定什么，游戏什么时候停下来问他。现在做成的样子：[GAME_RULES.md](../../../GAME_RULES.md) 的 “The start of a battle”“Tactics”“A small force”“Orders in a battle”，和 [BATTLE_PARLEY.md](../../../BATTLE_PARLEY.md)。

## 重点是什么

战斗里的战略选择，王国的每一场战斗都该有，而不是国王恰好在哪场，哪场才有。*说过，[#1909](https://github.com/rebelliongamestudio/game_design/issues/1909)。* 起因是：使节和仪式是战争里最好的场面，玩家却可能打完整场入侵一次都没遇到（[#1797](https://github.com/rebelliongamestudio/game_design/issues/1797)）。

## 想要

- **两军对峙的时候，给每个单位选一个战术。** 战术不同，队形、动作、加成和弱点都不同。*说过，[#908](https://github.com/rebelliongamestudio/game_design/issues/908) K，标着“decided”的几条。*
- **敌人用什么战术不告诉玩家，只给一个提示，而且提示不一定准。** *说过，[#908](https://github.com/rebelliongamestudio/game_design/issues/908#issuecomment-7953389427)。*
- **仪式保留。** 由指挥官以国王的名义进行。*选过，#1909 “Decided by Samuel”。*
- **人太少，摆不成阵，就换别的选择**：[small-force.md](small-force.md)。
- **时间只在要紧的时候停**：一连串交战的第一次接触，或者我方胜算很差。其他接触只进日志。*同意过，[#1796](https://github.com/rebelliongamestudio/game_design/issues/1796#issuecomment-8140749139)：「都按建议」。*
- **现在不能选的，旁边还有别的可选，就变灰并写明原因；一个能选的都没有，就不问。** 游戏里每个窗口都照这条。*选过，[#2066](https://github.com/rebelliongamestudio/game_design/issues/2066#issuecomment-8211557071)，BAT-5。*
- **可以把一场战斗交给指挥官。** 后面的事件由他决定，结果用信送来。*同意过，[#1909](https://github.com/rebelliongamestudio/game_design/issues/1909#issuecomment-8155496664)：「行」。*

## 不想要

- **开打以后不能再换战术。** *说过，[#908](https://github.com/rebelliongamestudio/game_design/issues/908#issuecomment-7953389427)。*
- **国王不再给士气加成。** *说过，#1909：「去掉」。*
- **不能有一种仪式永远最好。** 祈祷给的不超过王旗。*同意过，[#1997](https://github.com/rebelliongamestudio/game_design/issues/1997)：「两处都调」。*
- **剧情还开着的时候，不能有窗口盖上去。** *同意过，#1796。*

## 万一……

| 万一 | 那就 | 出处 |
|---|---|---|
| 贵族想请求冲锋，但其实不可能准 | 他们就不来问 | 选过，[#1655](https://github.com/rebelliongamestudio/game_design/issues/1655) |
| 战斗很小，或者敌人很少 | 照样要选战术 | 选过，#1909 “Decided by Samuel” |

## 怎么算做好了

- 实力相等的情况下，没有哪个战术对其他战术的胜率超过六成。*同意过，[#1074](https://github.com/rebelliongamestudio/game_design/issues/1074#issuecomment-7991197042)：「战术数值用改动后的一套」，就是守住这条线的那一套。*
- 玩家打仗的时候会读窗口上的字。如果他不看就点“继续”，说明窗口太多了。*多少算多：**BAT-3**。*

## 还没定的

**BAT-3**（多少场要问）、**BAT-6**（弱战术要不要下限）：见[问题单](README.md#问题单)。
