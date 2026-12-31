function make_figures_zh()
% MAKE_FIGURES_ZH  把首页用到的两张实物板图画成中文版，存到 figures/zh。数据和坐标与 make_figures 相同，只有文字不同。
here=fileparts(mfilename('fullpath')); out=fullfile(here,'figures','zh'); if ~isfolder(out), mkdir(out); end
B=[37 125 224]/255; O=[244 114 48]/255; rd=@(n) readtable(fullfile(here,n),'Delimiter',',','TextType','string','Encoding','UTF-8');
w=rd('pcb_switching.csv'); f=fig(2.2); t=tiledlayout(f,1,1,'TileSpacing','compact','Padding','tight'); a=ax(t,'','时间 (µs)','电压 (V)'); h=gobjects(1,2); n=["node" "gate"]; L={'开关节点','下管栅极'}; C={B,O};
for k=1:2, u=w(w.signal==n(k),:); h(k)=plot(a,u.time_us,u.voltage_V,'Color',C{k},'LineWidth',1.3,'DisplayName',L{k}); end
axis(a,[-20 20 -5 28]); set(a,'YTick',0:5:25,'XTick',-20:5:20); legend(a,h,'Location','northeast','Box','off','FontSize',8); sv(f,out,'pcb_switching');
w=rd('pcb_motor.csv'); f=fig(2.4); t=tiledlayout(f,1,2,'TileSpacing','compact','Padding','tight'); P=["speed" "M"]; T={'(a) 转速','(b) 调制度'}; Y={'转速 (rpm)','调制度'}; X={[-1.3 1.1 0 100],[-1.3 1.1 0 .6]}; m=["closed" "open"]; L={'闭环，60 rpm','开环，10 Hz'}; s={'-o','--s'};
for p=1:2, a=ax(t,T{p},'时间 (s)',Y{p}); for k=1:2, u=w(w.panel==P(p)&w.mode==m(k),:); h(k)=plot(a,u.time_s,u.value,s{k},'Color',C{k},'MarkerFaceColor',C{k},'MarkerSize',3.5,'LineWidth',1.3,'DisplayName',L{k}); end, axis(a,X{p}); a.XTick=-1:.5:1; end
l=legend(h,'NumColumns',2,'Box','off','FontSize',8); l.Layout.Tile='north'; l.ItemTokenSize=[16 8]; sv(f,out,'pcb_motor');
end
function f=fig(h), f=figure('Visible','off','Color','w','Units','inches','Position',[1 1 6.3 h],'DefaultAxesFontName','Microsoft YaHei','DefaultTextFontName','Microsoft YaHei'); try theme(f,'light'); catch, end, end
function a=ax(t,s,x,y), a=nexttile(t); hold(a,'on'); grid(a,'on'); box(a,'off'); g=[85 85 85]/255; set(a,'FontName','Microsoft YaHei','FontSize',8,'XColor',g,'YColor',g,'GridColor',[.75 .75 .75],'GridAlpha',.5,'LineWidth',.6,'TickDir','out','TitleHorizontalAlignment','left'); if ~isempty(s), title(a,s,'FontSize',9,'FontWeight','bold','Color',[25 25 25]/255); end, xlabel(a,x,'FontSize',8.5); ylabel(a,y,'FontSize',8.5); end
function sv(f,d,n), drawnow; exportgraphics(f,fullfile(d,[n '.png']),'Resolution',150,'BackgroundColor','white'); close(f); end
