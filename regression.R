# =============================================================================
# regression.R - Linear and logistic regression with the Pima diabetes data
# =============================================================================
# Run with:  Rscript regression.R

library(MASS)
dir.create("output", showWarnings = FALSE)


# =============================================================================
# STEP 1 - Load the data
# =============================================================================
# What I did: Loaded the cleaned Pima Indians diabetes data from the MASS
#   package, which comes already split into a training set (200 women) and a
#   test set (332 women) with the missing values removed.
# Why: It is the same population as my SQL and Python diabetes projects, so I
#   can build on what I already know about the data.

train <- Pima.tr
test <- Pima.te
train$diabetes <- as.integer(train$type == "Yes")
test$diabetes <- as.integer(test$type == "Yes")

# How I checked the results: 200 and 332 rows, with 68 and 109 women with
#   diabetes, matching ?Pima.tr.
stopifnot(nrow(train) == 200, nrow(test) == 332)


# =============================================================================
# PART A - LINEAR REGRESSION: what predicts blood glucose?
# =============================================================================

# STEP 2 - Fit the model
# What I did: Modelled plasma glucose using BMI, age and blood pressure.
# Why: Linear regression is for a continuous outcome, and glucose is the
#   measurement used to diagnose diabetes.

linear <- lm(glu ~ bmi + age + bp, data = train)
print(summary(linear))
print(round(confint(linear), 2))
linear_table <- data.frame(term = names(coef(linear)), estimate = round(coef(linear), 2),
                           round(confint(linear), 2), p_value = signif(summary(linear)$coefficients[, 4], 3),
                           row.names = NULL)
names(linear_table)[3:4] <- c("ci_lower", "ci_upper")
write.csv(linear_table, "output/linear_regression.csv", row.names = FALSE)


# STEP 3 - Check the assumptions
# What I did: Drew the four standard diagnostic plots.
# Why: Linear regression assumes a straight-line relationship, residuals with
#   a constant spread, roughly normal residuals, and no single point with too
#   much influence. The plots check each of these.

png("output/linear_diagnostics.png", width = 1800, height = 1600, res = 200)
par(mfrow = c(2, 2))
plot(linear, col = "#2E5FAA", pch = 19, cex = 0.6)
dev.off()

# Issues I came across: the model explains only a small share of the variation
#   in glucose (see R-squared), which is expected: glucose depends on much more
#   than BMI, age and blood pressure. A low R-squared does not make the
#   coefficients wrong, but the model is not good for predicting glucose.
cat(sprintf("R-squared: %.3f\n", summary(linear)$r.squared))


# =============================================================================
# PART B - LOGISTIC REGRESSION: what predicts having diabetes?
# =============================================================================

# STEP 4 - Fit the model
# What I did: Modelled diabetes (yes or no) using glucose, BMI, age and the
#   family history score (ped).
# Why: Logistic regression is for a yes/no outcome. Its coefficients turn into
#   odds ratios, which are easy to explain.

logistic <- glm(diabetes ~ glu + bmi + age + ped, data = train, family = binomial)
print(summary(logistic))


# STEP 5 - Odds ratios with 95% confidence intervals
# What I did: Exponentiated the coefficients. For glucose, I used a 10 mg/dL
#   step, because one unit is too small to mean much.
# Why: An odds ratio above 1 means higher odds of diabetes.

odds <- exp(cbind(odds_ratio = coef(logistic), confint.default(logistic)))
odds["glu", ] <- exp(10 * log(odds["glu", ]))
rownames(odds)[rownames(odds) == "glu"] <- "glu (per 10 mg/dL)"
odds_table <- data.frame(term = rownames(odds), round(odds, 2), row.names = NULL)
names(odds_table) <- c("term", "odds_ratio", "ci_lower", "ci_upper")
odds_table <- odds_table[odds_table$term != "(Intercept)", ]
print(odds_table)
write.csv(odds_table, "output/odds_ratios.csv", row.names = FALSE)

# Issues I came across: I used Wald confidence intervals (confint.default),
#   which are simple to scale for the 10 mg/dL step; profile intervals from
#   confint() give very similar values here.


# STEP 6 - Check the model
# What I did: (a) Checked for collinearity with variance inflation factors,
#   worked out by hand; (b) checked whether each continuous predictor has a
#   roughly straight-line relationship with the log odds, by adding a squared
#   term and testing it.
# Why: Strongly correlated predictors make coefficients unstable, and logistic
#   regression assumes a straight-line effect on the log-odds scale.

predictors <- c("glu", "bmi", "age", "ped")
vif <- sapply(predictors, function(p) {
  others <- setdiff(predictors, p)
  r2 <- summary(lm(reformulate(others, p), data = train))$r.squared
  1 / (1 - r2)
})
print(round(vif, 2))

nonlinearity <- sapply(predictors, function(p) {
  bigger <- update(logistic, as.formula(paste(". ~ . + I(", p, "^2)")))
  anova(logistic, bigger, test = "LRT")[2, "Pr(>Chi)"]
})
print(signif(nonlinearity, 3))
checks <- data.frame(predictor = predictors, vif = round(vif, 2), p_squared_term = signif(nonlinearity, 3))
write.csv(checks, "output/model_checks.csv", row.names = FALSE)


# STEP 7 - Test the model on women it has not seen
# What I did: Predicted the probability of diabetes for the 332 test women,
#   classed anyone above 50% as "diabetes", and worked out accuracy,
#   sensitivity and specificity. I also worked out the C-statistic (the
#   chance the model gives a higher risk to a woman with diabetes than to one
#   without).
# Why: A model has to work on new people, not just the ones it was built on.

test$probability <- predict(logistic, newdata = test, type = "response")
test$predicted <- as.integer(test$probability > 0.5)
confusion <- table(Actual = test$diabetes, Predicted = test$predicted)
print(confusion)
sensitivity <- confusion["1", "1"] / sum(confusion["1", ])
specificity <- confusion["0", "0"] / sum(confusion["0", ])
accuracy <- mean(test$predicted == test$diabetes)

# C-statistic: compare every woman with diabetes against every woman without
cases <- test$probability[test$diabetes == 1]
controls <- test$probability[test$diabetes == 0]
c_statistic <- mean(outer(cases, controls, ">") + 0.5 * outer(cases, controls, "=="))

performance <- data.frame(measure = c("Accuracy", "Sensitivity", "Specificity", "C-statistic"),
                          value = round(c(accuracy, sensitivity, specificity, c_statistic), 3))
print(performance)
write.csv(performance, "output/test_performance.csv", row.names = FALSE)

# How I checked the results: the confusion matrix adds up to 332, and the
#   C-statistic is between 0.5 (no better than chance) and 1 (perfect).
stopifnot(sum(confusion) == 332, c_statistic > 0.5, c_statistic < 1)


# STEP 8 - Plot predicted probability against glucose
png("output/predicted_probability.png", width = 1600, height = 1100, res = 200)
plot(test$glu, test$probability, pch = 19, cex = 0.7,
     col = ifelse(test$diabetes == 1, "#E08A2E", "#2E5FAA"),
     xlab = "Plasma glucose (mg/dL)", ylab = "Predicted probability of diabetes",
     main = "Test set: predicted risk rises with glucose")
legend("topleft", legend = c("Has diabetes", "No diabetes"), col = c("#E08A2E", "#2E5FAA"), pch = 19, bty = "n")
dev.off()
