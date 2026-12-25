function V = ev_opt_verify(tags)
%EV_OPT_VERIFY  用 Simulink 仿真核对优化选出的设计。tags 例：{'ANN_s1','GPR_s1'}
r=fullfile(ev_setup,'results','opt'); Q=ev_opt_problem; V=table(); ev_opt_pool; t=tic;
for k=1:numel(tags)
    f=fullfile(r,['front_' tags{k} '.csv']); o=detectImportOptions(f); o=setvartype(o,{'dev','mod'},'char'); T=readtable(f,o);
    [~,~,S]=ev_opt_eval(T(:,1:7),Q,'SIM');
    A=T(:,1:7); A.from=repmat(tags(k),height(T),1); A.effAI=T.eff; A.effSim=S.eff; A.TjAI=T.TjPeak; A.TjSim=S.TjPeak; A.THDAI=T.THDmax; A.THDsim=S.THDmax; A.IcapAI=T.IcapUse; A.IcapSim=S.IcapUse; A.volume=S.volume; A.cost=S.cost; A.ok=S.G==0;
    V=[V;A]; writetable(V,fullfile(r,'verify.csv')); %#ok<AGROW>
end
fprintf('核对 %d 个设计用时 %.0f s，合格 %d 个；效率误差平均 %.3f，最大 %.3f 个百分点\n',height(V),toc(t),nnz(V.ok),mean(abs(V.effAI-V.effSim)),max(abs(V.effAI-V.effSim)));
end
