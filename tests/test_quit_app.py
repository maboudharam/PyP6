"""Run: python -m unittest discover tests (needs the app's dependencies)."""
import importlib.util
import pathlib
import types
import unittest

_PATH = pathlib.Path(__file__).resolve().parent.parent / "Pad6.py"
_spec = importlib.util.spec_from_file_location("pad6", _PATH)
pad6 = importlib.util.module_from_spec(_spec)
_spec.loader.exec_module(pad6)


class QuitAppTest(unittest.TestCase):
    def quit(self, dirty, patterns, answer):
        calls = {"asked": 0, "destroyed": 0}

        def ask(*_a, **_k):
            calls["asked"] += 1
            return answer

        def destroy():
            calls["destroyed"] += 1

        original = pad6.dark_askyesno
        pad6.dark_askyesno = ask
        try:
            app = types.SimpleNamespace(_patterns_dirty=dirty, patterns=patterns,
                                        root=types.SimpleNamespace(destroy=destroy))
            pad6.P6ManagerApp.quit_app(app)
        finally:
            pad6.dark_askyesno = original
        return calls

    def test_quits_without_asking_when_nothing_unsaved(self):
        self.assertEqual(self.quit(False, {"A1": 1}, None), {"asked": 0, "destroyed": 1})

    def test_quits_without_asking_when_no_patterns(self):
        self.assertEqual(self.quit(True, {}, None), {"asked": 0, "destroyed": 1})

    def test_quits_when_user_confirms(self):
        self.assertEqual(self.quit(True, {"A1": 1}, True), {"asked": 1, "destroyed": 1})

    def test_stays_open_when_user_cancels(self):
        self.assertEqual(self.quit(True, {"A1": 1}, False), {"asked": 1, "destroyed": 0})


if __name__ == "__main__":
    unittest.main()
