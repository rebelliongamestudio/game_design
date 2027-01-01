class_name SavedValues
extends RefCounted
## How a save writes the numbers and the texts of the state, and reads them back as they were (GameState.to_dict).

## Godot 4.7.1 has a verified engine bug: JSON.parse_string(JSON.stringify(x,
## "", true, true)) mis-decodes a meaningful fraction of float64 values by
## exactly 1 ULP (independently confirmed: ~30% of a 10k-sample random-double
## corpus round-tripped to a different bit pattern). JSON's own float
## formatting/parsing cannot be trusted for save determinism, so every
## numeric leaf is instead round-tripped as a hex-encoded byte string
## (mirrors how Rng.to_dict already string-encodes its state "to preserve
## precision"), which IS bit-exact (0/10000 mismatches on the same corpus).
const _ENCODED_FLOAT_LEN := 17 # "f" + 16 hex nibbles of a float64

static func _float_to_hex(v: float) -> String:
	return PackedFloat64Array([v]).to_byte_array().hex_encode()

static func _hex_to_float(s: String) -> float:
	return s.hex_decode().decode_double(0)

## True iff s is "i" followed by the canonical rendering of a 64-bit int —
## the shape encode_values gives ints. The check is a str() round trip, so
## it rejects "i007", "i+5", "i1e3" and any game content string that merely
## starts with an i: only what the encoder wrote ever decodes back.
static func _is_encoded_int(s: String) -> bool:
	if s.length() < 2 or s.unicode_at(0) != 105: # 'i'
		return false
	var body := s.substr(1)
	return body.is_valid_int() and str(body.to_int()) == body

## True iff s is exactly "f" followed by 16 lowercase hex digits — the shape
## produced by encode_values below. Strict on purpose: game content strings
## (event ids, reasons, trait names) never accidentally match this 17-char
## shape, but the decoder checks anyway rather than assuming.
static func _is_encoded_float(s: String) -> bool:
	if s.length() != _ENCODED_FLOAT_LEN or s.unicode_at(0) != 102: # 'f'
		return false
	for i in range(1, _ENCODED_FLOAT_LEN):
		var c := s.unicode_at(i)
		var is_digit := c >= 48 and c <= 57 # '0'-'9'
		var is_lower_hex := c >= 97 and c <= 102 # 'a'-'f'
		if not (is_digit or is_lower_hex):
			return false
	return true

## Recursively encodes every int/float leaf in an arbitrarily-nested
## Dictionary/Array/scalar, so no float is left to JSON's own number
## text, which can be off in the last bit. A text passes through unchanged, but for one that looks
## like such a number (__WORDS_MARK).
##
## Ints and floats encode differently on purpose: JSON.parse
## hands back EVERY number as a float — verified 4.7.2, and ints above 2^53
## come back rounded — so an int written as a bare number would load as a
## float. Attributes, skills and
## ideology are ints, and a loaded campaign must agree in type with a fresh one.
static func encode_values(value):
	var type := typeof(value)
	if type == TYPE_STRING:   # most of a save: looked at no further than it needs
		var words: String = value
		var first := words.unicode_at(0) if words != "" else 0
		if (first == 105 and _is_encoded_int(words)) or (first == 102 and _is_encoded_float(words)) or first == 61:   # i, f, =
			return __WORDS_MARK + words
		return words
	if type == TYPE_INT:
		return "i" + str(value)
	if type == TYPE_DICTIONARY:
		var out := {}
		for k in value:
			out[k] = encode_values(value[k])
		return out
	if type == TYPE_ARRAY:
		var out := []
		for v in value:
			out.append(encode_values(v))
		return out
	if type == TYPE_FLOAT:
		return "f" + _float_to_hex(value)
	return value


## Before a text that would be read back as a number, or that begins with the mark itself: the player's own words may
## (what the king says is remembered).
const __WORDS_MARK := "="


## A plain JSON value with every number made whole again (JSON reads them as
## floats); strings untouched.
static func whole(value):
	if value is Dictionary:
		var out := {}
		for k in value:
			out[k] = whole(value[k])
		return out
	elif value is Array:
		var out := []
		for v in value:
			out.append(whole(v))
		return out
	elif typeof(value) == TYPE_FLOAT:
		return int(round(value))
	return value


## The largest number is_whole_count takes: a float above it does not fit an int.
const __MAX_WHOLE_FLOAT := 9.0e18


## Whether a value is a whole number of 0 or more, at most __MAX_WHOLE_FLOAT: an
## int, a finite float with no fraction, or the String of an int. The kernel's
## one check of a whole count, an order's gold and months included (a typed
## 10.5 is refused, never cut to 10).
static func is_whole_count(value: Variant) -> bool:
	if value is String:
		if not value.is_valid_int():
			return false
		return int(value) >= 0
	if not (value is int or value is float):
		return false
	return is_finite(float(value)) and float(value) >= 0 and float(value) <= __MAX_WHOLE_FLOAT \
		and float(value) == floor(float(value))


## Inverse of encode_values: recursively decodes hex-encoded floats back to
## float and encoded ints back to int, leaving everything else (plain
## strings, bools, already-nested structures) untouched.
static func decode_values(value):
	return __decoded(value, {})

## `known`: what the texts met so far stand for. A save has fifty thousand texts and a tenth of them differ,
## and to look one up takes less than to read it anew.
static func __decoded(value, known: Dictionary):
	match typeof(value):
		TYPE_DICTIONARY:
			var out := {}
			for k in value:
				var v = value[k]
				if typeof(v) == TYPE_STRING:
					if not known.has(v):
						known[v] = __decoded(v, known)
					out[k] = known[v]
				else:
					out[k] = __decoded(v, known)
			return out
		TYPE_ARRAY:
			var out := []
			for v in value:
				out.append(__decoded(v, known))
			return out
		TYPE_STRING:
			if _is_encoded_float(value):
				return _hex_to_float(value.substr(1))
			if _is_encoded_int(value):
				return value.substr(1).to_int()
			if value.begins_with(__WORDS_MARK):
				return value.substr(1)
	return value
