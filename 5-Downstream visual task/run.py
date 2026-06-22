import argparse

from nvt.config import load_config
from nvt.tasks.tracking import run as run_tracking
from nvt.tasks.segmentation import run as run_segmentation
from nvt.tasks.prediction import run as run_prediction


TASKS = {
    "tracking": run_tracking,
    "segmentation": run_segmentation,
    "prediction": run_prediction,
}


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--config", default="config.yml")
    parser.add_argument("--task", default="all", choices=["all", *TASKS.keys()])
    args = parser.parse_args()

    cfg = load_config(args.config)

    if args.task == "all":
        for name, fn in TASKS.items():
            print(f"\n[run] {name}")
            fn(cfg)
    else:
        TASKS[args.task](cfg)


if __name__ == "__main__":
    main()
