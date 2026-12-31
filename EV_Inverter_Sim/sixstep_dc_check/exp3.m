function exp3(part)
% 第三步：重算 16 个带电机的六步方波正式工况（8 种器件 x 2 种转速），结果存在 data/fix_<编号>.mat
here=fileparts(mfilename('fullpath')); addpath(fileparts(here)); addpath(fullfile(fileparts(here),'all_figures')); ev_setup; z=wave_cache; warning('off','all'); Simulink.sdi.setAutoArchiveMode(false); Simulink.sdi.setArchiveRunLimit(0); %#ok<NASGU>
L=ev_cases('main'); k=find(cellfun(@(a) any(strcmp(a,'SIXSTEP'))&&any(strcmp(a,'PMSM')),L));
for j=part:2:numel(k)
    f=fullfile(here,'data',sprintf('fix_main_%03d.mat',k(j))); if isfile(f), continue, end, t=tic; C=ev_case(L{k(j)}{:});
    R=fix_run(L{k(j)},.045); R.case=k(j); save(f,'R'); fprintf('%d %s %d it=%d done=%d dc=%.2f Te=%.2f rip=%.1f THD=%.2f I1=%.1f Ipk=%.1f Ploss=%.1f eff=%.3f Tj=%.1f  %.0fs\n',k(j),R.dev,R.speed,R.iter,R.done,R.dcMax,R.Te,R.TeRipple,R.THDi,R.I1pk,R.Ipk,R.Ploss,R.eff,R.TjT,toc(t));
end
end
