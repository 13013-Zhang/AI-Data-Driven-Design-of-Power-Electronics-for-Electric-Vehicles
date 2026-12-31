function fig_3V()
%FIG_3V  12 V、24 V、48 V 三种母线电压的对比图，存到 3V 文件夹。只读 pcb_48V/results_3V 和实测数据，不启动仿真。
here=fileparts(mfilename('fullpath')); p=fullfile(fileparts(here),'pcb_48V'); addpath(p); r=fullfile(p,'results_3V'); if ~isfile(fullfile(r,'motor_ramp_3V.mat')), fprintf('  fig_3V skipped: raw waveforms (.mat) are not included in the public repository\n'); return, end, d=fullfile(here,'3V'); c=af('col'); T=af('csv',fullfile(r,'cases_3V.csv')); V=["12V" "24V" "48V"]; vn={'12 V（实测母线 11.57 V）','24 V（实测母线 23.13 V）','48 V（没有实测）'}; g=@(id) T(T.id==id,:);
for k=1:height(T), f=pcb_plot(T.id(k)); af('save',f,d,['wave_' char(T.id(k))]); end
% ---- 空载线电压：实测和仿真（空载没有用实测校准，是独立对照）----
m=[2.832 11.56 .4;2.834 11.57 .4;7.066 11.57 1;5.67 23.12 .4;14.14 23.13 1;6.011 23.1 .434]; id=["12V_nl_SPWM040" "12V_nl_SVPWM040" "12V_nl_SVPWM100" "24V_nl_SVPWM040" "24V_nl_SVPWM100" "24V_nl_MOTOR30Hz"]; s=zeros(6,1); for k=1:6, q=g(id(k)); s(k)=q.Vll/(q.Vdc*q.M)*m(k,2)*m(k,3); end
nm={'12 V SPWM 0.4','12 V SVPWM 0.4','12 V SVPWM 1.0','24 V 0.4 档','24 V SVPWM 1.0','24 V 电机档 30 Hz'}; [f,t]=af('fig','滤波后空载线电压：实测和仿真（仿真没有用实测校准）',1,2,[1250 450]); a=af('ax',t,'线电压有效值','','V'); h=bar(a,[m(:,1) s],.8,'EdgeColor','none'); h(1).FaceColor=c(1,:); h(2).FaceColor=c(2,:); af('leg',a,h,{'PCB 实测','仿真'}); set(a,'XTick',1:6,'XTickLabel',nm); ylim(a,[0 16]);
for j=1:2, text(a,h(j).XEndPoints,h(j).YEndPoints+.15,compose('%.2f',h(j).YEndPoints),'HorizontalAlignment','center','VerticalAlignment','bottom','FontSize',7); end
e=100*(s./m(:,1)-1); a=af('ax',t,'仿真相对实测的偏差','','%'); bar(a,e,.5,'FaceColor',c(1,:),'EdgeColor','none'); text(a,1:6,max(e,0)+.03,compose('%+.2f%%',e),'HorizontalAlignment','center','VerticalAlignment','bottom','FontSize',8.5); set(a,'XTick',1:6,'XTickLabel',nm); ylim(a,[min([e;0])-.1 max(e)*1.2]); af('save',f,d,'noload_measured_vs_simulated'); writetable(table(string(nm'),m(:,2),m(:,3),m(:,1),s,e,'VariableNames',{'case','Vdc_measured','M','Vll_measured','Vll_simulated','error_percent'}),fullfile(r,'noload_vs_measured.csv'));
% ---- 三种电压并排 ----
kd={'nl_SVPWM100','r330_SVPWM050','r4p7_SVPWM100','mot_10Hz','mot_20Hz'}; lab={'空载 M=1','330 \Omega M=0.5','4.7 \Omega M=1','电机 10 Hz','电机 20 Hz'}; [f,t]=af('fig','三种母线电压，同一组工况（仿真；电机用 9.4 \Omega，磁链和摩擦由 12 V 实测校准）',2,2,[1350 850]);
it={@(q) 100*q.Vll1/q.VllIdeal,'输出线电压和理想值之比','%','%.0f';@(q) q.IoPk,'负载相电流峰值','A','%.2f';@(q) q.Pmos,'6 个 MOS 管总损耗','W','%.2f';@(q) q.PcuM,'电机铜损','W','%.1f'};
for j=1:4
    k0=1; if j==4, k0=4; elseif j==2, k0=2; end, X=nan(5,3); for k=k0:5, for v=1:3, q=g(V(v)+"_"+kd{k}); if ~isempty(q), X(k,v)=it{j,1}(q); end, end, end, X=X(k0:end,:);
    a=af('ax',t,it{j,2},'',it{j,3}); h=bar(a,X,.85,'EdgeColor','none'); for v=1:3, h(v).FaceColor=c(v,:); text(a,h(v).XEndPoints,h(v).YEndPoints,compose([' ' it{j,4}],X(:,v)),'HorizontalAlignment','center','VerticalAlignment','bottom','FontSize',7.5); end
    set(a,'XTick',1:size(X,1),'XTickLabel',lab(k0:end)); ylim(a,[0 1.15*max(X(:))]); if j==1, af('leg',a,h,vn); end
end
af('save',f,d,'three_voltages_summary');
% ---- 启动：校准前后 ----
S=load(fullfile(r,'motor_ramp_3V.mat')); S=S.S; O=load(fullfile(r,'motor_ramp_3V_before_calibration.mat')); O=O.S; [f,t]=af('fig','GM4108H 用现在的程序升到 30 Hz：校准前和校准后（平均值仿真；校准后 12 V、10 Hz 能转，和实物一致，不算独立验证）',3,3,[1350 760]);
for v=1:3
    A=O(4*v).D; B=S(4*v).D; u=''; if v==3, u='时间 (s)'; end
    a=af('ax',t,[V{v} '：转子电频率'],u,'Hz'); h=[plot(a,A(:,1),A(:,3),'Color',c(2,:),'LineWidth',.8) plot(a,B(:,1),B(:,3),'Color',c(1,:),'LineWidth',1) plot(a,B(:,1),B(:,2),'--','Color',[.2 .2 .2],'LineWidth',1.2)]; ylim(a,[-20 45]); if v==1, af('leg',a,h,{'校准前','校准后','程序给定'}); end
    a=af('ax',t,'电流幅值',u,'A'); plot(a,A(:,1),A(:,4),'Color',c(2,:),'LineWidth',.8); plot(a,B(:,1),B(:,4),'Color',c(1,:),'LineWidth',1); ylim(a,[0 2]);
    a=af('ax',t,'电机铜损（0.5 s 平均）',u,'W'); plot(a,A(:,1),movmean(A(:,5),500),'Color',c(2,:),'LineWidth',1.2); plot(a,B(:,1),movmean(B(:,5),500),'Color',c(1,:),'LineWidth',1.2); ylim(a,[0 25]);
end
af('save',f,d,'startup_before_after_calibration');
% ---- 示波器要测的 4 个空载工况 ----
id=["12V_nl_SVPWM100" "12V_nl_SVPWM040" "12V_nl_SPWM040" "12V_nl_SPWM090"]; nn=["SVPWM，M = 1.00" "SVPWM，M = 0.40" "SPWM，M = 0.40" "SPWM，M = 0.90"];
for k=1:4
    x=load(fullfile(r,"scope_"+id(k)+".mat")); H=af('csv',fullfile(r,"spectrum_"+id(k)+".csv")); [f,t]=af('fig',"12 V 空载，"+nn(k)+"：用来和示波器比较的仿真结果",3,2,[1350 950]); ms=x.t*1e3;
    a=af('ax',t,'U 桥臂对母线负端','时间 (ms)','V'); plot(a,ms,x.leg(:,1),'Color',c(1,:),'LineWidth',.3); a=af('ax',t,'V 桥臂对母线负端','时间 (ms)','V'); plot(a,ms,x.leg(:,2),'Color',c(2,:),'LineWidth',.3);
    a=af('ax',t,'U、V 桥臂，放大 3 个开关周期','时间 (ms)','V'); q=ms>=2&ms<=2.3; h=[plot(a,ms(q),x.leg(q,1)+16,'Color',c(1,:),'LineWidth',1.4) plot(a,ms(q),x.leg(q,2),'Color',c(2,:),'LineWidth',1.4)]; af('leg',a,h,{'U（上移 16 V）','V'}); xlim(a,[2 2.3]);
    a=af('ax',t,'滤波后 U-V 线电压','时间 (ms)','V'); plot(a,ms,x.out(:,1)-x.out(:,2),'Color',c(1,:),'LineWidth',1.5);
    a=af('ax',t,'U 桥臂频谱（有效值）','频率 (kHz)','V'); stem(a,H.freq_Hz/1e3,H.legU_Vrms,'Marker','none','Color',c(1,:),'LineWidth',1); xlim(a,[0 45]); a=af('ax',t,'滤波前 U-V 频谱（有效值）','频率 (kHz)','V'); stem(a,H.freq_Hz/1e3,H.lineUV_before_filter_Vrms,'Marker','none','Color',c(1,:),'LineWidth',1); xlim(a,[0 45]); af('save',f,d,['scope_' char(id(k))]);
end
end
