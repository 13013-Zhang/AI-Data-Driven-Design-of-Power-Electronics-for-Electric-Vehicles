function L = ev_cases(set)
%EV_CASES  对比工况清单（cell，每格是 ev_case 的参数）。set = 'main' | 'fsw' | 'validate'
dv={48,'simos100';400,'igbt750';400,'sic750';400,'simos650';800,'igbt1200';800,'sic1200';1000,'igbt1700';1000,'sic1700'};
md={'SIXSTEP','SPWM','THIPWM','SVPWM','DPWM'}; L={};
op={{'load','RL'},{'load','PMSM','speed',4000,'torque',150},{'load','PMSM','speed',10000,'torque',100}};
switch set
case 'main'       % 8 器件 x 5 调制 x 3 工况；48 V 的转矩按 5 kW / 150 kW 缩小
    for d=1:size(dv,1), for m=1:5, for o=1:3, L{end+1}=[{'Vdc',dv{d,1},'dev',dv{d,2},'mod',md{m}},sc(op{o},dv{d,1})]; end, end, end %#ok<*AGROW>
case 'fsw'        % 开关频率扫描
    for d=2:size(dv,1), if d==4, continue, end, for f=[5 8 15 20 30]*1e3, L{end+1}=[{'Vdc',dv{d,1},'dev',dv{d,2},'fsw',f},op{2}]; end, end
case 'validate'   % 用模型 B 复核
    for d=1:size(dv,1), L{end+1}=[{'Vdc',dv{d,1},'dev',dv{d,2}},sc(op{2},dv{d,1})]; end
    for m=[1 2 3 5], L{end+1}=[{'Vdc',800,'dev','sic1200','mod',md{m}},op{1}]; end
    L{end+1}=[{'Vdc',800,'dev','sic1200','mod','SIXSTEP'},op{3}]; L{end+1}=[{'Vdc',400,'dev','igbt750','mod','DPWM'},op{3}];
    L{end+1}=[{'Vdc',800,'dev','igbt1200'},op{1}];
end
end
function o=sc(o,V), if V==48 && numel(o)>2, o{6}=o{6}*5/150; end, end
