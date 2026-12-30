function T = wave_cases()
%WAVE_CASES  全部正式高压对比工况（165 个），编号和 results 里 CSV 的 case 列一致。
%  main_001..main_120  8 种器件 x 5 种调制 x 3 种工况（results/main_all.csv）
%  fsw_01..fsw_30      开关频率扫描（results/fsw_all.csv）
%  val_01..val_15      同一工况用模型 A 和模型 B 各跑一次（results/validate_all.csv）
% 查找例子：T=wave_cases; T(T.dev=="sic1200" & T.op=="4000rpm",:)
ev_=fileparts(fileparts(mfilename('fullpath'))); addpath(ev_); ev_setup; S={'main','main_%03d';'fsw','fsw_%02d';'validate','val_%02d'}; r={};
for s=1:3, L=ev_cases(S{s,1}); for k=1:numel(L)
    C=ev_case(L{k}{:}); if strcmp(C.load,'RL'), op='RL'; else, op=sprintf('%drpm',C.speed); end, id=sprintf(S{s,2},k); t=C.torque; if strcmp(op,'RL'), t=NaN; end
    n=sprintf('%s_%gV_%s_%s_%s',id,C.Vdc,C.dev,C.mod,op); if s==2, n=sprintf('%s_%gkHz',n,C.fsw/1e3); end
    r(end+1,:)={id,S{s,1},k,C.Vdc,C.dev,C.mod,op,t,C.fsw,n,L{k}}; end, end %#ok<AGROW>
T=cell2table(r,'VariableNames',{'id','set','k','Vdc','dev','mod','op','torque','fsw','name','args'}); for v={'id','set','dev','mod','op','name'}, T.(v{1})=string(T.(v{1})); end
end
