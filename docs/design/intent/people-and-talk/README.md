# People and talk

Who the people of the court are, how they look and sound, and what happens when one of them stands before the king. What a minister proposes is [the council](../council/README.md); the scenes of the main story are [the story](../story/README.md); the look of windows in general is [screens](../screens/README.md).

**As built:** [role_player.md](../../role_player.md) for who they are and what the language model is told, [role_voices.md](../../role_voices.md) for how they speak; [ART_DIRECTION.md](../../ART_DIRECTION.md), "The talk"; [GAME_RULES.md](../../GAME_RULES.md), "The talk". **Data:** `data/council/`, `data/screens/ui/` (the poses).

## Why it is there

> *Not said yet: **PEOP-1**.*

## What the player should feel

> *Not said yet: **PEOP-1**.*

## Once, from beginning to end

> *Not said yet: **PEOP-1**. The answer becomes `play.md`.*

## Wanted, and not wanted

**The scene**

- **The person stands outside the box, above it**; the words are at the foot of the screen; the figure changes face and pose with the matter and with what the player answers. *Said, [#760](https://github.com/rebelliongamestudio/game_design/issues/760).*
- **The box is a page in a border of tooled leather**, and does not take the whole lower half. *Chosen, [#1435](https://github.com/rebelliongamestudio/game_design/issues/1435).*
- **Different answers get different faces**, and faces and movements are to be richer than they were. *Said, [#1598](https://github.com/rebelliongamestudio/game_design/issues/1598).* Five were added for it: surprised, worried, amused, sorrowful, proud. *Agreed, #1598.*
- **Poses are for the main cast first**; of the nobles only for those who speak. *Said, #760: 「先只做主角」.*
- **Whoever is there tells it himself** in the great scenes of the rising. *Said, [#1763](https://github.com/rebelliongamestudio/game_design/issues/1763#issuecomment-8173017791): 「本人在场就本人讲」.*

**The words**

- **Modern English, easy to understand.** The period stays in what people talk about, not in old words. *Said, [#1601](https://github.com/rebelliongamestudio/game_design/pull/1601).*
- **Without a key for the language model the talk has no closed doors**: the line to write on is not there, and the settings say once what a key is for. *Agreed, [#1874](https://github.com/rebelliongamestudio/game_design/issues/1874#issuecomment-8140749171): 「都按建议」.* A councillor with nothing to say ends on a statement, not on a question. *Chosen, [#1874](https://github.com/rebelliongamestudio/game_design/issues/1874#issuecomment-8173015927): 「改成陈述句」.*
- **The model writes no council briefing, no petition and nothing round the revolt.** Whether the briefing is wanted after all is asked of new players. *Agreed, [#1771](https://github.com/rebelliongamestudio/game_design/issues/1771#issuecomment-8119685741): 「都按建议」.*

**The faces**

- **Dress true to the time, and noble.** Queen Isabeau's horns went for that. *Said, [#1430](https://github.com/rebelliongamestudio/game_design/pull/1430): 「符合历史且高贵有气质」.*
- **Princess Nora is dashing and real**, not smooth. *Said, [#891](https://github.com/rebelliongamestudio/game_design/issues/891).*

## How to tell it is done well

- It is wrong if it reads as machine-made. *Said, #760 and #1435.*

> *What a good talk leaves behind is not said yet: **PEOP-1**, **PEOP-4**.*

## Pages

All the pages this module should have in the end, in the order to write them. First `play.md`: a talk is where the player spends most time with a person, and PEOP-1 alone opens it.

| Page | The question it answers | Now |
|---|---|---|
| `play.md` | What is one good talk like, from the person's coming to their leaving? | not yet; begins with PEOP-1 |
| `the-cast.md` | Who must the player know by heart, and by what do they know them? | not yet; begins with PEOP-4 |
| `voices.md` | With the names covered, how does one hear who is speaking? | not yet; begins with PEOP-1, PEOP-4 |
| `faces.md` | Who gets which faces and poses, and when does a face change? | not yet; what is said above is enough to begin |
| `trust.md` | Who knows what, who tells the king the truth, and may he lie to them? | not yet; begins with PEOP-3 |

## Questions

Most important first. A letter is enough for an answer; so are "I don't mind" and "choose for me and show me".

1. **PEOP-1** Tell one good talk. What is it like?
   A: an audience: short, weighty, one decision. B: a conversation with somebody the player knows, where not everything has a use. C: a bargain: both want something and neither says it straight out.
   *It decides how long people speak, whether they come without a matter, and what is written next.*
2. **PEOP-2** A reward, a word in private and a promise can only be given by typing. Without a key, should the king have them too?
   A: yes, as buttons in the talk. B: no, that is what typing is for. C: buttons for the first two, promises only in words.
   *A broken promise is meant to be the gravest thing a king can do to somebody ([PRD.md](../../PRD.md), CS-2.3), and a player without a key can never make one.*
3. **PEOP-3** May the king lie to somebody, and be found out?
   A: yes, it belongs to ruling. B: no, too much to keep in mind. C: later, not in the prologue.
   *The rules for it are built and tested, but nothing in the game uses them ([role_player.md](../../role_player.md), "What they know").*
4. **PEOP-4** Which five people must the player still know by name a week later?
   *There are more than twenty. The five get the first scenes, the most faces and the clearest voices. Today the story leans most on the Duke, and Princess Nora has her first scene in month 15.*
