function varargout = af(what,varargin)
%AF  画图共用的小工具：统一字体、颜色、坐标轴样式和保存方式
%  c=af('col')            固定的颜色顺序
%  [f,t]=af('fig',标题,行,列,[宽 高])   新建图
%  a=af('ax',t,标题,x轴,y轴)            新建一格
%  af('leg',a,h,名称)                   图例放在上方
%  af('save',f,文件夹,文件名)           存成 200 dpi 的 PNG 并关闭
%  af('dir',文件夹)                     当前语言的保存位置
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
case 'save'     % 中文版存在原来的文件夹，英文版存在旁边的 en 文件夹。setenv('FIG_LANG','zh') 或 'en' 时只存一种
    [f,d,n]=deal(varargin{:}); g=getenv('FIG_LANG'); L={'zh','en'}; if any(strcmp(g,L)), L={g}; end
    for k=1:numel(L), if strcmp(L{k},'en'), english(f); d=af('dir',d,'en'); end, if ~isfolder(d), mkdir(d); end, drawnow; exportgraphics(f,fullfile(d,[n '.png']),'Resolution',200,'BackgroundColor','white'); end
    close(f); fprintf('  %s\n',n);
case 'dir', d=varargin{1}; if nargin>2||strcmp(getenv('FIG_LANG'),'en'), [p,q]=fileparts(d); d=fullfile(p,'en',q); end, varargout{1}=d;
case 'csv', varargout{1}=readtable(varargin{1},'Delimiter',',','TextType','string','VariableNamingRule','preserve','Encoding','UTF-8','ReadVariableNames',true,'NumHeaderLines',0);
end
end
function english(f)
% 把图里全部文字换成英文；先固定坐标范围和刻度，保证和中文版一样。标题太长时缩小字号
drawnow; A=findall(f,'Type','axes');
for a=A', set(a,'XLim',a.XLim,'YLim',a.YLim); for q='XY', k=[q 'TickLabel']; if strcmp(a.([k 'Mode']),'manual'), set(a,[q 'Tick'],a.([q 'Tick'])); a.(k)=af_en(a.(k)); end, end, end
T=findall(f,'Type','text'); for x=findall(f,'Type','tiledlayout')', T=[T;x.Title;x.Subtitle]; end, for x=findall(f,'Type','colorbar')', T=[T;x.Label]; end %#ok<AGROW>
for x=unique(T)', s=x.String; z=af_en(s); if ~isequal(s,z), x.String=z; end, end
for x=findall(f,'Type','legend')', x.String=af_en(x.String); end, for x=findall(f,'Type','constantline')', x.Label=af_en(x.Label); end
drawnow; W=f.Position(3);
for x=findall(f,'Type','tiledlayout')', fit(x.Title,W-20); fit(x.Subtitle,W-20); end
for a=A', p=getpixelposition(a,true); w=p(3); if isa(a.Parent,'matlab.graphics.layout.TiledChartLayout'), w=min(p(3),W/a.Parent.GridSize(2)*a.Layout.TileSpan(2)-8); end, fit(a.Title,w); fit(a.Subtitle,w); end
end
function fit(t,w)
if isempty(t.String), return, end
for k=1:12, if isprop(t,'Extent'), u=t.Units; t.Units='pixels'; e=t.Extent(3); t.Units=u; else, a=axes(ancestor(t,'figure'),'Units','pixels','Visible','off'); x=text(a,0,0,t.String,'Units','pixels','FontSize',t.FontSize,'FontName',t.FontName,'FontWeight',t.FontWeight); e=x.Extent(3); delete(a); end
    if e<=w||t.FontSize<=6.5, break, end, t.FontSize=max(6.5,t.FontSize*max(.9,w/e)); drawnow; end
end
