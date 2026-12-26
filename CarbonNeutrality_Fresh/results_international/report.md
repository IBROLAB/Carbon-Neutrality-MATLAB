# International emissions analysis

The joint model predicts each country from the previous year of growth in all five countries. The separate model uses only its own previous growth. Both use ridge regression with a penalty selected on earlier expanding windows.

## Results

| Country | Joint MAE | Separate MAE | Last-value MAE |
|---|---:|---:|---:|
| CHN | 2434.9 | 2680.2 | 1401.3 |
| USA | 551.1 | 571.9 | 371.0 |
| IND | 97.0 | 99.8 | 594.0 |
| DEU | 24.3 | 25.7 | 59.0 |
| GBR | 68.7 | 67.0 | 95.4 |

Errors are in Mt CO2 per year on the 2011-2020 holdout.

The mean squared pairwise growth correlation is 0.143. The circular shift p value is 0.0009. Excluding 2020 gives 0.087 and p = 0.0123.

Mean absolute log error is 0.1074 for the joint model and 0.1116 for the separate model. The one-sided block sign-flip p value for joint improvement is 0.0312.

## Interpretation and limits

The correlation test compares observed alignment with independent circular shifts of each growth series. It assumes circular stationarity. The forecast comparison uses five two-year blocks and assumes block loss differences are approximately independent and symmetric under the null. Both are exploratory with this short record. Shared economic shocks, energy prices and policy changes can create dependence. Neither test measures the causal effect or benefits of international cooperation. Evaluating cooperation requires policy, cost or intervention data.

## What the results suggest

The joint model reduced mean absolute log error by 3.8% relative to the separate model on this one holdout. The one-sided block sign-flip result is exploratory because it uses only five blocks. This is evidence about prediction under the stated assumptions. It does not estimate the impact of cooperation.

To evaluate a specific cooperation policy, collect dates of participation, policy intensity, energy prices and trade exposure. Compare emissions changes in participating and comparable nonparticipating countries, checking pre-policy trends and spillovers.
