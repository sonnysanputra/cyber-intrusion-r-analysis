# ======================================================================
# 02_data_cleaning.R
# Stage 2 of 3 - Train/test split, missing-value imputation,
# and grouped IQR outlier capping.
#
# Expects df_base_clean in the global environment (created by
# 01_data_setup.R).
#
# Produces in the global environment:
#   train_final  -  cleaned, imputed, capped training set (70%)
#   test_final   -  cleaned, imputed, capped test set     (30%)
# ======================================================================

library(missForest)
library(dplyr)
library(tidyr)

set.seed(42)   # reproducibility


# 1. Train/test split (70/30) ------------------------------------------
train_index <- sample(nrow(df_base_clean), 0.7 * nrow(df_base_clean))
train_raw   <- df_base_clean[train_index, ]
test_raw    <- df_base_clean[-train_index, ]

cat("\nData Split Complete:\n")
cat(paste("Training set size:", nrow(train_raw), "\n"))
cat(paste("Test set size    :", nrow(test_raw),  "\n"))


# 2. Missing-value imputation ------------------------------------------
# Train: missForest learns a random-forest model from observed values.
impute_cols       <- c("smean", "dmean", "attack_cat")
train_impute_data <- train_raw %>% select(all_of(impute_cols))

impute_results    <- missForest(train_impute_data, maxiter = 10, ntree = 100)

train_clean       <- train_raw
train_clean[, impute_cols] <- impute_results$ximp


# 3. Apply train-derived statistics to the test set --------------------
# Using train median / mode prevents data leakage from the test set.
train_median_smean    <- median(train_clean$smean, na.rm = TRUE)
train_median_dmean    <- median(train_clean$dmean, na.rm = TRUE)
train_mode_attack_cat <- as.character(
  names(sort(table(train_clean$attack_cat), decreasing = TRUE))[1]
)

test_clean <- test_raw %>%
  mutate(
    smean      = replace_na(smean, train_median_smean),
    dmean      = replace_na(dmean, train_median_dmean),
    # Cast factor -> character so replace_na's type matches, then re-
    # factor against train levels so downstream joins remain safe.
    attack_cat = as.character(attack_cat),
    attack_cat = replace_na(attack_cat, train_mode_attack_cat),
    attack_cat = factor(attack_cat, levels = levels(train_clean$attack_cat))
  )


# 4. Grouped IQR outlier capping ---------------------------------------
# Boundaries are learnt on the training set only and then applied to
# both sets (again, to prevent leakage).
train_boundaries <- train_clean %>%
  group_by(attack_cat) %>%
  summarise(
    smean_lower = quantile(smean, 0.25) - 1.5 * IQR(smean),
    smean_upper = quantile(smean, 0.75) + 1.5 * IQR(smean),
    dmean_lower = quantile(dmean, 0.25) - 1.5 * IQR(dmean),
    dmean_upper = quantile(dmean, 0.75) + 1.5 * IQR(dmean),
    .groups = "drop"
  )

train_final <- train_clean %>%
  left_join(train_boundaries, by = "attack_cat") %>%
  mutate(
    smean = pmin(pmax(smean, smean_lower), smean_upper),
    dmean = pmin(pmax(dmean, dmean_lower), dmean_upper)
  ) %>%
  select(-ends_with("lower"), -ends_with("upper"))

test_final <- test_clean %>%
  left_join(train_boundaries, by = "attack_cat") %>%
  mutate(
    smean = pmin(pmax(smean, smean_lower), smean_upper),
    dmean = pmin(pmax(dmean, dmean_lower), dmean_upper)
  ) %>%
  select(-ends_with("lower"), -ends_with("upper"))

cat("\nCleaned and capped data is stored in 'train_final' and 'test_final'.\n")
