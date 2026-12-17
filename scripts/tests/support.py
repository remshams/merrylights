import importlib.util
import sys
from pathlib import Path

SCRIPTS = Path(__file__).resolve().parents[1]
# Scripts import swift_code.py from their own folder.
sys.path.insert(0, str(SCRIPTS))


def load(name: str):
    """A script of the scripts folder as a module, such as load("pre-push.py")."""
    path = SCRIPTS / name
    spec = importlib.util.spec_from_file_location(path.stem.replace("-", "_"), path)
    module = importlib.util.module_from_spec(spec)
    sys.modules[spec.name] = module
    spec.loader.exec_module(module)
    return module
