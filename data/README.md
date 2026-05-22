# Data

The analysis pipeline expects the file:

```
data/UNSW-NB15_uncleaned.csv
```

This CSV is **not** committed to the repository (it is large and is not redistributed from here). Place a copy of it in this folder before running the pipeline.

## About the dataset

The UNSW-NB15 dataset is a hybrid of modern normal activities and synthetic contemporary attack behaviours of network traffic, developed by the Cyber Range Lab of UNSW Canberra. It contains nine attack categories — *Fuzzers, Analysis, Backdoor, DoS, Exploits, Generic, Reconnaissance, Shellcode,* and *Worms* — alongside normal traffic.

The official dataset is available from the UNSW Canberra Cyber Centre:

> Moustafa, N., & Slay, J. (2015). *UNSW-NB15: a comprehensive data set for network intrusion detection systems.* 2015 Military Communications and Information Systems Conference (MilCIS).
>
> <https://research.unsw.edu.au/projects/unsw-nb15-dataset>

The "uncleaned" CSV used in this project is the variant prepared for the PFDA assignment, which contains deliberate formatting issues (stray symbols, mixed-case category labels, empty cells encoded as `""`, `" "`, `"?"`, `"NaN"`, etc.) that the pipeline in [`R/01_data_setup.R`](../R/01_data_setup.R) is designed to handle.

## Required columns

At a minimum the pipeline requires these three columns to be present:

| Column       | Type        | Description                                                |
|--------------|-------------|------------------------------------------------------------|
| `smean`      | numeric     | Mean of the flow packet size transmitted by the source     |
| `dmean`      | numeric     | Mean of the flow packet size transmitted by the destination |
| `attack_cat` | categorical | Attack category label (or `"normal"` for benign traffic)    |

If any of these are missing, `01_data_setup.R` will stop with an error.
