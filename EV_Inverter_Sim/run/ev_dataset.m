function ev_dataset(part,nparts,N,tag)
%EV_DATASET  生成训练数据。ev_dataset(1,1) 单进程；ev_dataset(1,2) 和 ev_dataset(2,2) 分给两个 MATLAB。
% 每 20 个点保存一次；中断后重新运行会接着做。结果在 results/<tag>_part*.csv
if nargin<1, part=1; nparts=1; end, if nargin<3, N=3000; end, if nargin<4, tag='dataset'; end
root=ev_setup; warning('off','all'); Simulink.sdi.setAutoArchiveMode(false); Simulink.sdi.setArchiveRunLimit(0);
 T=ev_dataset_plan(N); f=fullfile(root,'results',sprintf('%s_part%d.csv',tag,part));
out={}; done=[]; if isfile(f), O=readtable(f,'TextType','char','VariableNamingRule','preserve'); done=O.id; else, O=[]; end
ids=setdiff(part:nparts:N,done');
for k=1:numel(ids)
    if mod(k,20)==1          % Simulink 会把每次仿真的波形缓存到临时文件夹，必须定期清掉，否则会占满硬盘
        Simulink.sdi.clear; g=java.io.File(tempdir).getUsableSpace/1e9;
        if g<5, error('临时文件夹所在磁盘只剩 %.1f GB，已停止；清理后重新运行会接着做',g); end
    end
    q=table2struct(T(ids(k),:)); t0=tic; r=blank;
    try, R=ev_point(q); for g=fieldnames(r)', if isfield(R,g{1}), r.(g{1})=double(R.(g{1})); end, end, msg=R.msg;
    catch e, r.ok=0; msg=e.message; end
    s=q; for g=fieldnames(r)', s.(g{1})=r.(g{1}); end
    s.msg=regexprep(msg,'[\r\n,"]',' '); s.time=toc(t0); out{end+1}=s; %#ok<AGROW>
    if mod(k,20)==0 || k==numel(ids)
        X=struct2table([out{:}]','AsArray',true); if ~isempty(O), O.msg=cellstr(string(O.msg)); X=[O;X]; end
        writetable(X,[f '.tmp'],'FileType','text'); movefile([f '.tmp'],f,'f');
    end
end
end
function r=blank
n={'ok','valid','feasible','TjOK','capOK','ripOK','eff','volume','cost','Pout','Ploss','PcondT','PcondD','Pon','Poff','Prec','TjT','TjD','THDi','I1pk','Ipk','Te','TeRipple','IcapRms','IcapMax','dVdcPct','Vdc','Cdc'};
r=cell2struct(num2cell(nan(1,numel(n))),n,2);
end
