function fig = CarbonForecastApp
%CARBONFORECASTAPP Explore CO2 time series fitted with Econometrics Toolbox.
% Open this folder in MATLAB and run CarbonForecastApp.
root = fileparts(mfilename('fullpath'));
base = fullfile(root,'results_econometrics_toolbox');
files = {fullfile(root,'results','clean_history.csv'), ...
    fullfile(base,'forecasts.csv'),fullfile(base,'validation.csv'), ...
    fullfile(base,'model_selection.csv'),fullfile(root,'results','neutrality_scenario.csv'), ...
    fullfile(root,'results_machine_learning','forecasts.csv'), ...
    fullfile(root,'results_machine_learning','validation.csv')};
assert(all(cellfun(@isfile,files)), ...
    'Run runCarbonNeutrality(false), runEconometricsForecast and runMachineLearningForecast first.');
history = readtable(files{1},'TextType','string');
forecast = readtable(files{2},'TextType','string');
validation = readtable(files{3},'TextType','string');
selection = readtable(files{4},'TextType','string');
scenario = readtable(files{5},'TextType','string');
mlForecast = readtable(files{6},'TextType','string');
mlValidation = readtable(files{7},'TextType','string');

fig = uifigure('Name','Carbon CO2 Forecast Explorer','Position',[100 100 1120 740]);
outer = uigridlayout(fig,[3 1]);
outer.RowHeight = {64,'1x',170};
outer.Padding = [12 12 12 12];
outer.RowSpacing = 10;

header = uigridlayout(outer,[1 2]);
header.Layout.Row = 1;
header.ColumnWidth = {'1x',230};
header.Padding = [0 0 0 0];
titleLabel = uilabel(header,'Text','Carbon emissions forecast', ...
    'FontSize',23,'FontWeight','bold');
titleLabel.Layout.Column = 1;
country = uidropdown(header,'Items',{'Global','China','United States','India','Germany','United Kingdom'}, ...
    'ItemsData',{'WLD','CHN','USA','IND','DEU','GBR'},'Value','WLD');
country.Layout.Column = 2;

body = uigridlayout(outer,[1 2]);
body.Layout.Row = 2;
body.ColumnWidth = {230,'1x'};
body.Padding = [0 0 0 0];
body.ColumnSpacing = 12;
panel = uipanel(body,'Title','Explore forecast');
panel.Layout.Column = 1;
controls = uigridlayout(panel,[12 1]);
controls.RowHeight = {'fit','fit','fit','fit','fit','fit','fit','fit','fit','fit','fit','1x'};
controls.Padding = [10 10 10 10];
uilabel(controls,'Text','Forecast year','FontWeight','bold');
yearControl = uispinner(controls,'Limits',[2021 2050],'Step',1,'Value',2030);
interval = uicheckbox(controls,'Text','Show ARIMA 95% interval','Value',true);
pathway = uicheckbox(controls,'Text','Show 2050 pathway','Value',false);
machineLearning = uicheckbox(controls,'Text','Show machine learning','Value',true);
yearValue = uilabel(controls,'Text','','FontWeight','bold','WordWrap','on');
modelInfo = uilabel(controls,'Text','','WordWrap','on');
errorInfo = uilabel(controls,'Text','','WordWrap','on');
uibutton(controls,'Text','Export country forecast', 'ButtonPushedFcn',@exportForecast);
uibutton(controls,'Text','International analysis', ...
    'ButtonPushedFcn',@(~,~) CarbonCooperationExplorer);
uilabel(controls,'Text','Units are Gt CO2 per year.','WordWrap','on');
ax = uiaxes(body);
ax.Layout.Column = 2;

tabs = uitabgroup(outer);
tabs.Layout.Row = 3;
forecastTab = uitab(tabs,'Title','Forecast values');
fg = uigridlayout(forecastTab,[1 1]);
fg.Padding = [4 4 4 4];
forecastTable = uitable(fg);
validationTab = uitab(tabs,'Title','Model comparison');
vg = uigridlayout(validationTab,[1 1]);
vg.Padding = [4 4 4 4];
validationTable = uitable(vg);

country.ValueChangedFcn = @refresh;
yearControl.ValueChangedFcn = @refresh;
interval.ValueChangedFcn = @refresh;
pathway.ValueChangedFcn = @refresh;
machineLearning.ValueChangedFcn = @refresh;
refresh();

    function refresh(varargin)
        id = string(country.Value);
        h = sortrows(history(history.ISO==id,:),'Year');
        f = sortrows(forecast(forecast.ISO==id,:),'Year');
        s = sortrows(scenario(scenario.ISO==id,:),'Year');
        v = validation(validation.ISO==id,:);
        ml = sortrows(mlForecast(mlForecast.ISO==id,:),'Year');
        mlv = mlValidation(mlValidation.ISO==id,:);
        m = selection(selection.ISO==id,:);
        chosenYear = round(yearControl.Value);
        yearControl.Value = chosenYear;
        row = f(f.Year==chosenYear,:);
        yearValue.Text = sprintf('%d forecast\n%.2f Gt CO2/year',chosenYear,row.MedianMtCO2/1000);
        modelInfo.Text = sprintf('ARIMA(%d,1,0)\nSelected by AICc',m.SelectedAROrder);
        errorInfo.Text = sprintf('Holdout MAE\nARIMA %.1f Mt\nML %.1f Mt\nBaseline %.1f Mt', ...
            v.ModelMAE,mlv.ModelMAE,v.NaiveMAE);

        cla(ax);
        hold(ax,'on');
        colors = colororder(ax);
        if interval.Value
            fill(ax,[f.Year;flipud(f.Year)], ...
                [f.Lower95;flipud(f.Upper95)]/1000,colors(1,:), ...
                'FaceAlpha',0.16,'EdgeColor','none','DisplayName','ARIMA 95% prediction interval');
        end
        plot(ax,h.Year,h.MtCO2/1000,'k','LineWidth',1.7,'DisplayName','Historical');
        plot(ax,[h.Year(end);f.Year],[h.MtCO2(end);f.MedianMtCO2]/1000, ...
            'Color',colors(1,:),'LineWidth',2,'DisplayName','ARIMA median');
        if machineLearning.Value
            plot(ax,[h.Year(end);ml.Year],[h.MtCO2(end);ml.MedianMtCO2]/1000, ...
                '-.','Color',colors(4,:),'LineWidth',2,'DisplayName','Ridge regression (ML)');
        end
        if pathway.Value
            plot(ax,s.Year,s.NetMtCO2/1000,'--','Color',colors(2,:), ...
                'LineWidth',1.8,'DisplayName','Illustrative 2050 pathway');
        end
        plot(ax,chosenYear,row.MedianMtCO2/1000,'o','MarkerSize',8, ...
            'MarkerFaceColor',colors(1,:),'MarkerEdgeColor',colors(1,:), ...
            'HandleVisibility','off');
        title(ax,[country.Items{find(strcmp(country.ItemsData,country.Value),1)} ' CO2 emissions']);
        xlabel(ax,'Year');
        ylabel(ax,'Gt CO2 per year');
        grid(ax,'on');
        legend(ax,'show','Location','best');
        hold(ax,'off');

        forecastTable.Data = table(f.Year,f.MedianMtCO2/1000,f.Lower95/1000,f.Upper95/1000, ...
            ml.MedianMtCO2/1000,ml.Lower95/1000,ml.Upper95/1000, ...
            'VariableNames',{'Year','ARIMA_Gt','ARIMA_Lower95','ARIMA_Upper95', ...
            'ML_Gt','ML_Lower95','ML_Upper95'});
        validationTable.Data = table(v.ISO,v.ModelMAE,v.ModelRMSE,mlv.ModelMAE,mlv.ModelRMSE, ...
            v.NaiveMAE,v.NaiveRMSE,100*v.Coverage95,'VariableNames',{'ISO','ARIMA_MAE_Mt', ...
            'ARIMA_RMSE_Mt','ML_MAE_Mt','ML_RMSE_Mt','Baseline_MAE_Mt','Baseline_RMSE_Mt','ARIMA_Coverage_pct'});
    end

    function exportForecast(varargin)
        id = string(country.Value);
        [name,folder] = uiputfile('*.csv','Save forecast',char("CO2_forecast_"+id+".csv"));
        if isequal(name,0), return; end
        try
            a = forecast(forecast.ISO==id,{'ISO','Year','MedianMtCO2','Lower95','Upper95'});
            b = mlForecast(mlForecast.ISO==id,{'ISO','Year','MedianMtCO2','Lower95','Upper95'});
            a = renamevars(a,{'MedianMtCO2','Lower95','Upper95'}, ...
                {'ARIMA_MedianMtCO2','ARIMA_Lower95','ARIMA_Upper95'});
            b = renamevars(b,{'MedianMtCO2','Lower95','Upper95'}, ...
                {'ML_MedianMtCO2','ML_Lower95','ML_Upper95'});
            writetable(innerjoin(a,b,'Keys',{'ISO','Year'}),fullfile(folder,name));
        catch err
            uialert(fig,err.message,'Export failed');
        end
    end
end

