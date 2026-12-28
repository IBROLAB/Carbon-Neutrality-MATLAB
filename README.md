# Carbon Neutrality — Model Development

## Project Introduction

This project uses MATLAB and Simulink to analyze historical CO₂ emissions,
forecast future emissions, and explore a carbon-neutrality pathway by 2050.

The project uses the Global Carbon Project dataset to compare countries,
develop statistical and machine learning models, and visualize global
emissions.

## Project Objectives

- Analyze historical CO₂ emissions.
- Forecast emissions using ARIMA and machine learning.
- Design an illustrative carbon-neutrality pathway for 2050.
- Visualize emissions using an animated world map.
- Compare countries using a multidimensional model.
- Evaluate forecasts using MAE, RMSE and baseline comparisons.

## Model Development

**01 Define requirements → 02 Build the model → 03 Run tests → 04 Review and revise**

## Dataset

- Source [Global Carbon Budget 2021](https://zenodo.org/records/5569235)
- File `data/GCB2021v34_MtCO2_flat.csv`
- Historical analysis 1990–2020
- Forecast period 2021–2050
- Units Mt CO₂ per year

## MATLAB Features

| Feature | Technology |
|---|---|
| Time-series forecasting | Econometrics Toolbox |
| Machine learning | Ridge regression |
| World map | Mapping Toolbox |
| Interactive dashboard | MATLAB UI |
| Carbon-neutrality simulation | Simulink |
| Multicountry analysis | Joint ridge autoregression |

## How to Run

Open the project folder in MATLAB and run

```matlab
CarbonForecastApp
```

Select a country or click **World map** or **International analysis**.

To inspect the Simulink model

```matlab
open_system('CarbonNeutralityFreshSim.slx')
```

## Results and Limitations

Forecasts are evaluated using MAE, RMSE and a last-value baseline.

The 2050 pathway is an illustrative scenario. Historical observations
end in 2020. Cooperation effects cannot be established from emissions
correlations alone.

## Generative AI Usage

We used OpenAI Codex throughout the project to support

- MATLAB code development.
- Data cleaning and validation.
- ARIMA and machine learning implementation.
- Interactive dashboard development.
- World-map visualization.
- Multicountry statistical analysis.
- Documentation and interpretation of results.

### MATLAB Agentic AI Workflow

Codex interacted with MATLAB through the MATLAB MCP Server to

1. Inspect the MATLAB environment.
2. Execute the world-map view.
3. Capture and inspect the rendered visualization.
4. Verify the revised map layout.

The [MATLAB Agentic Toolkit](https://www.mathworks.com/products/matlab-agentic-toolkit.html)
is another available agent-assisted development option. Its use in
this project has not been verified.

### AI Verification

The world map was inspected in MATLAB R2026b Update 3.
The new multicountry explorer still requires runtime verification.

Historical emissions come from the Global Carbon Project.
AI-assisted code and interpretations require review.
