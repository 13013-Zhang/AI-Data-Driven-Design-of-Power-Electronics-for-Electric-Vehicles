function T = ev_dataset_plan(N,seed)
%EV_DATASET_PLAN  生成训练数据的设计点。每种器件数量相同，连续参数用拉丁超立方抽样，结果可重复。
if nargin<1, N=3000; end, if nargin<2, seed=327; end
dv={'igbt750','sic750','igbt1200','sic1200','igbt1700','sic1700'}; md={'SIXSTEP','SPWM','THIPWM','SVPWM','DPWM'};
capR=[3 10;3 10;2 8;2 8;3 12;3 12]; rng(seed,'twister'); n=N/numel(dv); T=table();
assert(mod(n,5)==0,'N 必须是 30 的倍数');
for d=1:numel(dv)
    x=lhsdesign(n,7); mod_=repmat(md',n/5,1); mod_=mod_(randperm(n)); six=strcmp(mod_,'SIXSTEP');
    ig=startsWith(dv{d},'igbt'); if ig, fr=[4e3 20e3]; else, fr=[8e3 40e3]; end
    speed=1000+11000*x(:,1); speed(six)=4000+8000*x(six,1);      % 六步方波电压固定，低速不会使用
    Tmax=min(320,150e3./(speed*2*pi/60)); torque=20+(Tmax-20).*x(:,2);   % 不超过 320 Nm 和 150 kW
    lo=max(fr(1),12*speed/60*4); fsw=round(lo.*(fr(2)./lo).^x(:,3),-1);   % 对数均匀；至少为电频率的 12 倍
    nCap=capR(d,1)+min(floor((diff(capR(d,:))+1)*x(:,4)),diff(capR(d,:)));
    RgOnX=1+2*x(:,5); RgOffX=1+2*x(:,6); Lscale=0.7+0.8*x(:,7);
    T=[T;table(repmat(dv(d),n,1),mod_,fsw,nCap,RgOnX,RgOffX,Lscale,speed,torque,'VariableNames',{'dev','mod','fsw','nCap','RgOnX','RgOffX','Lscale','speed','torque'})]; %#ok<AGROW>
end
T=T(randperm(height(T)),:); T=addvars(T,(1:height(T))','Before',1,'NewVariableNames','id');
end
