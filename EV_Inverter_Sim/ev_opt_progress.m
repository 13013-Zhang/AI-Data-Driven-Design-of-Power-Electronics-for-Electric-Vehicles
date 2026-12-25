function ev_opt_progress(pic)
%EV_OPT_PROGRESS  实时显示 NSGA-II 优化的进度。直接运行；关闭图窗即停止显示，不影响优化。
if nargin<1, pic=''; end                      % pic 仅供测试：画一次后存图并退出
r=fullfile(fileparts(mfilename('fullpath')),'results','opt');
fg=figure('Name','优化进度','NumberTitle','off','Color','w','Position',[150 150 1100 480]); a1=subplot('Position',[.07 .14 .38 .62]); a2=subplot('Position',[.55 .14 .42 .62]); tmp=[tempname '.csv'];
dv={'igbt750','sic750','igbt1200','sic1200','igbt1700','sic1700'}; nm={'400 V IGBT','400 V SiC','800 V IGBT','800 V SiC','1000 V IGBT','1000 V SiC'}; col=[.96 .45 .19;.15 .49 .88;.96 .45 .19;.15 .49 .88;.96 .45 .19;.15 .49 .88]; mk='oos s^^'; mk=mk(mk~=' ');
while ishandle(fg)
    d=dir(fullfile(r,'hist_*.csv')); H=[]; F=[];
    if isempty(d), title(a1,'还没有开始优化'); else
        [~,i]=max([d.datenum]); n=d(i).name; k=erase(extractBetween(n,'hist_','_s'),'"'); k=k{1};
        try, copyfile(fullfile(r,n),tmp,'f'); H=readtable(tmp); f=fullfile(r,strrep(n,'hist_','front_')); if isfile(f), copyfile(f,tmp,'f'); F=readtable(tmp,'TextType','char'); end, catch, end
    end
    if ~isempty(H) && ishandle(fg)
        h=H(end,:); left=(h.nGen-h.gen)*h.seconds/(h.gen+1)/60; idle=(now-d(i).datenum)*1440; %#ok<TNOW1>
        if h.gen==h.nGen, s='已完成'; elseif idle>15, s=sprintf('已有 %.0f 分钟没有更新，可能停止了',idle); else, s=sprintf('预计还需约 %.0f 分钟',ceil(left)); end
        w=containers.Map({'ANN','GPR','SIM'},{'用 ANN 预测','用 GPR 预测','直接反复仿真'});
        plot(a1,H.gen,H.hypervolume,'-','LineWidth',2,'Color',[.15 .49 .88]); grid(a1,'on'); xlim(a1,[0 h.nGen]); xlabel(a1,'第几代'); ylabel(a1,'方案总体质量（越高越好）');
        title(a1,{sprintf('NSGA-II（%s）：第 %d / %d 代',w(k),h.gen,h.nGen),sprintf('已评估 %d 个设计，%s',h.evals,s)});
        cla(a2); hold(a2,'on'); if ~isempty(F), for q=1:6, z=strcmp(F.dev,dv{q}); if any(z), scatter(a2,F.cost(z),F.eff(z),50,col(q,:),'filled',mk(q),'DisplayName',nm{q}); end, end, legend(a2,'Location','southeast'); end
        hold(a2,'off'); set(a2,'XScale','log'); grid(a2,'on'); xlabel(a2,'成本（美元，对数刻度）'); ylabel(a2,'平均效率 (%)'); title(a2,{sprintf('目前最好的 %d 个设计',h.front),sprintf('现在 %s',char(datetime('now','Format','HH:mm:ss')))});
    end
    drawnow; if ~isempty(pic), exportgraphics(fg,pic); close(fg); break, end
    pause(3);
end
if isfile(tmp), delete(tmp); end
end
