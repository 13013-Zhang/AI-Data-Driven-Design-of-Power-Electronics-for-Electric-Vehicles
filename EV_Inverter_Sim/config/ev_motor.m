function M = ev_motor(Vdc,Prated)
%EV_MOTOR  代表性内置式永磁同步电机 (IPMSM)。
% 这不是某一款量产电机：数值按 400 V / 150 kW / 320 Nm / 4500 rpm 的典型主驱指标设计，
% 其他电压按"同一铁心、改变匝数"缩放： 磁链 ~ V，电感和电阻 ~ V^2/P。
kv = Vdc/400; kp = Prated/150e3;
M.p   = 4;
M.lam = 0.075*kv;
M.Ld  = 0.11e-3*kv^2/kp;
M.Lq  = 0.26e-3*kv^2/kp;
M.Rs  = 8e-3*kv^2/kp;
M.Imax = 620*kp/kv;      % 相电流峰值上限 A
M.Tpk = 320*kp; M.nbase = 4500;
end
