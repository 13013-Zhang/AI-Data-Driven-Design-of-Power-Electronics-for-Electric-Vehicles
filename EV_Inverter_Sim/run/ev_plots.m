function T = ev_plots()
%EV_PLOTS  画对比图。results 里有 ev_sweep 新生成的 *_part*.csv 就用它，否则用 *_all.csv
root=ev_setup; r=fullfile(root,'results'); T=merge(r,'main'); T=T(T.ok==1,:); T=sortrows(T,'case');
md={'SIXSTEP','SPWM','THIPWM','SVPWM','DPWM'}; dv=unique(T.dev,'stable');
opn={'RL load','PMSM 4000 rpm','PMSM 10000 rpm'}; op=1+strcmp(T.load,'PMSM')+(strcmp(T.load,'PMSM')&T.speed==10000);
lab=cell(size(dv)); for d=1:numel(dv), lab{d}=sprintf('%g V %s',T.Vdc(find(strcmp(T.dev,dv{d}),1)),dv{d}); end
q={'Ploss','Pout','eff';'Inverter loss (% of output power)','','loss'};
f=figure('Visible','off','Position',[50 50 1500 480],'Color','w'); tl=tiledlayout(f,1,3,'TileSpacing','compact');
for o=1:3, M=grid2(T,dv,md,op==o,@(x)100*x.Ploss/x.Pout); ax=nexttile(tl); bar(ax,M); set(ax,'XTickLabel',lab,'XTickLabelRotation',35); title(ax,opn{o}); ylabel(ax,'Inverter loss / output power (%)'); grid(ax,'on'); ylim(ax,[0 6]); end
lg=legend(ax,md,'Orientation','horizontal'); lg.Layout.Tile='north'; exportgraphics(f,fullfile(r,'loss_by_modulation.png'),'Resolution',160); close(f)
f=figure('Visible','off','Position',[50 50 1500 480],'Color','w'); tl=tiledlayout(f,1,3,'TileSpacing','compact');
for o=1:3, M=grid2(T,dv,md,op==o,@(x)x.THDi); ax=nexttile(tl); bar(ax,M); set(ax,'XTickLabel',lab,'XTickLabelRotation',35); title(ax,opn{o}); ylabel(ax,'Phase current THD (%)'); grid(ax,'on'); end
lg=legend(ax,md,'Orientation','horizontal'); lg.Layout.Tile='north'; exportgraphics(f,fullfile(r,'thd_by_modulation.png'),'Resolution',160); close(f)
if ~isempty(dir(fullfile(r,'fsw_*.csv')))
    F=merge(r,'fsw'); B=T(op==2&strcmp(T.mod,'SVPWM')&ismember(T.dev,F.dev),:); F=[F;B]; F=F(F.ok==1,:); f=figure('Visible','off','Position',[50 50 1100 450],'Color','w'); tl=tiledlayout(f,1,2);
    a1=nexttile(tl); hold(a1,'on'); a2=nexttile(tl); hold(a2,'on'); u=unique(F.dev,'stable');
    st={'-o','--s'};
    for d=1:numel(u), x=sortrows(F(strcmp(F.dev,u{d}),:),'fsw'); s=st{1+startsWith(u{d},'igbt')}; plot(a1,x.fsw/1e3,x.eff,s,'LineWidth',1.5,'DisplayName',sprintf('%g V %s',x.Vdc(1),u{d})); plot(a2,x.fsw/1e3,x.TjT,s,'LineWidth',1.5); end
    xlabel(a1,'Switching frequency (kHz)'); ylabel(a1,'Inverter efficiency (%)'); grid(a1,'on'); legend(a1,'Location','southwest'); xlabel(a2,'Switching frequency (kHz)'); ylabel(a2,'Transistor junction temperature (°C)'); grid(a2,'on'); yline(a2,150,'k:','150 °C'); 
    exportgraphics(f,fullfile(r,'fsw_sweep.png'),'Resolution',160); close(f)
end
end
function T=merge(r,s), d=dir(fullfile(r,[s '_part*.csv'])); if isempty(d), d=dir(fullfile(r,[s '_all.csv'])); end, T=[]; for k=1:numel(d), x=readtable(fullfile(r,d(k).name),'TextType','char','VariableNamingRule','preserve'); x=removevars(x,intersect({'msg','x1','x2','IcapRms'},x.Properties.VariableNames)); T=[T;x]; end, end %#ok<AGROW>
function M=grid2(T,dv,md,sel,fn), M=nan(numel(dv),numel(md)); for d=1:numel(dv), for m=1:numel(md), k=find(sel&strcmp(T.dev,dv{d})&strcmp(T.mod,md{m}),1); if ~isempty(k), M(d,m)=fn(T(k,:)); end, end, end, end
