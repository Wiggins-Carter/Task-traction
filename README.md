# Code and Experimental Data for the ‘A neuromorphic vision system for open-world visual intelligence‘

This repository contains the code, device-level experimental data, and demonstration results associated with the manuscript on task-oriented neuromorphic vision based on 1T1R RRAM devices. The release is organized to support reuse of the measured RRAM data, reproduction of the device-model fitting, execution of the memristor-based task-traction pipeline, and evaluation of downstream visual tasks.

The original folder names are preserved to keep the released data consistent with the manuscript and the internal processing pipeline.

## Repository structure

```text
.
├── 1-1T1R RRAM devices experimental results/
├── 2-Fit 1T1R by VTEAM/
├── 3-Mem task traction/
├── 4-Monitor/
└── 5-Downstream visual task/
```

| Folder | Purpose |
| --- | --- |
| `1-1T1R RRAM devices experimental results/` | Raw and processed electrical characterization data for 1T1R RRAM devices. |
| `2-Fit 1T1R by VTEAM/` | MATLAB code and fitted parameters for modelling the measured RRAM conductance dynamics with the VTEAM model. |
| `3-Mem task traction/` | MATLAB implementation of the memristor-based task traction mechanism, including feature selection, ROI extraction, and short-term ROI prediction. |
| `4-Monitor/` | Simulink model and input data for the monitoring module. |
| `5-Downstream visual task/` | Python implementation of downstream object tracking, segmentation, and trajectory prediction using the generated task-relevant ROI information. |

## 1. Device-level RRAM experimental data

Path:

```text
1-1T1R RRAM devices experimental results/
```

This folder contains the experimental data used to characterize the 1T1R RRAM devices. The data include DC switching, pulse-number-dependent conductance modulation, retention, switching speed, multi-level conductance statistics, and analogue matrix programming results.

### Main subfolders

| Path | Description |
| --- | --- |
| `dc_char/` | Raw DC current-voltage sweep data for SET and RESET switching characterization. The subfolders `data_1_50cycles/` and `data_2_20cycles/` contain repeated switching measurements under different gate-voltage conditions. Each `VG_*` folder corresponds to one gate-voltage condition. |
| `Pulse-number-dependent conductance plasticity/` | Pulse-number-dependent conductance modulation data. `Set_data/` and `Reset_data/` contain raw pulse measurement records. The `.fig` files summarize all measured curves, selected curves, and averaged SET/RESET modulation trends. |
| `retention/` | Retention measurements for programmed conductance states. The `data_1/` and `data_2/` folders are independent measurement sets. Each `state_*.csv` file records the time-dependent conductance of one programmed state. |
| `Switching speed/` | Fast SET and RESET switching measurements. The `data/` folder contains raw pulse files, and the `.fig` files provide MATLAB summaries of the switching-speed results. |
| `CDF/` | Cumulative distribution function data for multiple programmed conductance states. The files `CDF_state_*.csv` store conductance values and cumulative probabilities. |
| `programing/` | Analogue matrix programming data. `matrix_ideal/` stores target conductance matrices, and `trog_data/` stores experimentally programmed conductance values. |

### Data formats

| Format | Meaning |
| --- | --- |
| `.csv` | Raw or processed measurement data, including DC sweeps, conductance states, retention curves, and CDF data. |
| `.txt` | Raw exported records, programming logs, or local folder-level descriptions. |
| `.fig` | MATLAB figure files generated from the experimental data. |
| `.rar` | Archived retention data. |
| `.md` | Markdown description file for the device data folder. |

The raw CSV files are generally exported from the measurement instruments. In files that follow the semiconductor parameter analyser format, the measurement values appear after the `DataName` and `DataValue` entries.

## 2. VTEAM fitting of 1T1R conductance dynamics

Path:

```text
2-Fit 1T1R by VTEAM/
```

This folder provides the model-fitting code used to describe the measured conductance modulation behaviour of the 1T1R RRAM device.

| File | Description |
| --- | --- |
| `fit_vteam.m` | MATLAB script for fitting SET, RESET, and joint conductance responses using an enhanced VTEAM model. The fitting uses measured conductance values under positive and negative voltage pulses. |
| `vteam_fixedw_softconstrained_alphaoff_voff_fit_results.mat` | Saved fitting results, including the optimized model parameters and fitting outputs. |
| `VTEAM_A_General_Model_for_Voltage-Controlled_Memristors.pdf` | Reference paper for the VTEAM memristor model. |

### How to run

Open MATLAB, enter this folder, and run:

```matlab
fit_vteam
```

The script uses constrained nonlinear optimization. MATLAB Optimization Toolbox is required for `fmincon`.

## 3. Memristor-based task traction code

Path:

```text
3-Mem task traction/
```

This folder contains the MATLAB implementation of the memristor-based task traction pipeline. The code processes paired intensity and polarization image sequences, adaptively selects task-relevant light-field information, updates an RRAM-inspired device state map, extracts regions of interest, and predicts the next task-relevant region.

### Main files and folders

| Path | Description |
| --- | --- |
| `task_traction.m` | Main entry point for the MATLAB task-traction pipeline. |
| `config/defaultConfig.m` | Configuration file containing paths, frame range, crop region, downsampling settings, device parameters, ROI thresholds, and visualization parameters. |
| `src/` | Core MATLAB functions for feature selection, RRAM-inspired gradient computation, device-state update, ROI extraction, prediction, visualization, and `.npy` writing. |
| `data/Mem/S0/` | Input intensity image sequence. |
| `data/Mem/DOP/` | Input degree-of-polarization image sequence. |
| `data/Selected_Light_Field/` | Output frames selected by the feature traction stage. |
| `data/box_outputs/` | ROI bounding boxes generated from the resistance response map. Each `.npy` file stores boxes in `[x, y, width, height]` format. |
| `data/distillated information/` | Visualizations of the extracted task-relevant regions. |
| `data/Prediction_Result/` | Visualizations of current ROIs, predicted ROIs, and their union. |
| `data/resistances_over_time.mat` | Saved resistance maps over time. |

### Core MATLAB functions in `src/`

| File | Description |
| --- | --- |
| `selectLightField.m` | Selects between `S0` and `DOP` frames according to RRAM-inspired gradient entropy. |
| `rramGradientMap.m` | Computes an RRAM-inspired gradient response using programmed conductance kernels. |
| `rramGradientEntropy.m` | Computes the entropy of the gradient response within the current task-relevant region. |
| `frameDriveMap.m` | Converts frame-to-frame variation into a voltage-drive map. |
| `applyDriveGate.m` | Restricts device modulation to selected or predicted task-relevant regions. |
| `updateDeviceStateFast.m` | Updates the internal device state according to the fitted RRAM dynamics. |
| `resistanceMap.m` | Converts device state values into resistance maps. |
| `extractRoiBoxes.m` | Extracts ROI boxes from the resistance response map. |
| `predictNextBoxes.m` | Predicts the next ROI position from historical conductance responses. |
| `mergeBoxes.m`, `mergeBoxUnion.m`, `shiftBoxes.m` | Utility functions for ROI merging and prediction-box adjustment. |
| `drawBoxes.m` | Draws ROI and prediction boxes on image frames. |
| `writeNpyInt32.m` | Writes ROI boxes in NumPy `.npy` format for use by the Python downstream tasks. |

### How to run

Open MATLAB, enter this folder, and run:

```matlab
task_traction
```

The default setting processes frames `1` to `40` with an interval of `1`. These settings can be changed in `config/defaultConfig.m`:

```matlab
cfg.frame.startIndex = 1;
cfg.frame.endIndex = 40;
cfg.frame.interval = 1;
```

When the script starts, it recreates the output folders under `data/`. Existing generated results in these folders may be overwritten.

## 4. Monitoring module

Path:

```text
4-Monitor/
```

This folder contains a Simulink-based monitoring module and its input data.

| File | Description |
| --- | --- |
| `photo_process_19_V3.slx` | Simulink model for the monitoring process. |
| `visual_input.mat` | Input data used by the Simulink model. |

Open `photo_process_19_V3.slx` in MATLAB/Simulink to inspect or run the monitoring module. Simulink is required.

## 5. Downstream visual task code

Path:

```text
5-Downstream visual task/
```

This folder contains the Python code used for downstream visual tasks, including object tracking, object segmentation, and trajectory prediction. The tasks use the image sequence and ROI boxes generated by the task-traction module.

### Main files and folders

| Path | Description |
| --- | --- |
| `run.py` | Main Python entry point. It supports running all tasks or one selected task. |
| `config.yml` | Configuration file for image paths, ROI paths, optical-flow parameters, task parameters, and output folders. |
| `requirements.txt` | Required Python packages. |
| `img/` | Input image sequence for downstream visual tasks. |
| `box_outputs/` | ROI boxes used by the downstream tasks. Each `.npy` file stores `[x, y, width, height]`. |
| `track_label/` | LabelMe-style bounding-box annotations used for tracking evaluation. |
| `seg_label/` | LabelMe-style polygon annotations used for segmentation evaluation. |
| `nvt/` | Python package containing common utilities, optical-flow estimation, ROI loading, label parsing, filtering, post-processing, visualization, and task implementations. |
| `scripts/` | Convenience scripts for running tracking, segmentation, or prediction separately. |
| `results/` | Precomputed visualization results for tracking, segmentation, and trajectory prediction. |

### Python package contents

| File or folder | Description |
| --- | --- |
| `nvt/common.py` | Basic file, image, and preprocessing utilities. |
| `nvt/config.py` | YAML configuration loader. |
| `nvt/flow.py` | Farneback optical-flow estimation, flow visualization, and optional global-flow removal. |
| `nvt/geometry.py` | Bounding-box conversion, clipping, IoU, and geometry utilities. |
| `nvt/roi.py` | ROI loading and frame-index matching for `.npy` ROI files. |
| `nvt/labels.py` | LabelMe annotation parsing and evaluation utilities. |
| `nvt/postprocess.py` | Motion-mask generation, morphological processing, and candidate-box extraction. |
| `nvt/filters.py` | Kalman-filter-based bounding-box smoothing and flow-driven prediction. |
| `nvt/viz.py` | Visualization utilities for boxes, masks, points, and overlays. |
| `nvt/tasks/tracking.py` | Object tracking pipeline. |
| `nvt/tasks/segmentation.py` | Object segmentation pipeline. |
| `nvt/tasks/prediction.py` | Short-term trajectory prediction pipeline. |

### How to run

Install the required packages:

```bash
pip install -r requirements.txt
```

Run all downstream tasks:

```bash
python run.py --task all --config config.yml
```

Run individual tasks:

```bash
python run.py --task tracking --config config.yml
python run.py --task segmentation --config config.yml
python run.py --task prediction --config config.yml
```

Equivalent convenience scripts are provided in `scripts/`:

```bash
python scripts/run_tracking.py
python scripts/run_segmentation.py
python scripts/run_prediction.py
```

The main outputs are saved under `results/`:

| Output path | Description |
| --- | --- |
| `results/tracking/` | Tracking visualization frames. |
| `results/tracking/pred_only/` | Prediction-only tracking visualization frames. |
| `results/tracking/flow_vis/` | Optical-flow visualization frames for tracking. |
| `results/segmentation/` | Segmentation masks. |
| `results/segmentation/flow_vis/` | Optical-flow visualization frames for segmentation. |
| `results/prediction/vis/` | Trajectory-prediction visualization frames. |

## Software requirements

The release contains both MATLAB and Python code.

### MATLAB side

- MATLAB
- Image Processing Toolbox, for image processing functions in the task-traction pipeline
- Optimization Toolbox, for VTEAM fitting with `fmincon`
- Simulink, for the monitoring module in `4-Monitor/`

### Python side

The Python downstream-task code requires:

```text
opencv-python
numpy
PyYAML
```

These packages are listed in `5-Downstream visual task/requirements.txt`. The code also contains an optional `filterpy` import for UKF-based filtering; if `filterpy` is not installed, the provided fallback filter is used.
