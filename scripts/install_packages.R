# ======================================================================
# install_packages.R
# One-shot installer for every package the analysis pipeline depends on.
#
# Usage:
#   Rscript scripts/install_packages.R
# ======================================================================

required_pkgs <- c(
  "tidyverse",   # dplyr, ggplot2, tidyr, stringr, ...
  "missForest",  # random-forest missing-value imputation
  "forcats",     # factor ordering for plots
  "corrplot"     # correlation heatmap
)

installed <- rownames(installed.packages())
to_install <- setdiff(required_pkgs, installed)

if (length(to_install) == 0) {
  cat("All required packages are already installed.\n")
} else {
  cat("Installing missing packages:\n")
  cat(paste(" -", to_install, collapse = "\n"), "\n")
  install.packages(to_install, repos = "https://cloud.r-project.org")
}

cat("\nDone.\n")
