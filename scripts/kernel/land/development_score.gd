class_name DevelopmentScore
extends StateRecord
## Where a realm stands on the two axes of development: a row of CountryData.development by the realm's code
## (DevelopmentSystem). A StateRecord (docs/architecture/KERNEL_INTERNALS.md §4). An axis is a field by its own name, its
## tier the field "tier_" and that name.


var renaissance := 0
var chivalry := 0
var tier_renaissance := 0   ## the confirmed tier (DevelopmentSystem._tier_for)
var tier_chivalry := 0
