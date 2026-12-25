% 全套重跑，主线：数据 -> GPR 训练 -> AI 优化 -> 仿真核对 -> 敏感性分析 -> 直接反复仿真。中断后重新运行会跳过已完成的部分
root=fileparts(fileparts(mfilename('fullpath'))); cd(root); addpath(root); ev_setup; addpath(fullfile(root,'pipeline')); r=fullfile(root,'results'); ev_scenario('reset');
if ~isfile(fullfile(r,'dataset_all.csv')), ev_dataset(1,2); ev_note('data_a',1,1); ev_wait('data_b',2); ev_dataset_merge; end
ev_note('merged',1,1); ev_ml_train('GPR'); ev_note('gpr',1,1); ev_wait('mlb',4); ev_ml_report; close all force
k={'GPR','ANN'}; n=0; tags={};
for s=1:4, for j=1:2
    t=sprintf('%s_s%d_v2',k{j},s); if ~isfile(fullfile(r,'opt',['nsga2_' t '.mat'])), ev_nsga2(k{j},200,100,s,[],2); end
    T=ev_rd(fullfile(r,'opt',['front_' t '.csv'])); [~,o]=sort(T.cost+T.costMotor); T=T(o(unique(round(linspace(1,height(T),20)))),:); writetable(T,fullfile(r,'opt',['front_' t '_sample.csv'])); tags{end+1}=[t '_sample']; n=n+1; ev_note('opt',n,10); %#ok<SAGROW>
end, end
for j=1:2, t=sprintf('%s_s1_Lfix_v2',k{j}); if ~isfile(fullfile(r,'opt',['nsga2_' t '.mat'])), ev_nsga2(k{j},200,100,1,1,2); end, tags{end+1}=t; n=n+1; ev_note('opt',n,10); end
if ~isfile(fullfile(r,'opt','verified.txt')), ev_opt_verify(tags,2,'verify_v2.csv');
    T=ev_rd(fullfile(root,'backup_before_E0','results','opt','check_sic1700_strict.csv')); [~,~,R]=ev_opt_eval(T(:,1:7),ev_opt_problem(2),'SIM'); writetable(R,fullfile(r,'opt','check_sic1700_strict.csv')); writelines("ok",fullfile(r,'opt','verified.txt')); end
ev_note('verify',1,1); delete(gcp('nocreate'));
ev_sens_run; ev_sens_verify; ev_note('sens',1,1); delete(gcp('nocreate'));
ev_wait('modelb',4); ev_opt_pool(2);
for s=1:4, if ~isfile(fullfile(r,'opt',sprintf('nsga2_SIM_s%d_v2.mat',s))), ev_nsga2('SIM',40,20,s,[],2); end, end
ev_note('sim',1,1); delete(gcp('nocreate')); disp('LANE A DONE');
