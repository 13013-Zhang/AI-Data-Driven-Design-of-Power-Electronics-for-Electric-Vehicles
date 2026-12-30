function [R,y] = pcb_run(P,mdl)
%PCB_RUN  运行一个工况并计算结果。[R,y] = pcb_run(pcb_case('Vdc',48,'M',0.9,'Rload',4.7))
% 默认用快速模型 PCB_48V_fast；开关损耗按 loss_table.csv（单桥臂详细模型算出）在每个开关时刻查表。
if nargin<2, mdl='PCB_48V_fast'; if P.motor, mdl='PCB_48V_motor'; end, end
here=fileparts(mfilename('fullpath')); if ~bdIsLoaded(mdl), load_system(fullfile(here,[mdl '.slx'])); end
w=tic; o=sim(Simulink.SimulationInput(mdl).setVariable('P',P)); R=struct('wall',toc(w));
y.t=o.y.time; y.v=o.y.signals.values; e=o.e.signals.values; te=o.e.time;
T=P.nMeas/P.f1; t1=y.t(end); t0=t1-T; [tu,i]=unique(te); E=diff(interp1(tu,e(i,:),[t0 t1]))/T;       % 平均功率
k=y.t>=t0; [t,i]=unique(y.t(k)); v=y.v(k,:); v=v(i,:); rmsv=@(x) sqrt(trapz(t,x.^2)/(t(end)-t(1)));
c=@(x,n) 2/(t(end)-t(1))*trapz(t,x.*exp(-1j*2*pi*n*P.f1*t));
R.Vll=mean([rmsv(v(:,7)-v(:,8)) rmsv(v(:,8)-v(:,9)) rmsv(v(:,9)-v(:,7))]); R.Vll1=abs(c(v(:,7)-v(:,8),1))/sqrt(2); R.VllIdeal=sqrt(3)*P.M*P.Vdc/(2*sqrt(2));
R.Vph=rmsv(v(:,7)); R.Io=rmsv(v(:,10)); R.IL=rmsv(v(:,4)); R.ILpk=max(max(abs(v(:,4:6))));
i1=abs(c(v(:,4),1))/sqrt(2); R.THDiL=100*sqrt(max(R.IL^2-i1^2,0))/i1; v1=abs(c(v(:,7),1))/sqrt(2); R.THDv=100*sqrt(max(R.Vph^2-v1^2,0))/v1;
for n=[5 7 11 13], R.(sprintf('h%d',n))=100*abs(c(v(:,7),n))/sqrt(2)/v1; end
% ---- 损耗 ----
L=readtable(fullfile(here,'loss_table.csv')); vt=unique(L.Vdc); [~,j]=min(abs(vt-P.Vdc)); L=L(L.Vdc==vt(j),:); s=(P.Vdc/vt(j))^1.5;   % 12/24 V 表换算到实测母线电压 [假设 1.5 次方]
en=@(x,i) s*1e-6*interp1([0;L.I],[0;x],min(i,8)); ev=@(g,up) find(diff(g>6)==(2*up-1)); iL=v(:,4); Es=0;
for q={17,1,1,'Eon_uJ';17,0,1,'Eoff_uJ';18,0,-1,'Eoff_uJ';18,1,-1,'Eon_uJ'}', a=q{3}*iL(ev(v(:,q{1}),q{2})); a=a(a>0); Es=Es+sum(en(L.(q{4}),a)); end
R.Psw=max(3*Es/T,0); R.Pin=E(1); R.Pout=E(2); R.PL=E(3); R.PESR=E(4); R.Psrc=P.Rsrc*rmsv(v(:,15))^2;
R.Pcond=R.Pin-R.Pout-R.PL-R.PESR-R.Psrc; R.Pmos=R.Pcond+R.Psw; R.eff=100*R.Pout/(R.Pin+R.Psw);     % Pcond 含体二极管和 0.5*Ceq*V^2
R.Pdrv=P.V12*(6*69e-9*P.fsw+6*P.Iq+3*P.V12/P.Rpd);                                                   % 12 V 驱动电源，单独供电，不计入效率
R.Icap=rmsv(v(:,14)); R.dVbus=max(v(:,13))-min(v(:,13)); R.Idc=trapz(t,v(:,15))/T; R.Tj=P.Tj;
R.IoPk=max(max(abs(v(:,10:12)))); i1=abs(c(v(:,10),1))/sqrt(2); R.THDio=100*sqrt(max(R.Io^2-i1^2,0))/i1; R.Te=0; R.PcuM=0; R.TeRip=0;
if P.motor, th=2*pi*P.f1*t+P.th0; q=[0 -2*pi/3 2*pi/3]; iq=-2/3*sum(v(:,10:12).*sin(th+q),2); te=1.5*P.pm*P.lam*iq; R.Te=trapz(t,te)/T; R.TeRip=max(te)-min(te); R.PcuM=3*R.Io^2*P.Rm; end
end
