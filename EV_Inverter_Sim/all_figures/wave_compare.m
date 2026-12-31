function wave_compare(ids,name,show)
%WAVE_COMPARE  把几个工况画在一张图里对比：每列一个工况，每行一个量，同一行坐标范围相同。
%  wave_compare(["main_052" "main_053" "main_055"])            存到 my_compare 文件夹
%  wave_compare(["main_053" "fsw_16"],'我的对比')               自己取文件名
%  wave_compare(["main_053" "fsw_16"],'',true)                 在 MATLAB 窗口里打开，不存文件
%  wave_compare('sets')                                        画预先排好的整套对比图，存到 compare_sets
% 编号用 wave_cases 查；wave_design 返回的编号也可以用。建议一次不超过 8 个。
here=fileparts(mfilename('fullpath')); if nargin<3, show=false; end
if isequal(ids,'sets'), sets(here); return, end
ids=string(ids); if nargin<2||isempty(name), name=char(strjoin(ids,'__')); end, f=draw(ids,'自选工况对比'); if show, f.Visible='on'; else, af('save',f,fullfile(here,'my_compare'),name); end
end
function sets(here)
T=wave_cases; d=fullfile(here,'compare_sets'); M=T(T.set=="main",:); O=["RL" "4000rpm" "10000rpm"]; P=["RL 负载" "4000 rpm" "10000 rpm"];
for v=unique(M.dev,'stable')', for o=1:3, q=M(M.dev==v&M.op==O(o),:); go(d,sprintf('modulation_%s_%s',v,O(o)),q.id,sprintf('%g V %s，%s：5 种调制方式',q.Vdc(1),v,P(o))); end, end
for m=unique(M.mod,'stable')', for o=1:3, q=M(M.mod==m&M.op==O(o)&M.Vdc>48,:); go(d,sprintf('device_%s_%s',m,O(o)),q.id,sprintf('%s，%s：7 种高压器件',m,P(o))); end, end
for v=unique(M.dev,'stable')', q=M(M.dev==v&M.mod=="SVPWM",:); go(d,sprintf('operating_%s_SVPWM',v),q.id,sprintf('%g V %s，SVPWM：3 种工况',q.Vdc(1),v)); end
F=T(T.set=="fsw",:); for v=unique(F.dev,'stable')', q=[F(F.dev==v,:);M(M.dev==v&M.mod=="SVPWM"&M.op=="4000rpm",:)]; q=sortrows(q,'fsw'); go(d,sprintf('fsw_%s',v),q.id,sprintf('%g V %s，SVPWM，4000 rpm，150 Nm：6 种开关频率',q.Vdc(1),v)); end
end
function go(d,n,ids,s), if ~isfile(fullfile(af('dir',d),[n '.png'])), af('save',draw(ids,s),d,n); end, end
function f=draw(ids,s)
c=af('col'); n=numel(ids); K=cell(1,n); for k=1:n, K{k}=wave_load(ids(k)); end
% 只把真正不同的参数写进每列标题
g=@(F) cellfun(F,K,'UniformOutput',false); p={g(@(S) sprintf('%g V %s',S.C.Vdc,S.C.dev)),g(@(S) S.C.mod),g(@(S) sprintf('%g kHz',S.C.fsw/1e3)),g(@(S) S.op)}; p=p(cellfun(@(x) numel(unique(x))>1,p)); if isempty(p), p={cellstr(ids)}; end

[f,t]=af('fig',[s '；三相图中蓝 U、橙 V、绿 W'],6,n,[max(700,255*n+60) 1250]); a=gobjects(6,n);
for r=1:6, for k=1:n, S=K{k}; x=S.ms*S.f1/1e3; V=S.C.Vdc; q=x<=1; x=x(q); y=''; b='';
    switch r
    case 1, u=cellfun(@(z) z{k},p,'UniformOutput',false); w=cell(1,ceil(numel(u)/2)); for j=1:numel(w), w{j}=strjoin(u(2*j-1:min(2*j,end)),'，'); end, h=[{sprintf('%s',strrep(ids(k),'_','\_'))},w,{sprintf('效率 %.2f%%，THD %.2f%%',S.R.eff,S.R.THDi)}]; y='相电流 (A)'; D=S.i(q,:);
    case 2, h='相电压'; y='相电压 (V)'; D=S.phA(q,:);
    case 3, h='线电压 U-V'; y='线电压 (V)';
    case 4, h=sprintf('母线波动，峰峰值 %.3g V',max(S.vdc)-min(S.vdc)); y='母线电压 - 平均值 (V)'; D=S.vdc(q)-mean(S.vdc);
    case 5, h=sprintf('%s，平均 %.4g %s',S.lastN,mean(S.last,'omitnan'),S.lastU); y=[S.lastN ' (' S.lastU ')']; D=S.last(q); b='时间（基波周期数）';
    case 6, h='U 相电流频谱'; y='占基波 %'; b='频率 (kHz)';
    end
    if k>1, y=''; end, z=af('ax',t,h,b,y); a(r,k)=z;
    if r==3, plot(z,x,S.ll(q,1),'Color',[.62 .76 .94],'LineWidth',.4); plot(z,x,S.llA(q,1),'Color',c(1,:),'LineWidth',1.6);
    elseif r==6, [fr,D]=wave_spec(S,S.i(:,1)); stem(z,fr,D,'Marker','none','Color',c(1,:),'LineWidth',1); axis(z,[0 fr(end) 0 max(D(fr>1.5*S.f1/1e3))*1.1]);
    elseif size(D,2)==3, for j=1:3, plot(z,x,D(:,j),'Color',c(j,:),'LineWidth',1.1); end
    else, plot(z,x,D,'Color',c(1,:),'LineWidth',.8); end
    if r<6, xlim(z,[0 1]); end
end, end
for r=1:6, m=cell2mat(get(a(r,:),{'YLim'})); if r==5 && numel(unique(cellfun(@(S) S.lastU,K,'UniformOutput',false)))>1, continue, end, set(a(r,:),'YLim',[min(m(:,1)) max(m(:,2))]); end, m=cell2mat(get(a(6,:),{'XLim'})); set(a(6,:),'XLim',[0 max(m(:,2))]);      % 同一行统一坐标
end
