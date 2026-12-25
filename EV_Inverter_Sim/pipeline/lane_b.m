% 全套重跑，副线：一半数据 -> ANN、随机森林训练 -> 对比工况 -> 16 个文献工况 -> 模型 A/B 复核
root=fileparts(fileparts(mfilename('fullpath'))); cd(root); addpath(root); ev_setup; addpath(fullfile(root,'pipeline')); r=fullfile(root,'results'); ev_scenario('reset');
if ~isfile(fullfile(r,'dataset_all.csv')), ev_dataset(2,2); end, ev_note('data_b',1,1); ev_wait('merged',2);
ev_ml_train('ANN'); ev_ml_train('RF'); ev_note('mlb',1,1);
Simulink.sdi.setAutoArchiveMode(false); Simulink.sdi.setArchiveRunLimit(0);
q={'main','fsw','validate'}; for j=1:3, if ~isfile(fullfile(r,[q{j} '_all.csv'])), ev_rerun_sic(q{j},['c_' q{j}]); end, end
if ~isfile(fullfile(root,'literature_check','simulink_16cases.csv')), ev_lit16; end, ev_note('lit',1,1);
ev_wait('verify',4); ev_check_b; ev_note('modelb',1,1); disp('LANE B DONE');
