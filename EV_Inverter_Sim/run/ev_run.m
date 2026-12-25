function [R,out] = ev_run(C,which,Tj0)
%EV_RUN  运行一个工况。R = ev_run(ev_case(...),'A')，which = 'A' 纯 Simulink，'B' Simscape Electrical
% 结温用迭代求稳态：先估结温 -> 仿真损耗 -> 更新结温，直到变化 < 1 K
if nargin<2, which='A'; end
D=ev_devices(C.dev); Tj=[1 1]*(C.Tf+35); if nargin>2, Tj=Tj0; end
R=[]; out=[];
if which=='A', mdl=['EV_ModelA_' C.load]; else, mdl=['EV_ModelB_' C.load '_' D.type]; end
if ~bdIsLoaded(mdl), load_system(mdl); end
base=struct('model',which,'Vdc',C.Vdc,'dev',C.dev,'mod',C.mod,'load',C.load,'fsw',C.fsw,'speed',C.speed,'torque',C.torque);
for it=1:C.maxTjIter
    [P,ok,msg]=ev_params(C,Tj);
    if ~ok, R=base; R.ok=false; R.msg=msg; return, end
    in=Simulink.SimulationInput(mdl); in=in.setVariable('P',P);
    out=sim(in); 
    if which=='A', y=ev_logA(out); else, y=ev_logB(out,P,C); end
    r=ev_metrics(y,P,C);
    if D.isMos, Tn=[1 1]*(C.Tf+D.RthT*r.Ploss/6/1);
    else, Tn=C.Tf+[D.RthT*(r.PcondT+r.Pon+r.Poff) D.RthD*(r.PcondD+r.Prec)]/6; end
    if D.np>1, Tn=C.Tf+(Tn-C.Tf)/D.np; end
    done=max(abs(Tn-Tj))<1; Tj=min(Tn,250); if done, break, end
end
R=base; for f=fieldnames(r)', R.(f{1})=r.(f{1}); end
R.TjT=Tj(1); R.TjD=Tj(2); R.TjOK=max(Tj)<=D.TjMax; R.VceOver=C.Vdc+D.Lmod*D.didt; R.iter=it; R.ok=true; R.msg='';
out=struct('y',y,'P',P);
end
