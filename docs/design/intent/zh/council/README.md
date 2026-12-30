# 议会

国王身边的五位大臣：他们带来什么事，怎么看国王，怎么吵架，一个人怎么坐上这个位子、又怎么失去它。结党反对国王的是[派系](../factions/README.md)；一个人长什么样、怎么说话是[人物与对话](../people-and-talk/README.md)；法律有什么用是[法律与技艺](../laws-and-learning/README.md)。

**现在做成的样子：** [COUNCIL_SYSTEM.md](../../../COUNCIL_SYSTEM.md)，除去 “Factions” 和 “Open revolt” 两节。**数据：** `data/council/`。

## 为什么要有它

- **议会是游戏的核心。** *选过，[#2066](https://github.com/rebelliongamestudio/game_design/issues/2066#issuecomment-8204916051)，GAME-2。*

## 玩家该有什么感觉

- **三年下来，五位大臣个个都有所图，谁也不能全信。** *选过，[#2066](https://github.com/rebelliongamestudio/game_design/issues/2066#issuecomment-8204916051)，COUN-1。*

## 从头到尾走一遍

> *还没说过：**COUN-2**。回答以后写成 `play.md`。*

## 想要，和不想要

**帮忙**

- **第一年大臣会提议具体的命令；从第二年起只说哪里不对**，不再给按钮。第三年不能帮得比这更少。*选过，[#1337](https://github.com/rebelliongamestudio/game_design/issues/1337)；说第三年的原话：「不再少」。*
- **按钮没了，命令不能跟着没了。** 要先给它一个自己的地方。*选过，#1337，当时说的是四个命令。*
- **大臣可以出对自己好、对国王不好的主意，细心的玩家当场看得出来。** 写明是谁说的（[#2171](https://github.com/rebelliongamestudio/game_design/issues/2171)），也留下看得出来的线索。*选过，[#2066](https://github.com/rebelliongamestudio/game_design/issues/2066#issuecomment-8211557071)，COUN-3。还没做。*
- **不划算的提议也可以提，但要说清后果。** *说过，[#1516](https://github.com/rebelliongamestudio/game_design/pull/1516)：「提议，但说明后果」。*
- **谁出的主意，国王照做了，谁就不能因此怨他。** *同意过，[#2031](https://github.com/rebelliongamestudio/game_design/pull/2031)：「可以」。*

**记性和好恶**

- **过了几个月，大臣会提起国王做过的事**：说别的事时顺带一句，不解释。*选过，[#1682](https://github.com/rebelliongamestudio/game_design/issues/1682)，三种办法里挑的。*
- **保卫自己的国家，不该把大臣都得罪光。** 在国内行军谁也不会介意；同一天的行军只算一个决定。*同意过，[#1563](https://github.com/rebelliongamestudio/game_design/issues/1563)：「都按建议」。*
- **选项下面写明谁会不满**，不写数字。*说过，[#1763](https://github.com/rebelliongamestudio/game_design/issues/1763#issuecomment-8173017791)：「写名字」。*

**争执和席位**

- **为一道法令吵起来的时候，可以把它收回**，代价等于再下一道法令；选其他答复，就写明法令照旧。*说过，[#1992](https://github.com/rebelliongamestudio/game_design/issues/1992)：「能收回」。*
- **席位空着要付代价；除了宫廷神父的位子，都能补人**，人选是朝中已有的人。*同意过，[#1766](https://github.com/rebelliongamestudio/game_design/issues/1766#issuecomment-8119685753)：「都按建议」。*
- **国王关了谁、流放了谁，谁会一直记恨：** 朝中和他有血缘或姻亲的人，还有他家族里在议会任职、或者在剧情里出场的人。*说过，[#1244](https://github.com/rebelliongamestudio/game_design/issues/1244)。*

## 怎么算做好了

- 玩家事后才发现上了当，而当时一点也看不出来，就是没做好。*从 COUN-3 来的。*

> *别的还没说过。*

## 这个模块最后该有哪几篇

全部列在这里，按该先写哪篇的顺序排。先写 `advice.md`：每个玩家最先碰到的就是它。

| 文档 | 回答什么问题 | 现在 |
|---|---|---|
| `advice.md` | 大臣可以对国王说什么？国王该信几分？ | 还没有，上面说过的已经够开头 |
| `play.md` | 和大臣们过一个月是什么样？谁会带着什么事来？ | 还没有，先答 COUN-2 |
| `regard.md` | 什么事让一位大臣喜欢或者恨上国王？玩家什么时候感觉得到？ | 还没有，上面说过的已经够开头 |
| `quarrels.md` | 两位大臣吵架是为了什么？多久一次才值得国王花时间？ | 还没有，先答 COUN-5 |
| `seats.md` | 一个人怎么得到席位、怎么失去？一把空椅子对玩家意味着什么？ | 还没有，先答 COUN-4、COUN-6 |
| `punishment.md` | 什么时候该关人、该流放？之后国王要背着什么过日子？ | 还没有，先答 COUN-4 |
| `memory.md` | 朝堂记得国王做过的哪些事？怎么让他知道？ | 还没有，上面说过的已经够开头 |

## 问题单

最重要的排在前面。回一个字母就够；“无所谓”和“你替我选，做出来给我看”也都算回答。

1. **COUN-2** 平常一个月，五位大臣里该有几位带着事来？愿意的话，讲讲这样的一个月。
   A：一两个，件件有分量。 B：几乎每个人，都很短。 C：没有人来，除非出了事，或者国王自己叫。
   *现在一个月里最多能碰上三个提议、一件随机事件和一场争执；没有写过该有多满。*
2. **COUN-4** 某位大臣没犯什么错，国王就是不想用他了。可以直接撤掉吗？
   A：可以，付出一些好感。 B：不可以，只能关押或流放，像现在这样。 C：有更合适的人时才可以。
   *现在没有撤职这个命令。元帅、总管、密探总管连逮捕都不行，除非他们参加了国王已经知道的派系（[#1766](https://github.com/rebelliongamestudio/game_design/issues/1766)）。*
3. **COUN-5** 两位大臣该多久在国王面前吵一次？
   A：大约一季一次。 B：差不多每个月。 C：很少，只为大事。
   *当初按大约一季一次来调（[#1241](https://github.com/rebelliongamestudio/game_design/issues/1241)）。现在可以在争执里收回法令，一场争执更有分量了；多久一次，说好等你玩完一局再看（[#1992](https://github.com/rebelliongamestudio/game_design/issues/1992#issuecomment-8186901584)）。*
4. **COUN-6** 整个游戏里，五个席位够吗？
   A：够，永远是这五个。 B：国家壮大以后再设新的，放在序章之后。 C：序章里就可以设。
   *数据里还写着四个：首席法官、营造大臣、海军上将、御医，现在没有命令能设立它们。*
