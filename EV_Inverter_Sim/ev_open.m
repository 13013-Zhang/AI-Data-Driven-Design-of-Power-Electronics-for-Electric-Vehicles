function mdl = ev_open(which,varargin)
%EV_OPEN  打开模型并载入参数，之后可以直接点 Run。
%   ev_open('A')                                 模型 A，默认 800 V SiC、SVPWM、电机负载
%   ev_open('A','load','RL')                     模型 A，RL 负载
%   ev_open('B','Vdc',400,'dev','igbt750')       模型 B，400 V IGBT
% 可改参数见 config/ev_case.m。换参数时重新运行本命令即可。
ev_setup; if nargin<1, which='A'; end
if upper(which)=='B' && ~any(strcmp(varargin,'nSettle')), varargin=[varargin {'nSettle',ev_settle(varargin{:}),'nMeas',1}]; end   % 模型 B 较慢：跳过启动瞬态后只统计 1 个基波周期
C=ev_case(varargin{:}); D=ev_devices(C.dev); [P,ok,msg]=ev_params(C); if ~ok, error(msg); end
if upper(which)=='A', mdl=['EV_ModelA_' C.load]; else, mdl=['EV_ModelB_' C.load '_' D.type]; end
assignin('base','P',P); assignin('base','C',C);
open_system(mdl);
fprintf('已打开 %s ：%g V, %s, %s, %g kHz\n',mdl,C.Vdc,C.dev,C.mod,C.fsw/1e3);
end
