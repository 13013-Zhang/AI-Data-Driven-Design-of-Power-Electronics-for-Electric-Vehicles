function varargout = af(what,varargin)
%AF  画图共用的小工具：统一字体、颜色、坐标轴样式和保存方式
%  c=af('col')            固定的颜色顺序
%  [f,t]=af('fig',标题,行,列,[宽 高])   新建图
%  a=af('ax',t,标题,x轴,y轴)            新建一格
%  af('leg',a,h,名称)                   图例放在上方
%  af('save',f,文件夹,文件名)           存成 200 dpi 的 PNG 并关闭
%  T=af('csv',文件)                     读表
switch what
case 'col', varargout{1}=[37 125 224;244 114 48;0 184 148;242 166 0;238 127 172;0 138 23;106 76 226;236 70 71]/255;
case 'fig'
    [s,r,c,z]=deal(varargin{:}); f=figure('Visible','off','Color','w','Position',[40 40 z],'DefaultAxesFontName','Microsoft YaHei','DefaultTextFontName','Microsoft YaHei'); try theme(f,'light'); catch, end
    t=tiledlayout(f,r,c,'TileSpacing','compact','Padding','compact'); title(t,s,'FontWeight','bold','FontName','Microsoft YaHei','FontSize',13); varargout={f,t};
case 'ax'
    [t,s,x,y]=deal(varargin{:}); a=nexttile(t); hold(a,'on'); grid(a,'on'); box(a,'off'); set(a,'GridAlpha',.12,'XColor',[.33 .33 .33],'YColor',[.33 .33 .33],'FontSize',9,'Layer','bottom');
    title(a,s,'FontWeight','normal','FontSize',10.5,'Color',[.1 .1 .1]); xlabel(a,x); ylabel(a,y); varargout{1}=a;
case 'leg', [a,h,n]=deal(varargin{:}); L=legend(a,h,n,'Orientation','horizontal','Location','northoutside','Box','off','FontSize',8.5); L.ItemTokenSize=[14 8];
case 'save', [f,d,n]=deal(varargin{:}); if ~isfolder(d), mkdir(d); end, drawnow; exportgraphics(f,fullfile(d,[n '.png']),'Resolution',200,'BackgroundColor','white'); close(f); fprintf('  %s\n',n);
case 'csv', varargout{1}=readtable(varargin{1},'Delimiter',',','TextType','string','VariableNamingRule','preserve','Encoding','UTF-8','ReadVariableNames',true,'NumHeaderLines',0);
end
end
