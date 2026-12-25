function ev_add_control(mdl,x,y)
%EV_ADD_CONTROL  两个模型共用的控制与调制子系统：输入 iabc、th、vdc，输出 6 路门极信号
s=[mdl '/Controller and PWM'];
add_block('simulink/Ports & Subsystems/Subsystem',s,'Position',[x y x+150 y+110],'BackgroundColor','lightBlue');
Simulink.SubSystem.deleteContents(s);
nm={'iabc','theta_e','vdc'};
for k=1:3
    yy=60+70*(k-1);
    add_block('simulink/Sources/In1',[s '/' nm{k}],'Position',[30 yy 60 yy+14]);
    add_block('simulink/Discrete/Zero-Order Hold',[s '/ADC ' nm{k}],'Position',[110 yy-8 150 yy+22],'SampleTime','P.Tc');
    ev_line(s,[nm{k} '/1'],['ADC ' nm{k} '/1']);
end
ev_matfcn([s '/Current controller (FOC)'],'fcn_controller',[210 50 360 220]);
for k=1:3, ev_line(s,['ADC ' nm{k} '/1'],['Current controller (FOC)/' num2str(k)]); end
add_block('simulink/Discrete/Unit Delay',[s '/Delay u'],'Position',[410 75 450 105],'SampleTime','P.Tc','InitialCondition','zeros(3,1)');
add_block('simulink/Discrete/Unit Delay',[s '/Delay delta'],'Position',[410 165 450 195],'SampleTime','P.Tc','InitialCondition','P.delta0');
add_block('simulink/Discrete/Unit Delay',[s '/Delay dtc'],'Position',[410 215 450 245],'SampleTime','P.Tc','InitialCondition','zeros(3,1)');
ev_line(s,'Current controller (FOC)/1','Delay u/1','Current controller (FOC)/2','Delay delta/1','Current controller (FOC)/3','Delay dtc/1');
add_block('simulink/Sources/Digital Clock',[s '/Clock'],'Position',[300 300 340 320],'SampleTime','P.Ts');
ev_matfcn([s '/Triangular carrier'],'fcn_carrier',[390 285 480 335]);
ev_line(s,'Clock/1','Triangular carrier/1');
ev_matfcn([s '/Modulator and dead time'],'fcn_modulator',[540 60 690 260]);
ev_line(s,'Delay u/1','Modulator and dead time/1','Delay delta/1','Modulator and dead time/2','Delay dtc/1','Modulator and dead time/3','theta_e/1','Modulator and dead time/4','Triangular carrier/1','Modulator and dead time/5');
add_block('simulink/Sinks/Out1',[s '/gates'],'Position',[760 103 790 117]);
add_block('simulink/Sinks/Out1',[s '/mod_wave'],'Position',[760 203 790 217]);
ev_line(s,'Modulator and dead time/1','gates/1','Modulator and dead time/2','mod_wave/1');
end
