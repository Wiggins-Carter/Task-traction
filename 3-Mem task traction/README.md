# Memristor-Based Task Traction Vision Demo

This repository contains a MATLAB implementation of a memristor-based task traction pipeline for light-field vision. The code takes paired intensity (`S0`) and polarization (`DOP`) image sequences as input, adaptively selects task-relevant light-field information, updates an RRAM-inspired device state map, extracts regions of interest, and generates visualization results for task-oriented perception and short-term prediction.

## Overview

The pipeline is organized around three main stages:

1. **Feature traction**  
   The system adaptively selects between `S0` and `DOP` frames according to RRAM-inspired gradient entropy computed within the current task-relevant region.

2. **Attention traction**  
   Frame-to-frame variations are converted into a drive map, which updates the device state. The resulting resistance map is used to extract regions of interest.

3. **Prediction traction**  
   Historical device responses are used to estimate short-term motion and predict the next task-relevant region.

The implementation is intended as a reproducible code release for the corresponding neuromorphic vision experiments.

## Repository structure

```text
.
├── task_traction.m                  # Main entry point
├── config/
│   └── defaultConfig.m              # Project paths and model parameters
├── src/                             # Core functions
│   ├── selectLightField.m           # Adaptive S0/DOP selection
│   ├── rramGradientEntropy.m        # RRAM-inspired gradient entropy
│   ├── updateDeviceStateFast.m      # Device state update
│   ├── extractRoiBoxes.m            # ROI extraction from resistance maps
│   ├── predictNextBoxes.m           # Short-term ROI prediction
│   └── ...
└── data/
    ├── Mem/
    │   ├── S0/                      # Input S0 image sequence
    │   └── DOP/                     # Input DOP image sequence
    ├── Selected_Light_Field/        # Selected light-field frames
    ├── box_outputs/                 # ROI boxes saved as .npy files
    ├── distillated information/     # ROI visualization results
    ├── Prediction_Result/           # Prediction visualization results
    └── resistances_over_time.mat    # Resistance maps over time
```

## Requirements

- MATLAB
- Image Processing Toolbox

No Python package is required to run the MATLAB pipeline. ROI boxes are written in NumPy `.npy` format by the included MATLAB function `writeNpyInt32.m`.

## Quick start

1. Open MATLAB and set the repository folder as the current working directory.

2. Run the main script:

```matlab
task_traction
```

The script automatically adds the `src` and `config` folders to the MATLAB path, loads the default configuration, processes the paired image sequence, and saves the results under `data/`.

## Input data format

The input frames should be placed in:

```text
data/Mem/S0/
data/Mem/DOP/
```

Both folders should contain paired image sequences. The frames are sorted according to the numeric values in their filenames, such as:

```text
1.jpg, 2.jpg, 3.jpg, ...
```

The current configuration processes frames from index `1` to `40` with an interval of `1` for demonstration purposes. These settings can be changed in `config/defaultConfig.m`:

```matlab
cfg.frame.startIndex = 1;
cfg.frame.endIndex = 40;
cfg.frame.interval = 1;
```

## Output files

Running `task_traction.m` generates the following outputs:

| Output path | Description |
| --- | --- |
| `data/Selected_Light_Field/` | The light-field frame selected at each time step. |
| `data/box_outputs/` | ROI bounding boxes saved as `.npy` files. Each row follows `[x, y, width, height]`. |
| `data/distillated information/` | Visualization of the extracted task-relevant regions. |
| `data/Prediction_Result/` | Visualization of current ROIs, predicted ROIs, and their union. |
| `data/resistances_over_time.mat` | Cell array containing the resistance map at each update step. |

When the script starts, existing output folders are reset and regenerated.

## Configuration

Main parameters are defined in `config/defaultConfig.m`.

Important groups include:

- `cfg.frame`: frame range and sampling interval
- `cfg.region`: image crop region
- `cfg.downsample`: spatial block size for device-level processing
- `cfg.feature`: light-field selection mode and gradient entropy parameters
- `cfg.model`: temporal drive thresholds and update time step
- `cfg.device`: device parameters loaded from `defaultDeviceParams.m`
- `cfg.roi`: ROI extraction threshold and merging settings
- `cfg.prediction`: short-term prediction parameters
- `cfg.visual`: visualization style

The light-field selection mode can be changed as follows:

```matlab
cfg.feature.mode = 'adaptive';   % adaptive selection between S0 and DOP
cfg.feature.mode = 'force_s0';   % always use S0
cfg.feature.mode = 'force_dop';  % always use DOP
```

## Citation

If this code is useful for your research, please cite the corresponding paper or repository.

