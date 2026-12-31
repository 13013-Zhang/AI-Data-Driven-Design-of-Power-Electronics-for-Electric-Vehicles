% 第一组实验：长时间运行，看直流分量会不会消失；开/关角度闭环对比
cd(fileparts(mfilename('fullpath'))); addpath(fileparts(pwd)); addpath(fullfile(fileparts(pwd),'all_figures')); ev_setup; z=wave_cache; warning('off','all'); Simulink.sdi.setAutoArchiveMode(false); Simulink.sdi.setArchiveRunLimit(0);
a={'Vdc',800,'dev','sic1200','mod','SIXSTEP','speed',4000,'torque',150};
for L=1:-1:0
    tic; S=dc_sim(a,struct('loop',L,'T',.2)); save(sprintf('data/exp1_loop%d.mat',L),'S');
    fprintf('loop=%d  %.0f s\n',L,toc); K=numel(S.t); for k=[1:12 14:4:K], fprintf('%6.1f ms  D=%7.2f  dc=%s  Te=%.1f rip=%.1f THD=%.2f I1=%.1f Ipk=%.1f Ploss=%.1f\n',S.t(k),S.D(k),mat2str(S.dc(k,:),3),S.m(k).Te,S.m(k).TeRipple,S.m(k).THDi,S.m(k).I1pk,S.m(k).Ipk,S.m(k).Ploss); end
end
