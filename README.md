# Carbon-Neutrality-MATLAB                                                            
# Carbon Neutrality — Model Development

This is the clean rebuild from the CSV provided in `C:/Users/User/Downloads/GCB2021v34_MtCO2_flat.csv`. Its contents were copied into this project's `data` folder, and all result files in this folder were regenerated from that input.

## 01 Define requirements

This project models annual territorial fossil CO₂ emissions for China, the United States, India, Germany, the United Kingdom and the global total. The user supplied `GCB2021v34_MtCO2_flat.csv` contains the same parsed table as the bundled project copy: 62,872 rows, 11 columns, 232 countries or regions and years 1750–2020. The analysis uses 1990–2020, in million tonnes of CO₂ per year (Mt CO₂/year). The 2011–2020 observations are held out for validation. The 2021–2050 results are projections from the 2020 endpoint and contain no observations after 2020. Refresh the dataset before using this for present-day policy decisions.

Requirements are MATLAB and Mapping Toolbox for the video. The original state space model uses base MATLAB. The ARIMA forecast uses Econometrics Toolbox, installed for R2026b Update 3. The dashboard uses MATLAB UI components. The joint model also uses base MATLAB.

## 02 Build the model

### Econometrics Toolbox forecast

`runEconometricsForecast` fits ARIMA(0,1,0) and ARIMA(1,1,0) models to log emissions using `arima`, `estimate` and `forecast` when Econometrics Toolbox is installed. It selects the order by corrected AIC on a common conditional sample. The 2011–2020 holdout is forecast using models selected on 1990–2010 only. Final models use 1990–2020 and forecast 2021–2050. Outputs include medians, approximate 95% intervals, selection scores and validation errors.

```matlab
runEconometricsForecast              % requires Econometrics Toolbox
runEconometricsForecast('preview')   % base MATLAB conditional likelihood preview
```

The preview was generated using the same ARIMA equations and conditional Gaussian likelihood in base MATLAB. It is saved in `results_econometrics_preview`. The toolbox implementation was run successfully and its outputs are in `results_econometrics_toolbox`. The running MATLAB session needed `addpath(fullfile(matlabroot,'toolbox','econ','econ'))` after installation. A new MATLAB session should include the installed toolbox on its path. Forecast intervals condition on fitted parameters and do not account for model or parameter uncertainty.

Open this folder in MATLAB and run the following commands.

```matlab
runCarbonNeutrality             % rebuild results and the MP4
runCarbonNeutrality(false)      % skip video rendering
CarbonDashboard                % explore saved results interactively
jointGrowthModel               % run exploratory multivariate validation
runCarbonSim                   % simulate and verify the Simulink model
```

The main model is a Gaussian local linear trend in log emissions, with a fixed slope damping factor of 0.85. A Kalman filter and bounded numerical likelihood optimization estimate the noise scales. Forecasts are conditional medians with 95% prediction intervals. Intervals condition on estimated parameters and do not include structural changes or parameter uncertainty. The original undamped model and validation results are preserved in `versions/v1`.

The separate scenario reduces each 2020 gross fossil CO₂ value linearly to zero in 2050 with zero assumed removals. It is an illustrative target pathway, with no claim that it is economically feasible. The map uses historical country values through 2020 and this uniform phaseout thereafter. Gray areas lack a matched value. Natural Earth boundaries and GCP country definitions may differ.

The exploratory ridge VAR(1) models joint annual log growth across the five countries. Its fixed penalty is 1 after standardization using training data only. Associations do not establish the causal impact of international cooperation.

### Simulink model

Open `CarbonNeutralityFreshSim.slx` to inspect the annual global phaseout simulation. Simulation time 0 corresponds to 2020 and time 30 to 2050. The model generates a nonnegative gross emissions path, computes removals as a configurable fraction of gross emissions, subtracts removals to obtain net emissions and integrates net emissions using a yearly left-endpoint sum. The statistical forecast is supplied separately as a time series. The saved model defaults to zero removals. `runCarbonSim` refreshes the inputs from the result tables, runs zero- and ten-percent removal cases without changing the saved model, and checks the outputs. Cumulative emissions are in Mt CO₂. The removal fraction is an illustrative parameter, with no deployment or capacity constraints.

## 03 Run tests

`runCarbonNeutrality` checks annual completeness, uniqueness, positive historical values, ordered forecast intervals and zero scenario emissions in 2050. It evaluates a ten-year holdout using MAE, RMSE and interval coverage against a last-observation baseline. See `results/validation.csv` and `results/joint_validation.csv` for scores in Mt CO₂/year.

The damped model beats the baseline on MAE for India, Germany, the UK and the global total. China and the US have higher MAE than the baseline. The global model MAE is approximately 834 Mt versus 2,186 Mt for the baseline. Coverage is based on only ten observations per series and is not evidence of reliable long-horizon calibration. The damped model was examined after viewing holdout results, so these scores are exploratory. Use a new, later dataset for independent evaluation.

## 04 Review and revise

The global scenario starts at 34.81 Gt CO₂/year in 2020. Its milestones are approximately 23.20 Gt in 2030, 11.60 Gt in 2040 and zero in 2050. These are arithmetic milestones from the chosen linear pathway.

- **2030** Expand clean electricity, efficiency and electrification. Track fossil fuel use and annual emissions against the milestone.
- **2040** Accelerate retirement of unabated fossil assets, low-emission industrial processes and transport conversion. Coordinate finance, technology transfer and measurement across countries.
- **2050** Eliminate gross fossil CO₂ in this simplified scenario. Where residual emissions remain in practice, quantify verified durable removals separately and calculate net emissions as gross emissions minus removals.

These actions are qualitative and have not been optimized for costs, energy demand or feasibility. Fossil CO₂ excludes land-use emissions and other greenhouse gases, so the scenario cannot establish economy-wide carbon neutrality. Update observations, test alternative models and quantify sector-specific constraints before revising the pathway.

## Outputs and sources

`results` contains cleaned data, forecasts, scenario tables, validation scores, plots, fitted models and `global_emissions.mp4`. The dataset and metadata are bundled in `data`.

- Global Carbon Project, Global Carbon Budget 2021 v34, [Zenodo record 5569235](https://zenodo.org/records/5569235), CC BY 4.0. The bundled CSV is unchanged. Derived tables are filtered and transformed as described above.
- [Natural Earth](https://www.naturalearthdata.com/) 1:110m admin-0 countries, public-domain boundaries.
- [MathWorks state-space models](https://www.mathworks.com/help/econ/state-space-models.html) for the toolbox-based alternative.


## Interactive forecast app

Run `CarbonForecastApp` from this project folder in MATLAB. Select a region and forecast year, toggle the 95% prediction interval and illustrative 2050 pathway, inspect forecast and validation tables, or export the selected forecast. The app reads the saved Econometrics Toolbox results. Run `runEconometricsForecast` to regenerate those results after changing the data.


## Machine learning forecast

Run `runMachineLearningForecast` to fit ridge regression with Statistics and Machine Learning Toolbox. The predictors are the previous two annual changes in log emissions. The script tunes the penalty using expanding training windows and evaluates recursive forecasts on 2011-2020. It then fits on 1990-2020 and forecasts 2021-2050. Results are in `results_machine_learning`.

The app overlays the ML forecast with ARIMA and shows both models in the comparison and forecast tables. The ML intervals use simulated independent Gaussian residuals and exclude parameter uncertainty. Long forecasts depend strongly on the historical growth pattern. For the global holdout, ML MAE was 2,385 Mt, ARIMA MAE 1,708 Mt, and the last-value baseline MAE 2,186 Mt.


## International analysis

Run `runInternationalAnalysis` to fit joint and separate ridge models on annual log emissions growth for the five selected countries. It writes forecasts, holdout errors, correlation results, plots and a report to `results_international`. The app opens the results through the International analysis button. The exploratory circular-shift and block sign-flip comparisons rely on assumptions described in the report. Emissions alone cannot establish the causal effect of cooperation.
