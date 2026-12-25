function ev_ml_progress(pic)
%EV_ML_PROGRESS  实时显示 AI 模型训练的进度。直接运行；关闭图窗即停止显示，不影响训练。
% 只查看 results/ml 里模型文件的名称和保存时间，不打开文件，所以不会干扰训练。
if nargin<1, pic=''; end                                     % pic 仅供测试：画一次后存图并退出
r=fullfile(fileparts(mfilename('fullpath')),'results','ml');
key={'loss','TjT','TjD','THDi','IcapRms','dVdcPct','volume','cost'};
lab={'损耗/效率','晶体管温度','二极管温度','电流失真','电容电流','母线波动','体积','成本'}; kind={'ANN','GPR'};
run={[1 1 1 1 1 1 1 1;1 2 3 4 5 6 7 8],[2 2 2 2;1 3 5 7],[2 2 2 2;2 4 6 8]};      % 同时运行的三组任务及其顺序
fg=figure('Name','AI 训练进度','NumberTitle','off','Color','w','Position',[200 200 1000 420]); ax=axes(fg,'Position',[0.07 0.12 0.90 0.60]);
while ishandle(fg)
    t=nan(2,8); for i=1:2, for j=1:8, d=dir(fullfile(r,[kind{i} '_' key{j} '.mat'])); if ~isempty(d), t(i,j)=d.datenum; end, end, end
    s=double(~isnan(t)); left=0; step=nan(1,3); cnt=zeros(1,3); last=nan(1,3);
    for k=1:3
        x=t(sub2ind([2 8],run{k}(1,:),run{k}(2,:))); y=sort(x(~isnan(x))); cnt(k)=numel(y);
        if ~isempty(y), last(k)=y(end); end, if numel(y)>1, step(k)=(y(end)-y(1))/(numel(y)-1)*1440; end
        q=find(isnan(x),1); if ~isempty(q), s(run{k}(1,q),run{k}(2,q))=.5; end
    end
    if isnan(step(2)), step(2)=step(3); end, if isnan(step(3)), step(3)=step(2); end
    for k=1:3, m=size(run{k},2)-cnt(k); if m>0, left=max(left,m*step(k)-(now-last(k))*1440); end, end %#ok<TNOW1>
    n=nnz(s==1); idle=(now-max(t(:)))*1440; %#ok<TNOW1>
    cla(ax); hold(ax,'on'); col={[.93 .93 .93],[1 .85 .45],[.55 .80 .60]}; w={'等待','训练中','完成'};
    for i=1:2, for j=1:8, c=2*s(i,j)+1; rectangle(ax,'Position',[j-.47 i-.42 .94 .84],'FaceColor',col{c},'EdgeColor','none'); u=w{c};
        if c==3, u=sprintf('完成\n%s',char(datetime(t(i,j),'ConvertFrom','datenum','Format','HH:mm'))); end
        text(ax,j,i,u,'HorizontalAlignment','center','FontSize',11); end, end
    set(ax,'XLim',[.5 8.5],'YLim',[.5 2.5],'YDir','reverse','XTick',1:8,'XTickLabel',lab,'YTick',1:2,'YTickLabel',kind,'TickLength',[0 0],'FontSize',11,'Box','off');
    if n==16, h='全部 16 个模型训练完成';
    elseif idle>30, h=sprintf('已完成 %d / 16 个模型，但已有 %.0f 分钟没有新结果，训练可能停止了',n,idle);
    elseif isnan(left), h=sprintf('已完成 %d / 16 个模型，正在估算剩余时间',n);
    else, h=sprintf('已完成 %d / 16 个模型（%.0f%%），预计还需约 %.0f 分钟',n,100*n/16,max(1,left)); end
    title(ax,{h,sprintf('每 5 秒更新一次，现在 %s',char(datetime('now','Format','HH:mm:ss')))},'FontSize',13); drawnow
    if ~isempty(pic), exportgraphics(fg,pic); close(fg); break, end
    pause(5);
end
end
