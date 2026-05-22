# ======================================================================
# 01_data_setup.R
# Stage 1 of 3 - Data import and basic format correction.
#
# Reads the UNSW-NB15 CSV, validates the required columns, normalises
# missing-value tokens, strips non-numeric noise from smean / dmean,
# standardises the attack_cat label, and removes duplicate rows.
#
# Produces in the global environment:
#   df_base_clean  -  a tibble ready for train/test split.
# ======================================================================

library(tidyverse)


# 1. Load the dataset ---------------------------------------------------
# A relative path keeps the script portable. Place the CSV next to the
# project (see data/README.md) or use file.choose() interactively.
fileUrl <- file.path("data", "UNSW-NB15_uncleaned.csv")
# fileUrl <- file.choose()        # interactive alternative

df <- read.csv(fileUrl, stringsAsFactors = FALSE)


# 2. Validate required columns -----------------------------------------
required_cols <- c("smean", "dmean", "attack_cat")

if (!all(required_cols %in% names(df))) {
  stop("Required columns (smean, dmean, attack_cat) are missing from the dataset.")
}


# 3. Cleaning pipeline --------------------------------------------------
df_base_clean <- df %>%

  # 3.1 Convert various missing-value tokens ("", " ", "?", "NaN", "na")
  # into proper NA so they can be handled consistently downstream.
  mutate(across(all_of(required_cols),
                ~ na_if(na_if(na_if(na_if(na_if(., ""), " "), "?"), "NaN"), "na"))) %>%

  # 3.2 Strip non-numeric characters from smean / dmean (units, stray
  # symbols). Keeps digits and decimal points only.
  mutate(
    smean = str_replace_all(smean, "[^0-9\\.]", ""),
    dmean = str_replace_all(dmean, "[^0-9\\.]", "")
  ) %>%

  # 3.3 Empty strings produced by the regex above become NA.
  mutate(
    smean = na_if(smean, ""),
    dmean = na_if(dmean, "")
  ) %>%

  # 3.4 Cast to numeric (malformed values silently become NA).
  mutate(
    smean = as.numeric(smean),
    dmean = as.numeric(dmean)
  ) %>%

  # 3.5 Standardise attack_cat: trim whitespace, lower-case, "" -> NA,
  # merge "norm" / "normal" into a single label, then store as factor.
  mutate(
    attack_cat = trimws(tolower(attack_cat)),
    attack_cat = na_if(attack_cat, ""),
    attack_cat = case_when(
      attack_cat %in% c("norm", "normal") ~ "normal",
      TRUE ~ attack_cat
    ),
    attack_cat = as.factor(attack_cat)
  ) %>%

  # 3.6 Remove duplicate rows.
  distinct()


# 4. Quick sanity report ------------------------------------------------
cat("\n--- Missing values after basic cleaning ---\n")
print(colSums(is.na(df_base_clean[, required_cols])))

cat("\n--- Summary of cleaned columns ---\n")
print(summary(df_base_clean[, required_cols]))
