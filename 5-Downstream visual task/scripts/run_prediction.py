from nvt.config import load_config
from nvt.tasks.prediction import run

run(load_config('config.yml'))
