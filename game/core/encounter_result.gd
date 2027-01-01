class_name EncounterResult
extends RefCounted
## What the battle hands back. The battle sets outcome and finisher; Encounters
## fills in the rewards before the result screen needs them (see Encounters.grant).

const OUTCOMES: Array[StringName] = [&"victory", &"defeat", &"escaped"]

var outcome: StringName = &"victory"
## Character who landed the last hit, for the finisher portrait.
var finisher_id: StringName
## True when the whole party finished together (slow-motion walk splash).
var party_finish := false
var xp := 0
var money := 0
var items: Dictionary = {}           ## item id -> count
var level_report: Array = []         ## from GameState.award_xp
var rewarded := false


static func make(result_outcome: StringName, finisher: StringName = &"", party := false) -> EncounterResult:
	var r := EncounterResult.new()
	r.outcome = result_outcome
	r.finisher_id = finisher
	r.party_finish = party
	return r
