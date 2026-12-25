function ev_sens_verify()
%EV_SENS_VERIFY  从每种情况的结果里挑出代表设计，用 Simulink 在同样的假设下核对，存到 results/sens/verify.csv
% 代表设计：compromise = 损耗、体积、成本三项归一化后离最优点最近的设计（归一化范围统一用主要结果的范围）；cheap_* = 每种器件最便宜的设计
L=ev_sens_cases; r=fullfile(ev_setup,'results','sens'); c=onCleanup(@()ev_scenario('reset')); ev_opt_pool(2);
B=rd(fullfile(r,'front_base.csv')); F=ob(B); lo=min(F); hi=max(F); V=table(); t0=tic;
for k=1:numel(L)
    s=L(k); T=rd(fullfile(r,['front_' s.id '.csv'])); f=(ob(T)-lo)./(hi-lo); [~,j]=min(sum(f.^2,2)); pick=j; what={'compromise'};
    for d=unique(T.dev)', i=find(strcmp(T.dev,d{1})); c2=T.cost(i)+T.costMotor(i); i=i(c2<=min(c2)*1.002); [~,q]=max(T.eff(i)); pick(end+1)=i(q); what{end+1}=['cheap_' d{1}]; end %#ok<AGROW>
    T0=T; f0=sum(f.^2,2); T=T(pick,:); Q=ev_opt_problem(2); for h=fieldnames(s.req)', Q.(h{1})=s.req.(h{1}); end
    ev_scenario(s.phys); p=ev_scenario; parfevalOnAll(@ev_scenario,0,p);
    A=chk(T,what,Q,s.id); bad=A([],:);
    for n=1:4                                  % 仿真后略超限值的设计：换成 AI 预测谐波更低一点的同类设计再核对；不合格的也留在表里，名字前加 failed_
        q=find(~A.ok)'; if isempty(q), break, end, Tn=T; go=[];
        for u=q
            i=find(T0.THDmax<=T.THDmax(u)-.02); if startsWith(what{u},'cheap_'), i=i(strcmp(T0.dev(i),T.dev{u})); end, if isempty(i), continue, end
            if startsWith(what{u},'cheap_'), c2=T0.cost(i)+T0.costMotor(i); i=i(c2<=min(c2)*1.002); [~,z]=max(T0.eff(i)); else, [~,z]=min(f0(i)); end, Tn(u,:)=T0(i(z),:); go(end+1)=u; %#ok<AGROW>
        end
        if isempty(go), break, end, N=chk(Tn(go,:),what(go),Q,s.id); o=A(go,:); o.pick=strcat('failed_',o.pick); bad=[bad;o]; A(go,:)=N; T=Tn; %#ok<AGROW>
    end
    A=[A;bad];
    V=[V;A]; writetable(V,fullfile(r,'verify.csv')); writetable(table(k,numel(L),toc(t0),'VariableNames',{'done','total','seconds'}),fullfile(r,'progress_verify.csv')); %#ok<AGROW>
end
parfevalOnAll(@ev_scenario,0,'reset');
fprintf('核对 %d 个设计，合格 %d 个，效率误差最大 %.3f 个百分点\n',height(V),nnz(V.ok),max(abs(V.effAI-V.effSim)));
end
function A=chk(T,what,Q,id)
[~,~,R]=ev_opt_eval(T(:,1:7),Q,'SIM');
A=[table(repmat({id},height(T),1),what(:),'VariableNames',{'id','pick'}) T(:,1:7)]; A.effAI=T.eff; A.effSim=R.eff; A.TjAI=T.TjPeak; A.TjSim=R.TjPeak; A.THDsim=R.THDmax; A.volume=R.volume; A.cost=R.cost; A.costMotor=R.costMotor; A.volMotor=R.volMotor; A.ok=R.G==0;
end
function F=ob(T), F=[100-T.eff T.volume+T.volMotor T.cost+T.costMotor]; end
function T=rd(f), o=detectImportOptions(f); o=setvartype(o,{'dev','mod'},'char'); T=readtable(f,o); end
