function S = dc_sim(args,o)
%DC_SIM  用正式的模型 A 跑一次长仿真，逐个基波周期统计直流分量。不改模型，只改传入的参数 P。
% args：ev_case 的参数。o 的字段（都可省略）：
%   T    仿真时长 s（默认 0.2）      Tj   结温（默认 [80 80]，固定）
%   loop 0 = 关掉角度闭环（把控制器里的 P.Tmax 设成极大，角度增量为 0）
%   gain 角度闭环增益相对正式值的倍数（P.Tmax 只用在这个增益里）
%   nd   死区步数                    x0   [id0 iq0 delta0] 初始状态
d=struct('T',0.2,'Tj',[80 80],'loop',1,'gain',1,'nd',[],'x0',[]); for f=fieldnames(o)', d.(f{1})=o.(f{1}); end
C=ev_case(args{:}); f1=C.speed/60*4; nc=2*round(d.T*f1/2); C.nSettle=nc-2; C.nMeas=2; [P,ok,msg]=ev_params(C,d.Tj); assert(ok,msg);
if ~d.loop, P.Tmax=1e12; end, P.Tmax=P.Tmax/d.gain; if ~isempty(d.nd), P.nd=d.nd; end
if ~isempty(d.x0), P.id0=d.x0(1); P.iq0=d.x0(2); P.delta0=d.x0(3); k0=[0;-2*pi/3;2*pi/3]; P.i0=P.id0*cos(k0)-P.iq0*sin(k0); end
mdl='EV_ModelA_PMSM'; if ~bdIsLoaded(mdl), load_system(mdl); end
in=Simulink.SimulationInput(mdl); in=in.setVariable('P',P); out=sim(in); y=ev_logA(out); clear out; Simulink.sdi.clear;
N=round(1/P.f1/P.Ts); K=floor((size(y,1)-1)/N); c=C; c.nMeas=1; S=struct('args',{args},'o',d,'f1',P.f1,'Ts',P.Ts,'x0',[P.id0 P.iq0 P.delta0]);
for k=1:K, q=y((k-1)*N+1:k*N+1,:); S.dc(k,:)=mean(q(1:N,1:3)); r=ev_metrics(q,P,c); S.m(k)=r; end
S.t=(1:K)'*1e3/P.f1; S.D=max(abs(S.dc),[],2); S.first=single(y(1:2*N,1:9)); S.last=single(y(end-2*N:end-1,1:9)); 
i=y(2*floor(K/2)*N+1,1:3); S.xe=[2/3*(i*[1;-.5;-.5]) 2/3*(i*[0;1;-1])*sqrt(3)/2];       % 偶数个周期末（电角度 0）的 id、iq
end
