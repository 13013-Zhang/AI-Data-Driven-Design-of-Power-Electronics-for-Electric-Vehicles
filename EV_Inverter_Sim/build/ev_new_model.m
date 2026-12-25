function f = ev_new_model(mdl)
%EV_NEW_MODEL  新建空模型并设置定步长离散求解器；返回保存路径
f = fullfile(fileparts(fileparts(mfilename('fullpath'))),'models',[mdl '.slx']);
if bdIsLoaded(mdl), close_system(mdl,0); end
if isfile(f)                                  % 不删除旧模型：移到 models/backup，以免丢掉手动修改
    b=fullfile(fileparts(f),'backup'); if ~isfolder(b), mkdir(b); end
    movefile(f,fullfile(b,[mdl '_' char(datetime('now','Format','yyyyMMdd_HHmmss')) '.slx']));
end
new_system(mdl); load_system('simulink');
set_param(mdl,'SolverType','Fixed-step','Solver','FixedStepDiscrete','FixedStep','P.Ts','StopTime','P.Tstop', ...
    'EnableMultiTasking','off','SaveOutput','off','SaveTime','off','SignalLogging','off','ReturnWorkspaceOutputs','on', ...
    'AlgebraicLoopMsg','error','UnconnectedInputMsg','error','UnconnectedOutputMsg','error','UnconnectedLineMsg','error', ...
    'PostLoadFcn',sprintf('addpath(fileparts(fileparts(which(''%s'')))); ev_default_params(''%s'');',mdl,mdl));
end
