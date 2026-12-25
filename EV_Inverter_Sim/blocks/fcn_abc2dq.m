function [vd,vq] = abc2dq(vp,th)
%#codegen
% 桥臂电压 -> dq 电压（零序在变换中自动消去）
k=[0;-2*pi/3;2*pi/3]; vd=2/3*sum(cos(th+k).*vp); vq=-2/3*sum(sin(th+k).*vp);
end
