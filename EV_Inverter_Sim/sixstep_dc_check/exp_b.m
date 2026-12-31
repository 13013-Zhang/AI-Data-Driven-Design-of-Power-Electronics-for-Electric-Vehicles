function exp_b(part)
% 模型 B 复核（800 V SiC，4000 rpm，前 4 个周期）：part=1 正式控制器，part=2 角度固定
here=fileparts(mfilename('fullpath')); addpath(fileparts(here)); addpath(fullfile(fileparts(here),'all_figures')); ev_setup; z=wave_cache; warning('off','all'); Simulink.sdi.setAutoArchiveMode(false); Simulink.sdi.setArchiveRunLimit(0); %#ok<NASGU>
C=ev_case('Vdc',800,'dev','sic1200','mod','SIXSTEP','speed',4000,'torque',150,'nSettle',3,'nMeas',1); P=ev_params(C,[80 80]); if part==2, P.Tmax=1e12; end
mdl='EV_ModelB_PMSM_MOSFET'; load_system(mdl); set_param(mdl,'SimscapeLogType','none'); t=tic; in=Simulink.SimulationInput(mdl); in=in.setVariable('P',P); out=sim(in); y=ev_logA(out); N=round(1/P.f1/P.Ts); K=floor((size(y,1)-1)/N);
for k=1:K, dc(k,:)=mean(y((k-1)*N+1:k*N,1:3)); end, D=max(abs(dc),[],2)'; rip=max(y(end-N:end,9))-min(y(end-N:end,9)); save(fullfile(here,'data',sprintf('modelB_%d.mat',part)),'dc','D','rip'); %#ok<AGROW>
fprintf('模型 B part %d: D=%s rip=%.0f %.0fs\n',part,mat2str(D,4),rip,toc(t)); close_system(mdl,0);
end
