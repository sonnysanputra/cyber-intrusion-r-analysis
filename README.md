# Cyber Intrusion Detection and Classification — R Analysis

An end-to-end exploratory and inferential analysis of the **UNSW-NB15** network-traffic dataset, written in R. The project investigates whether two flow-level features — the mean source packet size (`smean`) and the mean destination packet size (`dmean`) — meaningfully differentiate attack traffic from normal traffic, and how their distributions vary across the nine attack categories in the dataset.

The pipeline goes from a deliberately messy CSV all the way through cleaning, leakage-free train/test imputation and outlier capping, visual exploration, statistical hypothesis testing, and a logistic-regression baseline with an ROC/AUC evaluation.

---

## Table of contents

- [Project highlights](#project-highlights)
- [Repository structure](#repository-structure)
- [Quick start](#quick-start)
- [Methodology](#methodology)
  - [Stage 1 — Data setup](#stage-1--data-setup)
  - [Stage 2 — Imputation and outlier capping](#stage-2--imputation-and-outlier-capping)
  - [Stage 3 — Analysis](#stage-3--analysis)
- [Objectives and analyses](#objectives-and-analyses)
- [Extra feature — logistic regression baseline](#extra-feature--logistic-regression-baseline)
- [Reproducibility](#reproducibility)
- [Limitations and future work](#limitations-and-future-work)
- [Tech stack](#tech-stack)
- [Dataset](#dataset)
- [License](#license)

---

## Project highlights

- **Leakage-free preprocessing.** Missing values are imputed with `missForest` on the training set; the test set is filled using the *train* median/mode. IQR outlier-capping boundaries are likewise learnt on train only and applied to both sets.
- **Both parametric and non-parametric inference.** ANOVA is paired with Kruskal-Wallis for the nine-group comparisons; Welch's t-test is paired with the Wilcoxon rank-sum for the binary attack-vs-normal comparison. This guards against violations of normality, which the histograms clearly show.
- **A predictive baseline on top of the inference.** A logistic regression of `is_attack ~ smean + dmean` fitted on the training set, with a manually-computed ROC curve and trapezoidal AUC on the test set — moving from "*is there a difference?*" to "*how usefully can these features actually classify?*".
- **Modular, runnable structure.** Three stage scripts in `R/`, plus a thin `run_all.R` orchestrator and an `install_packages.R` setup helper.
- **No third-party preprocessing tools.** All cleaning is performed in R, in line with the original assignment brief — no Excel, no OpenRefine, no manual spreadsheet steps.

---

## Repository structure

```
cyber-intrusion-r-analysis/
├── R/
│   ├── 01_data_setup.R       Data import, validation, basic cleaning, dedup
│   ├── 02_data_cleaning.R    Train/test split, missForest imputation, IQR capping
│   ├── 03_data_analysis.R    Objectives 1-4 + Extra Feature (logistic + ROC/AUC)
│   └── run_all.R             Orchestrator that sources the three stage scripts
├── scripts/
│   └── install_packages.R    One-shot installer for required R packages
├── data/
│   ├── README.md             Where to obtain the CSV and which columns are required
│   └── .gitkeep              Keeps the folder under version control
├── .gitignore                Ignores raw data, generated plots, IDE/OS cruft
├── LICENSE                   MIT
└── README.md                 You are here
```

The raw CSV is **not** committed (see [`data/README.md`](data/README.md) for sourcing instructions).

---

## Quick start

### 1. Clone

```bash
git clone https://github.com/<your-username>/cyber-intrusion-r-analysis.git
cd cyber-intrusion-r-analysis
```

### 2. Add the dataset

Place the UNSW-NB15 CSV at:

```
data/UNSW-NB15_uncleaned.csv
```

See [`data/README.md`](data/README.md) for sourcing and column requirements.

### 3. Install R package dependencies

```bash
Rscript scripts/install_packages.R
```

### 4. Run the pipeline

From the repository root:

```bash
Rscript R/run_all.R
```

Or interactively in RStudio — open the project, set the working directory to the repository root, and run:

```r
source("R/run_all.R")
```

Each stage script can also be sourced individually in order:

```r
source("R/01_data_setup.R")
source("R/02_data_cleaning.R")
source("R/03_data_analysis.R")
```

---

## Methodology

### Stage 1 — Data setup

[`R/01_data_setup.R`](R/01_data_setup.R)

1. Loads the CSV with `stringsAsFactors = FALSE` to keep full control over types.
2. Validates that `smean`, `dmean`, and `attack_cat` are present (otherwise the script halts loudly).
3. Replaces several missing-value tokens — `""`, `" "`, `"?"`, `"NaN"`, `"na"` — with proper `NA`.
4. Strips non-numeric characters from `smean` / `dmean` and casts them to numeric. Empty results from the regex are turned back into `NA`.
5. Normalises `attack_cat` (`trimws`, `tolower`, merge `"norm"` and `"normal"`), then converts to a factor.
6. Removes duplicate rows (`distinct()`) so the dataset contains no exact repeats.

### Stage 2 — Imputation and outlier capping

[`R/02_data_cleaning.R`](R/02_data_cleaning.R)

1. Reproducible 70/30 train/test split (`set.seed(42)`).
2. **Train imputation** with `missForest` — a random-forest based, mixed-type imputer that handles both numeric and categorical missingness in one pass.
3. **Test imputation** uses the train-derived median (for `smean`, `dmean`) and mode (for `attack_cat`). This avoids leaking test-set statistics into the imputation, which is the same principle as fitting any other preprocessing transform on train only.
4. **Grouped IQR outlier capping.** Lower / upper bounds are computed *per attack category* on the training set using `Q1 − 1.5·IQR` / `Q3 + 1.5·IQR`. Both train and test are then clamped to these per-group bounds. Capping rather than dropping preserves sample size while limiting the influence of extreme values on means and variances.

### Stage 3 — Analysis

[`R/03_data_analysis.R`](R/03_data_analysis.R)

For descriptive plots and group-difference tests, the train and test sets are recombined (modelling work in the Extra Feature still uses train only). Each objective starts with visualisation and ends with a formal test.

---

## Objectives and analyses

### Objective 1 — Distribution of `smean` and `dmean`

| Analysis | Technique |
|---|---|
| 1-1 | Five-number summary and histograms with overlaid kernel density |
| 1-2 | Log-scale histograms (positive values only) |
| 1-3 | Comparison of central tendency and spread between the two features |

### Objective 2 — Correlation between `smean` and `dmean`

| Analysis | Technique |
|---|---|
| 2-1 | Scatter plot on a random sample of up to 5,000 rows |
| 2-2 | Pearson (linear) and Spearman (rank/monotone) correlation tests |
| 2-3 | Correlation heatmap via `corrplot` |

### Objective 3 — Variation across the nine attack categories

| Analysis | Technique |
|---|---|
| 3-1 | Boxplots and violin plots of `smean` / `dmean` per `attack_cat` |
| 3-2 | Group-wise descriptive statistics (mean, SD) |
| 3-3 | One-way ANOVA paired with Kruskal-Wallis as a non-parametric backup |

### Objective 4 — Attack vs normal traffic

| Analysis | Technique |
|---|---|
| 4-1 | Two-group boxplots (`is_attack` = "attack" / "normal") |
| 4-2 | Welch's two-sample t-test |
| 4-3 | Wilcoxon rank-sum (Mann-Whitney) non-parametric test |

---

## Extra feature — logistic regression baseline

The Objective-4 tests answer *whether* attack and normal traffic differ on `smean`/`dmean`. The Extra Feature answers the more practical question: *how usefully can these two features actually classify a new connection as attack or normal?*

- A binary target `is_attack_bin` is derived (`1` if `attack_cat != "normal"`).
- A logistic regression is fitted **on the training set only**: `glm(is_attack_bin ~ smean + dmean, family = binomial)`.
- Predicted probabilities are computed on the test set.
- A ROC curve is produced manually across thresholds in `seq(0, 1, by = 0.01)`, and the AUC is computed by trapezoidal integration — no extra package dependency.

This converts the inferential analysis into a small, honest predictive baseline that you can compare a more sophisticated model against later.

---

## Reproducibility

- A fixed seed (`set.seed(42)`) is set before the train/test split and `missForest` imputation.
- A second fixed seed (`set.seed(123)`) is set before the scatter-plot sample so the same 5,000 rows are visualised every run.
- The pipeline only depends on CRAN packages, listed explicitly in [`scripts/install_packages.R`](scripts/install_packages.R).
- Each stage prints a short progress summary (split sizes, missing-value counts, test statistics, AUC) so a re-run can be compared against a previous run by eye.

---

## Limitations and future work

- The current model uses only two features (`smean`, `dmean`). UNSW-NB15 contains roughly forty-odd flow / content / time / connection features that could be incorporated to materially improve the AUC.
- Outlier capping reduces the influence of extreme values on summary statistics, but it also compresses the tails before the correlation tests in Objective 2. Reporting Pearson/Spearman on the *pre-capped* data alongside the post-capped numbers would give a more complete picture.
- `missForest` is used to impute the `attack_cat` label itself when missing. For rows with a missing target label this is convenient but mildly circular for any analysis that compares groups defined by that same label. An alternative is to drop rows with missing `attack_cat` rather than impute them.
- The logistic baseline is intentionally minimal. Reasonable next steps: regularised models (`glmnet`), tree-based classifiers (`ranger`, `xgboost`), and proper class-imbalance handling (downsampling, class weights, or focal-loss variants).

---

## Tech stack

- **R** — base language, plus:
- **tidyverse** (`dplyr`, `ggplot2`, `tidyr`, `stringr`, ...) — data manipulation and visualisation
- **missForest** — random-forest missing-value imputation
- **forcats** — factor ordering for plots
- **corrplot** — correlation heatmaps

---

## Dataset

UNSW-NB15 is a publicly available cybersecurity dataset published by UNSW Canberra. The dataset itself is not redistributed from this repository; see [`data/README.md`](data/README.md) for the canonical source and citation.

> Moustafa, N., & Slay, J. (2015). *UNSW-NB15: a comprehensive data set for network intrusion detection systems.* 2015 Military Communications and Information Systems Conference (MilCIS).

---

## License

Released under the [MIT License](LICENSE).
