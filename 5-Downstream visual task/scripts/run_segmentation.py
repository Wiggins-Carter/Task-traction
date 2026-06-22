from nvt.config import load_config
from nvt.tasks.segmentation import run

run(load_config('config.yml'))
