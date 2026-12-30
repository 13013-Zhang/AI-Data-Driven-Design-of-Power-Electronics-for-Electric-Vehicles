function wave_fig(ids,show)
%WAVE_FIG  给每个工况画一张图（波形和频谱），存到 all_cases 文件夹。
%  wave_fig                     画全部正式工况；已有图片的会跳过
%  wave_fig("main_053")         重画一个工况
%  wave_fig("main_053",true)    在 MATLAB 窗口里打开，可以放大和读数，不存文件
% 同一母线电压、同一负载工况的图使用同样的坐标范围；六步方波的电流和波动大得多，单独用一套范围。
here=fileparts(mfilename('fullpath')); T=wave_cases; if nargin<2, show=false; end, a=~nargin||isempty(ids); if a, ids=T.id; end, ids=string(ids); X=limits(T);
for id=ids(:)'
    n=id; if any(T.id==id), n=T.name(T.id==id); end, d=fullfile(here,'all_cases'); if ~isfile(fullfile(here,'data',id+".mat")), fprintf('%s 还没有数据\n',id); continue, end
    if a&&isfile(fullfile(d,n+".png")), continue, end
    if startsWith(id,'val_'), f=ab(id); else, f=one(id,X); end
    if show, f.Visible='on'; else, af('save',f,d,char(n)); end
end
end
function X=limits(T)
% 每组的坐标范围：最大电流、母线电压最低和最高（相对标称值）、转矩或功率最低和最高
here=fileparts(mfilename('fullpath')); f=fullfile(here,'data','axis_limits.mat'); T=T(T.set~="validate",:); if isfile(f), load(f,'X'); return, end
X=containers.Map; for k=1:height(T), g=fullfile(here,'data',T.id(k)+".mat"); if ~isfile(g), continue, end, S=wave_load(T.id(k)); q=key(S); v=[max(abs(S.i(:))) min(S.vdc) max(S.vdc) min(S.last) max(S.last)]; if isKey(X,q), o=X(q); v=[max(o(1),v(1)) min(o(2),v(2)) max(o(3),v(3)) min(o(4),v(4)) max(o(5),v(5))]; end, X(q)=v; end
if height(T)==nnz(arrayfun(@(i) isfile(fullfile(here,'data',i+".mat")),T.id)), save(f,'X'); end
end
function q=key(S), q=sprintf('%g|%s|%d',S.C.Vdc,S.op,S.six); end
function f=one(id,X)
S=wave_load(id); c=af('col'); nm={'U','V','W'}; av='（按开关周期取平均）'; if S.six, av=''; end, V=S.C.Vdc; x=S.ms; xl=[0 x(end)]; N=numel(x); q=key(S); if isKey(X,q), L=X(q); else, L=[max(abs(S.i(:))) min(S.vdc) max(S.vdc) min(S.last) max(S.last)]; end
[f,t]=af('fig',sprintf('%s  %s',strrep(id,'_','\_'),S.txt),5,2,[1250 1400]); subtitle(t,sprintf('效率 %.2f%%    电流 THD %.2f%%    总损耗 %.0f W    晶体管结温 %.1f °C',S.R.eff,S.R.THDi,S.R.Ploss,S.R.TjT),'FontName','Microsoft YaHei','FontSize',10.5);
a=af('ax',t,'三相相电流','时间 (ms)','A'); h=plot(a,x,S.i,'LineWidth',1.3); co(h,c); af('leg',a,h,nm); axis(a,[xl L(1)*[-1.08 1.08]]);
a=af('ax',t,['三相相电压' av],'时间 (ms)','V'); h=plot(a,x,S.phA,'LineWidth',1.4); co(h,c); af('leg',a,h,nm); axis(a,[xl .75*V*[-1 1]]);
a=af('ax',t,'U 相相电压','时间 (ms)','V'); two(a,x,S.ph(:,1),S.phA(:,1),c,S.six); axis(a,[xl .75*V*[-1 1]]);
a=af('ax',t,'线电压 U-V','时间 (ms)','V'); two(a,x,S.ll(:,1),S.llA(:,1),c,S.six); axis(a,[xl 1.12*V*[-1 1]]);
a=af('ax',t,['三相线电压' av],'时间 (ms)','V'); h=plot(a,x,S.llA,'LineWidth',1.4); co(h,c); af('leg',a,h,{'U-V','V-W','W-U'}); axis(a,[xl 1.12*V*[-1 1]]);
t0=round(N*.3); w=3/S.C.fsw; ti='桥臂对母线负端电压，放大 3 个开关周期（上下错开画）'; if S.six, t0=1; w=1/S.f1; ti='桥臂对母线负端电压，1 个基波周期（上下错开画）'; end, r=t0:min(N,t0+round(w/S.Ts)); o=[2 1 0]*1.3*V; u=(x(r)-x(t0))*1e3; a=af('ax',t,ti,'时间 (\mus)','V');
for k=1:3, plot(a,u,S.v(r,k)+o(k),'Color',c(k,:),'LineWidth',1.4); text(a,u(end)*1.015,o(k)+V/2,nm{k},'Color',[.33 .33 .33]); end, set(a,'YTick',sort([o o+V]),'YTickLabel',repmat({'0',sprintf('%g',V)},1,3)); axis(a,[0 u(end)*1.05 -.15*V 3.8*V]);
a=af('ax',t,sprintf('母线电压（峰峰值 %.3g V）',max(S.vdc)-min(S.vdc)),'时间 (ms)','V'); plot(a,x,S.vdc,'Color',c(1,:),'LineWidth',.8); m=.05*(L(3)-L(2)); axis(a,[xl L(2)-m L(3)+m]);
a=af('ax',t,sprintf('%s（平均 %.4g %s）',S.lastN,mean(S.last,'omitnan'),S.lastU),'时间 (ms)',S.lastU); plot(a,x,S.last,'Color',c(1,:),'LineWidth',.8); m=.05*(L(5)-L(4)); axis(a,[xl L(4)-m L(5)+m]);
Q={S.i(:,1),'U 相电流频谱（基波为 100%，超出上边界）',S.R.THDi;S.ll(:,1),'线电压 U-V 频谱（基波为 100%，超出上边界）',S.R.THDv};
for k=1:2, [fr,z]=wave_spec(S,Q{k,1}); a=af('ax',t,Q{k,2},'频率 (kHz)','占基波 %'); stem(a,fr,z,'Marker','none','Color',c(1,:),'LineWidth',1.1); axis(a,[0 fr(end) 0 max(z(fr>1.5*S.f1/1e3))*1.15]); end
end
function two(a,x,r,m,c,six)
if six, plot(a,x,r,'Color',c(1,:),'LineWidth',1.5); return, end
h=[plot(a,x,r,'Color',[.62 .76 .94],'LineWidth',.4);plot(a,x,m,'Color',c(1,:),'LineWidth',2)]; af('leg',a,h,{'开关波形','平均值'});
end
function co(h,c), for k=1:numel(h), h(k).Color=c(k,:); end, end
function f=ab(id)
A=wave_load(id,1); B=wave_load(id,2); c=af('col'); x=A.ms; V=A.C.Vdc; ld={'模型 A','模型 B'}; xl=[0 x(end)];
[f,t]=af('fig',sprintf('%s  模型 A（纯 Simulink）和模型 B（Simscape）：%s',strrep(id,'_','\_'),A.txt),3,2,[1250 900]); subtitle(t,sprintf('效率 A %.3f%%，B %.3f%%    电流 THD A %.2f%%，B %.2f%%    总损耗 A %.1f W，B %.1f W',A.R.eff,B.R.eff,A.R.THDi,B.R.THDi,A.R.Ploss,B.R.Ploss),'FontName','Microsoft YaHei','FontSize',10.5);
G={A.i(:,1),B.i(:,1),'U 相电流','A';A.llA(:,1),B.llA(:,1),'线电压 U-V（按开关周期取平均）','V';A.vdc,B.vdc,'母线电压','V';A.last,B.last,A.lastN,A.lastU}; if A.six, G{2,3}='线电压 U-V'; end
for k=1:4, a=af('ax',t,G{k,3},'时间 (ms)',G{k,4}); h=[plot(a,x,G{k,1},'Color',c(1,:),'LineWidth',2.2);plot(a,x,G{k,2},'--','Color',c(2,:),'LineWidth',1.1)]; af('leg',a,h,ld); xlim(a,xl); if k==2, ylim(a,1.12*V*[-1 1]); end, end
a=af('ax',t,'两个模型的 U 相电流差（B - A）','时间 (ms)','A'); plot(a,x,B.i(:,1)-A.i(:,1),'Color',c(1,:),'LineWidth',.9); xlim(a,xl);
a=af('ax',t,'平均损耗分解','','W'); g=@(R) [R.PcondT R.PcondD R.Pon+R.Poff R.Prec]; h=bar(a,[g(A.R);g(B.R)]','grouped'); h(1).FaceColor=c(1,:); h(2).FaceColor=c(2,:); set(a,'XTick',1:4,'XTickLabel',{'晶体管导通','二极管导通','开通和关断','反向恢复'}); af('leg',a,h,ld);
end
