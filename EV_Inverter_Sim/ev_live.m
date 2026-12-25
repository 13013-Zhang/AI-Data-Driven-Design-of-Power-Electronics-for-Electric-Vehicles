function ev_live(pic)
%EV_LIVE  实时显示“直接反复仿真优化”的进度（4 个随机起点）。直接运行；关闭图窗即停止显示，不影响后台计算。
if nargin<1, pic=''; end                      % pic 仅供测试：画一次后存图并退出
r=fullfile(fileparts(mfilename('fullpath')),'results','opt'); tmp=[tempname '.csv']; n=4;
col=[0 .72 .58;.15 .49 .88;.96 .45 .19;.42 .30 .89]; ls={'-o','-s','-^','-d'};
fg=figure('Name','实时进度','NumberTitle','off','Color','w','Position',[150 120 1000 640]);
a1=subplot('Position',[.14 .60 .81 .30]); a2=subplot('Position',[.09 .10 .86 .37]);
while ishandle(fg)
    p=zeros(1,n); tx=repmat({'等待开始'},1,n); H=cell(1,n); sp=165; left=0;    % sp：每代大约用时（秒），有新数据时按最近 3 代更新
    for s=1:n
        H{s}=rd(sprintf('hist_SIM_s%d_v2.csv',s)); if isempty(H{s}), continue, end
        h=H{s}; p(s)=(h.gen(end)+1)/(h.nGen(end)+1); u=diff(h.seconds); if ~isempty(u), sp=mean(u(max(1,end-2):end)); end
        tx{s}=sprintf('第 %d / %d 代',h.gen(end),h.nGen(end)); if p(s)==1, tx{s}='已完成'; end
    end
    for s=1:n, left=left+(1-p(s))*21*sp/60; end
    if ~ishandle(fg), break, end
    cla(a1); hold(a1,'on'); barh(a1,1:n,ones(1,n),.5,'FaceColor',[.91 .91 .91],'EdgeColor','none');
    for s=1:n, barh(a1,s,p(s),.5,'FaceColor',col(s,:),'EdgeColor','none'); text(a1,.01,s-.40,tx{s},'FontSize',10,'Color',[.25 .25 .25]); end
    hold(a1,'off'); set(a1,'YDir','reverse','YTick',1:n,'YTickLabel',compose('随机起点 %d',1:n),'XLim',[0 1],'YLim',[.4 n+.4],'XTick',0:.25:1,'XTickLabel',{'0%','25%','50%','75%','100%'},'Box','off');
    t='全部完成'; if left>0, t=sprintf('全部完成大约还要 %.0f 分钟',ceil(left)); end
    title(a1,sprintf('%s（现在 %s，每 3 秒刷新）',t,char(datetime('now','Format','HH:mm:ss'))));
    cla(a2); hold(a2,'on');
    for s=1:n, if ~isempty(H{s}), plot(a2,H{s}.gen,H{s}.hypervolume,ls{s},'LineWidth',2,'Color',col(s,:),'MarkerFaceColor',col(s,:),'DisplayName',sprintf('随机起点 %d',s)); end, end
    hold(a2,'off'); grid(a2,'on'); xlim(a2,[0 20]); xlabel(a2,'第几代'); ylabel(a2,'方案综合得分（越高越好）'); title(a2,'每个随机起点的优化进展'); legend(a2,'Location','southeast');
    drawnow; if ~isempty(pic), exportgraphics(fg,pic); close(fg); break, end
    pause(3);
end
if isfile(tmp), delete(tmp); end
    function T=rd(f)      % 先复制再读，避免影响正在写入的后台程序
        T=[]; f=fullfile(r,f); if isfile(f), try, copyfile(f,tmp,'f'); T=readtable(tmp,'TextType','char'); if isempty(T), T=[]; end, catch, T=[]; end, end
    end
end
