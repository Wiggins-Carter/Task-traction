# Neuromorphic vision task code

Refactored task code for object tracking, object segmentation, and trajectory prediction.

## Run

```bash
pip install -r requirements.txt
python run.py --task all --config config.yml
```

Single-task runs:

```bash
python run.py --task tracking
python run.py --task segmentation
python run.py --task prediction
```

The main paths and algorithm parameters are configured in `config.yml`.

## Outputs

The program only saves visual results:

- `results/tracking/`: tracking visualization frames
- `results/tracking/pred_only/`: prediction-box visualization frames
- `results/tracking/flow_vis/`: optional optical-flow visualization
- `results/segmentation/`: segmentation masks
- `results/segmentation/flow_vis/`: optional optical-flow visualization
- `results/segmentation/eval_overlay/`: optional overlay visualization
- `results/prediction/vis/`: trajectory-prediction visualization frames

CSV/TXT metric files and summary files are not saved.
