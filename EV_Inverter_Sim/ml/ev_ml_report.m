function [A,F] = ev_ml_report()
%EV_ML_REPORT  在测试集（训练和选参都没用过）上检查 ANN、GPR 和随机森林 (RF)，保存误差表和图
% A：各指标误差；F：可行/不可行判断的结果
S=ev_ml_data; root=ev_setup; r=fullfile(root,'results','ml'); T=S.T; te=S.set==3; tv=~te; kinds={'ANN','GPR','RF'};
lab={'Efficiency (%)','Transistor Tj (C)','Diode Tj (C)','THD (%)','Capacitor ripple current (A)','Bus ripple (%)','Volume (L)','Cost (USD)'};
Z=ev_ml_out(S.Y); A=table(); F=table(); P=cell(1,4);
% 参照：最简单的线性模型
L=zeros(size(S.Y)); for j=1:numel(S.names), i=tv&S.use(:,j); w=pinv([S.X(i,:) ones(nnz(i),1)])*S.Y(i,j); L(:,j)=[S.X ones(height(T),1)]*w; end
for k=1:4
    Yp=nan(size(S.Y)); Yc=Yp; time=nan; tt=0;
    if k<4
        M=cell(1,numel(S.names)); for j=1:numel(S.names), q=load(fullfile(r,sprintf('%s_%s.mat',kinds{k},S.names{j})),'R'); M{j}=q.R.model; Yc(:,j)=q.R.pcv; tt=tt+q.R.trainTime; end
        X=S.X(te,:); for j=1:numel(M), predict(M{j},X(1:5,:)); end                          % 预热
        t=tic; for j=1:numel(M), Yp(te,j)=predict(M{j},X); end, time=toc(t)/nnz(te);
        name=kinds{k};
    else, Yp=L; name='Linear'; end
    Q=ev_ml_out(Yp); C=ev_ml_out(Yc); P{k}=Q;
    for j=1:numel(S.names)
        i=te&S.use(:,j); d=Q(i,j)-Z(i,j); R2=1-sum(d.^2)/sum((Z(i,j)-mean(Z(i,j))).^2);
        if k<4, h=tv&S.use(:,j); cvr=sqrt(mean((C(h,j)-Z(h,j)).^2)); else, cvr=nan; end
        A=[A;{name,S.names{j},nnz(i),sqrt(mean(d.^2)),mean(abs(d)),prctile(abs(d),95),max(abs(d)),100*median(abs(d)./abs(Z(i,j))),R2,cvr,1e3*time,tt}]; %#ok<AGROW>
    end
    D=cellfun(@(x)ev_devices(x).TjMax,T.dev);
    fp=max(Q(:,2),Q(:,3))<=D & Q(:,5)<=T.IcapMax & Q(:,6)<=10; ft=T.feasible==1;            % 用预测值按同一规则判断是否可行
    F=[F;{name,nnz(te),nnz(te&~ft),nnz(te&~ft&~fp),nnz(te&~ft&fp),nnz(te&ft&~fp)}]; %#ok<AGROW>
end
A.Properties.VariableNames={'model','target','nTest','RMSE','MAE','P95','MaxErr','MedRelErrPct','R2','CV_RMSE','ms_per_design','trainSec'};
F.Properties.VariableNames={'model','nTest','infeasible','caught','missed','falseAlarm'};
writetable(A,fullfile(r,'ml_errors.csv')); writetable(F,fullfile(r,'ml_feasibility.csv')); disp(A); disp(F);
fprintf('仿真平均每个设计 %.2f s（中位 %.2f s）\n',mean(T.time),median(T.time));
f=figure('Visible','off','Color','w','Position',[50 50 1300 1140]); tl=tiledlayout(f,3,3,'TileSpacing','compact');
for k=1:3
    for j=[1 2 4], ax=nexttile(tl); i=te&S.use(:,j); scatter(ax,Z(i,j),P{k}(i,j),14,[0 .45 .74],'filled','MarkerFaceAlpha',.5); hold(ax,'on'); v=[min(Z(i,j)) max(Z(i,j))]; plot(ax,v,v,'k--'); grid(ax,'on');
        a=A(strcmp(A.model,kinds{k})&strcmp(A.target,S.names{j}),:); title(ax,sprintf('%s: R^2 = %.4f, RMSE = %.2f',kinds{k},a.R2,a.RMSE)); xlabel(ax,['Simulated ' lab{j}]); ylabel(ax,['Predicted ' lab{j}]); if j==4, set(ax,'XScale','log','YScale','log'); end, end
end
exportgraphics(f,fullfile(r,'ml_test_accuracy.png'),'Resolution',150); close(f)
end
