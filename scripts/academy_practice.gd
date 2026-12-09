class_name AcademyPractice
extends RefCounted
signal evidence_recorded(event: Dictionary)
## Optional manual blade lesson. No Faith, paid power, stats or auto-training.
## Only scene-confirmed sword contacts/movement advance it; menus cannot complete it.
var _events: Array = []
var _stages: Dictionary = {}


func stage(body: int) -> String:
	return _stages.get(str(body), "not_started")


func apply(body: int, action: String) -> bool:
	if body < 1:
		return false
	var current: String = stage(body)
	var next: String = ""
	if action == "start" and current == "not_started":
		next = "first_contact"
	elif action == "contact" and current == "first_contact":
		next = "retreat"
	elif action == "retreat" and current == "retreat":
		next = "return_contact"
	elif action == "contact" and current == "return_contact":
		next = "complete"
	else:
		return false
	_stages[str(body)] = next
	_events.append({"body": body, "action": action})
	evidence_recorded.emit(_events.back().duplicate(true))
	return true


func instructions(body: int) -> String:
	match stage(body):
		"first_contact":
			return "BLADE PRACTICE 1/3 — Walk to the straw dummy beside the north gate. Aim and land a sword contact."
		"retreat":
			return "BLADE PRACTICE 2/3 — Let the blade recover and step back beyond sword range (3.2–8m from the dummy)."
		"return_contact":
			return "BLADE PRACTICE 3/3 — Return, aim and land another contact after recovery."
		"complete":
			return "BLADE PRACTICE COMPLETE — You performed contact, withdrawal and return. No Faith, stats or power awarded."
	return "Optional blade lesson: manual contact, withdrawal and return at the north-gate dummy. Enrollment is not required."


func snapshot() -> Dictionary:
	return {"schema": 1, "events": _events.duplicate(true)}


func restore(value: Variant, current_body: int) -> bool:
	if not value is Dictionary or value.size() != 2 or value.get("schema") != 1 or not value.get("events") is Array:
		return false
	var candidate := AcademyPractice.new()
	for event: Variant in value["events"]:
		if not event is Dictionary or event.size() != 2 or not JudgeContract.whole(event.get("body")) or int(event["body"]) > current_body or not event.get("action") is String:
			return false
		if not candidate.apply(int(event["body"]), event["action"]):
			return false
	_events = candidate._events
	_stages = candidate._stages
	return true
