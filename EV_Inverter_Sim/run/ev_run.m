function [R,out] = ev_run(C,which,Tj0)
%EV_RUN  运行一个工况。R = ev_run(ev_case(...),'A')，which = 'A' 纯 Simulink，'B' Simscape Electrical
% 结温用迭代求稳态：先估结温 -> 仿真损耗 -> 更新结温，直到变化 < 1 K
if nargin<2, which='A'; end
D=ev_devices(C.dev); Tj=[1 1]*(C.Tf+35); if nargin>2, Tj=Tj0; end
R=[]; out=[];
if which=='A', mdl=['EV_ModelA_' C.load]; else, mdl=['EV_ModelB_' C.load '_' D.type]; end
if ~bdIsLoaded(mdl), load_system(mdl); end
base=struct('model',which,'Vdc',C.Vdc,'dev',C.dev,'mod',C.mod,'load',C.load,'fsw',C.fsw,'speed',C.speed,'torque',C.torque);
six=strcmp(C.mod,'SIXSTEP') && strcmp(C.load,'PMSM'); nIt=C.maxTjIter;
if six && nIt>1, nIt=max(nIt,10); f1=C.speed/60*4; C.nSettle=max(C.nSettle,ceil(.01*f1)); end   % 六步方波：角度环较慢，每次从上一次的终点接着算，直到转矩、直流分量和结温都稳定
for it=1:nIt
    [P,ok,msg]=ev_params(C,Tj);
    if ~ok, R=base; R.ok=false; R.msg=msg; return, end
    in=Simulink.SimulationInput(mdl); in=in.setVariable('P',P);
    out=sim(in); 
    if which=='A', y=ev_logA(out); else, y=ev_logB(out,P,C); end
    r=ev_metrics(y,P,C);
    if D.isMos, Tn=[1 1]*(C.Tf+D.RthT*r.Ploss/6/1);
    else, Tn=C.Tf+[D.RthT*(r.PcondT+r.Pon+r.Poff) D.RthD*(r.PcondD+r.Prec)]/6; end
    if D.np>1, Tn=C.Tf+(Tn-C.Tf)/D.np; end
    done=max(abs(Tn-Tj))<1; Tj=min(Tn,250);
    if six
        n=round(1/P.f1/P.Ts); z=y(end-n:end-1,:); dc=mean(z(:,1:3)); r.dcMax=max(abs(dc)); eT=C.torque-r.Te;
        i=y(end,1:3)-dc; a=angle(sum(z(:,15).*exp(-1j*P.we*(size(y,1)-1-n+(0:n-1)')*P.Ts)));
        C.x0=[2/3*(i*[1;-.5;-.5]) (i(3)-i(2))/-sqrt(3) a+eT*P.kdl/30]; r.x0=C.x0; r.dlt=a;
        done=done && abs(eT)<=.005*C.torque && r.dcMax<=.02*r.I1pk;
    end
    if done, break, end
end
R=base; for f=fieldnames(r)', R.(f{1})=r.(f{1}); end
R.TjT=Tj(1); R.TjD=Tj(2); R.TjOK=max(Tj)<=D.TjMax; R.VceOver=C.Vdc+D.Lmod*D.didt; R.iter=it; R.ok=true; R.msg='';
out=struct('y',y,'P',P);
end
