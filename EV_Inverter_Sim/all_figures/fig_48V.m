function fig_48V()
%FIG_48V  画 48 V 自制逆变板的全部图，存到 48V 文件夹。只读 pcb_48V/results 和实测数据，不启动仿真。
here=fileparts(mfilename('fullpath')); root=fileparts(here); p=fullfile(root,'pcb_48V'); addpath(p); r=fullfile(p,'results'); d=fullfile(here,'48V'); c=af('col');
T=af('csv',fullfile(r,'pcb_cases.csv'));
% ---- 每个工况的波形 ----
for k=1:height(T), f=pcb_plot(T.id(k)); af('save',f,d,['wave_' char(T.id(k))]); end
% ---- 空载线电压：实测与仿真（实测值用万用表读数，范围取中点）----
m=[2.8335 7.066 5.6685 14.16]; [~,i]=ismember(["V1" "V2" "V3" "V4"],T.id); s=T.Vll(i)'; [f,t]=af('fig','空载输出线电压：实测和仿真',1,2,[1150 420]);
nm={'11.56 V, M=0.4','11.57 V, M=1','23.12 V, M=0.4','23.17 V, M=1'}; a=af('ax',t,'线电压有效值','','V'); h=bar(a,[m;s]',.8); h(1).FaceColor=c(1,:); h(2).FaceColor=c(2,:); set(h,'EdgeColor','none'); set(a,'XTick',1:4,'XTickLabel',nm); af('leg',a,h,{'PCB 实测','仿真'});
for j=1:2, text(a,h(j).XEndPoints,h(j).YEndPoints+.15,compose('%.2f',h(j).YEndPoints),'HorizontalAlignment','center','VerticalAlignment','bottom','FontSize',7.5); end, ylim(a,[0 16]);
a=af('ax',t,'仿真相对实测的偏差','','%'); e=100*(s./m-1); bar(a,e,.5,'FaceColor',c(1,:),'EdgeColor','none'); text(a,1:4,e+.004,compose('%.2f%%',e),'HorizontalAlignment','center','VerticalAlignment','bottom','FontSize',9); set(a,'XTick',1:4,'XTickLabel',nm); ylim(a,[0 .5]); af('save',f,d,'noload_measured_vs_simulated');
% ---- 24 V 开关边沿：实测与三种仿真 ----
w=af('csv',fullfile(root,'report_figures','pcb_switching.csv')); w=w(w.signal=="node",:); [f,t]=af('fig','S 点开关边沿，24 V、10% 占空比：实测和仿真（按过 12 V 的时刻对齐）',1,2,[1250 460]);
L={'V、W 相下管一直导通','V、W 相全关','三相同一占空比'}; W={[-10.1 -9.6],[-1.3 -.4]}; ev={'上升沿','下降沿'};
for e=1:2
    a=af('ax',t,ev{e},'时间 (\mus)','V'); h=gobjects(1,4);
    for k=1:3, S=load(fullfile(r,sprintf('sw24_%d.mat',k))); x=S.v(:,1); j=find(diff(x>12)==3-2*e); j=j(min(2,numel(j))); q=abs(S.t-S.t(j))<1.6e-6; h(k+1)=plot(a,(S.t(q)-S.t(j))*1e6,x(q),'Color',c(k,:),'LineWidth',1.6); end
    [tu,j]=unique(w.time_us,'stable'); vu=w.voltage_V(j); j=find((vu(1:end-1)-12).*(vu(2:end)-12)<0&tu(1:end-1)>=W{e}(1)&tu(1:end-1)<=W{e}(2),1); tc=interp1(vu(j:j+1),tu(j:j+1),12);
    h(1)=plot(a,tu-tc,vu,'--o','Color',[.15 .15 .15],'LineWidth',1.4,'MarkerSize',4,'MarkerFaceColor',[.15 .15 .15]); xlim(a,[-1.5 1.5]); ylim(a,[-4 27]); L4=legend(a,h,[{'PCB 实测（从示波器截图读点）'} L],'NumColumns',2,'Location','northoutside','Box','off'); L4.ItemTokenSize=[18 8];
end
af('save',f,d,'switching_edges_measured_vs_simulated');
% ---- 各工况的损耗和电压损失 ----
id=["G1" "G4" "G6" "G2" "G3" "G5" "G7" "G8" "R1" "R2"]; [~,i]=ismember(id,T.id); Q=T(i,:); lab={'24 V 电机空转','24 V 电机 0.03 Nm','24 V 电机 10 Hz','48 V 程序不改','48 V 减半','48 V 减半 0.03 Nm','48 V 减半 10 Hz','48 V 电机 0.147 Nm','48 V 4.7 \Omega','48 V 330 \Omega'};
[f,t]=af('fig','24 V 和 48 V 带载工况（仿真，损耗没有实测）',2,2,[1350 820]); a=af('ax',t,'MOS 管损耗：导通和开关','','W'); h=barh(a,[Q.Pcond Q.Psw],'stacked','EdgeColor','none'); h(1).FaceColor=c(1,:); h(2).FaceColor=c(2,:); ya(a,lab); af('leg',a,h,{'导通、体二极管等','开关'}); xlabel(a,'W'); ylabel(a,'');
a=af('ax',t,'输出线电压和理想值之比','%',''); x=100*Q.Vll1./Q.VllIdeal; barh(a,x,'FaceColor',c(1,:),'EdgeColor','none'); text(a,x+1,1:10,compose('%.0f%%',x),'FontSize',8.5); ya(a,lab); xlim(a,[0 112]);
a=af('ax',t,'负载相电流峰值','A',''); barh(a,Q.IoPk,'FaceColor',c(1,:),'EdgeColor','none'); text(a,Q.IoPk+.06,1:10,compose('%.2f',Q.IoPk),'FontSize',8.5); ya(a,lab); xlim(a,[0 5]);
a=af('ax',t,'电机铜损（每相 4.7 \Omega，按实测线间 9.4 \Omega）','W',''); j=Q.PcuM>0; barh(a,find(j),Q.PcuM(j),'FaceColor',c(1,:),'EdgeColor','none'); text(a,Q.PcuM(j)+.3,find(j),compose('%.1f',Q.PcuM(j)),'FontSize',8.5); ya(a,lab(j)); xlim(a,[0 22]); af('save',f,d,'load_cases_summary');
% ---- 电机启动 ----
load(fullfile(r,'motor_ramp.mat'),'S'); [f,t]=af('fig','GM4108H 按程序启动：转速、电流和铜损（平均值仿真，没有实测）',numel(S),3,[1350 170*numel(S)+70]);
for k=1:numel(S)
    D=S(k).D; u=''; if k==numel(S), u='时间 (s)'; end
    a=af('ax',t,[S(k).name '：电频率'],u,'Hz'); h=[plot(a,D(:,1),D(:,3),'Color',c(1,:),'LineWidth',.9);plot(a,D(:,1),D(:,2),'--','Color',c(2,:),'LineWidth',1.4)]; if k==1, legend(a,h,{'转子','程序给定'},'Location','southeast','Box','off'); end, ylim(a,[-50 65]);
    a=af('ax',t,'电流幅值',u,'A'); plot(a,D(:,1),D(:,4),'Color',c(1,:),'LineWidth',.9); ylim(a,[0 1.9]); a=af('ax',t,'电机铜损（0.5 s 平均）',u,'W'); plot(a,D(:,1),movmean(D(:,5),500),'Color',c(1,:),'LineWidth',1.3); ylim(a,[0 23]);
end
af('save',f,d,'motor_startup');
% ---- 开关损耗表 ----
Z=af('csv',fullfile(p,'loss_table.csv')); [f,t]=af('fig','单桥臂详细模型算出的开关损耗（仿真，没有实测）',1,2,[1150 420]); V=unique(Z.Vdc); q={'Eon_uJ','开通损耗';'Eoff_uJ','关断损耗'};
for j=1:2, a=af('ax',t,q{j,2},'电流 (A)','\muJ'); h=gobjects(1,numel(V)); for k=1:numel(V), z=sortrows(Z(Z.Vdc==V(k),:),'I'); h(k)=plot(a,z.I,z.(q{j,1}),'-o','Color',c(k,:),'LineWidth',1.6,'MarkerSize',5,'MarkerFaceColor',c(k,:)); end, af('leg',a,h,compose('%g V',V)); end, af('save',f,d,'switching_loss_table');
end
function ya(a,lab), set(a,'YDir','reverse','YTick',1:numel(lab),'YTickLabel',lab,'YGrid','off'); ylim(a,[.4 numel(lab)+.6]); end
