function runEconometricsForecast(backend)
%RUNEECONOMETRICSFORECAST Country ARIMA forecasts of fossil CO2 emissions.
% Default backend requires Econometrics Toolbox. 'preview' uses conditional
% Gaussian likelihood in base MATLAB and is labeled separately in outputs.
if nargin<1, backend='toolbox'; end
backend=validatestring(backend,{'toolbox','preview'});
if strcmp(backend,'toolbox') && exist('arima','class')~=8
    error('Carbon:MissingEconometrics', ...
        'Econometrics Toolbox is required. Install it for this MATLAB release.');
end
root=fileparts(mfilename('fullpath'));
outDir=fullfile(root,['results_econometrics_' backend]);
if ~isfolder(outDir), mkdir(outDir); end
D=readtable(fullfile(root,'data','GCB2021v34_MtCO2_flat.csv'), ...
    'VariableNamingRule','preserve','TextType','string');
iso=string(D.('ISO 3166-1 alpha-3'));
ids=["CHN","USA","IND","DEU","GBR","WLD"];
years=(1990:2020)'; future=(2021:2050)';
predictions=table(); validation=table(); selection=table(); models=cell(numel(ids),1);
for j=1:numel(ids)
    id=ids(j); rows=sortrows(D(iso==id & D.Year>=1990 & D.Year<=2020,:),'Year');
    assert(isequal(rows.Year,years) && all(isfinite(rows.Total) & rows.Total>0), ...
        'Missing, duplicate or nonpositive observations for %s.',id);
    z=log(rows.Total);
    % Select order using training data only for the historical holdout.
    [fitTrain,~]=selectModel(z(1:21),backend);
    [mu,v]=predictLog(fitTrain,z(1:21),10,backend);
    valPred=exp(mu); actual=rows.Total(22:end); naive=repmat(rows.Total(21),10,1);
    validation=[validation; table(id,mean(abs(valPred-actual)), ...
        sqrt(mean((valPred-actual).^2)),mean(abs(naive-actual)), ...
        sqrt(mean((naive-actual).^2)),mean(actual>=exp(mu-1.96*sqrt(v)) & actual<=exp(mu+1.96*sqrt(v))), ...
        'VariableNames',{'ISO','ModelMAE','ModelRMSE','NaiveMAE','NaiveRMSE','Coverage95'})]; %#ok<AGROW>
    [model,scores]=selectModel(z,backend); models{j}=model;
    [mu,v]=predictLog(model,z,numel(future),backend);
    predictions=[predictions; table(repmat(id,numel(future),1),future,exp(mu), ...
        exp(mu-1.96*sqrt(v)),exp(mu+1.96*sqrt(v)), ...
        'VariableNames',{'ISO','Year','MedianMtCO2','Lower95','Upper95'})]; %#ok<AGROW>
    selection=[selection; table(id,model.p,scores(1),scores(2), ...
        'VariableNames',{'ISO','SelectedAROrder','AICc010','AICc110'})]; %#ok<AGROW>
end
writetable(predictions,fullfile(outDir,'forecasts.csv'));
writetable(validation,fullfile(outDir,'validation.csv'));
writetable(selection,fullfile(outDir,'model_selection.csv'));
save(fullfile(outDir,'models.mat'),'models','ids','backend');
f=figure('Visible','off','Color','w'); layout=tiledlayout(3,2);
for j=1:numel(ids)
    id=ids(j); h=sortrows(D(iso==id & D.Year>=1990 & D.Year<=2020,:),'Year');
    p=predictions(predictions.ISO==id,:); ax=nexttile(layout); hold(ax,'on'); grid(ax,'on');
    fill(ax,[p.Year;flipud(p.Year)],[p.Lower95;flipud(p.Upper95)],[0.82 0.90 0.97], ...
        'EdgeColor','none','DisplayName','95% interval');
    plot(ax,h.Year,h.Total,'k','DisplayName','Historical');
    plot(ax,p.Year,p.MedianMtCO2,'b','LineWidth',1.5,'DisplayName','Median');
    title(ax,id); xlabel(ax,'Year'); ylabel(ax,'Mt CO2/year');
end
title(layout,['ARIMA forecast: ' backend]);
exportgraphics(f,fullfile(outDir,'country_forecasts.png'),'Resolution',150); close(f);
disp(selection); disp(validation); fprintf('Saved results to %s\n',outDir);
end

function [best,scores]=selectModel(z,backend)
scores=inf(2,1); candidates=cell(2,1); n=numel(z)-2;
for p=0:1
    if strcmp(backend,'toolbox')
        template=arima(p,1,0);
        [est,~,logL]=estimate(template,z(3:end),'Y0',z(1:2),'Display','off');
        candidate=struct('p',p,'estimated',est);
    else
        dz=diff(z); response=dz(2:end);
        if p==0
            c=mean(response); phi=0;
        else
            b=[ones(n,1),dz(1:end-1)]\response; c=b(1); phi=b(2);
        end
        variance=mean((response-c-phi*dz(1:end-1)).^2);
        variance=max(variance,eps);
        logL=-n/2*(log(2*pi*variance)+1);
        candidate=struct('p',p,'c',c,'phi',phi,'variance',variance);
    end
    k=2+p; scores(p+1)=-2*logL+2*k+2*k*(k+1)/(n-k-1);
    candidates{p+1}=candidate;
end
[~,idx]=min(scores); best=candidates{idx};
end

function [mu,v]=predictLog(model,z,h,backend)
if strcmp(backend,'toolbox')
    [mu,v]=forecast(model.estimated,h,z);
else
    mu=zeros(h,1); v=zeros(h,1); level=z(end); growth=z(end)-z(end-1);
    impulse=0; power=1; varianceFactor=0;
    for t=1:h
        growth=model.c+model.phi*growth; level=level+growth; mu(t)=level;
        impulse=impulse+power; varianceFactor=varianceFactor+impulse^2;
        v(t)=model.variance*varianceFactor; power=power*model.phi;
    end
end
v=max(v,0);
end
