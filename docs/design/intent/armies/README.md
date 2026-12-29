# Armies

The crown's regiments: what each arm is for, how men are raised, trained, camped, led and rewarded. How they fight is [battles](../battle/README.md); how they walk and eat is [marching and supply](../march-and-supply/README.md); their pay, the houses' men and hired companies are [the economy](../economy/README.md).

**As built:** [GAME_RULES.md](../../GAME_RULES.md), "Regiments and the march" and "Drill"; for pay and levies [ECONOMY_SYSTEM.md](../../ECONOMY_SYSTEM.md) §5. **Data:** `data/army/`.

## Why it is there, and what the player should feel

> *Not said yet: **ARMY-2**.*

## Once, from beginning to end

> *Not said yet: **ARMY-2**. The answer begins `play.md`.*

## Wanted, and not wanted

**The arms.** What has been said of each; the rest is **ARMY-1**.

| Arm | What it is for | Source |
|---|---|---|
| Spearmen | against horse | *Said, [#1306](https://github.com/rebelliongamestudio/game_design/issues/1306#issuecomment-8148283953): 「枪兵克骑兵」* |
| Infantry | the plain sword-and-shield line | *Chosen with it, #1306* |
| Halberdiers | an arm of their own, against plate | *Said, [#1901](https://github.com/rebelliongamestudio/game_design/issues/1901): 「独立的新兵种」; the part and the numbers agreed there: 「照这版做」* |
| Axemen | an arm of their own: they break a shield wall, cannot stand against horse, are good in woods and at a town's gate | *Chosen early and agreed, [the axemen's design](https://github.com/rebelliongamestudio/game_design/blob/5eda242017156bea5af03e9de4a2341a9adb2040/docs/superpowers/specs/2026-11-18-axemen-arm-design.md)* |
| Militia | weaker than the infantry, a few near each realm's main towns | *Said early, [the militia's design](https://github.com/rebelliongamestudio/game_design/blob/1e06bb25ec1053a0cd4777748d4ad4ef3f860e2f/docs/superpowers/specs/2026-11-26-militia-arm-design.md): 「新增 militia 兵种，数值弱于步兵」* |
| Heavy infantry | 3 or 4 regiments a realm, at or in its large towns. What they are for was not said | *Said early, [the heavy infantry's design](https://github.com/rebelliongamestudio/game_design/blob/c313da1d7741dc0e6d845c57e67d569c62223252/docs/superpowers/specs/2026-11-20-heavy-infantry-arm-design.md): 「每个国家新增3-4个单位，500 - 1000 人不等，初始驻扎于大城市附近或者大城市内部」* |
| Archers, cavalry, artillery | not said | |

**Regiments and commanders**

- **One arm in one regiment, with as many men as it has.** Small ones are not put together. *Said early, [the design of the split](https://github.com/rebelliongamestudio/game_design/blob/5eda242017156bea5af03e9de4a2341a9adb2040/docs/superpowers/specs/2026-10-07-army-split-and-ground-design.md): 「有多少人就是多少人，不要因为不到300就合为一队。只要纯兵种部队，所有单位在地图上不要重叠，就近放在一起即可」*
- **An army is a group for selecting.** Its regiments keep their own march, supply and battle. *Said early, [#407](https://github.com/rebelliongamestudio/game_design/pull/407).*
- **A regiment that is split off gets a commander at once**, if a fit one is free. *Chosen early, [#443](https://github.com/rebelliongamestudio/game_design/pull/443): 「引擎自动任命」*
- **Recruits join a regiment that has lost its commander.** *Said, [#1096](https://github.com/rebelliongamestudio/game_design/issues/1096): "Let them join".*

**Training**

- **A drill really makes men better**, and it wears off. *Chosen, [#1717](https://github.com/rebelliongamestudio/game_design/issues/1717#issuecomment-8119977508): 「真的提高训练」; the size, [#1717](https://github.com/rebelliongamestudio/game_design/issues/1717#issuecomment-8133866154): 「用中档，每 3 个月降 1 点。」*

**Camps**

- **A camp is a sign, not a place in true proportion.** It gives training, supply and defence; a click offers to train, to march out or to take it down; each of putting up and taking down takes half a day. *Said, [#1896](https://github.com/rebelliongamestudio/game_design/issues/1896); the whole paragraph is in [the guide](../GUIDE.md).*
- **Left standing, it is anybody's.** *Said, #1896: 「如果兵营不拆除就离开，则变更为废弃兵营，移除所有人物。但是任何军队都可以进入占领并享受加成。」*

## How to tell it is done well

> *Not said yet: **ARMY-2**, **ARMY-3**.*

## Pages

All the pages this module should have in the end, in the order to write them. Next is `arms.md`: half of it has been said, and battles wait for it.

| Page | The question it answers | Now |
|---|---|---|
| `arms.md` | When is each arm the right one to raise, and what beats it? | not yet; begins with ARMY-1 |
| `play.md` | What is it like to have one regiment, from the levy to its last battle? | not yet; begins with ARMY-2 |
| `camps.md` | Why would a player stop and camp, when he could march on? | not yet; what is said in #1896 is enough to begin |
| `training.md` | How does a regiment of recruits become a good one, and how good can it be? | not yet; begins with ARMY-3 |
| `commanders.md` | Who leads a regiment, and what does the player notice of him? | not yet; begins with ARMY-4 |
| `raising.md` | What does the player weigh when he raises a new regiment instead of filling an old one? | not yet; begins with ARMY-1, ARMY-2 |
| `reward.md` | What can a king do for men who fought well, and what do they remember? | not yet; begins with ARMY-5 |

## Questions

Most important first. A letter is enough for an answer; so are "I don't mind" and "choose for me and show me".

1. **ARMY-1** What is each arm for, in one sentence? Four are missing: archers, cavalry, artillery, heavy infantry. Correct the others in the table above if they are wrong.
   *A form to fill in: "I raise them when ____, and I fear ____ for them." Today's figures make archers good against anyone without a shield or plate and weak when horse reach them; cavalry good against archers, axemen, guns and militia; guns best against plate and packed spears; heavy infantry good against nearly all. Nobody has said that this is meant ([`army_matchups.csv`](../../../../data/army/army_matchups.csv)). The tactics, the advisers' words and the pictures all lean on it.*
2. **ARMY-2** What is a regiment to the player? If you like, tell one of them from the day it is raised.
   A: a piece on the board; what counts is where it stands. B: people with a name and a past, whom he hates to lose. C: something he builds, from raw recruits to his pride.
   *It decides whether the work goes into orders, into names and stories, or into growth.*
3. **ARMY-3** Can the king's own men ever become an elite?
   A: yes, by surviving battles. B: yes, by years of drill. C: no; the best are hired, or belong to somebody else.
   *You chose the drill's ceiling, 30 of 100. On the regiment's card that still reads "Recruits"; "Well drilled" begins at 50 and "Elite" at 80 ([`army_training_grades.csv`](../../../../data/army/army_training_grades.csv)). Fighting teaches nothing, but for one last stand that holds the field.*
4. **ARMY-4** May the king choose who commands a regiment, after it is raised?
   A: yes, at any time, and the one passed over minds. B: only when a regiment is raised or has lost its man, as today. C: he does not choose; the houses or the army do.
   *Today a regiment that loses its commander waits for the next levy to bring one, and there is no order to appoint or dismiss anybody.*
5. **ARMY-5** After a victory, what should the king be able to do for the men?
   A: money for the regiment. B: an honour that stays with it, a name or a banner. C: land or a title for its commander. D: nothing of its own.
   *Reward exists in the middle of a battle, before it as a rite, and as a gift to a courtier. Once the battle is over there is nothing for the regiment that won it.*
