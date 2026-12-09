"""Source regression for the two optional Dialogic property getter fallbacks.

The gameplay-only Godot package excludes addons; these checks do not claim to
validate the complete Dialogic addon in an engine.
"""
from pathlib import Path
import re
import unittest

ROOT = Path(__file__).resolve().parents[1]


class DialogicVariableGetterTests(unittest.TestCase):
    def test_both_getters_explicitly_return_null_for_missing_properties(self):
        source = (ROOT / 'addons/dialogic/Modules/Variable/subsystem_variables.gd').read_text()
        getters = list(re.finditer(r'^(\t*)func _get\([^\n]*\):\n', source, re.MULTILINE))
        self.assertEqual(len(getters), 2)
        for getter in getters:
            with self.subTest(signature=getter.group(0).strip()):
                indent = getter.group(1) + '\t'
                body = []
                for line in source[getter.end():].splitlines():
                    if line.strip() and not line.startswith(indent):
                        break
                    if line.strip():
                        body.append(line)
                # At function-body indentation, not nested inside the property check.
                self.assertEqual(body[-1], indent + 'return null')


if __name__ == '__main__':
    unittest.main()
