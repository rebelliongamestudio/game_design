# Roles of the Court

This document holds the people of the game: who each of them is in the story, where they are found, what they know, and what the model is told when one of them speaks.

| Section | Open it for |
|---|---|
| The king | who the player is |
| The people around him | one line on each person of the story |
| What sets them against each other | the five tensions the starting ties hold |
| Where they are found | the places of the capital |
| What they know | facts, secrets, and how far a claim is believed |
| LLM context contract | what a prompt holds, and what of the reply is let in |
| Portraits | where a person's pictures come from |

Everything that is a figure or a list is data, in `data/council/`: age, attributes, skills, ideology and traits in `founding_council.csv` (the first five ministers) and `roles.csv` (everybody else), what each feels for the others in `relationships.csv`, each tie with its reason. How a trait or a skill sounds in speech is in [role_voices.md](role_voices.md). How opinions, ties and factions move is in [COUNCIL_SYSTEM.md](COUNCIL_SYSTEM.md).

## The king

King Aldric Valorin (`you`), King of {player_realm}, Protector of the Northern Marches, was crowned the day before the game begins. The player is the king: he types or clicks, and the model never speaks for him.

- **His house** is Valorin, the royal line. His first wife, Elene of House O-kala, died six years ago; his second marriage tied the crown to the Weighhouse bankers. What he does not know of his family's past is in [REALM_HISTORY.md](REALM_HISTORY.md).
- **He is lord of one province** besides the realm, the capital's, with a purse of its own ([ECONOMY_SYSTEM.md](ECONOMY_SYSTEM.md) §3).

## The people around him

`roles.csv` also holds the officers who command regiments and have no part in the story; they are not listed here.

### The royal family

| id | Name | Who they are |
|---|---|---|
| `char_queen` | Queen Victoria | His second wife, of the Weighhouse, the bankers who paid for his father's war. She widens her family's reach step by step |
| `char_princess` | Princess Nora O-kala | His only child, by his late first wife. A fierce general who went to the army at fifteen, wears her mother's colours, and has grown far from him |
| `char_duke_tomas` | Duke Tomas Valorin | His elder half-brother. He wants the throne, and everybody knows it. Close to the great houses, and keeper of the granaries of the Louthton since the northern war |
| `char_aymer` | Lord Aymer Valorin | The Duke's only son, who has never been asked what he wants. Comes to court in Act III (C0-33) |
| `char_lady_ysolde` | Lady Ysolde Valorin | His cousin, the one Valorin the crowds love |

### The ministers

| id | Name | Who they are |
|---|---|---|
| `char_chancellor` | Aldwin Reeve, the Chancellor | Greedy, cunning, and long in office; a ledger exists that could hang him |
| `char_steward` | Mirella of the Weighhouse, the Steward | The Queen's cousin. She writes the Chancellor's figures down for herself, and the two do not speak |
| `char_marshal` | Ser Brandt of Harrow, the Marshal | Nora's commander, and the sword of House Harrow at the council |
| `char_spymaster` | Quill, the Spymaster | Keeps a file on the Chancellor |
| `char_chaplain` | Father Odo, the Chaplain | Losing his flock to a barefoot preacher |

These five hold the seats as the reign begins. Who may follow them is in [COUNCIL_SYSTEM.md](COUNCIL_SYSTEM.md), "Filling a seat".

### Officers and nobles

| id | Name | Who they are |
|---|---|---|
| `char_lord_malvern` | Lord Malvern | The king's most trusted adviser, who helped him to the throne; old, and dying |
| `char_captain_hale` | Captain Hale Fenwick | Captain of the royal guard, sworn to the king's person; he first put a sword in Nora's hand |
| `char_lady_corina` | Lady Corina Ashvale | A power among the great houses. Her parlor leans toward the Duke |
| `char_lord_edgar` | Lord Edgar Harrow | Head of House Harrow, the Marshal's elder brother, at odds with Ashvale over border meadows |

### The realm's other voices

| id | Name | Who they are |
|---|---|---|
| `char_prophet_cassian` | Cassian the Barefoot | The voice of the hungry: he asks for grain and for the heads of corrupt officials, the Chancellor by name |
| `char_guildmaster_tessa` | Guildmaster Tessa Marden | Head of the weavers' guild, an honest reader of ledgers. The Weighhouse squeezes guilds that will not kneel |
| `char_bard_corvin` | Master Corvin Lute | The realm's most sung bard, whom Lady Ysolde keeps in fashion |

### Foreign courts

| id | Name | Who they are |
|---|---|---|
| `char_king_osric` | Warchief Osric of {raider_realm} | Lord of the western riders, ready to raid east |
| `char_queen_isabeau` | Queen Isabeau of {neighbor_realm} | She takes one small city-state after another, and rules the Emperor as a puppet |
| `char_envoy_petra` | Envoy Petra Kolev | Isabeau's ambassador at the king's court, who cultivates his greedy Chancellor |
| `char_emperor` | Emperor Constans of {empire_realm} | A young man reduced to a seal and a chair |

## What sets them against each other

1. **The succession.** Tomas wants the throne. Nora, who has no brother, stands between him and it, and the dying Malvern is the man who blocked him once.
2. **The purse.** Victoria and her cousin at the treasury widen the Weighhouse's power; the guilds chafe; the Chancellor fears the Queen's audits.
3. **The scandal.** Mirella holds the proof against the Chancellor, Quill keeps the file, Petra buys the leaks, and Cassian shouts it in the square.
4. **The hunger.** Cassian's crowds ask for grain and for heads.
5. **Two borders.** {raider_realm} gathers riders in the west, and {neighbor_realm} creeps nearer in the north with the Emperor's seal.

## Where they are found

The king stands in one place of the capital at a time, and speaks with who is there. `data/story/locations.csv` lists the places and the people of each; the council chamber also holds whoever has a seat. Going from one place to another in the capital costs no time (`LocationSystem`). Travel to another region is not built.

What the screen shows of it is in [how_to_play.md](how_to_play.md), "Speaking and giving orders".

## What they know

Each person knows some facts and not others (`KnowledgeBase`, `PeopleData.knowledge`). `data/intel/facts.csv` says at the start who knows what and how surely: public matters, secrets with the few who hold them, and common sense that everybody has. An event can teach somebody a fact (`learn:`). No one is shown a fact they were never told, and the prompt says it as surely as the person holds it, never whether it is true.

**Belief is built and tested, and nothing in the game calls it yet**: what the king says to somebody is remembered, but not weighed as true or false. These are its rules (`Belief`, `ClaimLedger`, `SourceTrust`):

- A claim is believed by how plausible it is, how far the listener trusts the speaker (at first, how they feel about them), the listener's own bent (Paranoid, Trusting), and what they already know from others. `data/intel/world_rules.csv` rules out the impossible.
- A claim that is believed becomes a fact the listener knows, so a swallowed lie works exactly like knowledge.
- When the listener later learns the truth from somebody else, a truth told has earned a little trust. A lie costs much of it, and their feeling for the speaker, and leaves them with a secret: that he lied.

## LLM context contract

The kernel decides and the model only writes. It is asked for two things, each in one call: the answer to what the king types, and the two speeches of a council debate (`PromptBuilder`, `Voicer`). Events are never written by it. The typed words of a month are capped (`prompt_calls_per_tick` in `data/screens/ui/balance.csv`), and without a key the game runs without a model.

**Who answers is chosen before the call** (`CourtSpeech.speaker_for`): the person the king faces; else somebody present whom his words name; else the holder of the seat whose subjects they touch (`topics` in `council_seats.csv`); else the Chancellor; else anybody present; else the herald. Everybody present hears and remembers it. Nobody who is absent can answer.

**What the prompt for a typed order holds**, in this order:

1. The speaker (`persona_context`): name, seat or station, house, realm and age; attributes, skills and the names of their traits; what they think of the king; their strongest ties, in words; what they remember being said (`memory_exchanges_kept` in `data/council/balance.csv`); what they know and believe.
2. The realm's main figures. The model may quote these and no others.
3. The orders that exist, each with its note, and what they may name: laws with their values, companies for hire, provinces that could have a road, candidates for an empty seat.
4. The fields of the world it may move, with their caps (`data/realm/world_schema.csv`), and the ids of the people.
5. The answers of an event that waits, and the debate that stands, if there is one.
6. The language to write in, and the wish for plain words ([I18N.md](I18N.md)).

Goods are counted in carts, as on the screens: the stores in the realm's figures, a goods field's value and its cap are told in carts (the cap rounded down), and a delta on such a field counts carts, decimals allowed. The caps themselves are in the kernel's units.

A debate's prompt holds the decision, what divides the two, both persons and the realm's figures, and asks for two speeches and nothing else.

**What is let in of the reply** (`ResponseValidator`):

- A reply that is no valid JSON, or that names an order, a tone or a promise that does not exist, is refused whole, and the player is told that it was not read.
- An order in it is checked and paid for like a clicked one.
- A change of the world needs a reason and a field the model may move in the king's own realm. It is cut to its cap; one that does not qualify is left out. A delta in carts is first turned into whole units.
- Tone and promises are in [COUNCIL_SYSTEM.md](COUNCIL_SYSTEM.md), "What moves an opinion".

The model is given the names of a person's traits, not the lines on how they sound: [role_voices.md](role_voices.md) is for who writes a person's authored lines.

## Portraits

Each person of the story has a small picture and a full figure, `assets/2D/portraits/cast/<id>.png` and `assets/2D/portraits/cast/full/<id>.png`. Their looks and dress are written in the `K-` chapter of `docs/references/art_prompt_library.md`; `assets/imagegen/README.md` says how one is made and installed. Somebody without a picture is shown by a chip in the colour of their seat.
