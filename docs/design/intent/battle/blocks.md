# Battles: how units fight, and what each arm is for

As built: [GAME_RULES.md](../../GAME_RULES.md), "The lines", "A day of fighting", "What the map shows of a battle"; the look: [ART_DIRECTION.md](../../ART_DIRECTION.md), "A battle". What the arms are worth against each other is `data/army/army_matchups.csv`.

## The point

Two armies meet as blocks, unit against unit, and the player reads from the blocks what is going on. *Said, [#890](https://github.com/rebelliongamestudio/game_design/issues/890#issuecomment-7952515837).*

## Wanted

- **Every unit takes the same ground**, whatever its arm or its number, and units of equal size attack each other. *Said, #890 and [#908](https://github.com/rebelliongamestudio/game_design/issues/908).*
- **A block has a front, a middle and a rear, each with its own work.** Every foot arm but the archers and the gunners stands alike: the front rank crouches, the middle and the rear stand, and the men on both sides face outward. *Said, [#2066](https://github.com/rebelliongamestudio/game_design/issues/2066#issuecomment-8211557071): 「所有步兵兵种都应该有类似的战法，前排下蹲，中后排站立，两边的士兵面向侧外放」. It takes the place of what was said of the infantry when it still had spears, #890. Archers and gunners are not meant: said, [#2066](https://github.com/rebelliongamestudio/game_design/issues/2066#issuecomment-8211657097): 「不包括」.*
- **Horse strike and come back**: two columns at the foe's flanks, or one charge through his front. *Said, #890.*
- **The commander stands close to his unit.** *Said, #890.*
- **Strength shows by the men who fall, and by a small bar.** *Said, [#890](https://github.com/rebelliongamestudio/game_design/issues/890#issuecomment-7952598858).*
- **A unit has the same number of figures in a battle and outside one.** Only a camp has fewer: three to six small men ([#1896](https://github.com/rebelliongamestudio/game_design/issues/1896)). *Said, [#1520](https://github.com/rebelliongamestudio/game_design/issues/1520): 「一直保持原有的兵人数量。战斗和非战斗的兵人数量一致，不要压缩」.*
- **Spears beat horse.** The spearman has that role, and the infantry becomes the plain sword-and-shield line. *Said, [#1306](https://github.com/rebelliongamestudio/game_design/issues/1306#issuecomment-8148283953): 「枪兵克骑兵」.*
- **A charge into spears looks like one, and costs.** Spearmen and halberdiers kneel, brace and open no lane, and the horse lose half as much again. *Agreed, [#1306](https://github.com/rebelliongamestudio/game_design/issues/1306#issuecomment-8173026185): 「A+B」; the size, [#2044](https://github.com/rebelliongamestudio/game_design/pull/2044): 「多 50%」.*
- **Every file fights once the lines have closed**, even where both would rather hold. *Chosen, [#1519](https://github.com/rebelliongamestudio/game_design/issues/1519): 「每一列都打」.*

## Not wanted

- **No mixed crowd.** *Said, #890.*

## How to tell it is done well

- Between even armies an attack is worth ordering and does not decide the battle by itself. *Agreed, [#1627](https://github.com/rebelliongamestudio/game_design/issues/1627): 「#1627 按建议改」, on the measurement 77 : 56 for the side that attacks.*

## Still open

- **ARMY-1**, what every arm is for, in one sentence each: [the list of the armies](../armies/README.md#questions). What has been said of each arm stands in the table there.
