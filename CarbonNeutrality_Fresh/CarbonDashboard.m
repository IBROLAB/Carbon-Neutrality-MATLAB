function CarbonDashboard
%CARBONDASHBOARD Explore the saved forecasts and illustrative phaseout.
root=fileparts(mfilename('fullpath')); out=fullfile(root,'results');
assert(isfile(fullfile(out,'forecasts.csv')),'Run runCarbonNeutrality first.');
hist=readtable(fullfile(out,'clean_history.csv'),'TextType','string');
pred=readtable(fullfile(out,'forecasts.csv'),'TextType','string');
path=readtable(fullfile(out,'neutrality_scenario.csv'),'TextType','string');
fig=uifigure('Name','Carbon Neutrality','Position',[100 100 900 560]);
layout=uigridlayout(fig,[2 1]); layout.RowHeight={45,'1x'};
selector=uidropdown(layout,'Items',{'WLD','CHN','USA','IND','DEU','GBR'}, ...
    'Value','WLD','ValueChangedFcn',@updatePlot);
ax=uiaxes(layout); updatePlot();
    function updatePlot(varargin)
        id=string(selector.Value); h=hist(hist.ISO==id,:); p=pred(pred.ISO==id,:); s=path(path.ISO==id,:);
        cla(ax); hold(ax,'on');
        fill(ax,[p.Year;flipud(p.Year)],[p.Lower95;flipud(p.Upper95)],[0.82 0.90 0.96], ...
            'EdgeColor','none','DisplayName','Conditional 95% interval');
        plot(ax,h.Year,h.MtCO2,'k','LineWidth',1.8,'DisplayName','Historical');
        plot(ax,p.Year,p.MedianMtCO2,'b','LineWidth',1.8,'DisplayName','Forecast median');
        plot(ax,s.Year,s.NetMtCO2,'Color',[0.85 0.45 0.05],'LineWidth',2,'DisplayName','Illustrative phaseout');
        title(ax,id+" emissions"); xlabel(ax,'Year'); ylabel(ax,'Fossil CO2 (Mt/year)');
        grid(ax,'on'); legend(ax,'Location','best'); hold(ax,'off');
    end
end
