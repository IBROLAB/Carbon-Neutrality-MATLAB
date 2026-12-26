function fig = CarbonCooperationExplorer
%CARBONCOOPERATIONEXPLORER Explore joint emissions analysis.
root = fileparts(mfilename('fullpath'));
out = fullfile(root,'results_international');
assert(isfile(fullfile(out,'summary.csv')),'Run runInternationalAnalysis first.');
S = readtable(fullfile(out,'summary.csv'));
scores = readtable(fullfile(out,'validation.csv'),'TextType','string');
holdout = readtable(fullfile(out,'holdout.csv'),'TextType','string');
future = readtable(fullfile(out,'forecasts.csv'),'TextType','string');
data = load(fullfile(out,'models.mat'),'R','ids');
R = data.R; ids = string(data.ids);
names = {'China','United States','India','Germany','United Kingdom'};

fig = uifigure('Name','International CO2 Analysis','Position',[100 100 1000 700]);
outer = uigridlayout(fig,[3 1]);
outer.RowHeight = {55,'1x',85};
outer.Padding = [12 12 12 12];
uilabel(outer,'Text','International emissions analysis','FontSize',23,'FontWeight','bold');
tabs = uitabgroup(outer);
correlationTab = uitab(tabs,'Title','Shared patterns');
cg = uigridlayout(correlationTab,[1 2]); cg.ColumnWidth = {'2x','1x'};
ax = uiaxes(cg);
imagesc(ax,R,[-1 1]); axis(ax,'image'); colorbar(ax);
ax.XTick=1:5; ax.YTick=1:5; ax.XTickLabel=ids; ax.YTickLabel=ids;
title(ax,'Correlation of annual emissions growth');
for i=1:5
    for j=1:5
        text(ax,j,i,sprintf('%.2f',R(i,j)),'HorizontalAlignment','center', ...
            'BackgroundColor','w','Margin',1);
    end
end
explain = uigridlayout(cg,[3 1]); explain.RowHeight = {'fit','fit','1x'};
uilabel(explain,'Text','How to read the colors','FontWeight','bold');
uilabel(explain,'Text','Values near 1 mean growth tended to move together. Values near 0 mean little linear association. Values near -1 mean opposite movement.', ...
    'WordWrap','on');
uitextarea(explain,'Editable','off','Value',{ ...
    sprintf('Shared-pattern p value: %.4f',S.SyncP); ...
    sprintf('Without 2020: %.4f',S.Pre2020SyncP); ...
    'The comparison uses independently shifted country series. Its interpretation assumes circular stationarity.'; ...
    'Shared shocks can also explain these patterns.'});

forecastTab = uitab(tabs,'Title','Joint forecasts');
fg = uigridlayout(forecastTab,[2 1]); fg.RowHeight = {'fit','1x'};
bar = uigridlayout(fg,[1 2]); bar.ColumnWidth = {'1x','1x'}; bar.Padding=[0 0 0 0];
country = uidropdown(bar,'Items',names,'ItemsData',cellstr(ids),'Value',char(ids(1)));
view = uidropdown(bar,'Items',{'Historical check','Future estimates'},'Value','Historical check');
fa = uiaxes(fg);
country.ValueChangedFcn = @refresh;
view.ValueChangedFcn = @refresh;

accuracyTab = uitab(tabs,'Title','Forecast accuracy');
ag = uigridlayout(accuracyTab,[2 1]); ag.RowHeight = {'1x',65};
uit = uitable(ag,'Data',scores);
uilabel(ag,'Text','MAE and RMSE are forecast errors in million tonnes per year. Smaller values indicate better predictions.', ...
    'WordWrap','on');
uilabel(outer,'Text',sprintf(['The joint model uses all five countries. Holdout mean absolute log error %.4f versus %.4f for separate models. ' ...
    'The exploratory block sign-flip p value is %.4f. Shared patterns can reflect common shocks and cannot establish the effect of cooperation.'], ...
    S.JointLogMAE,S.SeparateLogMAE,S.BlockSignFlipP),'WordWrap','on');

refresh();
    function refresh(varargin)
        id = string(country.Value);
        cla(fa); hold(fa,'on'); grid(fa,'on');
        if strcmp(view.Value,'Historical check')
            r = sortrows(holdout(holdout.ISO==id,:),'Year');
            plot(fa,r.Year,r.ActualMt/1000,'k','LineWidth',1.8,'DisplayName','Recorded');
            plot(fa,r.Year,r.JointMt/1000,'LineWidth',1.8,'DisplayName','Joint model');
            plot(fa,r.Year,r.SeparateMt/1000,'--','LineWidth',1.8,'DisplayName','Separate model');
            plot(fa,r.Year,r.NaiveMt/1000,':','LineWidth',1.5,'DisplayName','Last value');
            title(fa,'Forecasts for the 2011-2020 holdout');
        else
            r = sortrows(future(future.ISO==id,:),'Year');
            plot(fa,r.Year,r.JointMtCO2/1000,'LineWidth',1.8,'DisplayName','Joint model');
            plot(fa,r.Year,r.SeparateMtCO2/1000,'--','LineWidth',1.8,'DisplayName','Separate model');
            title(fa,'Model estimates for 2021-2050');
        end
        xlabel(fa,'Year'); ylabel(fa,'Billion tonnes CO2 per year');
        legend(fa,'show','Location','best'); hold(fa,'off');
    end
end
