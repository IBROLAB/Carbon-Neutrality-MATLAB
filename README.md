

## Project introduction

This MATLAB and Simulink project explores how fossil CO₂ emissions have
changed across countries and how historical patterns can inform forecasts
through 2050. It uses the Global Carbon Project’s Global Carbon Budget 2021
dataset to connect historical observations, statistical models and an
illustrative carbon-neutrality pathway in one interactive workflow.

The project aims to make emissions trends easier to explore and compare.
Users can select countries, examine ARIMA and machine learning forecasts,
compare prediction errors against a simple baseline, and animate emissions on
a world map. A multicountry model explores whether information from other
countries improves forecasts. This provides a way to discuss shared patterns
and the potential value of coordinated analysis.

The 2050 pathway is a scenario with an assumed linear reduction in fossil
CO₂ emissions. The data end in 2020. The pathway is separate from the
statistical forecasts, and the analysis cannot establish the causal effect
of international cooperation or confirm economy-wide carbon neutrality.

### Getting started

Open the project folder in MATLAB and run

```matlab
CarbonForecastApp
```

Choose a country to explore its emissions. Use **World map** to view the
geographic animation and **International analysis** to compare countries.
The world map requires Mapping Toolbox. Econometrics Toolbox and Statistics
and Machine Learning Toolbox support the corresponding forecast methods.
Open `CarbonNeutralityFreshSim.slx` in Simulink to inspect the phaseout model.
The sections below describe the methods, validation, outputs and AI usage.

## Multicountry cooperation explorer
