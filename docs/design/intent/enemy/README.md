# The enemy

The invasion: who comes, when, what each host wants, how it finds its target, when it gives up. Who takes a fight and what leaving one costs is [battles: leaving](../battle/leaving.md); what a host eats is [marching and supply](../march-and-supply/README.md); how it takes a town is [sieges](../siege/README.md); the rebels of one's own realm are [factions](../factions/README.md).

**As built:** [GAME_RULES.md](../../GAME_RULES.md), "The enemy"; [PROLOGUE_ACTS.md](../../PROLOGUE_ACTS.md) §3.5 and §4.1 for the days and the scenes. **Data:** `data/battle/ai_doctrines.csv`, `data/maps/beria/military/raid_hosts.csv`.

## Why it is there

- **One time of pressure inside the opening chapter, not a frame for war in general**: hosts cross the border, and the player has to organise a defence through slow couriers and fog. *Agreed early, [the design of the enemy](https://github.com/rebelliongamestudio/game_design/blob/5eda242017156bea5af03e9de4a2341a9adb2040/docs/superpowers/specs/2026-10-07-enemy-ai-and-battle-design.md) §1: 「教程章节里的一次性压力事件,不是通用战争框架」. It stays: 「早期的都留着」, [#2066](https://github.com/rebelliongamestudio/game_design/issues/2066#issuecomment-8211557071).*
- **A storm to be weathered, and a man with a face and a reason, whose armies they are.** *Chosen, 「A+C」, [#2066](https://github.com/rebelliongamestudio/game_design/issues/2066#issuecomment-8204916051), ENEMY-1. The man is not built: the story has nobody from that realm yet.*

## What the player should feel, and once from beginning to end

> *Not said yet: **ENEMY-2**. The answer becomes `play.md`.*

## Wanted, and not wanted

**What he does**

- **Several hosts with habits of their own**: the main one goes for rich towns, the raiders for land nobody defends, the rear host follows the main one. *Agreed early, the design of the enemy §2.*
- **Both sides see through fog**: he knows only what he has in sight, the player knows him by estimates. *Agreed early, there.*
- **His soldiers at home fight when they are met, and do not come to the crown by themselves.** *Agreed, [#1605](https://github.com/rebelliongamestudio/game_design/issues/1605): 「都按建议」*
- **He lives by a road from his camp, which can be cut.** *Agreed, [#1777](https://github.com/rebelliongamestudio/game_design/issues/1777).*
- **A raider weighs the numbers first and takes a fight at even odds.** *Said, [#1780](https://github.com/rebelliongamestudio/game_design/issues/1780); the whole of it is in [battles: leaving](../battle/leaving.md).*

**When he gives up**

- **A check at the border costs him time, not the war**: the main host goes home, gathers for a season and comes again, at most twice, weaker by its dead. *Agreed, [#1562](https://github.com/rebelliongamestudio/game_design/issues/1562): 「都按建议」* *These are the later waves of the one storm, not wars of their own: chosen, [#2066](https://github.com/rebelliongamestudio/game_design/issues/2066#issuecomment-8211557071). Starved out, he asks for peace instead: [marching and supply](../march-and-supply/README.md).*
- **A host goes home only when the columns that lost were a third of its men**, and the war stays as hard as that made it. *Said, [#1513](https://github.com/rebelliongamestudio/game_design/pull/1513): 「保留并合并」*
- **A host that finds nothing worth taking does not come again**, until the reigns are measured anew. *Agreed, #1562: 「按建议，先不改」*

**What he can do to the player**

- **A lost town hurts and is not the end of the game.** *Agreed early, the design of the enemy §1: 「不 Game Over」*
- **His numbers are believable.** Said of a painting: 「敌人的数量多的太夸张了，中世纪战争也没有那么多人数参战，改的真实一点」 *(Said, [#1639](https://github.com/rebelliongamestudio/game_design/issues/1639#issuecomment-8148406172)). Whether it holds for the hosts on the map too: **ENEMY-4**.*

## How to tell it is done well

- The player can read him: from rumours and scouts he can guess where the blow will fall, and he can do something about it. *Agreed early, the design of the enemy §1.*

> *How many good answers there should be is not said yet: **ENEMY-3**.*

## Pages

All the pages this module should have in the end, in the order to write them. Next is `play.md`: it needs ENEMY-2, and every figure of the war hangs on it.

| Page | The question it answers | Now |
|---|---|---|
| `play.md` | What is the invasion like, from the first rumour to the day the last of them is gone? | not yet; begins with ENEMY-2 |
| `main-host.md` | What does the great host want, and how can a player spoil it? | not yet; begins with ENEMY-3 |
| `raiders.md` | What is the first summer's raid there to teach, and what may it cost? | not yet; begins with ENEMY-5 |
| `signs.md` | By which signs does a player see what the enemy is about to do? | not yet; what is said above is enough to begin |
| `strength.md` | How many come, with which arms, and how do they change in the course of a war? | not yet; begins with ENEMY-4 |
| `who-they-are.md` | Who is the man on the other side, and why does he come? | not yet; begins with a name and a reason for him |
| `how-it-ends.md` | How does a war with him end, other than by his going home? | not yet; begins with DIP-3 |

## Questions

Most important first. A letter is enough for an answer; so are "I don't mind" and "choose for me and show me".

1. **ENEMY-2** What does the player do in the worst week of the invasion? Better still, tell it from beginning to end.
   *The hosts cross at the end of month 20, after about eight months in camp. The days and the scenes are fixed; what they should feel like is not.*
2. **ENEMY-3** A player posts his own men at the border town early, and the war is as good as over. Is that right?
   A: yes; who looks ahead has earned it. B: it should save him this time, and the enemy should try another way next time. C: it should help and never be enough alone.
   *In five played reigns that king lost no town, and in four of them the host never came again ([#1343](https://github.com/rebelliongamestudio/game_design/issues/1343#issuecomment-8096290011), before the enemy's supply road was built). You were also offered a host whose first town is not always the same, and took the return after a season instead (#1562).*
3. **ENEMY-4** How many men should the invasion bring?
   A: as many as now, about 10,000 in the main host. B: fewer; a few thousand are a great army in this age. C: I don't mind the number, so long as it feels like too many.
   *10,270 were counted in the main host ([#717](https://github.com/rebelliongamestudio/game_design/issues/717#issuecomment-7997827589)); the map stands one figure for every hundred. Fewer men would touch food, towns and battles all at once, so it is better known early.*
4. **ENEMY-5** What should the first summer's raid do to a player who ignores it?
   A: hardly anything; it is a warning. B: burn some land, so that he learns to answer. C: hurt enough that he is short of something all year.
   *Left to the houses alone it was beaten in 17 of 24 played wars ([#1931](https://github.com/rebelliongamestudio/game_design/pull/1931#issuecomment-8153036769)), so the king need not come.*
