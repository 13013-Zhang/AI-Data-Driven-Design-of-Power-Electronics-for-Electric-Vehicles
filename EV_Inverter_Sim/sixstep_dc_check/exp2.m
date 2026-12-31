function exp2(part)
% 第二组实验（800 V SiC）：角度闭环增益、死区、初始电流、转速
here=fileparts(mfilename('fullpath')); addpath(fileparts(here)); addpath(fullfile(fileparts(here),'all_figures')); ev_setup; z=wave_cache; warning('off','all'); Simulink.sdi.setAutoArchiveMode(false); Simulink.sdi.setArchiveRunLimit(0); %#ok<NASGU>
a={'Vdc',800,'dev','sic1200','mod','SIXSTEP','speed',4000,'torque',150}; b=a; b{8}=10000; b{10}=100;
L=load(fullfile(here,'data','exp1_loop0.mat')); x0=[L.S.xe L.S.x0(3)];
E={'deadtime0',a,struct('T',.03,'nd',0);'x0exact',a,struct('T',.06,'x0',x0);'x0exact_loop0',a,struct('T',.0225,'x0',x0,'loop',0)
   'gain0.5',a,struct('T',.045,'gain',.5);'gain0.25',a,struct('T',.045,'gain',.25);'gain0.1',a,struct('T',.06,'gain',.1)
   'n10000',b,struct('T',.045);'n10000_loop0',b,struct('T',.045,'loop',0)};
for k=part:2:size(E,1)
    tic; S=dc_sim(E{k,2},E{k,3}); save(fullfile(here,'data',['exp2_' E{k,1} '.mat']),'S'); K=numel(S.t); j=unique(round(linspace(1,K,9)));
    fprintf('%-14s %.0f s | t(ms) %s | D(A) %s | Te %.1f rip %.0f\n',E{k,1},toc,mat2str(S.t(j)',3),mat2str(S.D(j)',3),S.m(K).Te,S.m(K).TeRipple);
end
end
