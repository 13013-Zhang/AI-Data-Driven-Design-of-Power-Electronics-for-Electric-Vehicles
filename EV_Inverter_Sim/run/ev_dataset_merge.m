function T = ev_dataset_merge(tag)
%EV_DATASET_MERGE  合并训练数据，按编号排序，保存为 results/<tag>_all.csv
% valid=1 才能用于训练效率等指标；feasible=0 表示过热或电容过载，保留给模型学习边界
if nargin<1, tag='dataset'; end
r=fullfile(ev_setup,'results'); d=dir(fullfile(r,[tag '_part*.csv'])); T=[];
for k=1:numel(d)
    f=fullfile(r,d(k).name); o=detectImportOptions(f); o=setvartype(o,{'dev','mod','msg'},'char'); T=[T;readtable(f,o)]; %#ok<AGROW>
end
T=sortrows(T,'id'); P=ev_dataset_plan(height(T)); assert(isequal(T.id,P.id) && max(abs(T.speed-P.speed))<1e-6 && isequal(T.dev,P.dev),'数据和设计点不一致');
for k=find(T.ok~=1 & cellfun(@isempty,T.msg))'          % 续跑时丢失的失败原因：重新计算
    R=ev_point(table2struct(P(k,:))); assert(~R.ok); T.msg{k}=R.msg;
end
writetable(T,fullfile(r,[tag '_all.csv']));
end
