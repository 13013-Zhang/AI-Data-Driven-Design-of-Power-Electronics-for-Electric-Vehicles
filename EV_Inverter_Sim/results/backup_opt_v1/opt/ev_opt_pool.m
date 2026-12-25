function ev_opt_pool(n)
%EV_OPT_POOL  开 n 个并行进程做仿真，并关闭波形缓存（否则会占满硬盘）
if nargin<1, n=2; end
if isempty(gcp('nocreate')), parpool('Processes',n); end
parfevalOnAll(@quiet,0);
j=java.io.File(tempdir); assert(j.getUsableSpace/1e9>5,'临时文件夹所在磁盘剩余不足 5 GB，已停止');
end
function quiet, Simulink.sdi.setAutoArchiveMode(false); Simulink.sdi.setArchiveRunLimit(0); Simulink.sdi.clear; warning('off','all'); end
