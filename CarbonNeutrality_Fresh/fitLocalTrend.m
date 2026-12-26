function model = fitLocalTrend(y)
%FITLOCALTREND Gaussian local linear trend on log emissions.
% State = [log level; annual slope]. Noise SDs estimated by likelihood.
y = y(:);
assert(numel(y)>=8 && all(isfinite(y) & y>0), 'Need at least 8 positive observations.');
z = log(y);
options = optimset('Display','off','MaxIter',1500,'MaxFunEvals',4000);
starts = log([0.03 0.02 0.005; 0.01 0.04 0.001]);
best = Inf;
for j=1:size(starts,1)
    [p,f,flag] = fminsearch(@(p) likelihood(p,z),starts(j,:),options);
    if f<best
        best=f; bestP=p; bestFlag=flag;
    end
end
[~,x,P,sd] = likelihood(bestP,z);
model=struct('state',x,'cov',P,'sd',sd,'nll',best,'exitflag',bestFlag,'damping',0.85);
end

function [nll,x,P,sd] = likelihood(p,z)
% Bound standard deviations for numerical stability.
lo=log([1e-5 1e-5 1e-6]); hi=log([1 1 0.2]);
if any(p<lo | p>hi)
    nll=1e8+sum(max(lo-p,0).^2+max(p-hi,0).^2)*1e5;
    x=[]; P=[]; sd=[]; return
end
sd=exp(p);
F=[1 1;0 0.85]; H=[1 0]; Q=diag(sd(2:3).^2); R=sd(1)^2;
x=[z(1);0]; P=diag([1 0.01]); nll=0;
for t=2:numel(z)
    xp=F*x; Pp=F*P*F'+Q;
    e=z(t)-H*xp; S=H*Pp*H'+R;
    nll=nll+0.5*(log(2*pi*S)+e^2/S);
    K=Pp*H'/S; x=xp+K*e;
    % Joseph covariance update maintains positive semidefiniteness.
    A=eye(2)-K*H; P=A*Pp*A'+K*R*K'; P=(P+P')/2;
end
end
