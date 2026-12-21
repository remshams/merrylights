import contextlib
import io
from pathlib import Path
import tempfile
import unittest

from support import load

checker = load("feature-dependencies.py")


class FeatureDependencyTests(unittest.TestCase):
    def run_check(self, files: dict[str, str], config: str) -> tuple[int, str]:
        with tempfile.TemporaryDirectory() as folder:
            root = Path(folder)
            for name, text in files.items():
                path = root / "MerryCore/Sources/MerryCore" / name
                path.parent.mkdir(parents=True, exist_ok=True)
                path.write_text(text)
            config_path = root / "dependencies.toml"
            config_path.write_text(config)
            errors = io.StringIO()
            with contextlib.redirect_stderr(errors), contextlib.redirect_stdout(io.StringIO()):
                code = checker.main(["--source", str(root), "--config", str(config_path)])
            return code, errors.getvalue()

    def config(self, snow: str, cat: str) -> str:
        return (
            f'[targets.MerryCore.nodes."Features/Snow"]\nuses = [{snow}]\n'
            f'[targets.MerryCore.nodes."Features/Cat"]\nuses = [{cat}]\n'
        )

    def test_accepts_a_listed_dependency(self):
        files = {"Features/Snow/Snow.swift": "struct Snow {}", "Features/Cat/Cat.swift": "struct Cat { var snow: Snow }"}
        self.assertEqual(self.run_check(files, self.config("", '"Features/Snow"')), (0, ""))

    def test_rejects_an_unlisted_dependency(self):
        files = {"Features/Snow/Snow.swift": "struct Snow {}", "Features/Cat/Cat.swift": "struct Cat { var snow: Snow }"}
        code, errors = self.run_check(files, self.config("", ""))
        self.assertEqual(code, 1)
        self.assertIn("Features/Cat uses Features/Snow", errors)

    def test_rejects_a_stale_entry(self):
        files = {"Features/Snow/Snow.swift": "struct Snow {}", "Features/Cat/Cat.swift": '// Snow\nlet cat = "Snow"'}
        code, errors = self.run_check(files, self.config("", '"Features/Snow"'))
        self.assertEqual(code, 1)
        self.assertIn("no file in Features/Cat uses it", errors)

    def test_rejects_a_cycle(self):
        files = {
            "Features/Snow/Snow.swift": "struct Snow { var cat: Cat }",
            "Features/Cat/Cat.swift": "struct Cat { var snow: Snow }",
        }
        code, errors = self.run_check(files, self.config('"Features/Cat"', '"Features/Snow"'))
        self.assertEqual(code, 1)
        self.assertIn("form a cycle", errors)


class SharedFilesTests(unittest.TestCase):
    """The wallpaper extension compiles files of the app, and lists the app's folders it uses."""

    def test_an_extension_lists_the_folders_of_the_app_it_uses(self):
        files = {
            "Sources/Merrylights/Features/Snow/Snow.swift": "struct Snow {}",
            "Sources/MerrylightsWallpaper/Surface.swift": "struct Surface { var snow: Snow }",
        }
        app = '[targets.Merrylights.nodes."Features/Snow"]\nuses = []\n'
        listed = '[targets.MerrylightsWallpaper.nodes."App"]\nuses = ["Merrylights/Features/Snow"]\n'
        with tempfile.TemporaryDirectory() as folder:
            for name, text in files.items():
                path = Path(folder) / name
                path.parent.mkdir(parents=True, exist_ok=True)
                path.write_text(text)
            targets = checker.extract_swift(Path(folder))
        config = Path("dependencies.toml")
        self.assertEqual(checker.check_all(targets, checker.parse_config(app + listed), config), [])
        [problem] = checker.check_all(
            targets, checker.parse_config(app + '[targets.MerrylightsWallpaper.nodes."App"]\nuses = []\n'), config)
        self.assertIn("App uses Merrylights/Features/Snow", problem)


class SingleFeatureAdapterTests(unittest.TestCase):
    """An adapter that serves one feature belongs in that feature's folder, not in Infrastructure."""

    CORE = {"Features/Carols/SongLibrary.swift": "public protocol SongPlayer: AnyObject {}"}

    def problems(self, app: dict[str, str]) -> list[str]:
        with tempfile.TemporaryDirectory() as folder:
            root = Path(folder)
            for prefix, files in (("MerryCore/Sources/MerryCore", self.CORE), ("Sources/Merrylights", app)):
                for name, text in files.items():
                    path = root / prefix / name
                    path.parent.mkdir(parents=True, exist_ok=True)
                    path.write_text(text)
            return checker.single_feature_adapters(checker.extract_swift(root))

    def test_rejects_an_adapter_that_one_feature_uses(self):
        app = {
            "Infrastructure/Login/LoginItem.swift": "enum LoginItem { static var isOn: Bool { true } }",
            "Features/MainWindow/LoginToggle.swift": "let on = LoginItem.isOn",
        }
        [problem] = self.problems(app)
        self.assertIn("LoginItem", problem)
        self.assertIn("Move it to Sources/Merrylights/Features/MainWindow", problem)

    def test_rejects_an_adapter_for_the_protocol_of_one_feature_that_only_the_app_creates(self):
        app = {
            "Infrastructure/Audio/SpeakerPlayer.swift": "final class SpeakerPlayer: SongPlayer {}",
            "App/HolidayRuntime.swift": "let player = SpeakerPlayer()",
        }
        [problem] = self.problems(app)
        self.assertIn("SpeakerPlayer", problem)
        self.assertIn("serves only Features/Carols", problem)

    def test_rejects_a_generic_adapter_and_one_that_adopts_the_protocol_in_an_extension(self):
        app = {
            "Infrastructure/Audio/SpeakerPlayer.swift": "final class SpeakerPlayer<Voice>: SongPlayer {}",
            "Infrastructure/Audio/Radio.swift": "final class Radio {}\nextension Radio: SongPlayer {}",
            "App/HolidayRuntime.swift": "let player = SpeakerPlayer<Int>()\nlet radio = Radio()",
        }
        problems = self.problems(app)
        self.assertEqual(len(problems), 2)
        self.assertIn("Radio", problems[0])
        self.assertIn("SpeakerPlayer", problems[1])

    def test_accepts_an_adapter_that_two_folders_use(self):
        app = {
            "Infrastructure/Desktop/Desktop.swift": "enum Desktop { static let windows = 1 }",
            "Features/Overlay/Overlay.swift": "let windows = Desktop.windows",
            "App/HolidayRuntime.swift": "let count = Desktop.windows",
        }
        self.assertEqual(self.problems(app), [])

    def test_accepts_an_adapter_for_a_contract_that_no_feature_owns(self):
        self.CORE = {"Contracts/PreferenceStorage.swift": "public protocol PreferenceStorage {}"}
        app = {
            "Infrastructure/Preferences/UserDefaultsPreferences.swift": "class UserDefaultsPreferences: PreferenceStorage {}",
            "App/HolidayRuntime.swift": "let preferences = UserDefaultsPreferences()",
        }
        self.assertEqual(self.problems(app), [])


if __name__ == "__main__":
    unittest.main()
