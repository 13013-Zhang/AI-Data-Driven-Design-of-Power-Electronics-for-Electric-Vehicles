function wave_run(ids)
%WAVE_RUN  跑全部正式工况并保存波形，每个工况一个文件 data/<编号>.mat。
%  wave_run                 跑全部；已有数据的会跳过，所以断线或关机后重新运行就能接着跑
%  wave_run("main_053")     只跑指定编号
%  wave_run("check")        不仿真，只和正式结果核对
% 参数和正式结果完全一样；跑完后和正式 CSV 逐项核对，写到 data/check_official.csv。不改动 results。
T=wave_cases; if nargin, T=T(ismember(T.id,string(ids)),:); end, here=fileparts(mfilename('fullpath')); d=fullfile(here,'data'); z=wave_cache; %#ok<NASGU>
old=dir(fullfile(d,'hv_*.mat')); w0=warning('off','all'); zw=onCleanup(@() warning(w0)); %#ok<NASGU>
for k=1:height(T)
    f=fullfile(d,T.id(k)+".mat"); if isfile(f), continue, end, a=T.args{k}; C=ev_case(a{:}); t0=tic; Simulink.sdi.clear;
    try
    if T.set(k)=="validate"      % 与 ev_sweep 相同：先求稳态结温，再用同样的短仿真跑两个模型
        R=ev_run(C,'A'); Tj=[R.TjT R.TjD]; C=ev_case(a{:},'nSettle',ev_settle(a{:}),'nMeas',1,'maxTjIter',1); if isfield(R,'x0'), C.x0=R.x0; end, [R,o]=ev_run(C,'A',Tj); W=pack(R,o,C); clear o; [R,o]=ev_run(C,'B',Tj); W(2)=pack(R,o,C); clear o
    else
        W=[]; for q=1:numel(old), M=matfile(fullfile(d,old(q).name)); if strcmp(M.model,'A')&&isequal(M.C,C), W=struct('y',M.y,'Ts',M.Ts,'f1',M.f1,'C',C,'R',M.R); break, end, end      % 以前跑过同样的工况，直接用
        if isempty(W), [R,o]=ev_run(C,'A'); W=pack(R,o,C); clear o, end
    end
    catch e, fprintf('%s 失败：%s\n',T.name(k),e.message); continue, end
    save(f+".tmp",'W'); movefile(f+".tmp",f); fprintf('%s  %.0f 秒\n',T.name(k),toc(t0));
end
if ~nargin||isequal(ids,"check"), check(d,fileparts(here)); end
end
function W=pack(R,o,C)
if ~R.ok, error('没有结果：%s',R.msg); end
P=o.P; n=round(min(2,C.nMeas)/P.f1/P.Ts); W=struct('y',single(o.y(end-n:end-1,1:9)),'Ts',P.Ts,'f1',P.f1,'C',C,'R',R);
end
function check(d,root)
T=wave_cases; F={'eff','Ploss','THDi','THDv','I1pk','Te','dVdc','TjT'}; X={};
for s=["main" "fsw" "validate"], O=readtable(fullfile(root,'results',s+"_all.csv"),'TextType','string','VariableNamingRule','preserve'); Q=T(T.set==s,:);
    for k=1:height(Q), f=fullfile(d,Q.id(k)+".mat"); if ~isfile(f), continue, end, L=load(f);
        for m=1:numel(L.W), md=["A" "B"]; w=O(O.('case')==Q.k(k)&O.model==md(m),:); e=cellfun(@(v) abs(L.W(m).R.(v)-w.(v))/max(abs(w.(v)),1e-9),F); if ~isfinite(max(e))||w.Te==0, e(6)=0; end, X(end+1,:)={Q.id(k),md(m),max(e),L.W(m).R.eff,w.eff,L.W(m).R.THDi,w.THDi}; end, end, end %#ok<AGROW>
X=cell2table(X,'VariableNames',{'id','model','maxRelDiff','eff','effOfficial','THDi','THDiOfficial'}); writetable(X,fullfile(d,'check_official.csv')); fprintf('核对 %d 行，最大相对差 %.2g，超过 0.1%% 的有 %d 行\n',height(X),max(X.maxRelDiff),nnz(X.maxRelDiff>1e-3));
end
