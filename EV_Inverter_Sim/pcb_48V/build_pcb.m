function mdl = build_pcb(kind)
%BUILD_PCB  按嘉立创原理图逐个元件生成电路级模型（Simscape Electrical）
% build_pcb('detail')  PCB_48V.slx       完整电路：MOS 管电容、驱动、自举、栅极网络全部建模，很慢，用来看开关波形
% build_pcb('leg')     PCB_48V_leg.slx   单个桥臂加恒流负载，用来算开关损耗表
% build_pcb('motor')   PCB_48V_motor.slx 快速模型，负载换成 GM4108H 电机（恒速源代表稳态转速）
% build_pcb('fast')    PCB_48V_fast.slx  同一块板，MOS 管换成理想开关 + 导通电阻 + 体二极管 + 等效输出电容，用来算整个 50 Hz 周期
if nargin<1, kind='detail'; end
if strcmp(kind,'leg'), mdl=build_leg(); return, end
mot=strcmp(kind,'motor'); fast=strcmp(kind,'fast')||mot; mdl='PCB_48V'; if fast, mdl='PCB_48V_fast'; end, if mot, mdl='PCB_48V_motor'; end
here=fileparts(mfilename('fullpath')); f=fullfile(here,[mdl '.slx']);
for l={'simulink','ee_lib','fl_lib','nesl_utility'}, load_system(l{1}); end
if bdIsLoaded(mdl), close_system(mdl,0); end
new_system(mdl); 
E='fl_lib/Electrical/Electrical Elements/'; X='fl_lib/Electrical/Electrical Sensors/'; U='nesl_utility/'; S='ee_lib/Semiconductors & Converters/';
set_param(mdl,'Solver','daessc','StopTime','P.Tstop','RelTol','1e-3','AbsTol','1e-4','MaxStep','5e-6','SaveOutput','off','SaveTime','off','SignalLogging','off', ...
    'ReturnWorkspaceOutputs','on','PostLoadFcn','if ~exist(''P'',''var''), P=pcb_case(); end');
A=@(src,nm,pos,varargin) add_block(src,[mdl '/' nm],'Position',pos,varargin{:}); W=@(varargin) ev_line(mdl,varargin{:});
% ================= PWM =================
A('simulink/Sources/Clock','time',[20 60 40 80]);
A('simulink/Discrete/Zero-Order Hold','每个 PWM 周期采样一次',[70 55 105 85],'SampleTime','P.Tc');
b=[mdl '/调制程序 (SPWM SVPWM)']; add_block('simulink/User-Defined Functions/MATLAB Function',b,'Position',[140 45 270 95]);
c=find(sfroot,'-isa','Stateflow.EMChart','Path',b); c.Script=fileread(fullfile(here,'pcb_modulator.m'));
for d=find(c,'-isa','Stateflow.Data')', if strcmp(d.Name,'P'), d.Scope='Parameter'; elseif strcmp(d.Name,'d'), d.Props.Array.Size='3'; end, end
A('simulink/Sources/Repeating Sequence','10 kHz 三角载波',[140 130 180 160],'rep_seq_t','[0 0.5 1]*P.Tc','rep_seq_y','[1 0 1]');
A('simulink/Math Operations/Bias','上管让出半个死区',[310 40 350 70],'Bias','-P.dd'); A('simulink/Math Operations/Bias','下管让出半个死区',[310 90 350 120],'Bias','P.dd');
A('simulink/Logic and Bit Operations/Relational Operator','上管开',[400 45 430 75],'Operator','>'); A('simulink/Logic and Bit Operations/Relational Operator','下管开',[400 95 430 125],'Operator','<');
A('simulink/Math Operations/Gain','上管使能',[460 45 500 75],'Gain','P.en(:)','OutDataTypeStr','double'); A('simulink/Math Operations/Gain','下管使能',[460 95 500 125],'Gain','P.en(:)','OutDataTypeStr','double');
A('simulink/Signal Routing/Demux','PH',[530 40 535 80],'Outputs','3'); A('simulink/Signal Routing/Demux','PL',[530 90 535 130],'Outputs','3');
W('time/1','每个 PWM 周期采样一次/1','每个 PWM 周期采样一次/1','调制程序 (SPWM SVPWM)/1','调制程序 (SPWM SVPWM)/1','上管让出半个死区/1','调制程序 (SPWM SVPWM)/1','下管让出半个死区/1', ...
  '上管让出半个死区/1','上管开/1','10 kHz 三角载波/1','上管开/2','下管让出半个死区/1','下管开/1','10 kHz 三角载波/1','下管开/2','上管开/1','上管使能/1','下管开/1','下管使能/1','上管使能/1','PH/1','下管使能/1','PL/1');
% ================= 母线 =================
y=420;
A('fl_lib/Electrical/Electrical Sources/DC Voltage Source','电源',[40 y+60 80 y+120],'v0','P.Vdc','Orientation','down');
A([X 'Current Sensor'],'Isrc',[110 y 150 y+40]);
A([E 'Resistor'],'电源线 R',[180 y 220 y+30],'R','P.Rsrc'); A([E 'Inductor'],'电源线 L',[250 y 290 y+30],'l','P.Lsrc','r','0','g','1e-6','i_L_specify','on','i_L_priority','High','i_L','P.isrc0');
A([X 'Current Sensor'],'Icap',[330 y+60 370 y+100],'Orientation','down');
for j=1:2, n=sprintf('C%d 220uF',j); A([E 'Capacitor'],n,[330+(j-1)*70 y+130 370+(j-1)*70 y+170],'c','P.Cel','r','P.ESR','g','0','vc_specify','on','vc_priority','High','vc','P.Vdc','Orientation','down'); end
A([E 'Capacitor'],'C3 薄膜',[470 y+130 510 y+170],'c','P.Cf','r','P.Rf','g','0','vc_specify','on','vc_priority','High','vc','P.Vdc','Orientation','down');
A([X 'Voltage Sensor'],'Vbus',[530 y+130 570 y+170]); A([E 'Electrical Reference'],'PV-',[40 y+200 70 y+225]); A([U 'Solver Configuration'],'Solver',[90 y+200 130 y+230]);
A('fl_lib/Electrical/Electrical Sources/DC Voltage Source','12 V 驱动电源',[40 y+260 80 y+320],'v0','P.V12','Orientation','down'); A([X 'Current Sensor'],'I12',[110 y+250 150 y+290]);
W('电源/L1','Isrc/L1','Isrc/R2','电源线 R/L1','电源线 R/R1','电源线 L/L1','电源线 L/R1','Icap/L1','Icap/R2','C1 220uF/L1','Icap/R2','C2 220uF/L1','电源线 L/R1','C3 薄膜/L1','电源线 L/R1','Vbus/L1', ...
  '电源/R1','PV-/L1','C1 220uF/R1','PV-/L1','C2 220uF/R1','PV-/L1','C3 薄膜/R1','PV-/L1','Vbus/R2','PV-/L1','Solver/R1','PV-/L1','12 V 驱动电源/R1','PV-/L1','12 V 驱动电源/L1','I12/L1');
% ================= 三个桥臂、滤波、负载 =================
ph='UVW';
for x=1:3
    x0=680; y0=200+(x-1)*230; g=['桥臂 ' ph(x)]; if fast, fastleg([mdl '/' g],[x0 y0 x0+110 y0+150]); else, leg([mdl '/' g],[x0 y0 x0+110 y0+150],x); end
    W(sprintf('PH/%d',x),[g '/1'],sprintf('PL/%d',x),[g '/2'],'电源线 L/R1',[g '/L1'],'I12/R2',[g '/L2'],'PV-/L1',[g '/L3']);
    s=ph(x); A([X 'Voltage Sensor'],['VS' s],[860 y0+80 900 y0+120]); A([X 'Current Sensor'],['IL' s],[860 y0 900 y0+40]);
    A([E 'Inductor'],sprintf('L%d 1.2mH',x),[940 y0 980 y0+30],'l','P.L','r','P.DCR','g','0','i_L_specify','on','i_L_priority','High','i_L',sprintf('P.iL0(%d)',x));
    A([X 'Current Sensor'],['Io' s],[1160 y0 1200 y0+40]); A([E 'Resistor'],['负载 ' s],[1240 y0 1280 y0+30],'R','P.Rload'); A([X 'Voltage Sensor'],['Vo' s],[1240 y0+60 1280 y0+100]);
    W([g '/R1'],['IL' s '/L1'],[g '/R1'],['VS' s '/L1'],['VS' s '/R2'],'PV-/L1',['IL' s '/R2'],sprintf('L%d 1.2mH/L1',x),sprintf('L%d 1.2mH/R1',x),['Io' s '/L1'],['Io' s '/R2'],['负载 ' s '/L1'],['Io' s '/R2'],['Vo' s '/L1']);
    if x>1, W(['负载 ' s '/R1'],'负载 U/R1'); end
    W(['Vo' s '/R2'],'负载 U/R1');
end
cd={'C10 U-V',1,2;'C11 W-V',3,2;'C12 U-W',1,3};
for j=1:3
    A([E 'Capacitor'],cd{j,1},[1050 260+(j-1)*150 1090 300+(j-1)*150],'c','P.Cd','r','P.Rcd','g','0','vc_specify','on','vc_priority','High','vc',sprintf('P.vab0(%d)',j),'Orientation','down');
    W(sprintf('L%d 1.2mH/R1',cd{j,2}),[cd{j,1} '/L1'],sprintf('L%d 1.2mH/R1',cd{j,3}),[cd{j,1} '/R1']);
end
if mot
    A('ee_lib/Electromechanical/Permanent Magnet/PMSM','GM4108H',[1240 760 1340 880],'port_option','ee.enum.threePhasePort.expanded','nPolePairs','P.pm','pm_flux_linkage','P.lam','Ld','P.Lm','Lq','P.Lm','L0','P.Lm*0.5','Rs','P.Rm', ...
        'zero_sequence','ee.enum.park.zerosequence.exclude','axes_param','ee.enum.rotorangle.daxis','J','1e-5','lam','0','i_d_specify','on','i_d_priority','High','i_d','P.idq0(1)','i_q_specify','on','i_q_priority','High','i_q','P.idq0(2)', ...
        'angular_position_specify','on','angular_position_priority','High','angular_position','P.th0/P.pm','angular_position_unit','rad','angular_velocity_specify','on','angular_velocity_priority','High','angular_velocity','2*pi*P.f1/P.pm','angular_velocity_unit','rad/s');
    A('fl_lib/Mechanical/Mechanical Sources/Ideal Angular Velocity Source','恒速源',[1420 780 1460 820]); A('fl_lib/Mechanical/Rotational Elements/Mechanical Rotational Reference','机械地',[1420 900 1450 925]);
    A('simulink/Sources/Constant','转速 rad per s',[1300 920 1340 940],'Value','2*pi*P.f1/P.pm'); A([U 'Simulink-PS Converter'],'转速 PS',[1365 922 1390 937]);
    for x=1:3, W(['Io' ph(x) '/R2'],sprintf('GM4108H/L%d',x)); end
    W('GM4108H/R1','恒速源/L1','恒速源/R2','机械地/L1','GM4108H/R2','机械地/L1','转速 rad per s/1','转速 PS/1','转速 PS/R1','恒速源/R1');
end
% ================= 测量 =================
sig={'VSU','VSV','VSW','ILU','ILV','ILW','VoU','VoV','VoW','IoU','IoV','IoW','Vbus','Icap','Isrc','I12'};
A('simulink/Signal Routing/Mux','记录',[1500 60 1505 900],'Inputs','19');
for k=1:16
    b=['m ' sig{k}]; u='V'; if sig{k}(1)=='I', u='A'; end
    A([U 'PS-Simulink Converter'],b,[1400 60+45*k 1425 75+45*k],'Unit',u); W([sig{k} '/R1'],[b '/L1'],[b '/1'],sprintf('记录/%d',k));
end
for k=1:3, W(sprintf('桥臂 U/%d',k),sprintf('记录/%d',16+k)); end      % 上管 Vgs、下管 Vgs、自举电压
A('simulink/Sinks/To Workspace','波形',[1560 460 1620 490],'VariableName','y','SaveFormat','Structure With Time','MaxDataPoints','inf'); W('记录/1','波形/1');
b=[mdl '/功率']; add_block('simulink/User-Defined Functions/MATLAB Function',b,'Position',[1560 560 1660 600]); c=find(sfroot,'-isa','Stateflow.EMChart','Path',b);
c.Script=sprintf('function p = power(y,P)\n%%#codegen\n%% 输入、负载、电感铜损、母线电容 ESR、12 V 驱动电源\np=[P.Vdc*y(15); y(7:9)''*y(10:12); P.DCR*(y(4:6)''*y(4:6)); P.ESR/2*y(14)^2; P.V12*y(16)];\nend\n');
for d=find(c,'-isa','Stateflow.Data')', if strcmp(d.Name,'P'), d.Scope='Parameter'; elseif strcmp(d.Name,'p'), d.Props.Array.Size='5'; else, d.Props.Array.Size='19'; end, end
A('simulink/Continuous/Integrator','能量',[1700 565 1730 595],'InitialCondition','zeros(5,1)','AbsoluteTolerance','1e-6'); A('simulink/Sinks/To Workspace','能量记录',[1770 565 1830 595],'VariableName','e','SaveFormat','Structure With Time','MaxDataPoints','inf');
W('记录/1','功率/1','功率/1','能量/1','能量/1','能量记录/1');
A('simulink/Sinks/Scope','示波器',[1560 200 1600 260],'NumInputPorts','4'); 
for q={'S点',[1 2 3];'电感电流',[4 5 6];'负载相电压',[7 8 9];'U相栅极',[17 18]}', nm=['选 ' q{1}]; k=find(strcmp({'S点','电感电流','负载相电压','U相栅极'},q{1}));
    A('simulink/Signal Routing/Selector',nm,[1530 170+25*k 1545 185+25*k],'InputPortWidth','19','Indices',mat2str(q{2})); W('记录/1',[nm '/1'],[nm '/1'],sprintf('示波器/%d',k)); end
set_param([mdl '/示波器'],'OpenAtSimulationStart','off');
if fast, set_param(mdl,'Solver','ode23t','MaxStep','1e-6'); set_param([mdl '/Solver'],'UseLocalSolver','on','LocalSolverChoice','NE_BACKWARD_EULER_ADVANCER','LocalSolverSampleTime','P.Ts','DoFixedCost','on','MaxNonlinIter','5'); end
save_system(mdl,f);
end
function mdl = build_leg()
% 单桥臂开关测试：恒流 P.Itest 从 S 点流出，5 us 时上管开通，15 us 时关断
mdl='PCB_48V_leg'; f=fullfile(fileparts(mfilename('fullpath')),[mdl '.slx']); for l={'simulink','ee_lib','fl_lib','nesl_utility'}, load_system(l{1}); end
if bdIsLoaded(mdl), close_system(mdl,0); end
new_system(mdl); set_param(mdl,'Solver','daessc','StopTime','20e-6','RelTol','1e-4','AbsTol','1e-5','MaxStep','1e-7','SaveOutput','off','SaveTime','off','SignalLogging','off','ReturnWorkspaceOutputs','on');
E='fl_lib/Electrical/Electrical Elements/'; X='fl_lib/Electrical/Electrical Sensors/'; U='nesl_utility/'; Q='fl_lib/Electrical/Electrical Sources/';
A=@(src,nm,pos,varargin) add_block(src,[mdl '/' nm],'Position',pos,varargin{:}); W=@(varargin) ev_line(mdl,varargin{:});
A('simulink/Sources/Pulse Generator','PH',[40 40 80 70],'Period','1','PulseWidth','1e-3','PhaseDelay','5e-6'); A('simulink/Sources/Pulse Generator','PL off',[40 90 80 120],'Period','1','PulseWidth','1.2e-3','PhaseDelay','4e-6');
A('simulink/Math Operations/Bias','PL-1',[110 90 140 120],'Bias','-1'); A('simulink/Math Operations/Abs','PL',[160 90 190 120]); W('PL off/1','PL-1/1','PL-1/1','PL/1');
A([Q 'DC Voltage Source'],'母线',[40 260 80 320],'v0','P.Vdc','Orientation','down'); A([X 'Current Sensor'],'IP',[110 200 150 240]); A([Q 'DC Voltage Source'],'12V',[180 260 220 320],'v0','P.V12','Orientation','down');
A([E 'Electrical Reference'],'PV-',[40 400 70 425]); A([U 'Solver Configuration'],'Solver',[90 400 130 430]); leg([mdl '/桥臂'],[300 160 410 310],1); A([Q 'DC Current Source'],'负载电流',[520 260 560 320],'i0','-P.Itest','Orientation','down'); A([X 'Voltage Sensor'],'VS',[600 260 640 300]);
W('母线/L1','IP/L1','IP/R2','桥臂/L1','12V/L1','桥臂/L2','PV-/L1','桥臂/L3','母线/R1','PV-/L1','12V/R1','PV-/L1','Solver/R1','PV-/L1','PH/1','桥臂/1','PL/1','桥臂/2','桥臂/R1','负载电流/L1','负载电流/R1','PV-/L1','桥臂/R1','VS/L1','VS/R2','PV-/L1');
A('simulink/Signal Routing/Mux','记录',[760 100 765 300],'Inputs','5'); s={'IP','A';'VS','V'}; for k=1:2, b=['m' s{k,1}]; A([U 'PS-Simulink Converter'],b,[690 80+60*k 715 95+60*k],'Unit',s{k,2}); W([s{k,1} '/R1'],[b '/L1'],[b '/1'],sprintf('记录/%d',k)); end
for k=1:3, W(sprintf('桥臂/%d',k),sprintf('记录/%d',2+k)); end
A('simulink/Sinks/To Workspace','波形',[820 180 880 210],'VariableName','y','SaveFormat','Structure With Time','MaxDataPoints','inf'); W('记录/1','波形/1'); save_system(mdl,f);
end
function fastleg(s,pos)
% 快速版桥臂：理想开关 + Rds(on) + 体二极管 + 等效输出电容；驱动只算 12 V 供电功率（见 pcb_run）
E='fl_lib/Electrical/Electrical Elements/'; X='fl_lib/Electrical/Electrical Sensors/'; U='nesl_utility/'; S='ee_lib/Semiconductors & Converters/';
add_block('simulink/Ports & Subsystems/Subsystem',s,'Position',pos); delete_line(s,'In1/1','Out1/1'); delete_block([s '/In1']); delete_block([s '/Out1']);
A=@(src,nm,p,varargin) add_block(src,[s '/' nm],'Position',p,varargin{:}); W=@(varargin) ev_line(s,varargin{:});
A('simulink/Sources/In1','PH',[20 50 40 64]); A('simulink/Sources/In1','PL',[20 250 40 264]);
A([U 'Connection Port'],'BUS+',[20 120 40 134],'Side','Left'); A([U 'Connection Port'],'+12V',[20 160 40 174],'Side','Left'); A([U 'Connection Port'],'PV-',[20 400 40 414],'Side','Left'); A([U 'Connection Port'],'S',[600 200 620 214],'Side','Right','Orientation','left');
A([E 'Resistor'],'12V 占位',[80 440 120 470],'R','1e6'); W('+12V/R1','12V 占位/L1','12V 占位/R1','PV-/R1'); io={'PH','PL'}; h='HL'; 
for k=1:2
    y=40+(k-1)*200; q=['Q' h(k) ' 理想']; A('simulink/Math Operations/Gain',['x12 ' h(k)],[80 y 110 y+30],'Gain','12'); A([U 'Simulink-PS Converter'],['c' h(k)],[140 y 160 y+20]);
    A([S 'MOSFET (Ideal, Switching)'],q,[260 y 320 y+70]); W([io{k} '/1'],['x12 ' h(k) '/1'],['x12 ' h(k) '/1'],['c' h(k) '/1'],['c' h(k) '/R1'],[q '/L1']);
    set_param([s '/' q],'Rds','P.Rds','Goff','1e-6','Vth','6','diode_param','ee.enum.semiconductors.protectionDiode.nodynamics','diode_Vf','P.VfD','diode_Ron','P.RonD','diode_Goff','1e-6');
    A('simulink/Sinks/Out1',['oVgs' h(k)],[200 y-30 220 y-16]); W(['x12 ' h(k) '/1'],['oVgs' h(k) '/1']);
end
A('simulink/Sources/Constant','无自举',[300 460 330 480],'Value','0'); A('simulink/Sinks/Out1','oVboot',[380 460 400 474]); W('无自举/1','oVboot/1');
A([E 'Capacitor'],'等效 Coss',[450 260 490 300],'c','P.Ceq','r','2','g','0','Orientation','down');
W('BUS+/R1','QH 理想/R1','QH 理想/R2','QL 理想/R1','QL 理想/R2','PV-/R1','QH 理想/R2','S/R1','QH 理想/R2','等效 Coss/L1','等效 Coss/R1','PV-/R1');
end
function leg(s,pos,x)
% 一个桥臂：两只 IRF540N、UCC21520 输出级、自举、栅极网络
E='fl_lib/Electrical/Electrical Elements/'; X='fl_lib/Electrical/Electrical Sensors/'; U='nesl_utility/'; S='ee_lib/Semiconductors & Converters/';
add_block('simulink/Ports & Subsystems/Subsystem',s,'Position',pos); delete_line(s,'In1/1','Out1/1'); delete_block([s '/In1']); delete_block([s '/Out1']);
A=@(src,nm,p,varargin) add_block(src,[s '/' nm],'Position',p,varargin{:}); W=@(varargin) ev_line(s,varargin{:});
A('simulink/Sources/In1','PH',[20 50 40 64]); A('simulink/Sources/In1','PL',[20 350 40 364]);
A([U 'Connection Port'],'BUS+',[20 200 40 214],'Side','Left'); A([U 'Connection Port'],'+12V',[20 240 40 254],'Side','Left'); A([U 'Connection Port'],'PV-',[20 560 40 574],'Side','Left'); A([U 'Connection Port'],'S',[1000 300 1020 314],'Side','Right','Orientation','left');
A([E 'Inductor'],'走线电感',[620 60 660 90],'l','P.Lloop','r','1e-3','g','P.Gdamp'); W('BUS+/R1','走线电感/L1');
A([S 'Diode'],'自举二极管 RS1M',[100 235 140 265],'Vf','P.VfB','Ron','P.RonB','Goff','1e-8'); A([E 'Capacitor'],'自举电容 100nF',[200 260 240 300],'c','P.Cboot','r','0.01','g','0','vc_specify','on','vc_priority','High','vc','P.V12-0.8','Orientation','down');
A('fl_lib/Electrical/Electrical Sources/DC Current Source','驱动静态电流',[270 260 310 300],'i0','-P.Iq','Orientation','down');
W('+12V/R1','自举二极管 RS1M/L1','自举二极管 RS1M/R1','自举电容 100nF/L1','自举二极管 RS1M/R1','驱动静态电流/L1');
vg={'0',sprintf('P.vgL0(%d)',x)};
for k=1:2
    y=40+(k-1)*330; h='HL'; h=h(k); in={'PH','PL'}; src={'自举二极管 RS1M/R1','+12V/R1'}; q=['Q' h ' IRF540N'];
    A([U 'Simulink-PS Converter'],['c' h],[70 y+10 90 y+25]); A('simulink/Math Operations/Bias',['反相' h],[60 y+50 80 y+65],'Bias','-1'); A('simulink/Math Operations/Abs',['反相2' h],[90 y+50 110 y+65]); A([U 'Simulink-PS Converter'],['d' h],[125 y+50 145 y+65]);
    A([E 'Switch'],['上拉' h],[350 y 390 y+40],'R_closed','P.Roh','G_open','1e-8','Threshold','0.5'); A([E 'Switch'],['下拉' h],[350 y+80 390 y+120],'R_closed','P.Rol','G_open','1e-8','Threshold','0.5');
    A([E 'Resistor'],['Rg 100' h],[430 y 470 y+30],'R','P.Rg'); A([S 'Diode'],['1N4148 ' h],[430 y+50 470 y+80],'Vf','P.VfG','Ron','P.RonG','Goff','1e-8');
    A([E 'Resistor'],['10k ' h],[500 y+60 540 y+90],'R','P.Rpd','Orientation','down'); A([E 'Capacitor'],['1nF ' h],[560 y+60 600 y+100],'c','P.Cgs','r','0.05','g','0','vc_specify','on','vc_priority','Low','vc',vg{k},'Orientation','down');
    A([S 'N-Channel MOSFET'],q,[680 y+20 740 y+90]); mos([s '/' q],k,x); A([X 'Voltage Sensor'],['Vgs' h],[800 y+60 840 y+100]);
    W([in{k} '/1'],['c' h '/1'],[in{k} '/1'],['反相' h '/1'],['反相' h '/1'],['反相2' h '/1'],['反相2' h '/1'],['d' h '/1']);
    if k==1, D='走线电感/R1'; else, D='QH IRF540N/R2'; end, W(D,[q '/R1']);
    if k==1, n=[q '/R2']; else, n='PV-/R1'; end                             % 源极参考点
    swc(s,['上拉' h],['c' h '/R1'],src{k},['Rg 100' h '/L1']); swc(s,['下拉' h],['d' h '/R1'],['Rg 100' h '/L1'],n);
    W(['1N4148 ' h '/R1'],['Rg 100' h '/L1'],['1N4148 ' h '/L1'],['Rg 100' h '/R1'],['Rg 100' h '/R1'],[q '/L1'],[q '/L1'],['10k ' h '/L1'],[q '/L1'],['1nF ' h '/L1'],['10k ' h '/R1'],n,['1nF ' h '/R1'],n,[q '/L1'],['Vgs' h '/L1'],['Vgs' h '/R2'],n);
    if k==2, W([q '/R2'],'PV-/R1'); end
end
W('QH IRF540N/R2','S/R1','自举电容 100nF/R1','QH IRF540N/R2','驱动静态电流/R1','QH IRF540N/R2');
A([X 'Voltage Sensor'],'Vboot',[800 200 840 240]); W('自举二极管 RS1M/R1','Vboot/L1','Vboot/R2','QH IRF540N/R2');
for z={'VgsH','VgsL','Vboot';1 2 3}, A([U 'PS-Simulink Converter'],['p' z{1}],[880 60+70*z{2} 905 75+70*z{2}],'Unit','V'); A('simulink/Sinks/Out1',['o' z{1}],[940 60+70*z{2} 960 74+70*z{2}]); W([z{1} '/R1'],['p' z{1} '/L1'],['p' z{1} '/1'],['o' z{1} '/1']); end
end
function swc(s,b,ctl,p,n)
% Switch 模块的端口：L1 为正端，R 侧依次为控制口、负端（由 pcb_ports 核对）
ev_line(s,ctl,[b '/R1'],p,[b '/L1'],[b '/R2'],n);
end
function mos(b,k,x)
ic={'0','P.Vdc';sprintf('P.vgL0(%d)',x),'0'};
set_param(b,'v_Cgs_specify','on','v_Cgs',ic{k,1},'v_Cds_specify','on','v_Cds',ic{k,2});
set_param(b,'parameterization','ee.enum.mosfet.parameterization.equation','Beta','P.K','Vth','P.Vth','lam','0','RS','P.RS','RD','P.RD',...
  'C_param','ee.enum.mosfet.capacitanceParam.tabulatedciss','C_iss_vec','P.Ciss','C_rss_vec','P.Crss','C_oss_vec','P.Coss','C_Vds_vec','P.Cv','V_GS_for_cap_data','0', ...
  'Di_param','ee.enum.mosfet.diodeParam.exponential','IsDiode','P.Isd','n','P.nd','TT','P.TT','Cj0Diode','0');
end
