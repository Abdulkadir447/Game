class_name FirstHunt
extends RefCounted
signal action_recorded
## Small deterministic contract model. Rewards are local coins, never Faith.
const ENCOUNTERS: Dictionary = {
	"slime_1": {"kind": "slime", "at": Vector3(-3, 0.1, -31)},
	"slime_2": {"kind": "slime", "at": Vector3(4, 0.1, -43)},
	"goblin_1": {"kind": "goblin", "at": Vector3(-4, 0.1, -58)},
	"goblin_2": {"kind": "goblin", "at": Vector3(3, 0.1, -75)}
}
var accepted: bool = false
var reported: bool = false
var coins: int = 0
var defeated: Array[String] = []
var journal: Array[String] = []


func apply(event: String) -> bool:
	if journal.size() >= 8:
		return false
	if event == "accept":
		if accepted:
			return false
		accepted = true
	elif event.begins_with("defeat:"):
		var id: String = event.trim_prefix("defeat:")
		if not ENCOUNTERS.has(id) or id in defeated:
			return false
		defeated.append(id)
	elif event == "report":
		if not accepted or not complete() or reported:
			return false
		reported = true
		coins = 12
	else:
		return false
	journal.append(event)
	action_recorded.emit()
	return true


func complete() -> bool:
	return defeated.size() == ENCOUNTERS.size()


func objective() -> String:
	if reported:
		return "CONTRACT COMPLETE  /  12 coins earned\nYour life continues. Explore, train or choose your next direction."
	if not accepted:
		return "THE FIRST HUNT\nSpeak to Ranger Imani at the north gate [E]."
	if complete():
		return "RETURN TO IMANI\nThe forest trail is clear. Claim your reward at the gate."
	return "BRAMBLEWOOD CONTRACT  /  %d of 4\nFollow the north trail. Slimes first; orcs deeper in." % defeated.size()


static func from_events(events: Variant) -> FirstHunt:
	if not events is Array or events.size() > 8:
		return null
	var result := FirstHunt.new()
	for event: Variant in events:
		if not event is String or not result.apply(event):
			return null
	return result
