function R = ev_design(dev,nCap,varargin)
%EV_DESIGN  计算一个设计方案的效率、体积和成本，并检查是否可行。
%  R = ev_design('sic1200',5,'mod','SVPWM','fsw',10e3,'speed',4000,'torque',320)
% nCap 决定母线电容；其他参数与 ev_case 相同
D=ev_devices(dev); if D.VCES<=750, Vdc=400; elseif D.VCES<=1200, Vdc=800; else, Vdc=1000; end
V=ev_cost_volume(dev,nCap);
C=ev_case('Vdc',Vdc,'dev',dev,'Cdc',V.Cdc,varargin{:});
if strcmp(C.load,'PMSM'), M=ev_motor(C.Vdc,C.Prated); f1=C.speed/60*M.p; else, f1=C.f1; end
if C.fsw<12*f1   % 每个电周期的开关次数太少时电流环会失稳，结果无效（已验证 12.5 可用、5 会失稳）
    R=V; R.ok=false; R.feasible=false; R.msg=sprintf('开关频率 %g Hz 低于基波 %g Hz 的 12 倍',C.fsw,f1); return
end
R=ev_run(C,'A'); for f=fieldnames(V)', R.(f{1})=V.(f{1}); end
if ~R.ok, R.feasible=false; return, end
R.dVdcPct=100*R.dVdc/Vdc;
R.capOK=R.IcapRms<=V.IcapMax; R.ripOK=R.dVdcPct<=10;   % 母线电压峰峰值不超过 10% [假设]
R.feasible=R.TjOK && R.capOK && R.ripOK;
end
