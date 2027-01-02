class_name Concern
extends StateRecord
## Something the ministers worry about this month, and who speaks of it (ConcernScanner).

var seat := ""  ## who speaks of it
var metric := ""  ## what it is about: a figure of the realm's, or what else ConcernScanner weighs
var value := 0.0  ## how the metric stands
var told := ""  ## its line in templates.csv, without `concern_`
var severity := 0.0  ## 0.05 to 1: the gravest is spoken of first
@export_group(_UNLESS_AT_REST)
var line := 0.0  ## what the metric is held against
var day: Variant = ""  ## the day it falls due, a message
var faction := ""  ## the one it is about
var said: Dictionary = {}  ## what else its line names
var in_time := false  ## of the stores: they reach the line by themselves before the winter


func _init(p_seat := "", p_metric := "", p_value := 0.0, p_line := 0.0, p_severity := 0.0, p_told := "") -> void:
	seat = p_seat
	metric = p_metric
	value = p_value
	line = p_line
	severity = p_severity
	told = p_told if p_told != "" else p_metric
