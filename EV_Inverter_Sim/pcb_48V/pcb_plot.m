function fh = pcb_plot(id)
%PCB_PLOT  画逆变器输出波形。只读 results 里已经跑完的数据，不启动仿真。
%   pcb_plot          列出现在可以看的工况
%   pcb_plot('V4')    画这个工况：线电压、相电压、三相电流、母线电压、S 点电压
%   pcb_plot('12V_mot_10Hz')  画三种电压对比组里的工况，编号见 results_3V/cases_3V.csv
%   pcb_plot('sw')    24 V、10% 占空比的开关边沿放大图（详细模型，V/W 相三种状态）
%   pcb_plot(P)       先用快速模型现跑一次再画，例如 P=pcb_case('Vdc',48,'M',0.4,'Rload',1e6)
% 图窗右上角的放大镜可以框选放大，光标停在曲线上会显示数值。
here=fileparts(mfilename('fullpath')); d=fullfile(here,'results'); co=[37 125 224;244 114 48;0 184 148]/255;
if ~nargin
    f=dir(fullfile(d,'wave_*.mat')); T=readtable(fullfile(d,'pcb_cases.csv'),'TextType','string'); T=T(ismember("wave_"+T.id+".mat",string({f.name})),:);
    T.load=T.Rload+" ohm"; T.load(T.Rload==0)="GM4108H 电机，轴上 "+T.TL(T.Rload==0)+" Nm"; T.load(T.Rload>1e5)="空载";
    disp(T(:,{'id','Vdc','M','mod','fout','load'})); fprintf('输入 pcb_plot(''%s'') 看波形，pcb_plot(''sw'') 看开关边沿。\n',T.id(1)); return
end
if ischar(id)||isstring(id), id=char(id); end
if strcmp(id,'sw'), fh=edges(d,co); return, end
if isstruct(id)
    P=id; fprintf('正在仿真，约半分钟到两分钟...\n'); [~,y]=pcb_run(P); [t,i]=unique(y.t); g=(P.Tstop-P.nMeas/P.f1:1e-6:P.Tstop)'; w=interp1(t,y.v(i,:),g); g=g-g(1);
    f1=P.f1; ttl=sprintf('%.4g V，M = %.3g',P.Vdc,P.M);
else
    cf='pcb_cases.csv'; if ~isfile(fullfile(d,['wave_' id '.mat'])), d=fullfile(here,'results_3V'); cf='cases_3V.csv'; end, f=fullfile(d,['wave_' id '.mat']); if ~isfile(f), error('还没有工况 %s 的结果，先运行 pcb_plot 看列表。',id); end
    S=load(f); g=S.g; w=double(S.w); T=readtable(fullfile(d,cf),'TextType','string'); T=T(T.id==id,:); id=strrep(id,'_','\_'); f1=T.fout; ld=sprintf('%g \\Omega 电阻',T.Rload); if T.Rload==0, ld=sprintf('GM4108H 电机，轴上 %g Nm',T.TL); elseif T.Rload>1e5, ld='空载'; end
    ttl=sprintf('%s：%.4g V，M = %.3g，%s，%g Hz，%s',id,T.Vdc,T.M,T.mod,f1,ld);
end
nx=[2 3 1 5 6 4 8 9 7]; n=@(k) w(:,k)-w(:,nx(k)); ms=g*1e3;     % n(k)：第 k 列减去下一相
fh=figure('Color','w','Name',['仿真波形 ' ttl],'Position',[60 60 1200 1000]); L=tiledlayout(fh,3,2,'TileSpacing','compact','Padding','compact'); title(L,['仿真波形  ' ttl],'FontWeight','bold');
a=nexttile(L); plot(ms,n(1),'Color',co(1,:)); fmt(a,'滤波前线电压 S_U - S_V（开关波形）','V'); a1=a;
a=nexttile(L); h=plot(ms,[n(7) n(8) n(9)],'LineWidth',1.5); fmt(a,'滤波后输出线电压','V',h,co,{'U-V','V-W','W-U'}); a2=a;
a=nexttile(L); h=plot(ms,w(:,7:9),'LineWidth',1.5); fmt(a,'滤波后输出相电压（对负载中点）','V',h,co,{'U','V','W'}); a4=a;
a=nexttile(L); io=max(abs(w(:,10:12)),[],'all')>0.01; if io, k=10:12; s='负载相电流'; else, k=4:6; s='空载，负载电流为零：这里画电感电流'; end
h=plot(ms,w(:,k),'LineWidth',1.2); fmt(a,s,'A',h,co,{'U','V','W'}); a3=a;
a=nexttile(L); plot(ms,w(:,13),'Color',co(1,:)); fmt(a,sprintf('母线电压（峰峰值 %.3f V）',max(w(:,13))-min(w(:,13))),'V'); a5=a; linkaxes([a1 a2 a3 a4 a5],'x'); xlim(a1,[0 ms(end)]);
a=nexttile(L); hold(a,'on'); t0=round(0.25/f1/1e-4)*1e-4; q=g>=t0&g<=t0+3e-4; V=max(w(:,1)); V=mean(w(w(:,1)>V/2,1)); o=[2 1 0]*1.3*V; for k=1:3, plot(a,(g(q)-t0)*1e6,w(q,k)+o(k),'Color',co(k,:),'LineWidth',1.5); end
fmt(a,sprintf('S 点对地电压，放大 3 个开关周期（从 %.1f ms 起，三相上下错开画）',t0*1e3),'V'); xlabel(a,'时间 (\mus)'); set(a,'YTick',sort([o o+round(V)]),'YTickLabel',repmat({'0',sprintf('%d',round(V))},1,3)); ylim(a,[-0.15 3.8]*V);
for k=1:3, text(a,303,o(k)+V/2,char('T'+k),'Color',[.32 .32 .31]); end, xlim(a,[0 320]);
end
function fmt(a,s,u,h,co,nm)
title(a,s,'FontWeight','normal'); ylabel(a,u); xlabel(a,'时间 (ms)'); grid(a,'on'); a.GridAlpha=0.12; box(a,'off'); a.Color='w'; a.XColor=[.32 .32 .31]; a.YColor=[.32 .32 .31]; a.Title.Color=[.04 .04 .04];
if nargin>3, for k=1:3, h(k).Color=co(k,:); end, legend(a,h,nm,'Orientation','horizontal','Location','northoutside','Box','off'); end
end
function fh=edges(d,co)
fh=figure('Color','w','Name','S 点开关边沿','Position',[60 60 1100 450]); L=tiledlayout(fh,1,2,'TileSpacing','compact','Padding','compact'); nm={'V、W 相下管一直导通','V、W 相全关','三相同一占空比（现在的程序）'}; title(L,'S_U 点开关边沿，24 V、10% 占空比（详细模型仿真）','FontWeight','bold');
for e=1:2
    a=nexttile(L); hold(a,'on'); h=gobjects(1,3);
    for c=1:3, S=load(fullfile(d,sprintf('sw24_%d.mat',c))); x=S.v(:,1); hi=x>12; if e==1, k=find(diff(hi)==1); else, k=find(diff(hi)==-1); end, k=k(min(2,numel(k))); q=abs(S.t-S.t(k))<1.5e-6; h(c)=plot(a,(S.t(q)-S.t(k))*1e6,x(q)); end
    s={'上升沿','下降沿'}; fmt(a,s{e},'V',h,co,nm); set(h,'LineWidth',2); xlabel(a,'时间 (\mus)，过 12 V 处为 0'); xlim(a,[-1.5 1.5]);
end
end
