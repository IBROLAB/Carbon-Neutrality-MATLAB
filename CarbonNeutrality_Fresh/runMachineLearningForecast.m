function runMachineLearningForecast
%RUNMACHINELEARNINGFORECAST Ridge regression on lagged log emissions growth.
% Requires Statistics and Machine Learning Toolbox.
root = fileparts(mfilename('fullpath'));
out = fullfile(root,'results_machine_learning');
if ~isfolder(out), mkdir(out); end
D = readtable(fullfile(root,'data','GCB2021v34_MtCO2_flat.csv'), ...
    'VariableNamingRule','preserve','TextType','string');
iso = string(D.('ISO 3166-1 alpha-3'));
ids = ["CHN","USA","IND","DEU","GBR","WLD"];
years = (1990:2020)';
future = (2021:2050)';
predictions = table(); scores = table(); settings = table();
models = cell(numel(ids),1);
for j = 1:numel(ids)
    id = ids(j);
    rows = sortrows(D(iso==id & D.Year>=1990 & D.Year<=2020,:),'Year');
    assert(isequal(rows.Year,years) && all(isfinite(rows.Total) & rows.Total>0), ...
        'Missing or invalid annual data for %s.',id);
    z = log(rows.Total);
    % Tune using earlier years only, then evaluate on 2011-2020.
    [trainModel,~] = tuneModel(z(1:21));
    valLog = recursiveForecast(trainModel,z(1:21),10);
    valPred = exp(valLog);
    actual = rows.Total(22:end);
    naive = repmat(rows.Total(21),10,1);
    scores = [scores; table(id,mean(abs(valPred-actual)),sqrt(mean((valPred-actual).^2)), ...
        mean(abs(naive-actual)),sqrt(mean((naive-actual).^2)), ...
        'VariableNames',{'ISO','ModelMAE','ModelRMSE','NaiveMAE','NaiveRMSE'})]; %#ok<AGROW>
    [model,lambda] = tuneModel(z);
    models{j} = model;
    [mu,lo,hi] = recursiveForecast(model,z,numel(future));
    predictions = [predictions; table(repmat(id,numel(future),1),future,exp(mu),exp(lo),exp(hi), ...
        'VariableNames',{'ISO','Year','MedianMtCO2','Lower95','Upper95'})]; %#ok<AGROW>
    settings = [settings; table(id,lambda,model.ResidualSD, ...
        'VariableNames',{'ISO','Lambda','ResidualLogGrowthSD'})]; %#ok<AGROW>
end
writetable(predictions,fullfile(out,'forecasts.csv'));
writetable(scores,fullfile(out,'validation.csv'));
writetable(settings,fullfile(out,'model_settings.csv'));
save(fullfile(out,'models.mat'),'models','ids');
disp(scores);
fprintf('Machine learning forecasts saved in %s\n',out);
end

function [model,bestLambda] = tuneModel(z)
% Expanding training windows, each followed by a three-year forecast.
lambdas = [0.001 0.01 0.1 1];
origins = [12 15 18];
loss = zeros(size(lambdas));
for k = 1:numel(lambdas)
    for origin = origins
        fitted = fitGrowth(z(1:origin),lambdas(k));
        pred = recursiveForecast(fitted,z(1:origin),3);
        loss(k) = loss(k) + mean((pred-z(origin+1:origin+3)).^2);
    end
end
[~,index] = min(loss);
bestLambda = lambdas(index);
model = fitGrowth(z,bestLambda);
end

function model = fitGrowth(z,lambda)
g = diff(z(:));
X = [g(2:end-1),g(1:end-2)];
y = g(3:end);
xm = mean(X,1); xs = std(X,0,1); xs(xs<eps) = 1;
ym = mean(y); ys = std(y); if ys<eps, ys=1; end
Xs = (X-xm)./xs;
learner = fitrlinear(Xs,(y-ym)/ys,'Learner','leastsquares', ...
    'Regularization','ridge','Lambda',lambda,'Solver','bfgs');
residuals = y-(ym+ys*predict(learner,Xs));
model = struct('Learner',learner,'XMean',xm,'XSD',xs,'YMean',ym,'YSD',ys, ...
    'ResidualSD',sqrt(mean(residuals.^2)));
end

function [mu,lo,hi] = recursiveForecast(model,z,h)
% The point forecast is on the log scale. Intervals simulate Gaussian
% growth residuals conditional on the fitted model and observed history.
g = diff(z(:));
state = [g(end),g(end-1)];
level = z(end);
mu = zeros(h,1);
if nargout==1
    for t=1:h
        growth = model.YMean + model.YSD*predict(model.Learner,(state-model.XMean)./model.XSD);
        level=level+growth; mu(t)=level; state=[growth,state(1)];
    end
    return
end
stream = RandStream('mt19937ar','Seed',42);
nPaths = 2000;
states = repmat(state,nPaths,1);
levels = repmat(level,nPaths,1);
paths = zeros(h,nPaths);
for t=1:h
    growth = model.YMean + model.YSD*predict(model.Learner,(state-model.XMean)./model.XSD);
    level=level+growth; mu(t)=level; state=[growth,state(1)];
    simulated = model.YMean + model.YSD*predict(model.Learner,(states-model.XMean)./model.XSD) ...
        + model.ResidualSD*randn(stream,nPaths,1);
    levels=levels+simulated; paths(t,:)=levels';
    states=[simulated,states(:,1)];
end
bounds = prctile(paths,[2.5 97.5],2);
lo=bounds(:,1); hi=bounds(:,2);
end
