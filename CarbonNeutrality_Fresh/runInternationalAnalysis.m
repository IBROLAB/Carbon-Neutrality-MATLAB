function runInternationalAnalysis
%RUNINTERNATIONALANALYSIS Joint emissions model and dependence analysis.
% Requires Statistics and Machine Learning Toolbox.
root = fileparts(mfilename('fullpath'));
out = fullfile(root,'results_international');
if ~isfolder(out), mkdir(out); end
D = readtable(fullfile(root,'data','GCB2021v34_MtCO2_flat.csv'), ...
    'VariableNamingRule','preserve','TextType','string');
iso = string(D.('ISO 3166-1 alpha-3'));
ids = ["CHN","USA","IND","DEU","GBR"];
years = (1990:2020)';
Y = zeros(numel(years),numel(ids));
for j=1:numel(ids)
    r = sortrows(D(iso==ids(j) & D.Year>=1990 & D.Year<=2020,:),'Year');
    assert(isequal(r.Year,years) && all(isfinite(r.Total) & r.Total>0), ...
        'Missing or invalid annual data for %s.',ids(j));
    Y(:,j) = r.Total;
end
Z = log(Y);
% Holdout starts in 2011. Tuning only sees the training period.
train = Z(1:21,:);
[trainJoint,lambdaJoint] = tuneModel(train,'joint');
[trainSeparate,lambdaSeparate] = tuneModel(train,'separate');
jointLog = forecastModel(trainJoint,train,10);
separateLog = forecastModel(trainSeparate,train,10);
actual = Y(22:end,:);
joint = exp(jointLog); separate = exp(separateLog);
naive = repmat(Y(21,:),10,1);
jointMAE = mean(abs(joint-actual),1)';
separateMAE = mean(abs(separate-actual),1)';
naiveMAE = mean(abs(naive-actual),1)';
scores = table(ids',jointMAE,separateMAE,naiveMAE, ...
    sqrt(mean((joint-actual).^2,1))',sqrt(mean((separate-actual).^2,1))', ...
    'VariableNames',{'ISO','JointMAE','SeparateMAE','NaiveMAE','JointRMSE','SeparateRMSE'});
writetable(scores,fullfile(out,'validation.csv'));
holdout = table();
for j=1:numel(ids)
    holdout = [holdout; table(repmat(ids(j),10,1),years(22:end),actual(:,j), ...
        joint(:,j),separate(:,j),naive(:,j), ...
        'VariableNames',{'ISO','Year','ActualMt','JointMt','SeparateMt','NaiveMt'})]; %#ok<AGROW>
end
writetable(holdout,fullfile(out,'holdout.csv'));
% Exploratory paired loss comparison, with adjacent years grouped in pairs.
% Sign flips require exchangeable, approximately independent block differences.
lossJoint = mean(abs(jointLog-log(actual)),2);
lossSeparate = mean(abs(separateLog-log(actual)),2);
lossDifference = lossSeparate-lossJoint;
blockDifference = sum(reshape(lossDifference,2,5),1);
signs = 2*(dec2bin(0:31,5)-'0')-1;
nullLoss = signs*blockDifference';
observedLoss = sum(blockDifference);
pForecast = mean(nullLoss>=observedLoss-1e-12);
% Correlation of annual log growth, excluding the global aggregate.
growth = diff(Z);
[R,sync,pSync] = syncTest(growth,9999,73);
[~,syncPre2020,pSyncPre2020] = syncTest(growth(1:end-1,:),9999,73);
% Final models and projections use all available observations.
[finalJoint,lambdaJointFull] = tuneModel(Z,'joint');
[finalSeparate,lambdaSeparateFull] = tuneModel(Z,'separate');
futureYears = (2021:2050)';
jointFuture = exp(forecastModel(finalJoint,Z,30));
separateFuture = exp(forecastModel(finalSeparate,Z,30));
future = table();
for j=1:numel(ids)
    future = [future; table(repmat(ids(j),30,1),futureYears,jointFuture(:,j),separateFuture(:,j), ...
        'VariableNames',{'ISO','Year','JointMtCO2','SeparateMtCO2'})]; %#ok<AGROW>
end
writetable(future,fullfile(out,'forecasts.csv'));
corrTable = array2table(R,'VariableNames',cellstr(ids),'RowNames',cellstr(ids));
writetable(corrTable,fullfile(out,'growth_correlations.csv'),'WriteRowNames',true);
settings = table(["Joint";"Separate"],[lambdaJoint;lambdaSeparate], ...
    [lambdaJointFull;lambdaSeparateFull],'VariableNames',{'Model','TrainingLambda','FullLambda'});
writetable(settings,fullfile(out,'model_settings.csv'));
summary = table(sync,pSync,syncPre2020,pSyncPre2020,mean(lossJoint),mean(lossSeparate), ...
    mean(lossDifference),pForecast,'VariableNames',{'MeanSquaredCorrelation','SyncP', ...
    'Pre2020MeanSquaredCorrelation','Pre2020SyncP','JointLogMAE','SeparateLogMAE', ...
    'LogMAEImprovement','BlockSignFlipP'});
writetable(summary,fullfile(out,'summary.csv'));
save(fullfile(out,'models.mat'),'finalJoint','finalSeparate','ids','R','scores','summary', ...
    'future','holdout','settings','lossDifference');
makePlots(out,ids,R,holdout,scores);
writeReport(out,scores,summary);
disp(scores); disp(summary);
fprintf('International analysis saved in %s\n',out);
end

function [best,lambda] = tuneModel(Z,kind)
lambdas = [0.001 0.01 0.1 1 10];
origins = [12 15 18];
loss = zeros(size(lambdas));
for k=1:numel(lambdas)
    for origin=origins
        m = fitModel(diff(Z(1:origin,:),1,1),lambdas(k),kind);
        p = forecastModel(m,Z(1:origin,:),3);
        err = p-Z(origin+1:origin+3,:);
        loss(k) = loss(k)+mean(err.^2,'all');
    end
end
[~,i] = min(loss); lambda = lambdas(i);
best = fitModel(diff(Z,1,1),lambda,kind);
end

function model = fitModel(G,lambda,kind)
X = G(1:end-1,:); Y = G(2:end,:);
xm=mean(X,1); xs=std(X,0,1); xs(xs<eps)=1;
ym=mean(Y,1); ys=std(Y,0,1); ys(ys<eps)=1;
X=(X-xm)./xs; Y=(Y-ym)./ys;
learners = cell(1,size(Y,2));
for j=1:size(Y,2)
    if kind=="joint", cols=1:size(X,2); else, cols=j; end
    learners{j} = fitrlinear(X(:,cols),Y(:,j),'Learner','leastsquares', ...
        'Regularization','ridge','Lambda',lambda,'Solver','bfgs');
end
model=struct('Kind',kind,'Learners',{learners},'XMean',xm,'XSD',xs,'YMean',ym,'YSD',ys);
end

function P = forecastModel(model,Z,h)
state=Z(end,:)-Z(end-1,:); level=Z(end,:);
P=zeros(h,size(Z,2));
for t=1:h
    x=(state-model.XMean)./model.XSD;
    growth=zeros(size(state));
    for j=1:numel(state)
        if model.Kind=="joint", cols=1:numel(state); else, cols=j; end
        growth(j)=model.YMean(j)+model.YSD(j)*predict(model.Learners{j},x(:,cols));
    end
    level=level+growth; P(t,:)=level; state=growth;
end
end

function [R,stat,p] = syncTest(G,B,seed)
% Circular shifts retain each series' values and circular autocorrelation.
% Interpretation requires stationarity under circular shifts.
R=corrcoef(G); mask=triu(true(size(R)),1);
stat=mean(R(mask).^2);
stream=RandStream('mt19937ar','Seed',seed);
exceed=0;
for b=1:B
    shifted=G;
    offsets=randi(stream,size(G,1),1,size(G,2))-1;
    for j=1:size(G,2), shifted(:,j)=circshift(G(:,j),offsets(j)); end
    C=corrcoef(shifted);
    exceed=exceed+(mean(C(mask).^2)>=stat-1e-12);
end
p=(exceed+1)/(B+1);
end

function makePlots(out,ids,R,holdout,scores)
f=figure('Visible','off','Color','w');
imagesc(R,[-1 1]); axis image; colorbar;
xticks(1:numel(ids)); yticks(1:numel(ids));
xticklabels(ids); yticklabels(ids);
title('Correlation of annual log emissions growth, 1991-2020');
for i=1:numel(ids)
    for j=1:numel(ids)
        text(j,i,sprintf('%.2f',R(i,j)),'HorizontalAlignment','center', ...
            'BackgroundColor','w','Margin',1);
    end
end
exportgraphics(f,fullfile(out,'growth_correlations.png'),'Resolution',150); close(f);
f=figure('Visible','off','Color','w'); layout=tiledlayout(3,2);
for j=1:numel(ids)
    r=holdout(holdout.ISO==ids(j),:);
    ax=nexttile(layout); hold(ax,'on'); grid(ax,'on');
    plot(ax,r.Year,r.ActualMt,'k','LineWidth',1.6,'DisplayName','Actual');
    plot(ax,r.Year,r.JointMt,'LineWidth',1.5,'DisplayName','Joint');
    plot(ax,r.Year,r.SeparateMt,'--','LineWidth',1.5,'DisplayName','Separate');
    title(ax,ids(j)); xlabel(ax,'Year'); ylabel(ax,'Mt CO2/year');
    if j==1, legend(ax,'Location','best'); end
end
title(layout,'2011-2020 holdout forecasts');
exportgraphics(f,fullfile(out,'holdout_comparison.png'),'Resolution',150); close(f);
f=figure('Visible','off','Color','w');
bar([scores.JointMAE,scores.SeparateMAE,scores.NaiveMAE]);
xticklabels(ids); ylabel('MAE (Mt CO2/year)'); grid on;
legend('Joint','Separate','Last value','Location','best');
title('Holdout forecast errors');
exportgraphics(f,fullfile(out,'validation_errors.png'),'Resolution',150); close(f);
end

function writeReport(out,scores,S)
fid=fopen(fullfile(out,'report.md'),'w','n','UTF-8');
assert(fid~=-1); cleanup=onCleanup(@() fclose(fid)); %#ok<NASGU>
fprintf(fid,'# International emissions analysis\n\n');
fprintf(fid,'The joint model predicts each country from the previous year of growth in all five countries. The separate model uses only its own previous growth. Both use ridge regression with a penalty selected on earlier expanding windows.\n\n');
fprintf(fid,'## Results\n\n| Country | Joint MAE | Separate MAE | Last-value MAE |\n|---|---:|---:|---:|\n');
for j=1:height(scores)
    fprintf(fid,'| %s | %.1f | %.1f | %.1f |\n',scores.ISO(j),scores.JointMAE(j),scores.SeparateMAE(j),scores.NaiveMAE(j));
end
fprintf(fid,'\nErrors are in Mt CO2 per year on the 2011-2020 holdout.\n\n');
fprintf(fid,'The mean squared pairwise growth correlation is %.3f. The circular shift p value is %.4f. Excluding 2020 gives %.3f and p = %.4f.\n\n', ...
    S.MeanSquaredCorrelation,S.SyncP,S.Pre2020MeanSquaredCorrelation,S.Pre2020SyncP);
fprintf(fid,'Mean absolute log error is %.4f for the joint model and %.4f for the separate model. The one-sided block sign-flip p value for joint improvement is %.4f.\n\n', ...
    S.JointLogMAE,S.SeparateLogMAE,S.BlockSignFlipP);
fprintf(fid,'## Interpretation and limits\n\n');
fprintf(fid,'The correlation test compares observed alignment with independent circular shifts of each growth series. It assumes circular stationarity. The forecast comparison uses five two-year blocks and assumes block loss differences are approximately independent and symmetric under the null. Both are exploratory with this short record. Shared economic shocks, energy prices and policy changes can create dependence. Neither test measures the causal effect or benefits of international cooperation. Evaluating cooperation requires policy, cost or intervention data.\n');
fprintf(fid,'\n## What the results suggest\n\nThe joint model reduced mean absolute log error by %.1f%% relative to the separate model on this one holdout. The one-sided block sign-flip result is exploratory because it uses only five blocks. This is evidence about prediction under the stated assumptions. It does not estimate the impact of cooperation.\n\nTo evaluate a specific cooperation policy, collect dates of participation, policy intensity, energy prices and trade exposure. Compare emissions changes in participating and comparable nonparticipating countries, checking pre-policy trends and spillovers.\n',100*S.LogMAEImprovement/S.SeparateLogMAE);
end

