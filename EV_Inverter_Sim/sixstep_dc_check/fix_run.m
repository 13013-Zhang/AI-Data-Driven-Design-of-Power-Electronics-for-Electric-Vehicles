function R = fix_run(args,Tsim)
%FIX_RUN  六步方波的正确稳态：角度固定不变，微调到平均转矩等于指令，等直流分量衰减完再统计 4 个周期。
% 结温用和 ev_run 相同的公式迭代。其他参数、模型、统计方法都和正式结果一样。
C=ev_case(args{:}); C.nMeas=4; D=ev_devices(C.dev); f1=C.speed/60*4; C.nSettle=ceil(Tsim*f1); Tj=[80 80]; x=[]; gT=[];
mdl='EV_ModelA_PMSM'; if ~bdIsLoaded(mdl), load_system(mdl); end
for it=1:5
    [P,ok,msg]=ev_params(C,Tj); assert(ok,msg); P.Tmax=1e12;                 % 角度增量为 0
    if isempty(x), M=ev_motor(C.Vdc,C.Prated); M.Ld=M.Ld*C.Lscale; M.Lq=M.Lq*C.Lscale; d0=P.delta0; V=2/pi*C.Vdc; del=d0; gT=(Tq(M,P,V,d0+1e-3)-Tq(M,P,V,d0-1e-3))/2e-3; x=[P.id0 P.iq0]; end
    P.delta0=del; P.id0=x(1); P.iq0=x(2);
    in=Simulink.SimulationInput(mdl); in=in.setVariable('P',P); out=sim(in); y=ev_logA(out); clear out; Simulink.sdi.clear;
    r=ev_metrics(y,P,C); N=round(1/P.f1/P.Ts); D1=max(abs(mean(y(end-N:end-1,1:3))));
    K=floor((size(y,1)-1)/N); i=y(K*N+1,1:3); x=[2/3*(i*[1;-.5;-.5]) 2/3*(i*[0;1;-1])*sqrt(3)/2];
    if D.isMos, Tn=[1 1]*(C.Tf+D.RthT*r.Ploss/6); else, Tn=C.Tf+[D.RthT*(r.PcondT+r.Pon+r.Poff) D.RthD*(r.PcondD+r.Prec)]/6; end
    if D.np>1, Tn=C.Tf+(Tn-C.Tf)/D.np; end
    eT=C.torque-r.Te; done=max(abs(Tn-Tj))<0.5 && abs(eT)<0.002*C.torque && D1<0.003*r.I1pk; Tj=Tn; if done, break, end, del=del+eT/gT;
end
R=struct('Vdc',C.Vdc,'dev',C.dev,'mod',C.mod,'load',C.load,'fsw',C.fsw,'speed',C.speed,'torque',C.torque); for f=fieldnames(r)', R.(f{1})=r.(f{1}); end
R.TjT=Tj(1); R.TjD=Tj(2); R.TjOK=max(Tj)<=D.TjMax; R.dcMax=D1; R.iter=it; R.done=done; R.delta0=d0; R.delta=del; R.y=single(y(end-2*N:end-1,1:9)); R.Ts=P.Ts;
end
function T=Tq(M,P,V,d), A=[M.Rs -P.we*M.Lq;P.we*M.Ld M.Rs]; i=A\[V*cos(d);V*sin(d)-P.we*M.lam]; T=1.5*M.p*(M.lam+(M.Ld-M.Lq)*i(1))*i(2); end
