function [F,G,R] = ev_opt_eval(T,Q,kind)
%EV_OPT_EVAL  评估设计。F：[平均损耗 % | 体积 L | 成本 美元]（都越小越好）；G：违反限制的程度（0 = 合格）；R：详细结果
% kind='ANN'/'GPR' 用 AI 预测；'SIM' 直接用 Simulink 仿真
n=height(T); p=size(Q.pts,1); K=repelem((1:n)',p); W=T(K,:); W.speed=repmat(Q.pts(:,1),n,1); W.torque=repmat(Q.pts(:,2),n,1);
V=cellfun(@(d,c)ev_cost_volume(d,c),T.dev,num2cell(T.nCap)); D=cellfun(@ev_devices,Q.dev,'UniformOutput',false); TjMax=cellfun(@(s)s.TjMax,D); [~,di]=ismember(T.dev,Q.dev); TjM=reshape(TjMax(di),[],1);
if strcmp(kind,'SIM')
    Y=nan(n*p,6); q=table2struct(W); parfevalOnAll(@()Simulink.sdi.clear,0);   % 每代清理一次波形缓存，避免占满硬盘
    parfor k=1:n*p, r=ev_point(q(k)); if r.ok && r.valid, Y(k,:)=[r.eff r.TjT r.TjD r.THDi r.IcapRms r.dVdcPct]; end, end
    ok=~isnan(Y(:,1)); g=struct('Tj',0,'Icap',0,'THD',0);
else
    Y=ev_loss_correct(ev_ml_predict(kind,W),W); ok=opOK(W,Q); g=Q.margin;          % 电压够不够可直接用公式判断，不需要 AI
end
sh=@(v)reshape(v,p,n)'; eff=sh(Y(:,1)); Tj=sh(max(Y(:,2),Y(:,3))); THD=sh(Y(:,4)); Ic=sh(Y(:,5)); rip=sh(Y(:,6)); ok=sh(ok);
Icm=reshape([V.IcapMax],[],1); w=Q.pts(:,3)'; Po=(Q.pts(:,1).*Q.pts(:,2))'; w=w/sum(w); Pin=Po./(eff/100); u=w>0;
R=T; R.eff=100*sum(w(u).*Po(u))./sum(w(u).*Pin(:,u),2); R.volume=reshape([V.volume],[],1); R.cost=reshape([V.cost],[],1);
R.TjPeak=max(Tj,[],2); R.THDmax=max(THD,[],2); R.IcapUse=100*max(Ic,[],2)./Icm; R.rip=max(rip,[],2);
G=max(0,(R.TjPeak+g.Tj)./TjM-1)+max(0,R.IcapUse/100*(1+g.Icap)-1)+max(0,R.THDmax*(1+g.THD)/Q.thdMax-1)+max(0,R.rip/Q.ripMax-1)+sum(~ok,2);
if Q.ver>=2, [R.dvdt,R.Vpk,g2]=ev_opt_gate(T,Q); G=G+g2; end
bad=isnan(G)|isnan(R.eff); G(bad)=5+sum(~ok(bad,:),2); R.eff(bad)=0; R.G=G; F=[100-R.eff R.volume R.cost];
if Q.ver>=2, R.costMotor=Q.motCost*max(0,T.Lscale-1); R.volMotor=Q.motVol*max(0,T.Lscale-1); F(:,2)=F(:,2)+R.volMotor; F(:,3)=F(:,3)+R.costMotor; end   % volume、cost 只含逆变器，电机部分单列
end
function ok=opOK(W,Q)
% 每个 (器件,调制,电感) 组合在各工况下是否有可行工作点。先按电感 0.01 一格算好，取两侧都可行才算可行
persistent C; if isempty(C), C=containers.Map; end
n=height(W); ok=true(n,1); l=floor((W.Lscale-0.7)*100+1e-9);
for k=1:n
    if ~strcmp(W.mod{k},'SPWM') && ~(W.torque(k)>=300 || W.speed(k)>=11000), continue, end
    b=true; for i=l(k):min(l(k)+1,80)
        key=sprintf('%s_%s_%d_%d_%d',W.dev{k},W.mod{k},i,round(W.speed(k)),round(W.torque(k)));
        if ~isKey(C,key), C(key)=one(W.dev{k},W.mod{k},0.7+i/100,W.speed(k),W.torque(k)); end
        b=b&&C(key); end
    ok(k)=b;
end
end
function b=one(dev,mod,L,n,T)
D=ev_devices(dev); if D.VCES<=750, v=400; elseif D.VCES<=1200, v=800; else, v=1000; end
[~,b]=ev_params(ev_case('Vdc',v,'dev',dev,'mod',mod,'speed',n,'torque',T,'Lscale',L,'fsw',20e3+20e3*strcmp(D.type,'MOSFET')));     % 取该器件的最高开关频率，是最严格的情况
end
