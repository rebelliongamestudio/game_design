# 战斗：一小撮人碰上一支军队

我方人太少、摆不成阵的时候怎么办。现在做成的样子：[GAME_RULES.md](../../../GAME_RULES.md) 的 “A small force”。数值：`data/battle/tactics.csv` 和 `data/battle/balance.csv`。

## 重点是什么

不到 200 人摆不成阵，但他们仍然有事可以决定，而且和一支大军要决定的事不一样。*同意过，[#1909](https://github.com/rebelliongamestudio/game_design/issues/1909) “Tactics for a small force”。*

## 想要

- **敌人不超过我方两倍：一个稳的，一个赌的。** *同意过，[#1909](https://github.com/rebelliongamestudio/game_design/issues/1909)：「行」。*
  - **游斗**：打一下就走，绝不站着挨打。自己死得少，敌人会泄气；但是打得轻，赢了也没有俘虏和战利品。适合弱的、累的、等援军的部队。
  - **夜袭**：天亮前扑进他的营地。成了，他乱；不成，我们乱。适合胆大又能干的指挥官，和现在就必须打败的敌人。
- **敌人超过两倍：冲出去，或者死在那里。** *同意过，[#1909](https://github.com/rebelliongamestudio/game_design/issues/1909)：「行」。*
  - **突围撤离**：可能失败，失败了一个也走不掉。
  - **宁死不降**：不溃、不退、不降。如果守住了战场，指挥官从此有了名声。
- **游斗要真的能磨掉敌人**：每回合让他多掉 9 点士气，不是 3 点。*选过，看着测出来的表选的，[#1909](https://github.com/rebelliongamestudio/game_design/issues/1909#issuecomment-8153593236)：「定为 9」。*
- **整支小部队只选一次**，在两军对峙的时候选。*同意过，[#1909](https://github.com/rebelliongamestudio/game_design/issues/1909)。*

## 不想要

- **敌人超过两倍时，不能普通撤退。** 不然谁也不会去冒险突围。*同意过，[#1909](https://github.com/rebelliongamestudio/game_design/issues/1909)。*
- **一对选择里，不能有一个永远是对的。** *同意过，[#1909](https://github.com/rebelliongamestudio/game_design/issues/1909)。*

## 万一……

| 万一 | 那就 | 出处 |
|---|---|---|
| 一个残缺的单位待在大军里 | 照用普通战术：算的是整方的人数 | 同意过，[#1909](https://github.com/rebelliongamestudio/game_design/issues/1909) |
| 斥候把敌人的人数估错了 | 按斥候估的算，不按真实数字 | 同意过，[#1909](https://github.com/rebelliongamestudio/game_design/issues/1909) |
| 后来有援军到 | 新来的按自己指挥官的选择打；不再重新选 | 同意过，[#1909](https://github.com/rebelliongamestudio/game_design/issues/1909) |
| 某个选择现在不能用 | 变灰显示，写明原因。贵族请求冲锋的处理正好相反：**BAT-5** | 同意过，[#1909](https://github.com/rebelliongamestudio/game_design/issues/1909) |
| 玩家正要让这样一支部队走近大得多的敌人 | 确认之前先警告他，并告诉他到时候撤不了 | 同意过，[#1909](https://github.com/rebelliongamestudio/game_design/issues/1909) |
| 人少的是敌人 | 敌人没有这四个选择 | 同意过，[#1909](https://github.com/rebelliongamestudio/game_design/issues/1909) |

## 怎么算做好了

- 我让 150 人从 1,000 人的敌军旁边走过去，游戏先警告我。我还是去了，于是有两个选择，都不好，而且选之前我就知道失败意味着什么。
- 150 对 150，我会在两个选择之间犹豫。如果我每次都选同一个，就是做错了。

*两条都是从同意过的规则推出来的，没有加新的愿望。*

## 还没定的

**BAT-5**（变灰还是藏起来）：见[问题单](README.md#问题单)。
