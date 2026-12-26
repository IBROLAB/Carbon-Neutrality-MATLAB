function jointGrowthModel
%JOINTGROWTHMODEL Exploratory ridge VAR(1) on annual log growth.
% This is a predictive association model and cannot identify cooperation effects.
root=fileparts(mfilename('fullpath')); out=fullfile(root,'results');
H=readtable(fullfile(out,'clean_history.csv'),'TextType','string');
ids=["CHN","USA","IND","DEU","GBR"]; years=(1990:2020)';
Y=zeros(numel(years),numel(ids));
for j=1:numel(ids)
    r=sortrows(H(H.ISO==ids(j),:),'Year');
    assert(isequal(r.Year,years)); Y(:,j)=r.MtCO2;
end
G=diff(log(Y)); nTrain=20; lambda=1;
train=G(1:nTrain,:); mu=mean(train,1); scale=std(train,0,1); scale(scale==0)=1;
Z=(train-mu)./scale; X=Z(1:end-1,:); target=Z(2:end,:);
% Centered standardized data; ridge penalty applies to all slope coefficients.
intercept=mean(target,1); Xc=X-mean(X,1); Tc=target-intercept;
beta=(Xc'*Xc+lambda*eye(size(X,2)))\(Xc'*Tc);
offset=intercept-mean(X,1)*beta;
z=Z(end,:); level=log(Y(nTrain+1,:)); predicted=zeros(10,numel(ids));
for t=1:10
    z=offset+z*beta; level=level+mu+z.*scale; predicted(t,:)=exp(level);
end
actual=Y(nTrain+2:end,:); naive=repmat(Y(nTrain+1,:),10,1);
metrics=table(ids',mean(abs(predicted-actual),1)',sqrt(mean((predicted-actual).^2,1))', ...
    mean(abs(naive-actual),1)', 'VariableNames',{'ISO','RidgeMAE','RidgeRMSE','NaiveMAE'});
writetable(metrics,fullfile(out,'joint_validation.csv'));
save(fullfile(out,'joint_model.mat'),'beta','offset','mu','scale','lambda','ids'); disp(metrics);
end
