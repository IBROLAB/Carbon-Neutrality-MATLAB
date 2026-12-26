function runCarbonSim
%RUNCARBONSIM Compare Simulink phaseout to the MATLAB scenario.
% Open this project folder in MATLAB before running.
root=fileparts(mfilename('fullpath')); mdl='CarbonNeutralityFreshSim';
outDir=fullfile(root,'results');
history=readtable(fullfile(outDir,'clean_history.csv'),'TextType','string');
forecast=readtable(fullfile(outDir,'forecasts.csv'),'TextType','string');
history=sortrows(history(history.ISO=="WLD",:),'Year');
forecast=sortrows(forecast(forecast.ISO=="WLD",:),'Year');
initial=history.MtCO2(end); horizon=30; t=(0:horizon)';
series=timeseries([initial;forecast.MedianMtCO2],t);
for fraction=[0 0.1]
    in=Simulink.SimulationInput(mdl);
    in=in.setVariable('initialMt',initial,'Workspace',mdl);
    in=in.setVariable('horizonYears',horizon,'Workspace',mdl);
    in=in.setVariable('removalFraction',fraction,'Workspace',mdl);
    in=in.setVariable('forecastSeries',series,'Workspace',mdl);
    out=sim(in);
    expected=initial*(1-t/horizon);
    assert(max(abs(out.grossSim.Data(:)-expected))<1e-6,'Gross path mismatch.');
    assert(max(abs(out.removalSim.Data(:)-fraction*expected))<1e-6,'Removal mismatch.');
    assert(max(abs(out.netSim.Data(:)-(1-fraction)*expected))<1e-6,'Net path mismatch.');
    assert(abs(out.netSim.Data(end))<1e-6,'2050 net emissions must be zero.');
    assert(abs(out.cumulativeSim.Data(end)-sum((1-fraction)*expected(1:end-1)))<1e-5, ...
        'Cumulative emissions mismatch.');
    assert(max(abs(out.forecastSim.Data(:)-series.Data(:)))<1e-6,'Forecast signal mismatch.');
    if fraction==0
        defaultOut=out;
    end
    fprintf('PASS removal fraction %.0f%%\n',100*fraction);
end
save(fullfile(outDir,'simulink_results.mat'),'defaultOut');
f=figure('Visible','off','Color','w'); hold on; grid on;
plot(2020+defaultOut.forecastSim.Time,defaultOut.forecastSim.Data,'b','LineWidth',1.8,'DisplayName','Statistical forecast');
plot(2020+defaultOut.netSim.Time,defaultOut.netSim.Data,'Color',[0.85 0.45 0.05],'LineWidth',2,'DisplayName','Simulink net scenario');
xlabel('Year'); ylabel('Mt CO2/year'); title('Simulink global emissions'); legend('Location','best');
exportgraphics(f,fullfile(outDir,'simulink_pathways.png'),'Resolution',150); close(f);
end
