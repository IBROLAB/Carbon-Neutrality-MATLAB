# Carbon Forecast App

Build a standalone MATLAB UIFigure dashboard alongside the existing project. It uses the saved Econometrics Toolbox results and keeps the original dashboard intact.

The header selects a country or the global total. The chart presents historical emissions, forecast medians, optional prediction intervals and the illustrative 2050 pathway. A year selector highlights the chosen forecast. Tables show forecast values and validation scores. Export saves the selected forecast rows.

Use grid layouts and callbacks for responsive interaction. Load the small result tables at startup and keep model fitting outside the interface. Open with `CarbonForecastApp`.
