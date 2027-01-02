# How to write down what you want

For Samuel, and for whoever writes a page with him. Chinese: [zh/GUIDE.md](zh/GUIDE.md).

A page here says **what you want, and how you would know it is there**. It does not say how the code does it, and it need not be long or well phrased.

## Five questions

Ask them of a whole module, or of one small thing in it. The first two matter most.

| | Question | A sentence to fill in |
|---|---|---|
| 1 | **Why** is it in the game? | Without it, the player would miss ____. |
| 2 | **What happens**, once, from beginning to end? | The player sees ____, thinks ____, does ____, and then ____. |
| 3 | What do you **want**, and what do you **not** want? | It must ____. It must never ____, even if that is easier. |
| 4 | **What if** it goes otherwise? | If there is nobody / no money / two at once / it is left half way, then ____. |
| 5 | **How do you tell** it is done well? | I play ____ and I see ____. If I see ____, it is wrong. |

## Is it fine enough?

- **Two people** who never speak to each other would build the same thing from it.
- **Somebody who did not write it** could play it and say yes or no.
- **No word can be read two ways.** "Soon", "strong", "sensible", "a few" want a number, a comparison or an example.

If one of them fails, add one sentence there. If all three hold, stop: more is not better.

## Too coarse, and fine enough

The left column is made up for this guide. The right column is Samuel's own.

| Too coarse | Fine enough | What makes the difference |
|---|---|---|
| Land you take should be worth something. | 「前2个月30%， 3-4 个月60%，5-6个月80%，之后100%」, and 「6个月完全易主ok」 ([#1944](https://github.com/rebelliongamestudio/game_design/issues/1944)): 30% in months 1 and 2, 60% in 3 and 4, 80% in 5 and 6, then all of it, and after six months the land is the holder's. | How much, and when. It could be built the same day. |
| Raiders should not be stupid. | 「先看兵力再决定：国王后续部队赶到前，敌军有胜算就打，没有才撤；视线距离不变。」 ([#1780](https://github.com/rebelliongamestudio/game_design/issues/1780)): he weighs the numbers first; before the king's later units arrive he fights if he can win, else draws off; how far he sees does not change. | What he looks at, at which moment, both outcomes, and what is to stay as it is. |
| Retreating should cost something. | 「如果任何一方撤退，都是有代价的，会遭到敌方的自动追击攻击，受到伤亡惩罚」 ([#1998](https://github.com/rebelliongamestudio/game_design/issues/1998)): whichever side retreats pays: the enemy pursues and strikes by itself, and men are lost. | Whom it binds (both sides), what the price is (men), and that nobody has to order it. |
| This picture is not good enough. | 「Ai感强，衣服太干净，人物造型过于统一，缺乏变化，人物笔触圆润。」 ([#1639](https://github.com/rebelliongamestudio/game_design/issues/1639)): it looks machine-made, the clothes are too clean, the people all alike, the brushwork too round. | Four faults one can point at. The next drawing was taken. |

**One word is enough to cost a round.** In the raider's rule, "if he can win" (「有胜算」) could mean 45 in 100 or 60. It was built, measured and asked about again two days later, and the answer was 「5成胜算就打」: he fights at even odds. When a sentence holds such a word, put the number beside it, or write "choose for me and show me".

## A whole page's worth, in one paragraph

Samuel on the camps ([#1896](https://github.com/rebelliongamestudio/game_design/issues/1896)). This is the grain to aim for:

> 兵营同样只是一个概念，不需要真实比例。你不用把真实的兵人模型放进去，单个军团的兵营在游戏中的实际占地大小根据军队规模自动调整小中大三个等级，最小的大概是四个兵人集团单位大小，最大的（兵人1000人满员）则是8个集团单位大小。中等的6个集团单位。形状都默认是团成一团，兵团之间的兵营不可以重叠。兵营里的兵人可以根据大小放3- 6 个左右，（更加缩小版），做出休息，训练的动作。建立和移除兵营分别需要0.5天时间。驻扎兵营会有训练，补给，防御加成。点击兵营后，有选项：训练，出阵和拆除兵营。兵营建立和拆除时，画面表现为兵人上面出现修建建筑和拆除建筑的动态标记。如果兵营不拆除就离开，则变更为废弃兵营，移除所有人物。但是任何军队都可以进入占领并享受加成。以上是普通的野外兵营。如果是围城的话，搭建的兵营则绕着城市围城一圈（栅栏和帐篷，新增中世纪投石机设备），有海的话则无法完全包围城市。

| It says | So nobody has to ask |
|---|---|
| a sign, not a place in true proportion | how large, how real |
| three sizes: 4, 6 and 8 units of ground | how it grows with the regiment |
| half a day up, half a day down | how long |
| training, supply, defence | what it is good for |
| a click offers three things: train, march out, take down | what the player can do |
| left standing, it is abandoned, and any army may move in | **what if** they just walk off |
| round a town it is a ring, open where there is sea (the ring has since given way to [blocks of men](siege/README.md)) | **what if** the ground does not allow it |

What was left open, and was asked or filled in while it was built ([#1896](https://github.com/rebelliongamestudio/game_design/issues/1896), [#1941](https://github.com/rebelliongamestudio/game_design/issues/1941)): how large "a unit" (集团单位) is; how much a camp trains; how long an abandoned one stands; what happens when the enemy comes while it is going up; who gets it when two regiments stop beside it. One word with two readings, two numbers, and two of question 4. That is a normal remainder. It becomes the module's question list, and does not have to be thought of in advance.

## Three answers that are always allowed

- **"I don't mind."** Then whoever builds it decides, and nobody asks again.
- **"Choose for me and show me."** You get two or three versions to pick from.
- **"Not yet."** It stays a question. Nothing is built on a guess.

"I want it like X in game Y" is a good answer too, if you say **which part** of Y, and what you do not want from it.

## What need not be written here

- Formulas, tables, file names: the rule documents and `data/` hold them.
- A number, unless the number is what you want. "A player who acts within three months keeps his land" belongs here; how many rounds that takes does not.
- What looks right: [ART_DIRECTION.md](../ART_DIRECTION.md).
- What the game says word for word: `game_story/` and the translations.

## From your answer to the page

1. Answer by number, in Chinese, anywhere: a comment on the issue, or in a session. `BAT-3: B, but the first battle always asks` is a complete answer.
2. An agent writes it into the module's page with its source, in English and Chinese, and takes the question out of the list.
3. You read the page. If it says something you did not mean, say so: the page is wrong, not you.

A new idea needs no form either. Say it, and it is put to the five questions; what is missing comes back to you as a question.
