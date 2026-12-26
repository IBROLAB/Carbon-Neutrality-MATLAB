function [medianY,lowerY,upperY] = forecastLocalTrend(model,h)
%FORECASTLOCALTREND Median and conditional 95% prediction intervals.
assert(isscalar(h) && h>=1 && h==floor(h));
F=[1 1;0 model.damping]; H=[1 0]; Q=diag(model.sd(2:3).^2); R=model.sd(1)^2;
x=model.state; P=model.cov;
medianY=zeros(h,1); lowerY=medianY; upperY=medianY;
for k=1:h
    x=F*x; P=F*P*F'+Q;
    mu=H*x; sigma=sqrt(max(H*P*H'+R,0));
    medianY(k)=exp(mu); lowerY(k)=exp(mu-1.95996398454*sigma);
    upperY(k)=exp(mu+1.95996398454*sigma);
end
end
