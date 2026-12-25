% 只运行第 7 步：直接反复仿真优化，4 个随机起点（暂停或重启电脑后从这里继续；已完成的起点会跳过）
root=fileparts(fileparts(mfilename('fullpath'))); cd(root); addpath(root); ev_setup; addpath(fullfile(root,'pipeline')); r=fullfile(root,'results'); ev_scenario('reset');
ev_opt_pool(2);
for s=1:4, if ~isfile(fullfile(r,'opt',sprintf('nsga2_SIM_s%d_v2.mat',s))), ev_nsga2('SIM',40,20,s,[],2); end, end
ev_note('sim',1,1); delete(gcp('nocreate')); disp('LANE A DONE');
