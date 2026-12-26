function runCarbonNeutrality(makeMovie)
%RUNCARBONNEUTRALITY Rebuild the analysis from the bundled GCP data.
% Run runCarbonNeutrality(false) to skip the map video.
if nargin<1, makeMovie=true; end
root=fileparts(mfilename('fullpath')); dataDir=fullfile(root,'data');
out=fullfile(root,'results'); if ~isfolder(out), mkdir(out); end
T=readtable(fullfile(dataDir,'GCB2021v34_MtCO2_flat.csv'),'VariableNamingRule','preserve');
iso=string(T.('ISO 3166-1 alpha-3')); ids=["CHN","USA","IND","DEU","GBR","WLD"];
years=(1990:2020)'; future=(2021:2050)'; holdout=10;
hist=table(); scores=table(); forecasts=table(); scenarios=table(); models=cell(numel(ids),1);
figureHist=figure('Visible','off','Color','w'); hold on; grid on;
for j=1:numel(ids)
    id=ids(j); rows=T(iso==id & T.Year>=years(1) & T.Year<=years(end),:);
    rows=sortrows(rows,'Year');
    assert(height(rows)==numel(years) && isequal(rows.Year,years),'Missing or duplicate year for %s',id);
    y=rows.Total; assert(all(isfinite(y) & y>0),'Invalid emissions for %s',id);
    hist=[hist; table(repmat(id,numel(y),1),years,y,'VariableNames',{'ISO','Year','MtCO2'})]; %#ok<AGROW>
    train=y(1:end-holdout); actual=y(end-holdout+1:end);
    testModel=fitLocalTrend(train); [pred,lo,hi]=forecastLocalTrend(testModel,holdout);
    naive=repmat(train(end),holdout,1);
    scores=[scores; table(id,mean(abs(pred-actual)),sqrt(mean((pred-actual).^2)), ...
        mean(abs(naive-actual)),sqrt(mean((naive-actual).^2)),mean(actual>=lo & actual<=hi), ...
        'VariableNames',{'ISO','ModelMAE','ModelRMSE','NaiveMAE','NaiveRMSE','IntervalCoverage'})]; %#ok<AGROW>
    models{j}=fitLocalTrend(y); [p,l,u]=forecastLocalTrend(models{j},numel(future));
    forecasts=[forecasts; table(repmat(id,numel(p),1),future,p,l,u, ...
        'VariableNames',{'ISO','Year','MedianMtCO2','Lower95','Upper95'})]; %#ok<AGROW>
    g=neutralityPath(y(end),[2020;future],2020,2050);
    scenarios=[scenarios; table(repmat(id,numel(g),1),[2020;future],g,zeros(size(g)),g, ...
        'VariableNames',{'ISO','Year','GrossMtCO2','RemovalMtCO2','NetMtCO2'})]; %#ok<AGROW>
    plot(years,y,'DisplayName',char(id),'LineWidth',1.4);
end
xlabel('Year'); ylabel('Fossil CO2 (Mt/year)'); title('Historical emissions'); legend('Location','best');
exportgraphics(figureHist,fullfile(out,'historical.png'),'Resolution',150); close(figureHist);
writetable(hist,fullfile(out,'clean_history.csv')); writetable(scores,fullfile(out,'validation.csv'));
writetable(forecasts,fullfile(out,'forecasts.csv')); writetable(scenarios,fullfile(out,'neutrality_scenario.csv'));
save(fullfile(out,'models.mat'),'models','ids','years');
% Plot global forecast and scenario separately from the historical validation.
f=figure('Visible','off','Color','w'); hold on; grid on;
g=forecasts(forecasts.ISO=="WLD",:); h=hist(hist.ISO=="WLD",:); s=scenarios(scenarios.ISO=="WLD",:);
fill([g.Year;flipud(g.Year)],[g.Lower95;flipud(g.Upper95)],[0.83 0.90 0.96], ...
    'EdgeColor','none','DisplayName','Conditional 95% interval');
plot(h.Year,h.MtCO2,'k','LineWidth',1.8,'DisplayName','Historical');
plot(g.Year,g.MedianMtCO2,'b','LineWidth',1.8,'DisplayName','Model median');
plot(s.Year,s.NetMtCO2,'Color',[0.85 0.45 0.05],'LineWidth',2,'DisplayName','Illustrative phaseout');
xlabel('Year'); ylabel('Fossil CO2 (Mt/year)'); title('Global forecast and 2050 scenario'); legend('Location','best');
exportgraphics(f,fullfile(out,'global_pathways.png'),'Resolution',150); close(f);
assert(all(isfinite(forecasts.MedianMtCO2) & forecasts.Lower95<=forecasts.MedianMtCO2 & forecasts.MedianMtCO2<=forecasts.Upper95));
assert(all(scenarios.NetMtCO2(scenarios.Year==2050)==0));
assert(all(scenarios.NetMtCO2>=0));
if makeMovie, renderEmissionMovie(T,dataDir,out); end
disp(scores); fprintf('Results saved to %s\n',out);
end
