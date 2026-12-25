function ev_live(pic)
%EV_LIVE  实时显示全套重跑的进度和总剩余时间。直接运行；关闭图窗即停止显示，不影响后台计算。
if nargin<1, pic=''; end                      % pic 仅供测试：画一次后存图并退出
root=fullfile(fileparts(mfilename('fullpath')),'results'); tmp=[tempname '.csv'];
nm={'1 仿真数据（3000 个设计）','2 训练 AI（24 个模型）','3 AI 优化（10 次）','4 仿真核对 AI 选出的设计','5 敏感性：重新优化（20 种）','6 敏感性：仿真核对','7 直接反复仿真 起点 1','7 直接反复仿真 起点 2','7 直接反复仿真 起点 3','7 直接反复仿真 起点 4','另外：对比工况和模型核对','8 敏感性补充：重新打分（21 格）','9 敏感性补充：仿真核对（21 格）'};
est=[25 65 10 25 45 12 75 75 75 75 0 23 9];        % 各步骤预计分钟数（第 11 项和其他步骤同时进行，不计入总时间）
step=[25/75 3 2 .25 1.5 2 4 4 4 4 1 1.1 .4];               % 每更新一次大约几分钟；有实际记录后改用实际速度
m=numel(nm); col=[repmat([.15 .49 .88],6,1);0 .72 .58;.15 .49 .88;.96 .45 .19;.42 .30 .89;.45 .45 .45;repmat([.95 .65 0],2,1)]; ls={'-o','-s','-^','-d'};
fg=figure('Name','实时进度','NumberTitle','off','Color','w','Position',[120 40 1050 860]);
a1=subplot('Position',[.24 .40 .72 .53]); a2=subplot('Position',[.09 .07 .87 .24]);
while ishandle(fg)
    p=zeros(1,m); tx=repmat({'等待开始'},1,m); H=cell(1,4); es=est; rem=nan(1,m);
    n=0; for k=1:2, n=n+lines_(fullfile(root,sprintf('dataset_part%d.csv',k))); end, p(1)=min(1,max(0,(n-1500)/1500)); tx{1}=sprintf('%d / 3000（其中 1500 个 IGBT 设计沿用原结果）',n);
    k=numel([dir(fullfile(root,'ml','ANN_*.mat'));dir(fullfile(root,'ml','GPR_*.mat'));dir(fullfile(root,'ml','RF_*.mat'))]); p(2)=k/24; if k>0, tx{2}=sprintf('%d / 24',k); end
    G=rd('live/opt.csv'); if ~isempty(G), p(3)=G.done/G.total; tx{3}=sprintf('%d / %d',G.done,G.total); end
    if isfile(fullfile(root,'live','verify.csv')), p(4)=1; elseif p(3)==1, k=lines_(fullfile(root,'opt','verify_v2.csv')); p(4)=min(.95,k/250); tx{4}=sprintf('已核对 %d 个设计',k); end
    G=rd('sens/progress.csv'); if ~isempty(G), p(5)=G.done/G.total; tx{5}=sprintf('%d / %d',G.done,G.total); if G.done>0, step(5)=G.seconds/G.done/60; rem(5)=step(5)*(G.total-G.done); end, end
    G=rd('sens/progress_verify.csv'); if ~isempty(G), p(6)=1; tx{6}=sprintf('%d / %d',G.done,G.total); if G.done>0, step(6)=G.seconds/G.done/60; rem(6)=step(6)*(G.total-G.done); end, end
    for s=1:4
        h=rd(sprintf('opt/hist_SIM_s%d_v2.csv',s)); H{s}=h; if isempty(h), continue, end
        p(6+s)=(h.gen(end)+1)/(h.nGen(end)+1); u=diff(h.seconds); if ~isempty(u), step(7:10)=mean(u(max(1,end-2):end))/60; es(7:10)=step(7)*21; end
        tx{6+s}=sprintf('第 %d / %d 代',h.gen(end),h.nGen(end));
    end
    c={'c_main','c_fsw','c_validate','c_modelb'}; q=zeros(1,5); for k=1:4, G=rd(['live/' c{k} '.csv']); if ~isempty(G), q(k)=G.done/G.total; end, end, q(5)=isfile(fullfile(root,'live','lit.csv')); p(11)=mean(q); if p(11)>0, tx{11}=sprintf('5 组中完成 %d 组',nnz(q==1)); end
    k=0; g=regexp(txt_('sens/pool.log'),'designs\s+(\d+) s','tokens'); if ~isempty(g), k=numel(g); p(12)=k/21; tx{12}=sprintf('%d / 21',k); step(12)=str2double(g{end}{1})/k/60; rem(12)=step(12)*(21-k); end
    a=dir(fullfile(root,'sens','progress_verify.csv')); b=dir(fullfile(root,'sens','front_E0.csv')); if k==21 && ~isempty(a) && ~isempty(b) && a.datenum>b.datenum, G=rd('sens/progress_verify.csv'); if ~isempty(G), p(13)=G.done/G.total; tx{13}=sprintf('%d / %d',G.done,G.total); step(13)=G.seconds/G.done/60; rem(13)=step(13)*(G.total-G.done); end, end
    for s=find(p<1), if step(s)<1, g=sprintf('约 %.0f 秒更新一次',step(s)*60); else, g=sprintf('约 %.1f 分钟更新一次',step(s)); end, tx{s}=[tx{s} '，' g]; end
    tx(p==1)={'已完成'}; i=isnan(rem); rem(i)=es(i).*(1-p(i)); left=sum(rem([1:10 12:13])); if ~ishandle(fg), break, end
    cla(a1); hold(a1,'on'); barh(a1,1:m,ones(1,m),.5,'FaceColor',[.91 .91 .91],'EdgeColor','none');
    for s=1:m, barh(a1,s,p(s),.5,'FaceColor',col(s,:),'EdgeColor','none'); text(a1,.01,s-.40,tx{s},'FontSize',9,'Color',[.25 .25 .25]); end
    hold(a1,'off'); set(a1,'YDir','reverse','YTick',1:m,'YTickLabel',nm,'XLim',[0 1],'YLim',[.3 m+.4],'XTick',0:.25:1,'XTickLabel',{'0%','25%','50%','75%','100%'},'Box','off');
    if left<.5, t='全部完成'; else, e=datetime('now')+minutes(left); t=sprintf('总共大约还要 %d 小时 %02d 分钟，预计 %s 左右完成',floor(left/60),floor(mod(left,60)),char(e,'HH:mm')); end
    title(a1,sprintf('%s（现在 %s，每 5 秒刷新）',t,char(datetime('now','Format','HH:mm:ss'))));
    cla(a2); hold(a2,'on');
    for s=1:4, if ~isempty(H{s}), plot(a2,H{s}.gen,H{s}.hypervolume,ls{s},'LineWidth',2,'Color',col(6+s,:),'MarkerFaceColor',col(6+s,:),'DisplayName',sprintf('起点 %d',s)); end, end
    hold(a2,'off'); grid(a2,'on'); xlim(a2,[0 20]); xlabel(a2,'第几代'); ylabel(a2,'方案综合得分'); title(a2,'直接反复仿真的优化进展（第 7 步开始后才有曲线，越高越好）'); if any(~cellfun(@isempty,H)), legend(a2,'Location','southeast'); end
    drawnow; if ~isempty(pic), exportgraphics(fg,pic); close(fg); break, end
    pause(5);
end
if isfile(tmp), delete(tmp); end
    function T=rd(f)      % 先复制再读，避免影响正在写入的后台程序
        T=[]; f=fullfile(root,f); if isfile(f), try, copyfile(f,tmp,'f'); T=readtable(tmp,'TextType','char'); if isempty(T), T=[]; end, catch, T=[]; end, end
    end
    function s=txt_(f), s=''; f=fullfile(root,f); if isfile(f), try, copyfile(f,tmp,'f'); s=fileread(tmp); catch, end, end, end
    function n=lines_(f), n=0; if isfile(f), try, copyfile(f,tmp,'f'); n=max(0,numel(strfind(fileread(tmp),newline))-1); catch, end, end, end
end
