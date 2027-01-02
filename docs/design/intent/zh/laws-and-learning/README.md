# 法律与技艺

国王能颁布哪些法令，一条法令管什么、谁会介意；国家的两个分数（文艺复兴和骑士风尚），以及国家选哪一样来精通。为一条法令吵起来怎么裁决见[议会](../council/README.md)；命令怎么送到见[国王与命令](../king-and-orders/README.md)。

**现在做成的样子：** [GAME_RULES.md](../../../GAME_RULES.md) 的 “Laws” 和 “Development axes”；故事里的法律在 [PROLOGUE_ACTS.md](../../../PROLOGUE_ACTS.md) §6c。**数据：** `data/realm/`（`laws.csv`、`law_effects.csv`、`learning.csv`、`development_tier_effects.csv`）。

## 为什么要有它

> *还没说过：**LAW-1**。*

## 玩家该有什么感觉

> *还没说过：**LAW-1**。*

## 从头到尾走一遍

> *还没说过：**LAW-2**。回答以后按[模板](../templates/play.md)写成 `play.md`。*

## 想要，和不想要

**法律**

- **加税不只带来动荡，也让国王丢民心。** *说过，[#1996](https://github.com/rebelliongamestudio/game_design/issues/1996)：「民心也降」。* 每加一点，民心一次降 2；每减一点，还回来 1。*看过数字以后选的，[#1996](https://github.com/rebelliongamestudio/game_design/issues/1996#issuecomment-8183842364)：「每点 2，合并」。*
- **为法令吵起来的时候，可以把法令收回**，代价等于再颁布一道。*说过，[#1992](https://github.com/rebelliongamestudio/game_design/issues/1992)：「能收回」。*
- **大臣赞成还是反对一条法令，看这条法律本身管什么。** 表里原有的好恶照原样算，神父最介意宽容法令。*选过，[#1593](https://github.com/rebelliongamestudio/game_design/issues/1593)：“As they stand”（照原样）。*

**技艺**

- **跟着那两个分数走。** 分数升到一级，国王三选一，花金子，等几个月。*选过，[#1638](https://github.com/rebelliongamestudio/game_design/issues/1638)。*
- **偏向一边，就离另一边远一点**：选了这边，另一边扣 20 分。*选过，[#1638](https://github.com/rebelliongamestudio/game_design/issues/1638)；20 这个数是同意过的，[「按草图」](https://github.com/rebelliongamestudio/game_design/issues/1638#issuecomment-8116444274)。*
- **不要《文明》那种加点的科技树，也不要只靠人物带来技艺。** *两种都没选，[#1638](https://github.com/rebelliongamestudio/game_design/issues/1638)。*
- **序章只有两边的第一级**，后面几级先不给看。*选过，[#1638](https://github.com/rebelliongamestudio/game_design/issues/1638)；同意过，[「按草图」](https://github.com/rebelliongamestudio/game_design/issues/1638#issuecomment-8116444274)。*
- **有自己的一页和一枚书签，就在 LAWS 旁边**：一棵树，两根枝，每边三张纸。*同意过，[#1638](https://github.com/rebelliongamestudio/game_design/issues/1638#issuecomment-8116444274)：「按草图」。*
- **只有射石炮打得破堡垒。** 没有它，堡垒要靠云梯，或者饿到投降。*同意过，[#1638](https://github.com/rebelliongamestudio/game_design/issues/1638#issuecomment-8115473989)：「都按建议」。*

## 怎么算做好了

> *还没说过：**LAW-1**、**LAW-3**。*

## 这个模块最后该有哪几篇

全部列在这里，按该先写哪篇的顺序排。下一篇写 `learning.md`：你自己定过的事这里最多，只差 LAW-4。

| 文档 | 回答什么问题 | 现在 |
|---|---|---|
| `learning.md` | 六个选择各把国家变成什么样？玩家为此放弃了什么？ | 还没有，上面说过的已经够开头；LAW-4 补上缺口 |
| `play.md` | 一道法令，从起念头到最远的村子也照办，玩家看到什么、听到什么？ | 还没有，先答 LAW-1、LAW-2 |
| `tax-and-bread.md` | 国王怎么在金子和百姓之间拿捏？什么时候算过头了？ | 还没有，上面说过的已经够开头 |
| `laws-of-the-camp.md` | 军纪严的军队和别的军队，做出来的事有什么不同？玩家在哪里看得到？ | 还没有，先答 LAW-3 |
| `church-and-justice.md` | 教会和法庭能给国王什么，又向他要什么？ | 还没有，先答 LAW-3 |
| `two-ways.md` | 十年以后，讲骑士风尚的国家和讲文艺复兴的国家，看上去有什么不同？ | 还没有，先答 LAW-5；序章以后的事 |

## 问题单

最重要的排在前面。回一个字母就够；“无所谓”和“你替我选，做出来给我看”也都算回答。

1. **LAW-1** 颁布一道法令，应该是什么感觉？
   A：调一个旋钮：我缺金子、缺粮食，所以动它。 B：表个态：我就是这样的国王，爱我恨我随你们。 C：对一边许诺：每条法律都给我添一个朋友和一个敌人。
   *这决定页面上先给看什么：数字、人，还是话。*
2. **LAW-2** 三年里，玩家一共颁布几条法律？愿意的话，讲其中一条：为什么颁布，后来怎样了。
   A：三四条，每条都是大事。 B：十条左右。 C：经常，他一直在调。
   *现在税率、什一税、比武大会都是同样的信使送出去，看上去一个样。*
3. **LAW-3** 现在有 31 条法律，其中 23 条管军队。每一条都要让人感觉得到吗？
   A：要，太弱的就加强，或者拿掉。 B：留几条大的，小的并成一两份“军规”。 C：小的可以就是小的，给在意的人用。
   *向教会收什一税，一次进账 25 金，送这道法令却要花大约 41 金；税率加一点，每月大约多 315 金（[#2035](https://github.com/rebelliongamestudio/game_design/pull/2035)）。*
4. **LAW-4** 有的玩家从来不去碰“技艺”。序章里，他也该碰到一次这样的选择吗？
   A：该，到了某个月，人人至少有一次。 B：议会指给他看，他可以不要。 C：不用，这是给愿意去找的国王的。
   *当时测过：议会建议什么就做什么的国王，一次也没等到；每边颁布两条法律的，第 15、16 个月等到第一次（[#1638](https://github.com/rebelliongamestudio/game_design/issues/1638)）。*
5. **LAW-5** 放到整个游戏里，一个国家能不能把文艺复兴和骑士风尚都学到底？
   A：不能，到某个时候只能二选一。 B：能，但很晚，也很贵。 C：能，偏向只决定先后。
   *你定过，偏向一边就离另一边远；选 20 分的时候，给你看的数字又让偏一边的国王在序章里还拿得到第二个。后面几级怎么做，要先知道是哪一种。*
