function exp_ds(part)
% 抽查训练数据里的六步方波设计：每个转速段随机取 6 个，用固定角度重算
here=fileparts(mfilename('fullpath')); addpath(fileparts(here)); addpath(fullfile(fileparts(here),'all_figures')); root=ev_setup; z=wave_cache; warning('off','all'); Simulink.sdi.setAutoArchiveMode(false); Simulink.sdi.setArchiveRunLimit(0); %#ok<NASGU>
T=readtable(fullfile(root,'results','dataset_all.csv'),'TextType','char','VariableNamingRule','preserve'); T=T(strcmp(T.mod,'SIXSTEP')&T.valid==1,:); e=[4000 5000 6000 7000 8000 10000 12000]; rng(7); id=[];
for b=1:6, q=find(T.speed>=e(b)&T.speed<e(b+1)); id=[id; q(randperm(numel(q),6))]; end %#ok<AGROW>
X={};
for k=part:2:numel(id)
    q=T(id(k),:); D=ev_devices(q.dev{1}); V=ev_cost_volume(q.dev{1},q.nCap);
    a={'Vdc',q.Vdc,'dev',q.dev{1},'Cdc',V.Cdc,'mod','SIXSTEP','fsw',q.fsw,'speed',q.speed,'torque',q.torque,'Lscale',q.Lscale,'RgOn',D.RgOn*q.RgOnX,'RgOff',D.RgOff*q.RgOffX};
    try, R=fix_run(a,.04); catch err, fprintf('id %d %s\n',q.id,err.message); continue, end
    X(end+1,:)={q.id,q.dev{1},q.speed,q.torque,q.Te,R.Te,q.Ploss,R.Ploss,q.eff,R.eff,q.THDi,R.THDi,q.TeRipple,R.TeRipple,q.TjT,R.TjT,R.dcMax,R.done}; %#ok<AGROW>
end
W=cell2table(X,'VariableNames',{'id','dev','speed','torque','Te0','Te1','Ploss0','Ploss1','eff0','eff1','THD0','THD1','rip0','rip1','Tj0','Tj1','dc1','done'}); writetable(W,fullfile(here,'data',sprintf('ds_check_%d.csv',part))); fprintf('ds part %d: %d rows\n',part,height(W));
end
