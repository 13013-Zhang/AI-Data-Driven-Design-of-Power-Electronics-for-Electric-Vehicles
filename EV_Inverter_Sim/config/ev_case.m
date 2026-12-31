function C = ev_case(varargin)
%EV_CASE  一个仿真工况的全部可改参数。
%  C = ev_case('Vdc',800,'dev','sic1200','mod','SVPWM','load','PMSM','fsw',10e3)
% 未指定的参数取默认值，默认值随母线电压变化。
C = struct('Vdc',800,'dev','','mod','SVPWM','load','PMSM','fsw',10e3, ...
    'speed',4000,'torque',150,'Lscale',1, ...   % PMSM 工况：转速 rpm、转矩 Nm
    'm',0.80,'pf',0.90,'f1',250, ... % RL 工况：调制度（相对 Vdc/2）、功率因数、基波频率 Hz
    'Prl',[],'Lload',[], ...         % RL 工况：输出功率 W；每相电感 H（空 = 由 pf 计算）
    'Prated',[], 'Cdc',[],'ESR',1e-3,'Rbat',[],'Lbat',[], ...
    'RgOn',[],'RgOff',[],'tdead',[],'Tf',[],'dtcomp',1, ...
    'Ts',0.2e-6,'nSettle',4,'nMeas',4,'maxTjIter',4,'x0',[]);   % x0：六步方波的初始 [id iq 电压角]，空 = 自动计算
for k=1:2:numel(varargin)
    if ~isfield(C,varargin{k}), error('ev_case: 没有名为 "%s" 的参数',varargin{k}); end
    C.(varargin{k}) = varargin{k+1};
end
%          Vdc  峰值功率  Cdc     Rbat   Lbat    默认器件
tab = {     48,  5e3,    2e-3,   2e-3,  0.2e-6, 'simos100'
           400,  150e3,  600e-6, 20e-3, 1e-6,   'sic750'
           800,  150e3,  400e-6, 50e-3, 1e-6,   'sic1200'
          1000,  150e3,  300e-6, 70e-3, 1e-6,   'sic1700'};
[~,i] = min(abs(cell2mat(tab(:,1))-C.Vdc));
def = {'Prated','Cdc','Rbat','Lbat','dev'};
for k=1:5, if isempty(C.(def{k})), C.(def{k}) = tab{i,k+1}; end, end
if isempty(C.Prl), C.Prl = C.Prated*2/3; end
D = ev_devices(C.dev);
if C.Vdc > 0.72*D.VCES, error('ev_case: %s 的耐压 %g V 对 %g V 母线裕量不足',C.dev,D.VCES,C.Vdc); end
for f={'RgOn','RgOff','tdead','Tf'}, if isempty(C.(f{1})), C.(f{1}) = D.(f{1}); end, end
C.mod = upper(C.mod); C.load = upper(C.load);
end
