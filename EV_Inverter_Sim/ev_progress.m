function ev_progress(N,pic)
%EV_PROGRESS  实时显示训练数据仿真的进度。直接运行 ev_progress；关闭图窗即停止显示，不影响仿真。
% 只读：只在结果文件刚保存完的几秒内复制一份来读，避免和正在写文件的仿真冲突。
if nargin<1, N=3000; end, if nargin<2, pic=''; end          % pic 仅供测试：读满数据后存图并退出
r=fullfile(fileparts(mfilename('fullpath')),'results'); seen=containers.Map; D=containers.Map; tmp=[tempname '.csv'];
fg=figure('Name','仿真进度','NumberTitle','off','Color','w','Position',[200 200 900 520]);
a1=subplot('Position',[0.07 0.80 0.88 0.09]); a2=subplot('Position',[0.09 0.12 0.86 0.50]);
title(a1,'正在读取，最多等 1 分钟...'); t0=tic;
while ishandle(fg)
    d=dir(fullfile(r,'dataset_part*.csv')); new=false;
    for k=1:numel(d)
        age=(now-d(k).datenum)*86400; key=d(k).name; %#ok<TNOW1>
        fresh=~isKey(seen,key) || seen(key)~=d(k).datenum;
        if fresh && age>1 && (age<12 || age>300)            % 刚保存完，或者早已停止写入
            try, copyfile(fullfile(r,key),tmp,'f'); D(key)=readtable(tmp,'TextType','char'); seen(key)=d(k).datenum; new=true; catch, end
        end
    end
    if new && ishandle(fg), draw(a1,a2,D,N); end
    if ~isempty(pic) && (D.Count==numel(d) || toc(t0)>75), exportgraphics(fg,pic); close(fg); break, end
    pause(2);
end
if isfile(tmp), delete(tmp); end
end
function draw(a1,a2,D,N)
c={'speed','eff','volume','cost','fsw','valid','feasible','time'}; T=[]; left=0; k=values(D); np=numel(k);
for i=1:np
    X=k{i}; v=X.time(max(1,end-199):end); left=max(left,(N/np-height(X))*mean(v)/60);
    T=[T;X(:,[{'dev'} c])]; %#ok<AGROW>
end
n=height(T); cla(a1); barh(a1,1,N,1,'FaceColor',[.9 .9 .9],'EdgeColor','none'); hold(a1,'on'); barh(a1,1,n,1,'FaceColor',[0 .45 .74],'EdgeColor','none'); hold(a1,'off');
xlim(a1,[0 N]); set(a1,'YTick',[]);
title(a1,sprintf('已完成 %d / %d（%.0f%%），预计还需约 %.0f 分钟，更新于 %s',n,N,100*n/N,left,char(datetime('now','Format','HH:mm:ss'))),'FontSize',13);
v=T.valid==1; ig=startsWith(T.dev,'igbt'); cla(a2);
scatter(a2,T.fsw(v&ig)/1e3,T.eff(v&ig),12,[.85 .33 .1],'filled','MarkerFaceAlpha',.5); hold(a2,'on');
scatter(a2,T.fsw(v&~ig)/1e3,T.eff(v&~ig),12,[0 .45 .74],'filled','MarkerFaceAlpha',.5); hold(a2,'off');
grid(a2,'on'); xlabel(a2,'开关频率 (kHz)'); ylabel(a2,'效率 (%)'); ylim(a2,[80 100]); legend(a2,{'Si IGBT','SiC MOSFET'},'Location','southwest');
title(a2,sprintf('每个点是一个设计。有效 %d 个，其中可行 %d 个',sum(v),sum(T.feasible==1)));
drawnow
end
