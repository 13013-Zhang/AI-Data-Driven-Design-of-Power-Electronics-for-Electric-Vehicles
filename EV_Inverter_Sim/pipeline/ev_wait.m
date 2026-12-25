function ev_wait(name,hours)
%EV_WAIT  等另一个 MATLAB 完成某个步骤（results/live/<name>.csv 里 done = total）
% 第 7 步开始前会检查 results/live/PAUSE_BEFORE_7：有这个文件就停在这里并退出，之后运行 pipeline/lane_a7.m 接着算
if nargin<2, hours=4; end, r=fullfile(ev_setup,'results','live'); f=fullfile(r,[name '.csv']); t=tic; ok=false;
while ~ok
    try, T=readtable(f); ok=T.done>=T.total; catch, end
    if toc(t)>hours*3600, error('等待 %s 超时',name); end, if ~ok, pause(10); end
end
if strcmp(name,'modelb') && isfile(fullfile(r,'PAUSE_BEFORE_7')), disp('PAUSED BEFORE STEP 7'); exit(0); end
end
