function d = pcb_modulator(t,P)
%#codegen
% 单片机的调制程序：每个 PWM 周期更新一次占空比。M = 相电压峰值 /（母线电压一半）
k=[0;-2*pi/3;2*pi/3]; u=P.M*cos(2*pi*P.f1*t+k); d=zeros(3,1);
switch P.modid
    case 1, d=0.5+0.5*u;                                   % SPWM
    case 2, d=0.5+0.5*(u-(max(u)+min(u))/2);               % SVPWM
    otherwise, d=P.dfix(:);                                % 固定占空比
end
d=min(max(d,0),P.dmax);
end
