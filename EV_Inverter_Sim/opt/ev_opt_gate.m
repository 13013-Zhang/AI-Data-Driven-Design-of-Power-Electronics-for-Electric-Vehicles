function [dvdt,Vpk,G] = ev_opt_gate(T,Q)
%EV_OPT_GATE  由门极电阻估算开关时的电压变化速度 (kV/us) 和关断电压尖峰 (V)，并检查限制。G = 违反程度（0 = 合格）
% dv/dt 上限 = 0.8*Vdc/上升时间下限（10%-90%）。上升时间取自 NEMA MG1 Part 31（工业变频电机），不是某一款车用电机的指标。
% [表] 手册额定门极电阻下的值，取 25 度（最快）； [图] 曲线读数； [假设] 没有公开来源
n=height(T); dvdt=zeros(n,1); Vpk=dvdt; G=dvdt;
for k=1:n
    dv=T.dev{k}; D=ev_devices(dv); on=D.RgOn*T.RgOnX(k); of=D.RgOff*T.RgOffX(k);
    if D.VCES<=750, Vdc=400; elseif D.VCES<=1200, Vdc=800; else, Vdc=1000; end
    Ipk=620*400/Vdc;                                     % 电机最大相电流峰值，见 ev_motor
    sOn=(D.RgOn+D.RgInt)/(on+D.RgInt); sOf=(D.RgOff+D.RgInt)/(of+D.RgInt);   % 速度与门极总电阻成反比 [假设]
    switch dv                                            % v0：dv/dt kV/us [表]； tf：电流下降时间 s [表]
    case 'igbt750',  v0=3.1;  di=0.8*450/0.04e-6;
    case 'sic750',   v0=4.46; di=0.8*430/58e-9;
    case 'igbt1200', v0=3.3;  di=0.8*250/0.10e-6;
    case 'sic1200',  v0=7.3;  di=0.8*400/64e-9;
    case 'igbt1700', v0=3.0;  di=D.didt;                 % 只有 150 度的 dv/dt；di/dt 用开通值代替 [假设]
    case 'sic1700',  v0=NaN;  di=20e9;                   % 图 29、图 27
    end
    if strcmp(dv,'sic1700')                              % 图 29：500 A、900 V、25 度
        r=[0 .5 1 1.5 2 3 4 5]; a=interp1(r,[57.5 42 34 28.5 24.3 19 15 11.7],on,'pchip',NaN); b=interp1(r,[47.5 35 28 24 20.7 16.5 13.5 11.7],of,'pchip',NaN);
        if on>5, a=11.7*(5+D.RgInt)/(on+D.RgInt); end, if of>5, b=11.7*(5+D.RgInt)/(of+D.RgInt); end
    else, a=v0*sOn; b=v0*sOf;                            % 手册没给开通 dv/dt，按与关断相同处理 [假设]
    end
    dvdt(k)=max(a,b); Ls=D.Lmod+12e-9;                   % 换流回路电感 = 模块 [表] + 母排和电容 12 nH [假设，使 HybridPACK 与手册测试条件 20 nH 一致]
    Vpk(k)=Vdc+Ls*di*sOf*max(1,Ipk/D.Iref);              % 尖峰
    G(k)=max(0,dvdt(k)*1e9/(0.8*Vdc/Q.trMin)-1)+max(0,Vpk(k)/(0.9*D.VCES)-1);   % 尖峰不超过耐压的 90% [假设]
end
end
