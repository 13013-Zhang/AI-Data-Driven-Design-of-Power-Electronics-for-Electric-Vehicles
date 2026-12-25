% 补充核对：小电流损耗加倍时，用主要结果里最便宜的 800 V SiC 设计再仿真一次，写入 results/sens/verify.csv（在 ev_sens_verify 之后运行一次）
addpath(pwd); ev_setup; c=onCleanup(@()ev_scenario('reset')); f='results/sens/verify.csv'; o=detectImportOptions(f); o=setvartype(o,{'id','pick','dev','mod'},'char'); V=readtable(f,o);
b=find(strcmp(V.id,'base')&strcmp(V.pick,'cheap_sic1200')); e=find(strcmp(V.id,'E0')&strcmp(V.pick,'cheap_sic1200'));
s=struct('kE0',2); ev_scenario(s); Q=ev_opt_problem(2); X=V(b,3:9); [~,~,P]=ev_opt_eval(X,Q,'GPR'); ev_opt_pool(2); parfevalOnAll(@ev_scenario,0,ev_scenario); [~,~,R]=ev_opt_eval(X,Q,'SIM');
disp([P.eff R.eff R.TjPeak R.THDmax R.cost+R.costMotor R.G]); assert(R.G==0); V.pick{e}='alt_cheap_sic1200'; n=V(b,:); n.id={'E0'}; n.effAI=P.eff; n.effSim=R.eff; n.TjAI=P.TjPeak; n.TjSim=R.TjPeak; n.THDsim=R.THDmax; V=[V;n]; writetable(V,f); disp('saved')
