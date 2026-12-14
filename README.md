# R regression: what predicts glucose and diabetes?

**Learning path: R 2 of 2** · previous: [hypothesis tests](https://github.com/CR-coder79/r-hypothesis-tests-birth-weight)

My first regression project in R, using the Pima Indians diabetes data that I explored in [SQL](https://github.com/CR-coder79/sql-basics-diabetes-queries) and [cleaned in Python](https://github.com/CR-coder79/python-data-cleaning-diabetes). It covers a linear regression for a continuous outcome and a logistic regression for a yes/no outcome, with checks of each model's assumptions.

## The questions

1. Which factors are linked to higher blood glucose? (linear regression)
2. Which factors predict whether a woman has diabetes, and how well does the model work on new people? (logistic regression)

## What I found

**Linear regression (glucose):** each extra year of age was linked to 0.8 mg/dL higher glucose, and each extra BMI unit to 0.8 mg/dL higher. But the model explained only 16% of the variation in glucose (R-squared 0.16), so these three factors leave most of it unexplained.

**Logistic regression (diabetes), odds ratios with 95% CIs:**

| Predictor | Odds ratio (95% CI) |
|---|---|
| Glucose, per 10 mg/dL | 1.37 (1.20 to 1.56) |
| BMI, per unit | 1.08 (1.01 to 1.15) |
| Age, per year | 1.06 (1.02 to 1.10) |
| Family history score, per unit | 5.58 (1.54 to 20.2) |

**On 332 women the model had not seen:** accuracy 79.2%, sensitivity 61.5%, specificity 87.9%, C-statistic 0.86.

![Predicted probability against glucose](output/predicted_probability.png)

## Checking the models

- **Linear regression:** the four diagnostic plots ([`linear_diagnostics.png`](output/linear_diagnostics.png)) check for a straight-line relationship, constant spread, normal residuals and influential points.
- **Collinearity:** variance inflation factors were all below 1.2, so the predictors are not strongly related to each other.
- **Straight-line effects in the logistic model:** adding squared terms suggested that the effects of **BMI (p = 0.007) and age (p = 0.025) are curved**, not straight. This means the simple model is a bit too simple. Modelling them with splines would be the next step, which I did later in my [liver disease prediction model](https://github.com/CR-coder79/liver-disease-survival-prediction-model).

## Things I learned

- Use linear regression for continuous outcomes and logistic regression for yes/no outcomes.
- Odds ratios are easier to explain when they are for a sensible step, such as 10 mg/dL of glucose rather than 1.
- A 50% cut-off is not automatically right. Here it found only 61.5% of women with diabetes; a lower cut-off would find more, but with more false alarms.
- Checking assumptions can change what you conclude, as with the curved effects of BMI and age.

## Skills practised

`lm` · `glm(family = binomial)` · `confint` · odds ratios · diagnostic plots · variance inflation factors · likelihood ratio tests · `predict` on a test set · sensitivity, specificity and the C-statistic

## How to run it

```r
source("regression.R")
```

## Data

`Pima.tr` and `Pima.te` from the MASS package (Venables, W.N. and Ripley, B.D. (2002) *Modern Applied Statistics with S*. 4th edn. New York: Springer), from the Pima Indians diabetes data (Smith et al., 1988).
