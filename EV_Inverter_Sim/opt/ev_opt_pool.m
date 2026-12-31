function ev_opt_pool(n)
%EV_OPT_POOL  开 n 个并行进程做仿真，并关闭波形缓存（否则会占满硬盘）
% 每个进程用自己的编译缓存文件夹：共用一份时，模型刚改过就可能报 “Cached model compile data may be stale”
if nargin<1, n=2; end
if isempty(gcp('nocreate')), parpool('Processes',n); end
r=double(fileparts(mfilename('fullpath'))); b=sprintf('ev_pool_%d',mod(sum(r.*(1:numel(r))),1e6)); wait(parfevalOnAll(@quiet,0,b));
j=java.io.File(tempdir); assert(j.getUsableSpace/1e9>5,'临时文件夹所在磁盘剩余不足 5 GB，已停止');
end
function quiet(b), t=getCurrentTask; w=getCurrentWorker; k=mod(w.ProcessId,1e6); if ~isempty(t), k=t.ID; end, d=fullfile(tempdir,sprintf('%s_w%d',b,k)); if ~isfolder(d), mkdir(d); end
Simulink.fileGenControl('set','CacheFolder',d,'CodeGenFolder',d); Simulink.sdi.setAutoArchiveMode(false); Simulink.sdi.setArchiveRunLimit(0); Simulink.sdi.clear; warning('off','all'); end
