function id = wave_design(set,n,speed,torque)
%WAVE_DESIGN  重跑任意一个 AI 训练设计或优化后的设计，并画出波形。
%  wave_design('dataset',1234)            训练数据里 id=1234 的设计，转速和转矩用原来的值
%  wave_design('opt',57)                  results/opt/verify_v2.csv 第 57 行的优化设计，默认 4000 rpm、150 Nm
%  wave_design('opt',57,10000,100)        同一设计，换成 10000 rpm、100 Nm
%  返回编号，可以交给 wave_compare 和别的工况画在一起
z=wave_cache; here=fileparts(mfilename('fullpath')); root=fileparts(here); addpath(root); ev_setup; %#ok<NASGU>
if strcmp(set,'dataset'), T=readtable(fullfile(root,'results','dataset_all.csv'),'TextType','char'); q=T(T.id==n,:); id=sprintf('dataset_%04d',n); assert(~isempty(q),'训练数据编号是 1 到 3000');
else, T=readtable(fullfile(root,'results','opt','verify_v2.csv'),'TextType','char'); assert(n>=1&&n<=height(T),'优化设计编号是 1 到 %d',height(T)); q=T(n,:); if nargin<3, speed=4000; torque=150; end, q.speed=speed; q.torque=torque; id=sprintf('opt_%03d_%grpm_%gNm',n,speed,torque); end
q.dev=char(q.dev); q.mod=char(q.mod); f=fullfile(here,'data',[id '.mat']);
if ~isfile(f)
    D=ev_devices(q.dev); if D.VCES<=750, V=400; elseif D.VCES<=1200, V=800; else, V=1000; end
    f1=q.speed/60*4; assert(q.fsw>=12*f1,'这个设计的开关频率 %g Hz 低于基波的 12 倍，这个转速下没有有效结果',q.fsw); v=ev_cost_volume(q.dev,q.nCap);
    a={'Vdc',V,'dev',q.dev,'Cdc',v.Cdc,'mod',q.mod,'fsw',q.fsw,'speed',q.speed,'torque',q.torque,'Lscale',q.Lscale,'RgOn',D.RgOn*q.RgOnX,'RgOff',D.RgOff*q.RgOffX};   % 与 ev_point 和 ev_design 相同
    for long=0:1
        if long, nS=ceil(.03*f1); nM=nS; else, nS=max(1,ceil(max(3e-3,30/q.fsw)*f1)); nM=max(1,ceil(5e-3*f1)); end
        C=ev_case(a{:},'nSettle',nS,'nMeas',nM); [R,o]=ev_run(C,'A'); assert(R.ok,'没有结果：%s',R.msg); if R.eff<100&&abs(R.Te-q.torque)<=max(.05*q.torque,3), break, end
    end
    P=o.P; m=round(min(2,nM)/P.f1/P.Ts); W=struct('y',single(o.y(end-m:end-1,1:9)),'Ts',P.Ts,'f1',P.f1,'C',C,'R',R); save(f,'W');
    if strcmp(set,'dataset'), fprintf('效率：这次 %.4f%%，原数据 %.4f%%；THD：这次 %.3f%%，原数据 %.3f%%\n',R.eff,q.eff,R.THDi,q.THDi); end
end
wave_fig(id);
end
