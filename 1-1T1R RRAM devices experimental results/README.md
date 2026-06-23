# 1T1R RRAM Device Experimental Dataset

This repository provides the experimental data used to characterize the 1T1R RRAM devices in the associated manuscript. The released files include raw electrical measurements and processed summaries for DC switching, pulse-number-dependent conductance modulation, retention, switching speed, programmed-state statistics, and analogue matrix programming.

The dataset is intended to support reproducibility of the device-level results and to make the raw measurement records available for reanalysis.

## Repository structure

```text
1-1T1R RRAM devices experimental results/
├── CDF/
│   ├── data_1/
│   ├── data_2/
│   └── Readme.txt
├── dc_char/
│   ├── data_1_50cycles/
│   ├── data_2_20cycles/
│   └── Readme.txt
├── programing/
│   ├── analog_multi_data/
│   │   ├── matrix_ideal/
│   │   └── trog_data/
│   ├── examples.txt
│   └── Readme.txt
├── Pulse-number-dependent conductance plasticity/
│   ├── Set_data/
│   ├── Reset_data/
│   ├── *.fig
│   └── Readme.txt
├── retention/
│   ├── data_1/
│   ├── data_2/
│   ├── retention.rar
│   └── Readme.txt
└── Switching speed/
    ├── data/
    ├── *.fig
    └── Readme.txt
```

Folder names are kept consistent with the original data release.

## Data description

### `CDF/`
This folder contains cumulative distribution function data for multiple programmed conductance states. The subfolders `data_1/` and `data_2/` correspond to two independent measurement sets.

Each file named `CDF_state_*.csv` stores one programmed conductance state:

| Column | Description |
| --- | --- |
| `value_uS` | Conductance value in microsiemens. |
| `cdf` | Cumulative probability. |

These files are used to evaluate the separation, statistical spread, and repeatability of multilevel analogue conductance states.

### `dc_char/`
This folder contains raw DC current-voltage sweep data for SET and RESET switching characterization of the 1T1R RRAM devices.

The folder contains two repeated measurement groups:

| Subfolder | Description |
| --- | --- |
| `data_1_50cycles/` | 50-cycle repeated SET/RESET measurements under different gate-voltage conditions. |
| `data_2_20cycles/` | 20-cycle repeated SET/RESET measurements under different gate-voltage conditions. |

Each `VG_*` folder corresponds to one gate-voltage condition. Files labelled `1T1R-set` and `1T1R-reset` contain the raw records for SET and RESET operations, respectively. The raw CSV files follow the semiconductor parameter analyser export format. Measurement values appear after the `DataName` and `DataValue` entries. In these files, typical data fields include voltage, gate voltage, current, and resistance.

These measurements are used to analyse cycle-to-cycle switching behaviour, conductance tunability, and the dependence of programmed conductance on gate bias.

### `programing/`
This folder contains analogue matrix programming data.

| Subfolder or file | Description |
| --- | --- |
| `analog_multi_data/matrix_ideal/` | Target 4 × 4 conductance matrices. |
| `analog_multi_data/trog_data/` | Experimentally programmed conductance values corresponding to the target matrices. |
| `examples.txt` | Representative examples of the conductance programming process. |

The target matrices are stored as CSV files. The experimentally programmed results are stored as text files exported from the programming process. These data are used to evaluate the accuracy and reliability of analogue conductance programming for matrix-level in-memory computation.

### `Pulse-number-dependent conductance plasticity/`
This folder contains pulse-number-dependent conductance plasticity measurements.

| Subfolder or file | Description |
| --- | --- |
| `Set_data/` | Raw pulse measurement records for SET modulation. |
| `Reset_data/` | Raw pulse measurement records for RESET modulation. |
| `pulse_num_* .fig` | MATLAB figure files summarizing all measured curves, selected curves, and averaged SET/RESET modulation trends. |

The pulse period is 100 ms, and the delay is 50 ms. The conductance associated with each pulse number can be obtained by averaging the measured conductance between adjacent pulses. These data are used to evaluate pulse-driven conductance plasticity and conductance update trends under repeated electrical stimulation.

### `retention/`
This folder contains retention measurements for multiple programmed conductance states. The subfolders `data_1/` and `data_2/` are two independent retention measurement sets.

Each `state_*.csv` file records the temporal evolution of one conductance state:

| Column | Description |
| --- | --- |
| `X` | Time. |
| `Y` | Measured conductance. |

These data are used to evaluate the temporal stability of multilevel conductance states. The file `retention.rar` is kept as an additional compressed copy of the retention data.

### `Switching speed/`
This folder contains fast switching measurement data for the RRAM devices.

| Subfolder or file | Description |
| --- | --- |
| `data/` | Raw pulse measurement files for SET and RESET operations. |
| `set_speed_* .fig` | MATLAB figures summarizing SET switching-speed measurements. |
| `reset_speed_* .fig` | MATLAB figures summarizing RESET switching-speed measurements. |

These measurements are used to evaluate how rapidly the device conductance can be modulated by short electrical pulses.

## File formats

| Format | Description | Suggested software |
| --- | --- | --- |
| `.csv` | Raw or processed numerical data. | MATLAB, Python, Origin, Excel. |
| `.txt` | Text-format programming records or folder-level notes. | Any text editor, MATLAB, Python. |
| `.fig` | MATLAB figure files generated from the measurements. | MATLAB. |
| `.html` | Index files generated during instrument data export. | Web browser or text editor. |
| `.rar` | Compressed backup/archive file. | WinRAR, 7-Zip, or equivalent. |

## Reading the raw analyser CSV files

Many raw CSV files exported from the semiconductor parameter analyser contain metadata before the numerical records. The numerical section starts at the line beginning with `DataName`, followed by rows beginning with `DataValue`.

A minimal Python example for extracting the numerical records is:

```python
import csv
import pandas as pd

file_path = "path/to/1T1R-reset.csv"

columns = None
rows = []

with open(file_path, "r", encoding="utf-8", errors="ignore") as f:
    reader = csv.reader(f)
    for row in reader:
        if not row:
            continue
        tag = row[0].strip()
        if tag == "DataName":
            columns = [x.strip() for x in row[1:]]
        elif tag == "DataValue" and columns is not None:
            rows.append([float(x) if x.strip() else float("nan") for x in row[1:]])

df = pd.DataFrame(rows, columns=columns)
print(df.head())
```

For processed files such as `CDF_state_*.csv`, `state_*.csv`, and `matrix_ideal/*.csv`, the files can be loaded directly with standard CSV readers.
