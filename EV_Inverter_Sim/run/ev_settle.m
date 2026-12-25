function n = ev_settle(varargin)
%EV_SETTLE  短仿真在统计前要跳过的基波周期数：至少 3 ms 且至少 30 个开关周期，避开启动瞬态
C=ev_case(varargin{:});
if strcmp(C.load,'PMSM'), M=ev_motor(C.Vdc,C.Prated); f1=C.speed/60*M.p; else, f1=C.f1; end
n=max(1,ceil(max(3e-3,30/C.fsw)*f1));
end
