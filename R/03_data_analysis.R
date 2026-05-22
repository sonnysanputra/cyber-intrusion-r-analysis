# ======================================================================
# 03_data_analysis.R
# Stage 3 of 3 - Exploratory and inferential analysis covering four
# objectives plus one extra feature.
#
# Expects train_final and test_final in the global environment
# (created by 02_data_cleaning.R).
# ======================================================================

library(ggplot2)
library(dplyr)
library(forcats)
library(corrplot)


# For descriptive EDA only, train and test are recombined.
# Modelling work (the Extra Feature) still uses train_final only.
df_imputed            <- rbind(train_final, test_final)
df_imputed$attack_cat <- as.factor(df_imputed$attack_cat)


# ----------------------------------------------------------------------
# Objective 1:
#   Investigate the distribution pattern of the packet-size means
#   (smean for source, dmean for destination) across the cleaned data.
# ----------------------------------------------------------------------
# Analysis 1-1: Which distributional shape do smean and dmean follow?
# Analysis 1-2: Does a log transformation reveal a clearer structure?
# Analysis 1-3: How do central tendency and spread compare between
#               source and destination flows?
# ----------------------------------------------------------------------

cat("\n--- Objective 1: descriptive summary ---\n")
print(summary(df_imputed[, c("smean", "dmean")]))

# Histogram + density: smean
ggplot(df_imputed, aes(x = smean)) +
  geom_histogram(aes(y = after_stat(density)), bins = 40, alpha = 0.6) +
  geom_density(linewidth = 1, color = "darkred") +
  labs(title = "Distribution of smean", x = "smean", y = "Density") +
  theme_minimal()

# Histogram + density: dmean
ggplot(df_imputed, aes(x = dmean)) +
  geom_histogram(aes(y = after_stat(density)), bins = 40, alpha = 0.6) +
  geom_density(linewidth = 1, color = "darkblue") +
  labs(title = "Distribution of dmean", x = "dmean", y = "Density") +
  theme_minimal()

# Log-scale view (positive values only)
df_imputed %>% filter(smean > 0) %>%
  ggplot(aes(x = smean)) +
  geom_histogram(bins = 40, alpha = 0.6) +
  scale_x_log10() +
  labs(title = "Distribution of smean (log scale)", x = "log10(smean)") +
  theme_minimal()

df_imputed %>% filter(dmean > 0) %>%
  ggplot(aes(x = dmean)) +
  geom_histogram(bins = 40, alpha = 0.6) +
  scale_x_log10() +
  labs(title = "Distribution of dmean (log scale)", x = "log10(dmean)") +
  theme_minimal()


# ----------------------------------------------------------------------
# Objective 2:
#   Determine whether smean and dmean are correlated, indicating a
#   relationship between source and destination packet sizes.
# ----------------------------------------------------------------------
# Analysis 2-1: Visual relationship via scatter plot.
# Analysis 2-2: Pearson (linear) and Spearman (monotone) correlations.
# Analysis 2-3: Correlation heatmap for a clear visual summary.
# ----------------------------------------------------------------------

set.seed(123)
df_sample <- df_imputed %>% sample_n(min(5000, nrow(df_imputed)))

ggplot(df_sample, aes(x = smean, y = dmean)) +
  geom_point(alpha = 0.3) +
  labs(title = "Scatter Plot of smean vs dmean (sample)") +
  theme_minimal()

cat("\n--- Objective 2: Pearson correlation ---\n")
print(cor(df_imputed$smean, df_imputed$dmean, method = "pearson"))
print(cor.test(df_imputed$smean, df_imputed$dmean, method = "pearson"))

cat("\n--- Objective 2: Spearman correlation ---\n")
print(cor(df_imputed$smean, df_imputed$dmean, method = "spearman"))
print(cor.test(df_imputed$smean, df_imputed$dmean, method = "spearman"))

corr_data <- df_imputed %>% select(smean, dmean)
M <- cor(corr_data, use = "complete.obs")

corrplot(
  M,
  method = "number",
  type   = "full",
  tl.col = "black",
  tl.srt = 45,
  title  = "Correlation Matrix: smean vs dmean",
  mar    = c(0, 0, 2, 0)
)


# ----------------------------------------------------------------------
# Objective 3:
#   Examine whether smean and dmean differ across the nine attack
#   categories present in UNSW-NB15.
# ----------------------------------------------------------------------
# Analysis 3-1: Visual comparison via boxplots and violin plots.
# Analysis 3-2: Descriptive statistics by attack category.
# Analysis 3-3: ANOVA (parametric) and Kruskal-Wallis (non-parametric)
#               group-difference tests.
# ----------------------------------------------------------------------

df_imputed <- df_imputed %>% mutate(attack_cat = fct_infreq(attack_cat))

ggplot(df_imputed, aes(x = attack_cat, y = smean, fill = attack_cat)) +
  geom_boxplot() +
  labs(title = "Boxplot of smean by Attack Category") +
  theme_minimal() +
  theme(axis.text.x = element_text(angle = 45, hjust = 1))

ggplot(df_imputed, aes(x = attack_cat, y = dmean, fill = attack_cat)) +
  geom_boxplot() +
  labs(title = "Boxplot of dmean by Attack Category") +
  theme_minimal() +
  theme(axis.text.x = element_text(angle = 45, hjust = 1))

ggplot(df_imputed, aes(x = attack_cat, y = smean, fill = attack_cat)) +
  geom_violin(trim = FALSE) +
  labs(title = "Violin Plot of smean by Attack Category") +
  theme_minimal() +
  theme(axis.text.x = element_text(angle = 45, hjust = 1))

ggplot(df_imputed, aes(x = attack_cat, y = dmean, fill = attack_cat)) +
  geom_violin(trim = FALSE) +
  labs(title = "Violin Plot of dmean by Attack Category") +
  theme_minimal() +
  theme(axis.text.x = element_text(angle = 45, hjust = 1))

cat("\n--- Objective 3: descriptive statistics by attack category ---\n")
print(
  df_imputed %>%
    group_by(attack_cat) %>%
    summarise(
      mean_smean = mean(smean),
      sd_smean   = sd(smean),
      mean_dmean = mean(dmean),
      sd_dmean   = sd(dmean)
    )
)

cat("\n--- Objective 3: ANOVA on smean ---\n")
anova_smean <- aov(smean ~ attack_cat, data = df_imputed)
print(summary(anova_smean))

cat("\n--- Objective 3: ANOVA on dmean ---\n")
anova_dmean <- aov(dmean ~ attack_cat, data = df_imputed)
print(summary(anova_dmean))

cat("\n--- Objective 3: Kruskal-Wallis (non-parametric) ---\n")
print(kruskal.test(smean ~ attack_cat, data = df_imputed))
print(kruskal.test(dmean ~ attack_cat, data = df_imputed))


# ----------------------------------------------------------------------
# Objective 4:
#   Compare attack traffic vs normal traffic and determine whether
#   smean and dmean differ between the two groups.
# ----------------------------------------------------------------------
# Analysis 4-1: Visual comparison (boxplots, attack vs normal).
# Analysis 4-2: Two-sample Welch t-test.
# Analysis 4-3: Wilcoxon rank-sum (Mann-Whitney) non-parametric check.
# ----------------------------------------------------------------------

df_imputed <- df_imputed %>%
  mutate(is_attack = if_else(attack_cat == "normal", "normal", "attack"))

ggplot(df_imputed, aes(x = is_attack, y = smean, fill = is_attack)) +
  geom_boxplot() +
  labs(title = "smean: Normal vs Attack") +
  theme_minimal()

ggplot(df_imputed, aes(x = is_attack, y = dmean, fill = is_attack)) +
  geom_boxplot() +
  labs(title = "dmean: Normal vs Attack") +
  theme_minimal()

cat("\n--- Objective 4: Welch t-test on smean ---\n")
print(t.test(smean ~ is_attack, data = df_imputed))

cat("\n--- Objective 4: Welch t-test on dmean ---\n")
print(t.test(dmean ~ is_attack, data = df_imputed))

cat("\n--- Objective 4: Wilcoxon rank-sum on smean ---\n")
print(wilcox.test(smean ~ is_attack, data = df_imputed))

cat("\n--- Objective 4: Wilcoxon rank-sum on dmean ---\n")
print(wilcox.test(dmean ~ is_attack, data = df_imputed))


# ----------------------------------------------------------------------
# Extra Feature 1:
#   Logistic regression of is_attack ~ smean + dmean fitted on the
#   training set, with predicted probabilities on the test set, a
#   manually-computed ROC curve, and trapezoidal AUC.
#
#   This goes beyond hypothesis testing: it quantifies how usefully
#   smean and dmean actually classify a new connection as attack or
#   normal - the real decision-oriented question for an intrusion-
#   detection setting.
# ----------------------------------------------------------------------

train_final_ef <- train_final %>%
  mutate(is_attack_bin = if_else(attack_cat == "normal", 0L, 1L))

test_final_ef <- test_final %>%
  mutate(is_attack_bin = if_else(attack_cat == "normal", 0L, 1L))

logit_fit <- glm(is_attack_bin ~ smean + dmean,
                 data   = train_final_ef,
                 family = binomial(link = "logit"))

cat("\n--- Extra feature 1: logistic regression coefficients ---\n")
print(summary(logit_fit))

test_final_ef$pred_prob <- predict(logit_fit,
                                   newdata = test_final_ef,
                                   type    = "response")

# Manual ROC curve + trapezoidal AUC (no extra dependency).
roc_thresholds <- seq(0, 1, by = 0.01)
roc_points <- sapply(roc_thresholds, function(thr) {
  pred  <- ifelse(test_final_ef$pred_prob >= thr, 1L, 0L)
  truth <- test_final_ef$is_attack_bin
  tp    <- sum(pred == 1 & truth == 1)
  fp    <- sum(pred == 1 & truth == 0)
  fn    <- sum(pred == 0 & truth == 1)
  tn    <- sum(pred == 0 & truth == 0)
  tpr   <- if ((tp + fn) > 0) tp / (tp + fn) else 0
  fpr   <- if ((fp + tn) > 0) fp / (fp + tn) else 0
  c(fpr = fpr, tpr = tpr)
})
roc_df <- as.data.frame(t(roc_points))
roc_df <- roc_df[order(roc_df$fpr), ]
auc_value <- sum(diff(roc_df$fpr) *
                 (head(roc_df$tpr, -1) + tail(roc_df$tpr, -1)) / 2)

cat(sprintf("\n--- Extra feature 1: AUC = %.4f ---\n", auc_value))

ggplot(roc_df, aes(x = fpr, y = tpr)) +
  geom_line(linewidth = 1) +
  geom_abline(slope = 1, intercept = 0, linetype = "dashed") +
  labs(
    title = sprintf("ROC curve: is_attack ~ smean + dmean  (AUC = %.3f)",
                    auc_value),
    x = "False Positive Rate",
    y = "True Positive Rate"
  ) +
  theme_minimal()
