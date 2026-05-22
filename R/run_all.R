# ======================================================================
# run_all.R
# Orchestrator - runs the full pipeline end-to-end.
#
# Usage (from the repo root):
#   Rscript R/run_all.R
#
# Or interactively in RStudio (set the project root as the working
# directory first):
#   source("R/run_all.R")
# ======================================================================

# Resolve script directory robustly whether the file is sourced or run
# via Rscript.
script_args <- commandArgs(trailingOnly = FALSE)
file_arg    <- script_args[grepl("--file=", script_args)]

if (length(file_arg) > 0) {
  script_dir <- dirname(sub("--file=", "", file_arg))
} else {
  script_dir <- "R"   # assume working directory is the repo root
}

cat("Running pipeline from:", normalizePath(script_dir), "\n\n")

source(file.path(script_dir, "01_data_setup.R"))
source(file.path(script_dir, "02_data_cleaning.R"))
source(file.path(script_dir, "03_data_analysis.R"))

cat("\nPipeline finished.\n")
