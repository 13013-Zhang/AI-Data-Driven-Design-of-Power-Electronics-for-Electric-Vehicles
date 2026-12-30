function fig_results()
%FIG_RESULTS  把 results、literature_check、feedback_experiment 里已有的指标数据画成图，存到 results 文件夹。只读，不重新计算。
% 收敛过程、THD 核对、成本与效率、论文对比等图已由 report_figures/make_figures.m 画出，这里不重复。
here=fileparts(mfilename('fullpath')); root=fileparts(here); R=fullfile(root,'results'); d=fullfile(here,'results'); c=af('col'); csv=@(varargin) af('csv',fullfile(varargin{:}));
dv=["igbt750" "sic750" "igbt1200" "sic1200" "igbt1700" "sic1700"]; dn={'400 V IGBT','400 V SiC','800 V IGBT','800 V SiC','1000 V IGBT','1000 V SiC'};
md=["SIXSTEP" "SPWM" "THIPWM" "SVPWM" "DPWM"]; mn={'六步方波','SPWM','THIPWM','SVPWM','DPWM'};
M=csv(R,'main_all.csv'); da=["simos100" "simos650" dv]; dan=[{'48 V Si MOS','400 V Si MOS（参考）'} dn];
% ---- 1、2 损耗和 THD 热图 ----
op={M.load=="RL",'RL 负载';M.load=="PMSM"&M.speed==4000,'电机 4000 rpm';M.load=="PMSM"&M.speed==10000,'电机 10000 rpm'};
q={'01_loss_by_modulation','逆变器损耗占输出功率的百分比（10 kHz，模型 A）',@(x)100*x.Ploss./x.Pout,'%.2f';'02_THD_by_modulation','相电流 THD（%，10 kHz，模型 A）',@(x)x.THDi,'%.1f'};
bl=interp1([0 .5 1],[.95 .97 1;.42 .67 .95;.06 .29 .59],linspace(0,1,128));
for j=1:2
    [f,t]=af('fig',q{j,2},1,3,[1650 480]); Z=nan(8,5,3); for o=1:3, for k=1:8, for m=1:5, x=M(op{o,1}&M.dev==da(k)&M.mod==md(m)&M.ok==1,:); if ~isempty(x), Z(k,m,o)=q{j,3}(x(1,:)); end, end, end, end, hi=prctile(Z(:),92);
    for o=1:3, a=af('ax',t,op{o,2},'',''); imagesc(a,Z(:,:,o),'AlphaData',~isnan(Z(:,:,o))); clim(a,[0 hi]); colormap(a,bl); grid(a,'off'); set(a,'YDir','reverse','XTick',1:5,'XTickLabel',mn,'YTick',1:8,'YTickLabel',dan); axis(a,[.5 5.5 .5 8.5]); if o>1, a.YTickLabel=[]; end
        for k=1:8, for m=1:5, z=Z(k,m,o); if isnan(z), s='无结果'; w=[.5 .5 .5]; else, s=sprintf(q{j,4},z); w=[1 1 1]*(z>.55*hi); end, text(a,m,k,s,'HorizontalAlignment','center','Color',w,'FontSize',9); end, end, end
    af('save',f,d,q{j,1});
end
% ---- 3 损耗组成和结温 ----
[f,t]=af('fig','各器件的损耗组成和结温（SVPWM，10 kHz，4000 rpm，150 Nm）',1,2,[1450 480]); x=M(op{2,1}&M.mod=="SVPWM",:); [~,i]=ismember(dv,x.dev); x=x(i,:);
a=af('ax',t,'损耗组成','','W'); h=bar(a,[x.PcondT x.PcondD x.Pon x.Poff x.Prec],.65,'stacked','EdgeColor','w'); for k=1:5, h(k).FaceColor=c(k,:); end, set(a,'XTick',1:6,'XTickLabel',dn); af('leg',a,h,{'晶体管导通','二极管导通','开通','关断','反向恢复'}); text(a,1:6,x.Ploss+15,compose('%.0f',x.Ploss),'HorizontalAlignment','center','VerticalAlignment','bottom','FontSize',9);
a=af('ax',t,'稳态结温（仿真，没有实测）','','°C'); h=bar(a,[x.TjT x.TjD],.75,'EdgeColor','none'); h(1).FaceColor=c(1,:); h(2).FaceColor=c(2,:); set(a,'XTick',1:6,'XTickLabel',dn); af('leg',a,h,{'晶体管','二极管'}); af('save',f,d,'03_loss_breakdown_and_Tj');
% ---- 4 开关频率 ----
F=csv(R,'fsw_all.csv'); v={'dev','fsw','eff','THDi','TjT','Ploss','TjOK'}; F=[F(F.ok==1,v);M(op{2,1}&M.mod=="SVPWM"&ismember(M.dev,dv),v)]; F=sortrows(F,'fsw'); [f,t]=af('fig','开关频率的影响（SVPWM，4000 rpm，150 Nm；空心点为结温超限）',2,2,[1300 840]); y={'eff','效率','%';'Ploss','总损耗','W';'TjT','晶体管结温','°C';'THDi','相电流 THD','%'};
for j=1:4, a=af('ax',t,y{j,2},'开关频率 (kHz)',y{j,3}); h=gobjects(1,6); for k=1:6, u=F(F.dev==dv(k),:); e=ceil(k/2); ls='-'; if mod(k,2), ls='--'; end, h(k)=plot(a,u.fsw/1e3,u.(y{j,1}),ls,'Marker','o','Color',c(e,:),'MarkerFaceColor',c(e,:),'MarkerSize',4.5,'LineWidth',1.6); b=u.TjOK==0; plot(a,u.fsw(b)/1e3,u.(y{j,1})(b),'o','Color',c(e,:),'MarkerFaceColor','w','MarkerSize',6); end, if j==1, L=legend(a,h,dn,'NumColumns',3,'Location','southwest','Box','off'); L.ItemTokenSize=[24 8]; ylim(a,[88 100]); end, end
af('save',f,d,'04_switching_frequency');
% ---- 5 模型 A 和 B ----
V=csv(R,'validate_all.csv'); A=sortrows(V(V.model=="A",:),'case'); B=sortrows(V(V.model=="B",:),'case'); [f,t]=af('fig',sprintf('模型 A 和模型 B：%d 个相同工况（一致只说明程序正确，不等于和实物一致）',height(A)),1,3,[1450 480]); y={'eff','效率 (%)';'THDi','相电流 THD (%)';'Ploss','总损耗 (W)'};
for j=1:3, a=af('ax',t,y{j,2},'模型 A','模型 B'); p=A.(y{j,1}); u=B.(y{j,1}); z=[min([p;u]) max([p;u])]; z=z+[-.04 .04]*diff(z); plot(a,z,z,'Color',[.6 .6 .6]); scatter(a,p,u,42,c(1,:),'filled','MarkerFaceAlpha',.75,'MarkerEdgeColor','w'); axis(a,[z z]); axis(a,'square'); subtitle(a,sprintf('最大差 %.3g',max(abs(p-u)))); end, af('save',f,d,'05_modelA_vs_modelB');
% ---- 6 数据集分布 ----
D=csv(R,'dataset_all.csv'); D=D(D.valid==1,:); [f,t]=af('fig',sprintf('仿真数据集：%d 个有效设计的分布（箱体为中间 50%%，横线为中位数）',height(D)),2,2,[1400 860]); y={'eff','效率','%',[84 100];'TjT','晶体管结温（250 °C 为计算上限）','°C',[60 255];'THDi','相电流 THD','%',[0 40];'IcapRms','母线电容纹波电流','A',[0 300]};
for j=1:4, a=af('ax',t,y{j,2},'',y{j,3}); for k=1:6, b=boxchart(a,k*ones(nnz(D.dev==dv(k)),1),D.(y{j,1})(D.dev==dv(k)),'BoxFaceColor',c(ceil(k/2),:),'MarkerColor',c(ceil(k/2),:),'MarkerStyle','.','BoxWidth',.55); if ~mod(k,2), b.BoxFaceAlpha=.55; end, end, set(a,'XTick',1:6,'XTickLabel',dn); z=y{j,4}; ylim(a,z); n=nnz(D.(y{j,1})<z(1)|D.(y{j,1})>z(2)); if n, subtitle(a,sprintf('有 %d 个点超出坐标范围',n),'FontSize',8.5); end, end, af('save',f,d,'06_dataset_distribution');
% ---- 7 效率分布图 ----
[f,t]=af('fig','数据集里每个设计的效率（横轴转速，纵轴转矩；开关频率和调制方式各不相同）',2,3,[1500 820]);
for k=1:6, u=D(D.dev==dv(k)&D.TjOK==1,:); a=af('ax',t,dn{k},'转速 (rpm)','转矩 (Nm)'); scatter(a,u.speed,u.torque,20,u.eff,'filled'); colormap(a,bl(20:end,:)); clim(a,[94 99.5]); xlim(a,[0 12000]); ylim(a,[0 350]); end, cb=colorbar(a); cb.Layout.Tile='east'; cb.Label.String='效率 (%)，低于 94% 按最浅色画'; af('save',f,d,'07_efficiency_map');
% ---- 8 不合格原因 ----
Q=csv(R,'dataset_all.csv'); n=zeros(6,4); for k=1:6, u=Q(Q.dev==dv(k),:); g=u.valid==1; n(k,:)=[nnz(g&u.TjOK==0&u.capOK==1) nnz(g&u.TjOK==1&u.capOK==0) nnz(g&u.TjOK==0&u.capOK==0) nnz(~g)]; end
[f,t]=af('fig','3000 个设计中不合格的数量和原因',1,1,[1000 440]); a=af('ax',t,'','设计数（每种器件共 500 个）',''); h=barh(a,n,.65,'stacked','EdgeColor','w'); for k=1:4, h(k).FaceColor=c(k,:); end, set(a,'YDir','reverse','YTick',1:6,'YTickLabel',dn); af('leg',a,h,{'只有结温超限','只有电容过载','两者都超','没有可行工作点'}); text(a,sum(n,2)+1.5,1:6,compose('%d',sum(n,2)),'FontSize',9); af('save',f,d,'08_rejected_designs');
% ---- 9 AI 误差 ----
E=csv(R,'ml','ml_errors.csv'); mo=["ANN" "GPR" "RF" "Linear"]; mz={'神经网络','高斯过程','随机森林','线性回归'}; tg=["loss" "TjT" "TjD" "THDi" "IcapRms" "dVdcPct"]; tz={'效率','晶体管结温','二极管结温','THD','电容电流','母线波动'}; G=nan(6,4); for k=1:6, for m=1:4, u=E.MedRelErrPct(E.model==mo(m)&E.target==tg(k)); if ~isempty(u), G(k,m)=u(1); end, end, end
[f,t]=af('fig','四种预测模型在 447 个测试设计上的表现',1,2,[1450 470]); a=af('ax',t,'相对误差的中位数（对数坐标）','','%'); h=bar(a,G,.8,'EdgeColor','none'); for m=1:4, h(m).FaceColor=c(m,:); end, set(a,'YScale','log','XTick',1:6,'XTickLabel',tz); af('leg',a,h,mz);
W=csv(R,'ml','ml_feasibility.csv'); [~,i]=ismember(mo,W.model); W=W(i,:); a=af('ax',t,sprintf('找出不合格设计（测试数据里共 %d 个）',W.infeasible(1)),'','个'); h=bar(a,[W.caught W.missed W.falseAlarm],.8,'EdgeColor','none'); for m=1:3, h(m).FaceColor=c(m,:); text(a,h(m).XEndPoints,h(m).YEndPoints+.3,compose('%d',h(m).YEndPoints),'HorizontalAlignment','center','VerticalAlignment','bottom','FontSize',9); end, set(a,'XTick',1:4,'XTickLabel',mz); af('leg',a,h,{'找出','漏掉','误报'}); ylim(a,[0 21]); af('save',f,d,'09_AI_accuracy');
% ---- 10 AI 预测与仿真 ----
U=csv(R,'opt','verify_v2.csv'); y={'effAI','effSim','平均效率 (%)';'TjAI','TjSim','最高结温 (°C)';'IcapAI','IcapSim','电容电流占额定值 (%)';'THDAI','THDsim','最大 THD (%)'}; [f,t]=af('fig',sprintf('优化选出的 %d 个设计：AI 预测和重新仿真',height(U)),1,4,[1750 460]);
for j=1:4, a=af('ax',t,y{j,3},'AI 预测','重新仿真'); h=gobjects(1,2); z=[min([U.(y{j,1});U.(y{j,2})]) max([U.(y{j,1});U.(y{j,2})])]; z=z+[-.04 .04]*diff(z); plot(a,z,z,'Color',[.6 .6 .6]); K=["GPR" "ANN"]; for k=1:2, b=startsWith(U.from,K(k)); h(k)=scatter(a,U.(y{j,1})(b),U.(y{j,2})(b),24,c(k,:),'filled','MarkerFaceAlpha',.65); end, axis(a,[z z]); axis(a,'square'); if j==4, yline(a,5,'--','限值 5%','Color',[.4 .4 .4]); end, if j==1, legend(a,h,{'高斯过程','神经网络'},'Location','southeast','Box','off'); end, end, af('save',f,d,'10_AI_vs_simulation');
% ---- 11 合格设计的取舍 ----
u=U(U.ok==1,:); [f,t]=af('fig',sprintf('重新仿真后合格的 %d 个优化设计',height(u)),1,2,[1400 500]); pd=dv(ismember(dv,u.dev)); [~,pi_]=ismember(pd,dv);
for j=1:2, if j==1, x=u.cost+u.costMotor; s='成本，含电机电感加大的代价 (美元)'; else, x=u.volume+u.volMotor; s='体积，含电机电感加大的代价 (L)'; end, a=af('ax',t,'',s,'平均效率 (%)'); h=gobjects(1,numel(pd)); for k=1:numel(pd), b=u.dev==pd(k); h(k)=scatter(a,x(b),u.effSim(b),34,c(k,:),'filled','MarkerFaceAlpha',.7); end, af('leg',a,h,dn(pi_)); end, af('save',f,d,'11_optimised_designs');
% ---- 12 敏感性，全部 21 种情况 ----
s=csv(R,'sens','verify.csv'); L=ev_names; [f,t]=af('fig','每次改变一个假设后，各器件最便宜的合格设计（没有点表示该器件没有选出合格设计）',1,2,[1500 780]); n=size(L,1); y={'effSim','平均效率 (%)';'tot','成本，含电机电感加大的代价 (美元)'}; s.tot=s.cost+s.costMotor;
for j=1:2, a=af('ax',t,'',y{j,2},''); h=gobjects(1,4); for k=1:4, X=nan(1,n); for i=1:n, b=s(s.id==L{i,1}&s.dev==dv(k)&s.ok==1&s.pick=="cheap_"+dv(k),:); if ~isempty(b), X(i)=b.(y{j,1})(1); end, end, h(k)=plot(a,X,(1:n)+(k-2.5)*.16,'o','Color','w','MarkerFaceColor',c(k,:),'MarkerSize',7); xline(a,X(1),'Color',[c(k,:) .35]); end, set(a,'YDir','reverse','YTick',1:n,'YTickLabel',L(:,2)); ylim(a,[.4 n+.6]); if j==2, a.YTickLabel=[]; end, af('leg',a,h,dn(1:4)); end, af('save',f,d,'12_sensitivity_all_cases');
% ---- 13 小电流开关损耗 ----
O=csv(root,'results_before_E0','dataset_all.csv'); N=Q; [~,i,j]=intersect(O.id,N.id); O=O(i,:); N=N(j,:); g=O.valid==1&N.valid==1&startsWith(N.dev,"sic"); [f,t]=af('fig','补上 SiC 小电流开关损耗前后的效率变化',1,2,[1350 470]); a=af('ax',t,'','输出功率 (kW)','效率变化（百分点）'); h=gobjects(1,3); w=[2 4 6]; for k=1:3, b=g&N.dev==dv(w(k)); h(k)=scatter(a,N.Pout(b)/1e3,N.eff(b)-O.eff(b),14,c(k,:),'filled','MarkerFaceAlpha',.6); end, af('leg',a,h,dn(w));
Z7=csv(root,'literature_check','check_700V.csv'); Z7=Z7(Z7.inverter=="SiC",:); a=af('ax',t,'700 V SiC 逆变器总损耗：论文实测和本项目模型','相电流有效值 (A)','W'); h=[plot(a,Z7.Irms_A,Z7.measured_W,'--o','Color',[.15 .15 .15],'MarkerFaceColor',[.15 .15 .15],'LineWidth',1.5);plot(a,Z7.Irms_A,Z7.project_module_before_W,'-o','Color',c(2,:),'MarkerFaceColor',c(2,:),'LineWidth',1.5);plot(a,Z7.Irms_A,Z7.project_module_now_W,'-o','Color',c(1,:),'MarkerFaceColor',c(1,:),'LineWidth',1.5)]; set(h,'MarkerSize',4.5); af('leg',a,h,{'论文实测','模型，补之前','模型，现在'}); subtitle(a,'论文用的模块和本项目不同，只比较小电流时的趋势','FontSize',8.5); af('save',f,d,'13_low_current_loss');
% ---- 14 把失败设计加入训练 ----
E=csv(root,'feedback_experiment','results','feedback_test_errors.csv'); mo=unique(E.model,'stable'); tg=intersect(tg,E.target,'stable'); [~,i]=ismember(tg,["loss" "TjT" "TjD" "THDi" "IcapRms" "dVdcPct"]); G=nan(numel(tg),numel(mo)); for k=1:numel(tg), for m=1:numel(mo), G(k,m)=E.MAE(E.model==mo(m)&E.target==tg(k)); end, end
mk=replace(mo,["GPRfb" "ANNfb"],["高斯过程，加入失败设计" "神经网络，加入失败设计"]); mk=replace(mk,["GPR" "ANN"],["高斯过程，原来" "神经网络，原来"]); un={'效率 (百分点)','晶体管结温 (°C)','二极管结温 (°C)','THD (百分点)','电容电流 (A)','母线波动 (百分点)'}; un=un(i); [f,t]=af('fig','把失败设计加入训练前后，原测试数据上的平均误差',1,numel(tg),[270*numel(tg)+60 460]);
for k=1:numel(tg), a=af('ax',t,un{k},'',''); for m=1:numel(mo), bar(a,m,G(k,m),.7,'FaceColor',c(m,:),'EdgeColor','none'); end, text(a,1:numel(mo),G(k,:),compose('%.3g',G(k,:)),'HorizontalAlignment','center','VerticalAlignment','bottom','FontSize',8.5); set(a,'XTick',[]); xlim(a,[.4 numel(mo)+.6]); yl=ylim(a); ylim(a,[0 yl(2)*1.08]); end, L=legend(a,flipud(findobj(a,'Type','bar')),mk,'NumColumns',4,'Box','off'); L.Layout.Tile='south'; af('save',f,d,'14_retraining_test_error');
end
function L=ev_names()
L={'base','主要结果';'Tf55','冷却液 55 °C';'Tf75','冷却液 75 °C';'Rth08','热阻 -20%';'Rth12','热阻 +20%';'Sw08','开关损耗 -20%';'Sw12','开关损耗 +20%';'E0','SiC 小电流开关损耗 ×2';'Price07','模块和电容价格 -30%';'Price13','模块和电容价格 +30%';'SiC05','SiC 模块价格 -50%';'City','市区驾驶更多';'Highway','高速驾驶更多';'THD4','THD 限值 4%';'THD8','THD 限值 8%';'Rip5','母线波动限值 5%';'Rip15','母线波动限值 15%';'Rise005','电压上升时间 ≥ 0.05 µs';'Rise02','电压上升时间 ≥ 0.2 µs';'Mot05','电机电感代价 ×0.5';'Mot2','电机电感代价 ×2'};
end
