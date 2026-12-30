function fig_hv_wave(only)
%FIG_HV_WAVE  画高压工况的波形。数据来自 data/hv_*.mat（由 hv_wave_run 生成）。图存到 high_voltage 文件夹。
%   fig_hv_wave            画全部
%   fig_hv_wave({'D4'})    只画指定编号
%   fig_hv_wave('compare') 只画 4 张对比图
% 相电压 = 桥臂对母线负端的电压 - 三相平均值；粗线是在一个开关周期内取平均。
here=fileparts(mfilename('fullpath')); d=fullfile(here,'high_voltage'); c=af('col'); L=hv_cases; all=~nargin||isequal(only,'compare'); if ~nargin, elseif all, L=L([],:); else, L=L(ismember(L(:,1),only),:); end
for k=1:size(L,1), id=L{k,1}; if isfile(file(here,id)), one(here,d,id,c); end, end
if ~all, return, end
compare(here,d,'compare_devices','6 种器件（SVPWM，10 kHz，4000 rpm，150 Nm，模型 A）',{'D1','D2','D3','D4','D5','D6'},c);
compare(here,d,'compare_modulation','5 种调制方式（800 V SiC，10 kHz，4000 rpm，150 Nm，模型 A）',{'M1','M2','M3','D4','M4'},c);
compare(here,d,'compare_operating','800 V SiC 在不同运行条件下（模型 A）',{'D4','S1','S2','S3'},c);
modelAB(here,d,c);
end
function f=file(here,id), f=fullfile(here,'data',['hv_' id '.mat']); end
function S=load_(here,id)
S=load(file(here,id)); y=double(S.y); S.t=(0:size(y,1)-1)'*S.Ts; S.i=y(:,1:3); S.v=y(:,4:6); S.vdc=y(:,7); S.ib=y(:,8); S.Te=y(:,9);
S.ph=S.v-mean(S.v,2); n=round(S.Tc/S.Ts); S.phA=movmean(S.ph,n,'Endpoints','fill'); S.ll=S.v-S.v(:,[2 3 1]); S.llA=movmean(S.ll,n,'Endpoints','fill'); S.vA=movmean(S.v,n,'Endpoints','fill'); S.ms=S.t*1e3; S.rl=strcmp(S.C.load,'RL'); S.six=strcmp(S.C.mod,'SIXSTEP'); if S.six, S.phA=S.ph; S.llA=S.ll; S.vA=S.v; end   % 六步方波每个基波周期只切换 6 次，不取平均
end
function one(here,d,id,c)
S=load_(here,id); av='（按开关周期取平均）'; if S.six, av=''; end, nm={'U','V','W'}; N=size(S.i,1); ln='-'; xl=[0 S.ms(end)];
[f,t]=af('fig',sprintf('%s  %s：%g V，%s，%g kHz，基波 %.0f Hz，模型 %s',id,S.name,S.C.Vdc,S.C.mod,S.C.fsw/1e3,S.f1,S.model),4,2,[1250 1150]);
a=af('ax',t,'三相相电流','时间 (ms)','A'); h=plot(a,S.ms,S.i,ln,'LineWidth',1.3); co(h,c); af('leg',a,h,nm); xlim(a,xl);
a=af('ax',t,['三相相电压' av],'时间 (ms)','V'); h=plot(a,S.ms,S.phA,'LineWidth',1.5); co(h,c); af('leg',a,h,nm); xlim(a,xl);
a=af('ax',t,'U 相相电压（开关波形和平均值）','时间 (ms)','V'); h=[plot(a,S.ms,S.ph(:,1),'Color',[.62 .76 .94],'LineWidth',.4);plot(a,S.ms,S.phA(:,1),'Color',c(1,:),'LineWidth',2)]; af('leg',a,h,{'开关波形','平均值'}); xlim(a,xl); ylim(a,ylim(a)*1.12);
a=af('ax',t,'线电压 U-V（开关波形和平均值）','时间 (ms)','V'); h=[plot(a,S.ms,S.ll(:,1),'Color',[.62 .76 .94],'LineWidth',.4);plot(a,S.ms,S.llA(:,1),'Color',c(1,:),'LineWidth',2)]; af('leg',a,h,{'开关波形','平均值'}); xlim(a,xl); ylim(a,ylim(a)*1.12);
a=af('ax',t,['三相线电压' av],'时间 (ms)','V'); h=plot(a,S.ms,S.llA,'LineWidth',1.5); co(h,c); af('leg',a,h,{'U-V','V-W','W-U'}); xlim(a,xl); ylim(a,ylim(a)*1.12);
t0=S.t(round(N*.3)); w3=3*S.Tc; ti='桥臂对母线负端电压，放大 3 个开关周期（上下错开画）'; if S.six, t0=0; w3=1/S.f1; ti='桥臂对母线负端电压，1 个基波周期（上下错开画）'; end, q=S.t>=t0&S.t<=t0+w3; V=S.C.Vdc; o=[2 1 0]*1.3*V; x=(S.t(q)-t0)*1e6; a=af('ax',t,ti,'时间 (\mus)','V');
for k=1:3, plot(a,x,S.v(q,k)+o(k),'Color',c(k,:),'LineWidth',1.4); text(a,x(end)*1.015,o(k)+V/2,nm{k},'Color',[.33 .33 .33]); end, set(a,'YTick',sort([o o+V]),'YTickLabel',repmat({'0',sprintf('%g',V)},1,3)); axis(a,[0 x(end)*1.05 -.15*V 3.8*V]);
a=af('ax',t,sprintf('母线电压（峰峰值 %.2f V）',max(S.vdc)-min(S.vdc)),'时间 (ms)','V'); plot(a,S.ms,S.vdc,'Color',c(1,:),'LineWidth',.8); xlim(a,xl);
if S.rl, p=sum(S.v.*S.i,2); a=af('ax',t,sprintf('三相输出功率（平均 %.1f kW）',mean(p)/1e3),'时间 (ms)','kW'); plot(a,S.ms,movmean(p,round(S.Tc/S.Ts),'Endpoints','fill')/1e3,'Color',c(1,:),'LineWidth',1);
else, a=af('ax',t,sprintf('电机转矩（平均 %.1f Nm）',mean(S.Te)),'时间 (ms)','Nm'); plot(a,S.ms,S.Te,'Color',c(1,:),'LineWidth',.8); end, xlim(a,xl);
af('save',f,d,['wave_' id]);
% ---- 频谱 ----
[f,t]=af('fig',sprintf('%s  %s：频谱',id,S.name),1,2,[1250 380]); q=1:floor(N/round(1/S.f1/S.Ts))*round(1/S.f1/S.Ts);
Q={S.i(q,1),'U 相电流（占基波 %）';S.ll(q,1),'线电压 U-V（占基波 %）'};
for k=1:2, X=abs(fft(Q{k,1}))/numel(q)*2; fr=(0:numel(q)-1)'/(numel(q)*S.Ts)/1e3; [~,b]=min(abs(fr-S.f1/1e3)); X=100*X/X(b); u=fr>0&fr<=4.5/S.Tc/1e3; a=af('ax',t,Q{k,2},'频率 (kHz)','%'); stem(a,fr(u),X(u),'Marker','none','Color',c(1,:),'LineWidth',1.1);
    v=X(u&fr>1.5*S.f1/1e3); ylim(a,[0 max(v)*1.15]); xlim(a,[0 4.5/S.Tc/1e3]); subtitle(a,'基波为 100%，超出上边界','FontSize',8.5,'Color',[.4 .4 .4]); end
af('save',f,d,['spectrum_' id]);
end
function co(h,c), for k=1:numel(h), h(k).Color=c(k,:); end, end
function compare(here,d,n,s,ids,c)
ids=ids(cellfun(@(x) isfile(file(here,x)),ids)); m=numel(ids); [f,t]=af('fig',[s '；三相图中蓝 U、橙 V、绿 W'],m,4,[1500 215*m+60]);
for k=1:m
    S=load_(here,ids{k}); g=S.t<=1/S.f1; x=S.ms(g); u=''; if k==m, u='时间 (ms)'; end, sh=S.name; if strcmp(ids{k},'D4'), if contains(n,'mod'), sh='SVPWM'; elseif contains(n,'oper'), sh='基准：150 Nm'; end, end, sh=regexprep(sh,'^800 V SiC，','');
    a=af('ax',t,sprintf('%s：相电流，THD %.2f%%',sh,S.R.THDi),u,'A'); h=plot(a,x,S.i(g,:),'LineWidth',1.1); co(h,c); xlim(a,x([1 end]));
    a=af('ax',t,'U 相桥臂电压（平均值）',u,'V'); plot(a,x,S.vA(g,1),'Color',c(1,:),'LineWidth',1.4); axis(a,[x([1 end])' 0 S.C.Vdc*1.03]);
    a=af('ax',t,'三相相电压（平均值）',u,'V'); h=plot(a,x,S.phA(g,:),'LineWidth',1.1); co(h,c); xlim(a,x([1 end]));
    a=af('ax',t,'线电压 U-V（开关波形和平均值）',u,'V'); plot(a,x,S.ll(g,1),'Color',[.62 .76 .94],'LineWidth',.4); plot(a,x,S.llA(g,1),'Color',c(1,:),'LineWidth',1.6); xlim(a,x([1 end])); ylim(a,[-1.1 1.1]*S.C.Vdc);
end
af('save',f,d,n);
end
function modelAB(here,d,c)
P={'D1','B1','400 V IGBT';'D4','B2','800 V SiC'}; if ~all(cellfun(@(x) isfile(file(here,x)),P(:,1:2)),'all'), return, end
[f,t]=af('fig','模型 A（纯 Simulink）和模型 B（Simscape）的同一工况',2,3,[1500 640]);
for k=1:2
    A=load_(here,P{k,1}); B=load_(here,P{k,2}); T=1/A.f1; n=round(T/A.Ts); w=exp(-2j*pi*A.f1*(0:n-1)'*A.Ts); an=@(S) angle(sum(S.i(end-n+1:end,1).*w)); s=round((an(B)-an(A))/(2*pi)*n);   % 按基波相位对齐
    q=(1:n)'; ia=circshift(A.i(end-n+1:end,:),-s); ib=B.i(end-n+1:end,:); x=q*A.Ts*1e3; va=circshift(A.llA(end-n+1:end,1),-s); vb=B.llA(end-n+1:end,1); m=round(A.Tc/A.Ts); r=m:n-m;
    a=af('ax',t,[P{k,3} '：U 相电流'],'时间 (ms)','A'); h=[plot(a,x,ia(:,1),'Color',c(1,:),'LineWidth',2.4);plot(a,x,ib(:,1),'--','Color',c(2,:),'LineWidth',1.2)]; af('leg',a,h,{'模型 A','模型 B'}); xlim(a,x([1 end]));
    a=af('ax',t,[P{k,3} '：两个模型的电流差'],'时间 (ms)','A'); plot(a,x,ib(:,1)-ia(:,1),'Color',c(1,:),'LineWidth',.9); xlim(a,x([1 end]));
    a=af('ax',t,[P{k,3} '：线电压 U-V（平均值）'],'时间 (ms)','V'); h=[plot(a,x(r),va(r),'Color',c(1,:),'LineWidth',2.4);plot(a,x(r),vb(r),'--','Color',c(2,:),'LineWidth',1.2)]; af('leg',a,h,{'模型 A','模型 B'}); xlim(a,x([1 end]));
end
af('save',f,d,'compare_modelA_B');
end
