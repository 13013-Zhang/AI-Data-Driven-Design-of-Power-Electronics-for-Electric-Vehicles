function mdl = build_modelA(load)
%BUILD_MODELA  模型 A：纯 Simulink 数学模型。load = 'PMSM' 或 'RL'
load=upper(load); mdl=['EV_ModelA_' load]; f=ev_new_model(mdl);
ev_add_control(mdl,60,60);
ev_matfcn([mdl '/Inverter (switching + losses)'],'fcn_inverter',[290 60 450 170]);
ev_line(mdl,'Controller and PWM/1','Inverter (switching + losses)/1');
% ---- 直流侧：电池 R-L + 母线电容 (ESR) ----
s=[mdl '/Battery and DC link']; sub(s,[290 260 450 350]);
add_block('simulink/Sources/In1',[s '/idc'],'Position',[30 173 60 187]);
add_block('simulink/Sources/Constant',[s '/Vbat'],'Position',[30 55 70 85],'Value','P.Vdc');
add_block('simulink/Math Operations/Sum',[s '/vL'],'Position',[120 55 150 105],'IconShape','rectangular','Inputs','+--');
intg([s '/Lbat'],[250 65 290 95],'1/P.Lbat','P.idc0');
add_block('simulink/Math Operations/Gain',[s '/Rbat'],'Position',[180 115 220 145],'Gain','P.Rbat','Orientation','left');
add_block('simulink/Math Operations/Sum',[s '/icap'],'Position',[350 75 380 185],'IconShape','rectangular','Inputs','+-');
intg([s '/Cdc'],[430 85 470 115],'1/P.Cdc','P.Vdc-P.Rbat*P.idc0');
add_block('simulink/Math Operations/Gain',[s '/ESR'],'Position',[430 150 470 180],'Gain','P.ESR');
add_block('simulink/Math Operations/Sum',[s '/vdc_sum'],'Position',[520 95 550 165],'IconShape','rectangular','Inputs','++');
add_block('simulink/Sinks/Out1',[s '/vdc'],'Position',[610 123 640 137]);
add_block('simulink/Sinks/Out1',[s '/ibat'],'Position',[610 43 640 57]);
ev_line(s,'Vbat/1','vL/1','Lbat/1','Rbat/1','Rbat/1','vL/2','vdc_sum/1','vL/3','vL/1','Lbat/1','Lbat/1','icap/1','idc/1','icap/2', ...
    'icap/1','Cdc/1','icap/1','ESR/1','Cdc/1','vdc_sum/1','ESR/1','vdc_sum/2','vdc_sum/1','vdc/1','Lbat/1','ibat/1');
% 0.2 us 的单步延时用来打断 vdc-压降-电流 的代数环
add_block('simulink/Discrete/Unit Delay',[mdl '/vdc one-step delay'],'Position',[225 215 255 240],'InitialCondition','P.Vdc','SampleTime','P.Ts','Orientation','left');
ev_line(mdl,'Inverter (switching + losses)/2','Battery and DC link/1');
ev_line(mdl,'Battery and DC link/1','vdc one-step delay/1','vdc one-step delay/1','Inverter (switching + losses)/3','vdc one-step delay/1','Controller and PWM/3');
% ---- 电角度：转速恒定（相当于测功机台架） ----
add_block('simulink/Sources/Constant',[mdl '/we (rad per s)'],'Position',[60 430 110 460],'Value','P.we');
intg([mdl '/theta_e'],[150 430 190 460],'1','0'); ev_line(mdl,'we (rad per s)/1','theta_e/1','theta_e/1','Controller and PWM/2');
% ---- 负载 ----
if strcmp(load,'PMSM')
    s=[mdl '/PMSM (dq model)']; sub(s,[560 60 720 170]);
    add_block('simulink/Sources/In1',[s '/v_leg'],'Position',[30 63 60 77]); add_block('simulink/Sources/In1',[s '/theta'],'Position',[30 143 60 157]);
    ev_matfcn([s '/Park'],'fcn_abc2dq',[110 50 210 170]); ev_line(s,'v_leg/1','Park/1','theta/1','Park/2');
    add_block('simulink/Math Operations/Sum',[s '/sum d'],'Position',[330 40 360 120],'IconShape','rectangular','Inputs','+-+');
    add_block('simulink/Math Operations/Sum',[s '/sum q'],'Position',[330 180 360 280],'IconShape','rectangular','Inputs','+---');
    intg([s '/id'],[410 65 460 95],'1/P.Ld','P.id0'); intg([s '/iq'],[410 215 460 245],'1/P.Lq','P.iq0');
    g={'Rs d','P.Rs',130;'we Lq','P.we*P.Lq',165;'Rs q','P.Rs',290;'we Ld','P.we*P.Ld',325};
    for k=1:4, add_block('simulink/Math Operations/Gain',[s '/' g{k,1}],'Position',[400 g{k,3} 460 g{k,3}+25],'Gain',g{k,2},'Orientation','left'); end
    add_block('simulink/Sources/Constant',[s '/back EMF'],'Position',[230 255 290 285],'Value','P.we*P.lam');
    ev_line(s,'Park/1','sum d/1','Rs d/1','sum d/2','we Lq/1','sum d/3','Park/2','sum q/1','Rs q/1','sum q/2','we Ld/1','sum q/3','back EMF/1','sum q/4', ...
        'sum d/1','id/1','sum q/1','iq/1','id/1','Rs d/1','id/1','we Ld/1','iq/1','Rs q/1','iq/1','we Lq/1');
    ev_matfcn([s '/Inverse Park'],'fcn_dq2abc',[560 50 660 170]); ev_line(s,'id/1','Inverse Park/1','iq/1','Inverse Park/2','theta/1','Inverse Park/3');
    % Te = 1.5 p [lam + (Ld-Lq) id] iq
    add_block('simulink/Math Operations/Gain',[s '/Ld-Lq'],'Position',[520 235 570 265],'Gain','P.Ld-P.Lq');
    add_block('simulink/Math Operations/Bias',[s '/lam'],'Position',[600 235 640 265],'Bias','P.lam');
    add_block('simulink/Math Operations/Product',[s '/x iq'],'Position',[680 235 710 285]);
    add_block('simulink/Math Operations/Gain',[s '/1.5p'],'Position',[740 245 780 275],'Gain','1.5*P.p');
    ev_line(s,'id/1','Ld-Lq/1','Ld-Lq/1','lam/1','lam/1','x iq/1','iq/1','x iq/2','x iq/1','1.5p/1');
    add_block('simulink/Sinks/Out1',[s '/iabc'],'Position',[820 103 850 117]); add_block('simulink/Sinks/Out1',[s '/Te'],'Position',[820 253 850 267]);
    ev_line(s,'Inverse Park/1','iabc/1','1.5p/1','Te/1');
    ld='PMSM (dq model)'; ev_line(mdl,'theta_e/1',[ld '/2']);
else
    s=[mdl '/RL load']; sub(s,[560 60 720 170]);
    add_block('simulink/Sources/In1',[s '/v_leg'],'Position',[30 73 60 87]);
    add_block('simulink/Math Operations/Gain',[s '/remove zero sequence'],'Position',[110 60 220 100],'Gain','eye(3)-ones(3)/3','Multiplication','Matrix(K*u)');
    add_block('simulink/Math Operations/Sum',[s '/vL'],'Position',[270 60 300 110],'IconShape','rectangular','Inputs','+-');
    intg([s '/L (per phase)'],[350 70 400 100],'1/P.L','zeros(3,1)');
    add_block('simulink/Math Operations/Gain',[s '/R (per phase)'],'Position',[350 140 400 170],'Gain','P.R','Orientation','left');
    add_block('simulink/Sinks/Out1',[s '/iabc'],'Position',[480 78 510 92]); add_block('simulink/Sources/Constant',[s '/no torque'],'Position',[400 200 440 220],'Value','0');
    add_block('simulink/Sinks/Out1',[s '/Te'],'Position',[480 203 510 217]);
    ev_line(s,'v_leg/1','remove zero sequence/1','remove zero sequence/1','vL/1','R (per phase)/1','vL/2','vL/1','L (per phase)/1','L (per phase)/1','R (per phase)/1','L (per phase)/1','iabc/1','no torque/1','Te/1');
    ld='RL load';
end
ev_line(mdl,'Inverter (switching + losses)/1',[ld '/1'],[ld '/1'],'Inverter (switching + losses)/2',[ld '/1'],'Controller and PWM/1');
% ---- 记录： ia ib ic | va vb vc | vdc | ibat | Te | 累计能量 E1..E5 | 调制波 A 相 ----
add_block('simulink/Signal Routing/Mux',[mdl '/log mux'],'Position',[820 60 825 360],'Inputs','7');
add_block('simulink/Sinks/To Workspace',[mdl '/log'],'Position',[870 195 930 225],'VariableName','y','SaveFormat','Array','MaxDataPoints','inf','SampleTime','P.Ts');
ev_line(mdl,[ld '/1'],'log mux/1','Inverter (switching + losses)/1','log mux/2','Battery and DC link/1','log mux/3','Battery and DC link/2','log mux/4',[ld '/2'],'log mux/5', ...
    'Inverter (switching + losses)/3','log mux/6','Controller and PWM/2','log mux/7','log mux/1','log/1');
add_block('simulink/Sinks/Scope',[mdl '/Scope'],'Position',[870 60 920 130],'NumInputPorts','4');
add_block('simulink/Math Operations/Gain',[mdl '/line voltages'],'Position',[720 215 775 245],'Gain','[1 -1 0;0 1 -1;-1 0 1]','Multiplication','Matrix(K*u)');
ev_line(mdl,[ld '/1'],'Scope/1','Inverter (switching + losses)/1','line voltages/1','line voltages/1','Scope/2','Battery and DC link/1','Scope/3',[ld '/2'],'Scope/4');
set_param([mdl '/Scope'],'OpenAtSimulationStart','off','LayoutDimensionsString','[4 1]','Title','%<SignalLabel>');
save_system(mdl,f); 
end
function sub(s,pos)
add_block('simulink/Ports & Subsystems/Subsystem',s,'Position',pos); Simulink.SubSystem.deleteContents(s);
end
function intg(b,pos,gain,ic)
add_block('simulink/Discrete/Discrete-Time Integrator',b,'Position',pos,'gainval',gain,'InitialCondition',ic,'SampleTime','-1');
end
