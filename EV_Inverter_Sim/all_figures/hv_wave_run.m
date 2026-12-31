function hv_wave_run(only)
%HV_WAVE_RUN  跑有代表性的高压工况，把最后 2 个基波周期的波形存到 data/hv_<编号>.mat。
%   hv_wave_run          跑全部；已有数据的工况会跳过，可以中断后重跑
%   hv_wave_run({'D4'})  只跑指定编号
% 只读取原来的模型和程序，不改动 results 里的正式结果。指标汇总写到 data/hv_metrics.csv。
here=fileparts(mfilename('fullpath')); addpath(fileparts(here)); ev_setup; d=fullfile(here,'data');
fc=Simulink.fileGenControl('getConfig'); cc=fullfile(tempdir,'hv_wave_cache'); if ~isfolder(cc), mkdir(cc); end   % 缓存放在临时文件夹，不影响正在打开的模型
Simulink.fileGenControl('set','CacheFolder',cc,'CodeGenFolder',cc); z=onCleanup(@() Simulink.fileGenControl('setConfig','config',fc));
L=hv_cases; if nargin, L=L(ismember(L(:,1),only),:); end
for k=1:size(L,1)
    id=L{k,1}; f=fullfile(d,['hv_' id '.mat']); if isfile(f), continue, end
    a=L{k,4}; t0=tic; if L{k,3}=='B', a=[a {'nSettle',ev_settle(a{:}),'nMeas',1,'maxTjIter',1}]; end %#ok<AGROW>
    C=ev_case(a{:}); if L{k,3}=='B', R0=ev_run(ev_case(L{k,4}{:}),'A'); [R,o]=ev_run(C,'B',[R0.TjT R0.TjD]); else, [R,o]=ev_run(C,'A'); end    % 模型 B 沿用模型 A 的稳态结温
    if ~R.ok, warning('%s 没有结果：%s',id,R.msg); continue, end
    P=o.P; n=round(min(2,C.nMeas)/P.f1/P.Ts); y=single(o.y(end-n:end-1,1:9)); Ts=P.Ts; f1=P.f1; Tc=1/C.fsw; name=L{k,2}; model=L{k,3}; %#ok<NASGU>
    save(f,'y','Ts','f1','Tc','name','model','C','R'); clear o y
    fprintf('%s %s：效率 %.2f%%，THD %.2f%%，用时 %.0f 秒\n',id,name,R.eff,R.THDi,toc(t0));
end
T=table; L=hv_cases; for k=1:size(L,1), f=fullfile(d,['hv_' L{k,1} '.mat']); if isfile(f), S=load(f,'R'); r=struct2table(rmfield(S.R,intersect(fieldnames(S.R),{'msg','x0','dcMax','dlt'})),'AsArray',true); r.id=string(L{k,1}); T=[T;movevars(r,'id','Before',1)]; end, end %#ok<AGROW>
writetable(T,fullfile(d,'hv_metrics.csv'));
end
