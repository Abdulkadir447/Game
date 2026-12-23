"""Mirror of scripts/game/quest_model.gd. Run: python3 tests/test_quest_logic.py"""
import unittest

QUESTS = {
    "q_wake": {"giver": "maren", "turnin": "maren", "main": True, "prereq": "", "require_level": 1,
               "objectives": [{"type": "talk", "target": "maren", "count": 1}],
               "rewards": {"xp": 40, "gold": 10}},
    "q_wolves": {"giver": "maren", "turnin": "maren", "main": True, "prereq": "q_wake", "require_level": 1,
                 "objectives": [{"type": "kill", "target": "wolf", "count": 5}],
                 "rewards": {"xp": 120, "gold": 25}},
    "q_shipment": {"giver": "borin", "turnin": "borin", "main": True, "prereq": "q_wolves", "require_level": 2,
                   "objectives": [{"type": "kill", "target": "bandit", "count": 3},
                                  {"type": "collect", "target": "mat_shipment_crate", "count": 1}],
                   "rewards": {"xp": 200, "gold": 60}},
    "q_steel": {"giver": "ketta", "turnin": "ketta", "main": True, "prereq": "", "require_level": 5,
                "objectives": [{"type": "gather", "target": "mat_iron_ore", "count": 3},
                               {"type": "upgrade_weapon", "target": "any", "count": 1}],
                "rewards": {"xp": 250, "gold": 80}},
    "s_atlas": {"giver": "maren", "turnin": "maren", "main": False, "prereq": "", "require_level": 1,
                "objectives": [{"type": "discover", "target": "sunken_ruins", "count": 1},
                               {"type": "discover", "target": "bandit_camp", "count": 1}],
                "rewards": {"xp": 150, "gold": 40}},
}


class Quests:
    def __init__(self):
        self.active = {}
        self.completed = []
        self.tracked = ""

    def is_active(self, qid):
        return qid in self.active

    def is_completed(self, qid):
        return qid in self.completed

    def is_available(self, qid, level):
        d = QUESTS.get(qid)
        if d is None or self.is_active(qid) or self.is_completed(qid):
            return False
        if d["prereq"] != "" and not self.is_completed(d["prereq"]):
            return False
        return level >= d["require_level"]

    def available_from(self, npc, level):
        return [q for q, d in QUESTS.items() if d["giver"] == npc and self.is_available(q, level)]

    def turnins_for(self, npc):
        return [q for q in self.active if QUESTS[q]["turnin"] == npc and self.is_ready(q)]

    def start_quest(self, qid):
        if qid not in QUESTS or self.is_active(qid) or self.is_completed(qid):
            return False
        self.active[qid] = {"progress": [0] * len(QUESTS[qid]["objectives"])}
        if self.tracked == "":
            self.tracked = qid
        return True

    def objective_count(self, qid, i):
        st = self.active.get(qid)
        if not st or i >= len(st["progress"]):
            return 0
        return st["progress"][i]

    def is_ready(self, qid):
        if qid not in self.active:
            return False
        objs = QUESTS[qid]["objectives"]
        return all(self.objective_count(qid, i) >= objs[i]["count"] for i in range(len(objs)))

    def _advance(self, qid, i, amount):
        goal = QUESTS[qid]["objectives"][i]["count"]
        st = self.active[qid]
        st["progress"][i] = min(st["progress"][i] + amount, goal)

    def _event(self, ev_type, target, amount):
        for qid in list(self.active.keys()):
            for i, obj in enumerate(QUESTS[qid]["objectives"]):
                if obj["type"] == ev_type and (obj["target"] == target or obj["target"] == "any"):
                    self._advance(qid, i, amount)

    def on_talk(self, npc):
        self._event("talk", npc, 1)

    def on_kill(self, enemy):
        self._event("kill", enemy, 1)

    def on_gather(self, item, count=1):
        self._event("gather", item, count)
        self._event("collect", item, count)

    def on_discover(self, lm):
        self._event("discover", lm, 1)

    def on_weapon_upgraded(self):
        self._event("upgrade_weapon", "any", 1)

    def turn_in(self, qid):
        if qid not in self.active or not self.is_ready(qid):
            return {}
        del self.active[qid]
        self.completed.append(qid)
        if self.tracked == qid:
            self.tracked = next(iter(self.active), "")
        return dict(QUESTS[qid]["rewards"])

    def tracker_lines(self):
        if self.tracked == "" or self.tracked not in self.active:
            return []
        out = [{"text": self.tracked, "done": False, "header": True}]
        for i, obj in enumerate(QUESTS[self.tracked]["objectives"]):
            goal = obj["count"]
            have = self.objective_count(self.tracked, i)
            out.append({"text": obj.get("text", obj["type"]), "done": have >= goal, "header": False})
        return out

    def to_dict(self):
        return {"active": {q: {"progress": list(s["progress"])} for q, s in self.active.items()},
                "completed": list(self.completed), "tracked": self.tracked}

    def from_dict(self, d):
        if not isinstance(d.get("active"), dict) or not isinstance(d.get("completed"), list):
            return False
        self.active = {}
        for qid, st in d["active"].items():
            if qid not in QUESTS or not isinstance(st, dict) or not isinstance(st.get("progress"), list):
                continue
            n = len(QUESTS[qid]["objectives"])
            progress = [int(st["progress"][i]) if i < len(st["progress"]) else 0 for i in range(n)]
            self.active[qid] = {"progress": progress}
        self.completed = [q for q in d["completed"] if q in QUESTS]
        self.tracked = d.get("tracked", "")
        if self.tracked != "" and self.tracked not in self.active:
            self.tracked = ""
        return True


class TestQuests(unittest.TestCase):
    def test_availability_and_prereq_chain(self):
        q = Quests()
        self.assertTrue(q.is_available("q_wake", 1))
        self.assertFalse(q.is_available("q_wolves", 1))  # prereq missing
        q.start_quest("q_wake")
        q.on_talk("maren")
        rewards = q.turn_in("q_wake")
        self.assertEqual(rewards["xp"], 40)
        self.assertTrue(q.is_available("q_wolves", 1))
        self.assertFalse(q.is_available("q_wolves", 0))

    def test_kill_objective_progress_and_cap(self):
        q = Quests()
        q.completed.append("q_wake")
        q.start_quest("q_wolves")
        for _ in range(7):
            q.on_kill("wolf")
        self.assertEqual(q.objective_count("q_wolves", 0), 5)  # capped at goal
        self.assertTrue(q.is_ready("q_wolves"))

    def test_wrong_target_does_not_advance(self):
        q = Quests()
        q.start_quest("q_wolves")
        q.on_kill("bandit")
        self.assertEqual(q.objective_count("q_wolves", 0), 0)

    def test_multi_objective_quest(self):
        q = Quests()
        q.completed.append("q_wake")
        q.completed.append("q_wolves")
        q.start_quest("q_shipment")
        q.on_kill("bandit")
        q.on_kill("bandit")
        q.on_kill("bandit")
        self.assertFalse(q.is_ready("q_shipment"))
        q.on_gather("mat_shipment_crate")
        self.assertTrue(q.is_ready("q_shipment"))

    def test_turn_in_requires_ready(self):
        q = Quests()
        q.start_quest("q_wake")
        self.assertEqual(q.turn_in("q_wake"), {})
        q.on_talk("maren")
        self.assertNotEqual(q.turn_in("q_wake"), {})
        self.assertTrue(q.is_completed("q_wake"))
        self.assertFalse(q.is_active("q_wake"))

    def test_level_gate(self):
        q = Quests()
        self.assertFalse(q.is_available("q_steel", 4))
        self.assertTrue(q.is_available("q_steel", 5))

    def test_upgrade_weapon_any_target(self):
        q = Quests()
        q.completed.append("q_wake")
        q.completed.append("q_wolves")
        q.completed.append("q_shipment")
        q.completed.append("q_relic")
        q.start_quest("q_steel")
        q.on_gather("mat_iron_ore", 3)
        self.assertFalse(q.is_ready("q_steel"))
        q.on_weapon_upgraded()
        self.assertTrue(q.is_ready("q_steel"))

    def test_discover_quest(self):
        q = Quests()
        q.start_quest("s_atlas")
        q.on_discover("sunken_ruins")
        q.on_discover("bandit_camp")
        self.assertTrue(q.is_ready("s_atlas"))

    def test_tracked_defaults_and_switches(self):
        q = Quests()
        q.start_quest("q_wake")
        self.assertEqual(q.tracked, "q_wake")
        q.on_talk("maren")
        q.turn_in("q_wake")
        self.assertEqual(q.tracked, "")

    def test_tracker_lines(self):
        q = Quests()
        q.completed.append("q_wake")
        q.start_quest("q_wolves")
        q.on_kill("wolf")
        lines = q.tracker_lines()
        self.assertTrue(lines[0]["header"])
        self.assertFalse(lines[1]["done"])

    def test_serialize_roundtrip_and_bad_data(self):
        q = Quests()
        q.completed.append("q_wake")
        q.start_quest("q_wolves")
        q.on_kill("wolf")
        d = q.to_dict()
        q2 = Quests()
        self.assertTrue(q2.from_dict(d))
        self.assertEqual(q2.active, q.active)
        self.assertEqual(q2.completed, q.completed)
        bad = {"active": {"nope": {"progress": []}, "q_wolves": {"progress": "x"}}, "completed": ["nope2"]}
        q3 = Quests()
        self.assertTrue(q3.from_dict(bad))
        self.assertEqual(q3.active, {})
        self.assertEqual(q3.completed, [])
        self.assertFalse(q3.from_dict({"active": 3}))


if __name__ == "__main__":
    unittest.main(verbosity=2)
