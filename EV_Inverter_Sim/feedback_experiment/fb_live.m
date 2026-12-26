function fb_live(pic)
%FB_LIVE  实时显示补充实验 run_feedback 的进度。直接运行；关闭图窗即停止显示，不影响后台计算。
% 只读取文件，不开并行进程，不改动任何结果。界面沿用上一级文件夹的 ev_live。
if nargin<1, pic=''; end                      % pic 仅供测试：画一次后存图并退出
here=fileparts(mfilename('fullpath')); root=fullfile(here,'results'); tmp=[tempname '.csv']; clean=onCleanup(@()rm_(tmp));
nm={'1 重新仿真不合格设计（170 个工况点）','2 重新训练（12 个模型）','3 测试集误差','4 重新优化（16 次）','5 仿真核对（16 组，每组最多 20 个设计）'};
tg={'loss','TjT','TjD','THDi','IcapRms','dVdcPct'}; kd={'GPR','ANN'};
tags={}; for s=1:4, for c=kd, tags{end+1}=sprintf('%s_m6_s%d',c{1},s); tags{end+1}=sprintf('%sfb_fb_s%d',c{1},s); end, end %#ok<AGROW>
gp=startsWith(tags,'GPR'); fb=contains(tags,'_fb_'); col=[.15 .49 .88;.96 .45 .19]; bc=[.15 .49 .88];
fg=figure('Name','补充实验实时进度','NumberTitle','off','Color','w','Position',[120 40 1100 860]);
a1=subplot('Position',[.29 .62 .67 .29]); a2=subplot('Position',[.08 .08 .40 .42]); a3=subplot('Position',[.62 .08 .34 .42]);
while ishandle(fg)
    lg=txt_(fullfile(here,'run_feedback.log')); p=zeros(1,5); tx=repmat({'等待开始'},1,5);
    % 1 仿真：结果一次性写入，中途没有逐点进度
    if isfile(fullfile(root,'feedback_points.csv')), p(1)=1; tx{1}='170 / 170'; else, tx{1}='正在仿真（全部算完才写文件）'; end
    % 2 训练：体积、成本由公式计算，不计入
    k=0; for c=kd, for j=1:6, k=k+isfile(fullfile(root,'ml',sprintf('%sfb_%s.mat',c{1},tg{j}))); end, end
    p(2)=k/12; tx{2}=sprintf('%d / 12',k);
    % 3 测试集误差
    p(3)=isfile(fullfile(root,'feedback_test_errors.csv')); if p(3), tx{3}='1 / 1'; end
    % 4 优化：每一代都会更新 hist 文件
    H=cell(1,16); g=zeros(1,16); no=0;
    for k=1:16
        h=rd(fullfile(root,'opt',['hist_' tags{k} '.csv'])); H{k}=h;
        if isfile(fullfile(root,'opt',['nsga2_' tags{k} '.mat'])), g(k)=1; no=no+1; elseif ~isempty(h), g(k)=min(.99,(h.gen(end)+1)/(h.nGen(end)+1)); end
    end
    p(4)=mean(g); tx{4}=sprintf('%d / 16',no); k=find(g>0&g<1,1); if ~isempty(k), tx{4}=sprintf('%d / 16，正在算 %s：第 %d / %d 代',no,strrep(tags{k},'_',' '),H{k}.gen(end),H{k}.nGen(end)); end
    % 5 核对
    N=nan(1,16); K=N; nv=0;
    for k=1:16, v=rd(fullfile(root,'opt',['verify_' tags{k} '.csv'])); if ~isempty(v), N(k)=height(v); K(k)=nnz(v.ok==1); nv=nv+1; end, end
    p(5)=nv/16; tx{5}=sprintf('%d / 16',nv); if nv>0, tx{5}=sprintf('%d / 16，合格 %d / %d 个设计',nv,sum(K,'omitnan'),sum(N,'omitnan')); end
    % 剩余时间（分钟）：优先用本次实际速度，没有时用以前的速度
    r1=3*(1-p(1)); r2=0; z=[1.1 .7]; for c=1:2, for j=1:6, if ~isfile(fullfile(root,'ml',sprintf('%sfb_%s.mat',kd{c},tg{j}))), r2=r2+z(c); end, end, end
    e=zeros(1,16); e(gp)=205; e(~gp)=51; for q=[true false], w=gp==q; u=find(w&g==1&~cellfun(@isempty,H)); if ~isempty(u), e(w)=mean(cellfun(@(h)h.seconds(end),H(u))); end, end
    u=regexp(lg,'核对 \d+ 个设计用时 (\d+) s','tokens'); t5=96; if ~isempty(u), t5=mean(cellfun(@(c)str2double(c{1}),u)); end
    left=r1+r2+sum(e.*(1-g))/60+t5*(16-nv)/60; done=contains(lg,'全部完成');
    if ~ishandle(fg), break, end
    cla(a1); hold(a1,'on'); barh(a1,1:5,ones(1,5),.42,'FaceColor',[.91 .91 .91],'EdgeColor','none');
    for s=1:5, barh(a1,s,p(s),.42,'FaceColor',bc,'EdgeColor','none'); text(a1,.005,s-.36,tx{s},'FontSize',9,'Color',[.25 .25 .25]); end
    hold(a1,'off'); set(a1,'YDir','reverse','YTick',1:5,'YTickLabel',nm,'XLim',[0 1],'YLim',[.4 5.4],'XTick',0:.25:1,'XTickLabel',{'0%','25%','50%','75%','100%'},'Box','off');
    if done, t='全部完成'; else, t=sprintf('大约还要 %.0f 分钟，预计 %s 左右完成',max(1,left),char(datetime('now')+minutes(left),'HH:mm')); end
    d=dir(fullfile(here,'run_feedback.log')); q=''; if ~isempty(d), q=['，日志更新于 ' char(datetime(d(1).datenum,'ConvertFrom','datenum'),'HH:mm:ss')]; end
    title(a1,{t,sprintf('现在 %s，每 5 秒刷新%s',char(datetime('now'),'HH:mm:ss'),q)});
    % 综合得分曲线：蓝 = 只加大余量，橙 = 加入不合格设计；实线 GPR，虚线 ANN
    cla(a2); hold(a2,'on'); L=gobjects(1,4); ln={'GPR 余量 6%','GPR 加数据','ANN 余量 6%','ANN 加数据'}; st={'-','--'};
    for k=1:4, L(k)=plot(a2,nan,nan,st{1+(k>2)},'LineWidth',1.6,'Color',col(1+(mod(k,2)==0),:)); end
    for k=1:16, if ~isempty(H{k}), plot(a2,H{k}.gen,H{k}.hypervolume,st{2-gp(k)},'LineWidth',1.6,'Color',col(1+fb(k),:)); end, end
    hold(a2,'off'); grid(a2,'on'); xlim(a2,[0 100]); xlabel(a2,'第几代'); ylabel(a2,'综合得分（超体积，越高越好）'); title(a2,'优化进展（AI 预测值，每组 4 个起点）'); legend(a2,L,ln,'Location','southeast');
    % 核对合格数
    cla(a3); hold(a3,'on'); for k=1:16
        if isnan(N(k)), text(a3,.3,k,'等待核对','FontSize',8,'Color',[.55 .55 .55]); continue, end
        barh(a3,k,N(k),.6,'FaceColor',[.91 .91 .91],'EdgeColor','none'); barh(a3,k,K(k),.6,'FaceColor',col(1+fb(k),:),'EdgeColor','none'); text(a3,N(k)+.3,k,sprintf('%d/%d',K(k),N(k)),'FontSize',8);
    end
    hold(a3,'off'); set(a3,'YDir','reverse','YTick',1:16,'YTickLabel',strrep(tags,'_',' '),'XLim',[0 23],'YLim',[.3 16.7],'Box','off','FontSize',8); xlabel(a3,'设计数'); title(a3,'仿真核对合格数');
    drawnow; if ~isempty(pic), exportgraphics(fg,pic); close(fg); break, end
    pause(5);
end
    function T=rd(f)      % 先复制再读，避免影响正在写入的后台程序；读到一半的文件当作没有，下次再读
        T=[]; if isfile(f), try, copyfile(f,tmp,'f'); T=readtable(tmp,'TextType','char'); if isempty(T), T=[]; end, catch, T=[]; end, end
    end
    function s=txt_(f), s=''; if isfile(f), try, copyfile(f,tmp,'f'); s=fileread(tmp); catch, end, end, end
end
function rm_(f), if isfile(f), delete(f); end, end
