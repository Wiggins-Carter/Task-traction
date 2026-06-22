from pathlib import Path
from types import SimpleNamespace
from typing import Any, Mapping

import yaml


def _node(x: Any):
    if isinstance(x, Mapping):
        return SimpleNamespace(**{k: _node(v) for k, v in x.items()})
    if isinstance(x, list):
        return [_node(v) for v in x]
    return x


def load_config(path: str):
    path = Path(path)
    with path.open("r", encoding="utf-8") as f:
        data = yaml.safe_load(f) or {}
    return _node(data)
