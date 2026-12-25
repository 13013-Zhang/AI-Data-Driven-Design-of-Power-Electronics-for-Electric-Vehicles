function mdl = build_modelB(load,type)
%BUILD_MODELB  模型 B：Simscape Electrical 物理电路。load='PMSM'/'RL'，type='MOSFET'/'IGBT'
load=upper(load); type=upper(type); mdl=['EV_ModelB_' load '_' type]; f=ev_new_model(mdl);
for l={'ee_lib','fl_lib','nesl_utility'}, load_system(l{1}); end
A=@(src,nm,pos,varargin) add_block(src,[mdl '/' nm],'Position',pos,varargin{:});
E='fl_lib/Electrical/Electrical Elements/'; X='fl_lib/Electrical/Electrical Sensors/'; U='nesl_utility/';
ev_add_control(mdl,40,40);
% ---- 电池、母线电容 ----
A('fl_lib/Electrical/Electrical Sources/DC Voltage Source','Battery',[60 420 100 480],'v0','P.Vdc','Orientation','down');
A([E 'Resistor'],'Rbat',[150 360 190 390],'R','P.Rbat');
A([E 'Inductor'],'Lbat (DC cable)',[230 360 270 390],'l','P.Lbat','r','0','g','1e-9','i_L_specify','on','i_L_priority','High','i_L','P.idc0');
A([X 'Current Sensor'],'Ibat sensor',[320 350 360 390]);
A('ee_lib/Passive/Capacitor','DC-link capacitor',[430 420 470 480],'c','P.Cdc','r','P.ESR','g','0','vc_specify','on','vc_priority','High','vc','P.Vdc','Orientation','down');
A([X 'Voltage Sensor'],'Vdc sensor',[520 420 560 460]);
A([E 'Electrical Reference'],'Ground',[60 560 90 590]); A([U 'Solver Configuration'],'Solver',[130 560 180 590],'UseLocalSolver','on','LocalSolverChoice','NE_BACKWARD_EULER_ADVANCER','LocalSolverSampleTime','P.Ts','DoFixedCost','on','MaxNonlinIter','5');
ev_line(mdl,'Battery/L1','Rbat/L1','Rbat/R1','Lbat (DC cable)/L1','Lbat (DC cable)/R1','Ibat sensor/L1','Ibat sensor/R2','DC-link capacitor/L1','DC-link capacitor/L1','Vdc sensor/L1', ...
    'Battery/R1','DC-link capacitor/R1','DC-link capacitor/R1','Vdc sensor/R2','Battery/R1','Ground/L1','Solver/R1','Ground/L1');
% ---- 六只开关管 ----
dev=['ee_lib/Semiconductors & Converters/' type ' (Ideal, Switching)']; ph='ABC'; nm=cell(1,6);
add_block('simulink/Math Operations/Gain',[mdl '/gate voltage 15 V'],'Position',[230 60 270 90],'Gain','15');
add_block('simulink/Signal Routing/Demux',[mdl '/gates'],'Position',[310 40 315 240],'Outputs','6');
ev_line(mdl,'Controller and PWM/1','gate voltage 15 V/1','gate voltage 15 V/1','gates/1');
A('fl_lib/Thermal/Thermal Sources/Temperature Source','Junction temperature',[760 700 800 730],'temperature','P.Tj(1)+273.15');
for x=1:3
    x0=680+(x-1)*230;
    for y=1:2
        n=2*(x-1)+y; lh='HL'; nm{n}=sprintf('Q%d %c%c',n,ph(x),lh(y)); y0=390+(y-1)*130;
        A(dev,nm{n},[x0 y0 x0+60 y0+70],'SourceFile',['ee.semiconductors.ideal.' lower(type) '_thermal']);
        setdev([mdl '/' nm{n}],type);
        A([U 'Simulink-PS Converter'],['drv ' nm{n}],[x0-70 y0+10 x0-45 y0+25]);
        ev_line(mdl,['gates/' num2str(n)],['drv ' nm{n} '/1'],['drv ' nm{n} '/R1'],[nm{n} '/L1']);
        ev_line(mdl,[nm{n} '/L2'],'Junction temperature/L1');
    end
    ev_line(mdl,'DC-link capacitor/L1',[nm{2*x-1} '/R1'],[nm{2*x-1} '/R2'],[nm{2*x} '/R1'],[nm{2*x} '/R2'],'DC-link capacitor/R1');
    A([X 'Current Sensor'],['I' ph(x)],[1400 300+100*x 1440 340+100*x]); A([X 'Voltage Sensor'],['V' ph(x) ' leg'],[1300 620+90*x 1340 660+90*x]);
    ev_line(mdl,[nm{2*x-1} '/R2'],['I' ph(x) '/L1'],[nm{2*x-1} '/R2'],['V' ph(x) ' leg/L1'],['V' ph(x) ' leg/R2'],'DC-link capacitor/R1');
end
% ---- 负载 ----
if strcmp(load,'PMSM')
    A('ee_lib/Electromechanical/Permanent Magnet/PMSM','PMSM',[1560 400 1660 520],'port_option','ee.enum.threePhasePort.expanded','nPolePairs','P.p','pm_flux_linkage','P.lam','Ld','P.Ld','Lq','P.Lq','L0','P.Ld*0.5','Rs','P.Rs', ...
        'zero_sequence','ee.enum.park.zerosequence.exclude','axes_param','ee.enum.rotorangle.daxis','J','1e-3','lam','0', ...
        'i_d_specify','on','i_d_priority','High','i_d','P.id0','i_q_specify','on','i_q_priority','High','i_q','P.iq0','angular_position_specify','on','angular_position_priority','High','angular_position','0');
    A('fl_lib/Mechanical/Mechanical Sensors/Ideal Torque Sensor','Torque sensor',[1720 390 1760 430]); 
    A('fl_lib/Mechanical/Mechanical Sources/Ideal Angular Velocity Source','Speed source (dyno)',[1830 400 1870 440]);
    A('fl_lib/Mechanical/Rotational Elements/Mechanical Rotational Reference','Mech ref',[1830 520 1860 545]);
    add_block('simulink/Sources/Constant',[mdl '/wm (rad per s)'],'Position',[1720 560 1760 580],'Value','P.wm'); A([U 'Simulink-PS Converter'],'wm PS',[1785 560 1810 575]);
    for x=1:3, ev_line(mdl,['I' ph(x) '/R2'],['PMSM/L' num2str(x)]); end
    ev_line(mdl,'PMSM/R1','Torque sensor/L1','Torque sensor/R1','Speed source (dyno)/L1','Speed source (dyno)/R2','Mech ref/L1','PMSM/R2','Mech ref/L1','wm (rad per s)/1','wm PS/1','wm PS/R1','Speed source (dyno)/R1');
    TeS='Torque sensor/R2';
else
    for x=1:3
        A([E 'Resistor'],['R' ph(x)],[1520 310+100*x 1560 340+100*x],'R','P.R'); A([E 'Inductor'],['L' ph(x)],[1620 310+100*x 1660 340+100*x],'l','P.L','r','0','g','0');
        ev_line(mdl,['I' ph(x) '/R2'],['R' ph(x) '/L1'],['R' ph(x) '/R1'],['L' ph(x) '/L1']); if x>1, ev_line(mdl,['L' ph(x) '/R1'],'LA/R1'); end
    end
    TeS='';
end
% ---- 电角度 ----
add_block('simulink/Sources/Constant',[mdl '/we (rad per s)'],'Position',[40 230 90 260],'Value','P.we');
add_block('simulink/Discrete/Discrete-Time Integrator',[mdl '/theta_e'],'Position',[130 230 170 260],'gainval','1','InitialCondition','0','SampleTime','P.Ts');
ev_line(mdl,'we (rad per s)/1','theta_e/1','theta_e/1','Controller and PWM/2');
% ---- 测量与记录（与模型 A 相同的信号顺序） ----
sig={'IA/R1','A';'IB/R1','A';'IC/R1','A';'VA leg/R1','V';'VB leg/R1','V';'VC leg/R1','V';'Vdc sensor/R1','V';'Ibat sensor/R1','A';TeS,'N*m'};
add_block('simulink/Signal Routing/Mux',[mdl '/log mux'],'Position',[2050 60 2055 500],'Inputs','10');
add_block('simulink/Sinks/To Workspace',[mdl '/log'],'Position',[2100 265 2160 295],'VariableName','y','SaveFormat','Array','MaxDataPoints','inf','SampleTime','P.Ts');
for k=1:9
    if isempty(sig{k,1}), add_block('simulink/Sources/Constant',[mdl '/no torque'],'Position',[1960 60+45*k 1985 75+45*k],'Value','0'); ev_line(mdl,'no torque/1','log mux/9'); continue, end
    b=sprintf('meas%d',k); A([U 'PS-Simulink Converter'],b,[1960 60+45*k 1985 75+45*k],'Unit',sig{k,2}); ev_line(mdl,sig{k,1},[b '/L1'],[b '/1'],['log mux/' num2str(k)]);
end
ev_line(mdl,'Controller and PWM/2','log mux/10','log mux/1','log/1');
% 控制器采样：一拍 0.2 us 延时打断 Simscape 与控制的直接馈通
add_block('simulink/Signal Routing/Mux',[mdl '/iabc'],'Position',[2050 560 2055 620],'Inputs','3');
for k=1:3, ev_line(mdl,sprintf('meas%d/1',k),sprintf('iabc/%d',k)); end
add_block('simulink/Discrete/Unit Delay',[mdl '/i delay'],'Position',[2100 575 2130 605],'InitialCondition','P.i0','SampleTime','P.Ts'); add_block('simulink/Discrete/Unit Delay',[mdl '/v delay'],'Position',[2100 640 2130 670],'InitialCondition','P.Vdc','SampleTime','P.Ts');
ev_line(mdl,'iabc/1','i delay/1','meas7/1','v delay/1');
fb={'i delay','iabc_fb',1;'v delay','vdc_fb',3};
for j=1:2
    k=fb(j,:);
    add_block('simulink/Signal Routing/Goto',[mdl '/' k{2}],'Position',[2170 580+30*k{3} 2220 600+30*k{3}],'GotoTag',k{2}); add_block('simulink/Signal Routing/From',[mdl '/from ' k{2}],'Position',[-60 40+25*k{3} -10 60+25*k{3}],'GotoTag',k{2});
    ev_line(mdl,[k{1} '/1'],[k{2} '/1'],['from ' k{2} '/1'],sprintf('Controller and PWM/%d',k{3}));
end
set_param(mdl,'SimscapeLogType','all','SimscapeLogName','simlog','SimscapeLogDecimation',1,'SimscapeLogLimitData','off');
add_block('simulink/Sinks/Scope',[mdl '/Scope'],'Position',[2100 60 2150 130],'NumInputPorts','4');
add_block('simulink/Signal Routing/Mux',[mdl '/legs'],'Position',[2050 -60 2055 0],'Inputs','3'); add_block('simulink/Math Operations/Gain',[mdl '/line voltages'],'Position',[2090 -45 2145 -15],'Gain','[1 -1 0;0 1 -1;-1 0 1]','Multiplication','Matrix(K*u)');
for k=1:3, ev_line(mdl,sprintf('meas%d/1',k+3),sprintf('legs/%d',k)); end
if strcmp(load,'PMSM'), te='meas9/1'; else, te='no torque/1'; end
ev_line(mdl,'iabc/1','Scope/1','legs/1','line voltages/1','line voltages/1','Scope/2','meas7/1','Scope/3',te,'Scope/4');
set_param([mdl '/Scope'],'OpenAtSimulationStart','off','LayoutDimensionsString','[4 1]');
save_system(mdl,f);
end
function setdev(b,type)
% diode_tFilter 取一个步长：MOSFET 体二极管只在死区导通，默认 10 us 滤波会严重低估反向恢复损耗
% 二极管的参数已按二极管自身结温算好，因此与晶体管共用一个热端口
% 静态特性、开关能量都以表格写入（结温固定为迭代得到的稳态值，故两行温度取同一组数据）
s={'Goff','P.Goff','diode_param','ee.enum.semiconductors.protectionDiode.nodynamics','thermal_loss_option','ee.enum.converters.thermalLossOption.tabulated2d', ...
   'Von_data','[1;1]*P.Von','Tj','[250 500]','Iout_data','P.Ion','Eon_data','[1;1]*P.EonV','Eoff_data','[1;1]*P.EoffV','Tj_loss','[250 500]','Iout_data_loss','P.Ig','Voff','P.Vdc','Vth','7', ...
   'diodeModelType','ee.enum.converters.diodeModelType.pwl','diode_Vf','P.Vd0','diode_Ron','P.rd','diode_Goff','P.Goff', ...
   'diode_rec_loss_model','ee.enum.diode.reverseRecoveryModelTabulateUpTo3D.tabulated2d','diode_ErecMat','[1;1]*P.ErecV','diode_TjrecVec','[250 500]','diode_IfrecVec','P.Ig','diode_VrecVal','P.Vdc','diode_tFilter','P.Ts'};
set_param(b,s{:});
for u={'Tj','Tj_loss','diode_TjrecVec'}, set_param(b,[u{1} '_unit'],'K'); end
end
