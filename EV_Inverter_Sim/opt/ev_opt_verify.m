function V = ev_opt_verify(tags,ver,out)
%EV_OPT_VERIFY  用 Simulink 仿真核对优化选出的设计。tags 例：{'ANN_s1','GPR_s1'}
r=fullfile(ev_setup,'results','opt'); if nargin<2, ver=1; end, if nargin<3, out='verify.csv'; end   % ver 见 ev_opt_problem；out 是结果文件名
Q=ev_opt_problem(ver); V=table(); ev_opt_pool; t=tic;
for k=1:numel(tags)
    f=fullfile(r,['front_' tags{k} '.csv']); o=detectImportOptions(f); o=setvartype(o,{'dev','mod'},'char'); T=readtable(f,o);
    [~,~,S]=ev_opt_eval(T(:,1:7),Q,'SIM');
    A=T(:,1:7); A.from=repmat(tags(k),height(T),1); A.effAI=T.eff; A.effSim=S.eff; A.TjAI=T.TjPeak; A.TjSim=S.TjPeak; A.THDAI=T.THDmax; A.THDsim=S.THDmax; A.IcapAI=T.IcapUse; A.IcapSim=S.IcapUse; A.volume=S.volume; A.cost=S.cost; A.ok=S.G==0; if ver>1, A.costMotor=S.costMotor; A.volMotor=S.volMotor; A.dvdt=S.dvdt; A.Vpk=S.Vpk; end
    V=[V;A]; writetable(V,fullfile(r,out)); %#ok<AGROW>
end
fprintf('核对 %d 个设计用时 %.0f s，合格 %d 个；效率误差平均 %.3f，最大 %.3f 个百分点\n',height(V),toc(t),nnz(V.ok),mean(abs(V.effAI-V.effSim)),max(abs(V.effAI-V.effSim)));
end
