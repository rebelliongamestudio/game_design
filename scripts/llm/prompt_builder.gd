class_name PromptBuilder
extends RefCounted

## How the court speaks, asked of every line the model writes (I18N.md §4, "The English voice").
const PLAIN_WORDS := "Use plain, modern, everyday words that a player understands at first sight: no archaic words, forms or word order."

## One role's full persona sheet for an LLM context window: identity,
## numeric attributes, skills, traits, and their live 1-hop relationship
## graph (design: role_player.md §LLM context contract). The model roleplays
## from this; it never decides state — it only picks among kernel-legal
## options and writes dialogue.
static func persona_context(id: String, kernel: Kernel) -> String:
	var c := kernel.people.person(id)
	if c == null:
		return ""
	var data := kernel.data
	var trait_labels: Array = []
	for t in c.traits:
		trait_labels.append(data.traits[t].label if data.traits.has(t) else String(t))
	var attrs: Array = []
	for a in ["ambition","loyalty","integrity","boldness","piety","compassion",
			"vanity","temper","pragmatism","health","wealth","prestige","influence"]:
		if c.attributes.has(a):
			attrs.append("%s %d" % [a, int(c.attributes[a])])
	var skills: Array = []
	for sk in c.skills:
		skills.append("%s %d/20" % [String(sk).trim_prefix("sk_"), int(c.skills[sk])])
	var seat := kernel.people.seat_of(id)
	var station := seat if seat != "" else c.category
	var lines := "%s — %s%s%s%s." % [c.display_name, station,
		(", House " + c.family_name) if c.family_name != "" else "",
		(", of " + c.kingdom) if c.kingdom != "" else "",
		(", age %d" % int(c.attributes["age"])) if c.attributes.has("age") else ""]
	lines += "\nAttributes (0-100): " + ", ".join(attrs) + "."
	lines += "\nSkills: " + ", ".join(skills) + "."
	lines += "\nTraits: " + ", ".join(trait_labels) + "."
	lines += "\nOpinion of the ruler: %d." % c.opinion
	# The dossier's own lines, in the player's language as what was said is.
	var rels := Words.each(kernel.names, kernel.people.ties_of(id))
	if not rels.is_empty():
		lines += "\nRelationships:\n" + "\n".join(rels)
	# What the ruler has actually said to them, so they can refer back to it
	# rather than meeting the player fresh every time (AgentMemory).
	var memory := kernel.people.memory_of(id)
	if memory != "":
		lines += "\nWhat you remember being said:\n" + memory
	# What they know and believe (KnowledgeBase) — only THEIR facts, at THEIR
	# credibility. The kernel's hidden truth flags never enter any prompt.
	var knowledge := kernel.people.knowledge_of(id)
	if knowledge != "":
		lines += "\nWhat you know and believe:\n" + knowledge
	return lines

## "- CODE: notes" for every legal action, then the laws LAW_SET may name
## (the model cannot read data/realm/laws.csv): each law's code, label, values and
## the value decreed now.
static func action_catalog(kernel: Kernel) -> String:
	var data := kernel.data
	var catalog := ""
	for code: String in data.actions:
		if ActionRule.executes(data, code):
			catalog += "- %s: %s\n" % [code, data.actions[code].notes]
	catalog += "Kinds for ARMY_TASK: %s\n" % "|".join(PackedStringArray(TaskKind.carried_out(data)))
	if data.actions.has(CourierOrder.Decree.ACTION) and not data.laws.is_empty():
		catalog += "Laws for %s (law: label, values, decreed now):\n" % CourierOrder.Decree.ACTION
		for law in data.laws:
			var d := data.laws[law]
			var span := "%d..%d" % [d.lowest, d.highest] if d.is_range() else "|".join(PackedStringArray(d.options))
			catalog += "  %s: %s, %s, now %s\n" % [law, d.label, span,
				kernel.laws.decreed(law)]
	for company in data.companies:
		if Msg.is_ok(kernel.muster.hire_refusal(company)):
			catalog += "Company for %s: %s, %s\n" % [Companies.HIRE, company, Words.text(kernel.names, Companies.offers(data)[data.companies.keys().find(company)].label)]
	var roads := kernel.land.road_offers()
	if not roads.is_empty():
		catalog += "Provinces for BUILD_ECONOMIC, project road (code: name, price from the ruler's own purse, gold a month it brings):\n"
		for road in roads:
			catalog += "  %s: %s, %d, %d\n" % [road.province, data.provinces[road.province].label, road.price, road.gain]
	for seat: String in data.seats:
		var asked := kernel.court.candidates_for(seat)
		if not asked.is_empty():
			catalog += "Candidates for %s, seat %s: %s\n" % [CouncilSeats.RECRUIT, seat, ", ".join(PackedStringArray(asked))]
	return catalog

## The model's language (I18N.md §6): its narrative and reasons
## are model text, kept as written, so they are asked for in the language the
## player reads now (TranslationServer's locale, named in English for the
## model). Codes, paths and tones stay as the catalog gives them.
static func language_line() -> String:
	return "Write the narrative and every reason in %s; keep every code, path, id and tone exactly as given. %s" % [language(), PLAIN_WORDS]


## The language the player reads now, named in English.
static func language() -> String:
	return TranslationServer.get_locale_name(TranslationServer.get_locale())


## Compact kernel-truth snapshot for a typed order's reply ("how is my
## army?" must be answered from these, not hallucinated). A store of goods is
## told in carts, as the screens show it; any other figure as a whole number.
static func realm_facts(kernel: Kernel) -> String:
	var parts: Array = []
	for m in ["treasury", "grain", "unrest", "legitimacy", "army_quality",
			"church_opinion", "peasant_contentment", "tax_income", "tax_rate"]:
		if kernel.realm.has_figure(m):
			var pool := GoodsFigure.pool_of(m)
			var v := kernel.realm.figure(m)
			parts.append("%s %s" % [m, str(int(v)) if pool == "" else __figure(kernel.data, pool, v)])
	return ", ".join(parts) + ". Season: %s, year %d." % [kernel.time.season().to_lower(), kernel.time.year()]

## The fields the model may move, a line each with what it holds and its cap,
## then the codes it may put in a path. A goods field is told in carts; its cap,
## rounded down, is what an answer may really move.
static func world_field_catalog(kernel: Kernel) -> String:
	var offers := kernel.realm.world_fields()
	var lines: Array[String] = []
	for field in offers.fields:
		var pool := GoodsFigure.pool_of_path(field.path)
		var now := "" if field.value == null else " = " + __figure(kernel.data, pool, field.value)
		lines.append("- %s%s (cap %s)" % [field.path, now, __figure(kernel.data, pool, field.cap)])
	lines.append("Your provinces: " + ", ".join(PackedStringArray(offers.own_provinces)))
	lines.append("Other provinces of your realm (not yours to change): " + ", ".join(PackedStringArray(offers.other_provinces)))
	lines.append("Your largest towns: " + ", ".join(PackedStringArray(offers.towns)))
	return "\n".join(lines)


## A figure as the prompt states it: a pool of goods in carts (Carts), any other as it is.
static func __figure(data: DataRepository, pool: String, v: float) -> String:
	if pool != "":
		return Carts.stored(int(v), pool, data) + " carts"
	return str(int(v)) if v == floorf(v) else String.num(v, 2)


## What a cart is worth at the base price: the actions that trade or give goods take gold, so a player's "a hundred
## carts" has to become their worth.
static func __cart_worths(data: DataRepository) -> String:
	var civil := GoodsFigure.units_a_cart("civil", data)
	return ("At the base price a cart of civil goods is worth %d gold, a cart of strategic goods %d; what is paid for"
		+ " them follows the market. An action that takes gold for goods takes their worth at the base price: a hundred"
		+ " carts of civil goods is gold %d.") % [civil, GoodsFigure.units_a_cart("strategic", data), civil * 100]


## The single order call: the kernel-chosen speaker
## answers in character AND translates the words into impacts. Two parts,
## one reply, bound by the correlation rules below; the validator and the
## ledger clamp everything the model proposes, and the model may only move
## the fields RealmAnswers.world_fields offers. Goods are told in carts and
## answered in carts; ResponseValidator reads them back into units.
static func order_prompts(player_text: String, speaker_id: String, kernel: Kernel) -> Dictionary:
	var persona := persona_context(speaker_id, kernel) if speaker_id != "" else \
		"the court herald — a neutral clerk who records the ruler's orders and answers plainly."
	var catalog := action_catalog(kernel)
	var ids := ", ".join(PackedStringArray(kernel.people.everybody()))
	var event_ctx := ""
	var event := kernel.court.event()
	if event != null:
		var choice_ids := []
		for choice in event.choices:
			choice_ids.append("%s (%s)" % [choice.choice_id, _choice_label(kernel.data, event.event_id, choice.choice_id)])
		event_ctx = ("\nAn event awaits a decision. To resolve it use action_code"
			+ " EVENT_CHOICE with params {\"choice_id\": one of: %s}.") % ", ".join(choice_ids)
	var debate := kernel.court.debate()
	if debate != null:
		event_ctx += ("\nTwo ministers have fallen out before the ruler over the decision \"%s\" and wait for a ruling: %s"
			+ " approves of it, %s does not. If the ruler's words settle it, use action_code %s with params {\"side\": one of: %s, %s"
			+ " (the one the ruler agrees with), %s (the ruler takes no side)}.") % [Words.text(kernel.names, debate.label),
			__named(kernel, debate.favours), __named(kernel, debate.opposes), CouncilDebates.RULE, debate.favours, debate.opposes,
			CouncilDebates.NEITHER]
		if CouncilDebates.can_withdraw(kernel.court.debate_answers(debate.since_day)):
			event_ctx += (" Only if the ruler agrees with %s and also takes that decree back, add \"withdraw\": true"
				+ " to the params.") % debate.opposes
	var system := """You roleplay one voice at a medieval royal court, speaking to the ruler. You are %s
The realm today (engine truth — quote these numbers, never invent others):
%s
You answer the ruler's words in character AND translate them into game effects.
Output ONLY a JSON object, no prose outside it, shaped exactly:
{"narrative": "1-3 sentences in your own voice",
 "impacts": {"actions": [{"action_code": "...", "params": {}, "target": ""}],
			 "world": [{"path": "...", "delta": 0, "reason": "a few words"}],
			 "court_reaction": {"addressed": [], "tone": "neutral", "promises": []}}}
Rules that bind the two parts together:
- Every world impact is something the narrative says happens; the narrative claims no change that is not in impacts.
- Prefer a legal action whenever one fits the order; use world impacts only for concrete consequences no action covers.
- Every impact carries a reason of a few words, in your voice.
- A field whose value is shown in carts takes its delta in carts, decimals allowed (-0.5 is half a cart). Gold is counted in gold.
- %s
- If the ruler only asks or converses, leave actions and world empty and let the narrative answer.
Legal action codes (use ONLY these):
%s
Fields you may move, with their caps (a delta beyond the cap is clamped; you may only move your own realm's fields):
%s
Character ids for target/addressed: %s
tone is one of respectful|neutral|curt|flattering|threatening|dismissive.%s
promise_code in promises MUST be one of the legal action codes above.
%s
Current tick: %d.""" % [persona, realm_facts(kernel), __cart_worths(kernel.data), catalog,
		world_field_catalog(kernel), ids, event_ctx, language_line(), kernel.time.tick()]
	return {"system": system, "user": player_text}

## A council debate's one call: both ministers' speeches, and nothing else. Who argues, over
## what and what came of it are the kernel's; the model gives them the words.
static func debate_prompts(debate: CouncilDebate, kernel: Kernel) -> Dictionary:
	var system := """You write one short exchange at a medieval royal council, before the ruler. Two ministers have fallen out over a decision the ruler has already taken: "%s". What divides them is %s.
FIRST, who approves of the decision: %s
SECOND, who does not, and answers the first: %s
The realm today (engine truth: name no number that is not here):
%s
Output ONLY a JSON object, no prose outside it, shaped exactly:
{"favours": "what the first says", "opposes": "what the second answers"}
- Two to four spoken sentences each, to the ruler, in that person's own voice and temper. No names before the words, no stage directions.
- The second answers what the first has just said.
- They argue. Nobody decides anything, promises anything, or tells of anything that has happened beyond the decision and the facts above.
Write both in %s. %s""" % [Words.text(kernel.names, debate.label), Words.word("ideology.quarrel", debate.axis),
		persona_context(debate.favours, kernel), persona_context(debate.opposes, kernel),
		realm_facts(kernel), language(), PLAIN_WORDS]
	return {"system": system, "user": "Let them speak."}


static func __named(kernel: Kernel, id: String) -> String:
	return "%s (%s)" % [id, kernel.people.person(id).display_name]

# No event prompt exists by design. Event stories
# are fixed authored prose from game_story/RANDOM_EVENTS.md, delivered by
# Voicer.voice_event without a model. Do not add one back: if an event needs
# different words, write them in the story document.


## A pending event's choice as the prompt names it: the choice row's English
## label (prompt lines are English; the screens word the pending label).
static func _choice_label(data: DataRepository, event_id: String, choice_id: String) -> String:
	for c in data.event_choices_all():
		if c.event_id == event_id and c.choice_id == choice_id:
			return c.label
	return choice_id

