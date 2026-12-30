class_name UnitSign
extends RefCounted
## What anyone who sees a unit can tell of it, for the views to draw: whose it is, its name, its arm and how it is
## pictured. Never how many it has, how it is minded or what it carries: that is KnownStrength's to say
## (docs/architecture/KERNEL_INTERFACE.md §6). UnitAnswers hands them out.

var code := ""
var realm := ""
var label := ""
## The arm it was raised in, "fleet" for a fleet, else the one it is mostly made of.
var arm := ""
## The painted piece it is drawn with (Units.piece_of), and the figure when not its piece's; "" for none.
var piece := ""
var figure := ""
## The name of the colours it wears, "" for its realm's (ServiceTerms.colours).
var colours := ""
var is_naval := false
var is_royal := false


static func of(repo: DataRepository, unit: Unit) -> UnitSign:
	var out := UnitSign.new()
	out.code = unit.regiment_code
	out.realm = unit.kingdom_code
	out.label = unit.label
	out.piece = Units.piece_of(repo, unit)
	out.arm = "fleet" if unit.is_naval else unit.organization_arm if unit.organization_arm != "" else Units.arm_of(repo, unit)
	out.figure = unit.figure
	out.colours = ServiceTerms.of_unit(repo, unit).colours()
	out.is_naval = unit.is_naval
	out.is_royal = unit.is_royal
	return out


## What is drawn as `figure` and is no unit of any realm, such as a champion.
static func of_figure(named: String, drawn_as: String) -> UnitSign:
	var out := UnitSign.new()
	out.code = named
	out.figure = drawn_as
	out.piece = drawn_as
	return out
