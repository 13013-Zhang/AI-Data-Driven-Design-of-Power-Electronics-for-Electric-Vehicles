function T = ev_sweep(set,part,nparts)
%EV_SWEEP  批量仿真并保存 CSV。ev_sweep('main') 全部依次运行；part/nparts 用于多个 MATLAB 分工
if nargin<1, set='main'; end, if nargin<2, part=1; nparts=1; end
L=ev_cases(set); T=[]; root=ev_setup; warning('off','all');
for k=part:nparts:numel(L)
    C=ev_case(L{k}{:}); t0=tic;
    try
        R=ev_run(C,'A');
        if strcmp(set,'validate') && R.ok
            CB=ev_case(L{k}{:},'nSettle',ev_settle(L{k}{:}),'nMeas',1,'maxTjIter',1); if isfield(R,'x0'), CB.x0=R.x0; end, Tj=[R.TjT R.TjD]; RA=ev_run(CB,'A',Tj); RB=ev_run(CB,'B',Tj); rows={RA,RB};
        else, rows={R}; end
    catch e, R=struct('model','A','Vdc',C.Vdc,'dev',C.dev,'mod',C.mod,'load',C.load,'fsw',C.fsw,'speed',C.speed,'torque',C.torque,'ok',false,'msg',e.message); rows={R};
    end
    for r=rows, T=add(T,r{1},k); end
    fprintf('%d/%d %s %s %s %s ok=%d %.1fs %s\n',k,numel(L),C.dev,C.mod,C.load,num2str(C.speed),rows{1}.ok,toc(t0),rows{1}.msg);
    writetable(struct2table(T,'AsArray',true),fullfile(root,'results',sprintf('%s_part%d.csv',set,part)));
end
end
function T=add(T,r,k)
r.case=k; if isempty(T), T=blank; end
n=numel(T)+1; if n==2 && isempty(T(1).case), n=1; end
for f=fieldnames(T)', if isfield(r,f{1}), T(n).(f{1})=r.(f{1}); else, T(n).(f{1})=NaN; end, end
end
function b=blank
b=cell2struct(cell(1,35),{'case','model','Vdc','dev','mod','load','fsw','speed','torque','ok','Pout','Pin','PcondT','PcondD','Pon','Poff','Prec','Ploss','eff','I1pk','Vab1pk','THDi','THDv','Irms','Ipk','Te','TeRipple','dVdc','TjT','TjD','TjOK','VceOver','iter','msg','IcapRms'},2);
end
