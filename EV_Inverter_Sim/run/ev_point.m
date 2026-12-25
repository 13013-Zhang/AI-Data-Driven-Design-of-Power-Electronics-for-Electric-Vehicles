function R = ev_point(q,long)
%EV_POINT  计算训练数据中的一个点。q 的字段见 ev_dataset_plan。long=true 时用更长的仿真做核对
D=ev_devices(q.dev); f1=q.speed/60*4;
a={'mod',q.mod,'fsw',q.fsw,'speed',q.speed,'torque',q.torque,'Lscale',q.Lscale,'RgOn',D.RgOn*q.RgOnX,'RgOff',D.RgOff*q.RgOffX};
nS=max(1,ceil(max(3e-3,30/q.fsw)*f1)); nM=max(1,ceil(5e-3*f1));          % 先跳过启动瞬态，再统计至少 5 ms
if nargin>1 && long, nS=ceil(0.03*f1); nM=ceil(0.03*f1); end
R=ev_design(q.dev,q.nCap,a{:},'nSettle',nS,'nMeas',nM);
if ~R.ok, R.valid=false; return, end
R.valid=isfinite(R.eff) && R.eff<100 && abs(R.Te-q.torque)<=max(0.05*q.torque,3);   % 转矩没跟上指令的点标为无效
if ~R.valid && (nargin<2 || ~long), R=ev_point(q,true); end                     % 可能还没稳定：自动用更长的仿真重算一次
end
