function run_margin()
%RUN_MARGIN  补充实验：加大 THD 安全余量后重新优化，看不合格率、效率和成本怎么变
% 运行前定好的方案（2027-01-01），全部结果都报告，不挑选：
%   GPR    原模型，余量 9%、12%
%   ANN    原模型，余量 9%、12%、15%
%   ANNfb  加入 62 个不合格设计重新训练过的 ANN，余量 6%、9%
% 已有结果，直接拿来比较：原模型 3%、6%；重新训练后 3%（见 ../feedback_experiment）
% 随机种子 1-4、优化设置、每个前沿抽 20 个设计核对的方法，都和原来相同。
% 本文件夹是独立副本，不会改动别处的结果。中断后重新运行会接着做。
cd(fileparts(mfilename('fullpath'))); root=ev_setup; assert(endsWith(root,'margin_experiment')); r=fullfile(root,'results','opt'); warning('off','all');
c=fullfile(tempdir,'ev_margin_main'); if ~isfolder(c), mkdir(c); end, Simulink.fileGenControl('set','CacheFolder',c,'CodeGenFolder',c);
Simulink.sdi.setAutoArchiveMode(false); Simulink.sdi.setArchiveRunLimit(0);
fprintf('START %s\n',string(datetime)); Q=ev_opt_problem(2);
P={'ANN',[9 12 15];'ANNfb',[6 9];'GPR',[9 12]}; tags={};
for k=1:size(P,1), for m=P{k,2}, for s=1:4
    q=Q; q.margin.THD=m/100; q.tag=sprintf('m%d_s%d',m,s); tag=[P{k,1} '_' q.tag]; tags{end+1}=tag; %#ok<AGROW>
    if ~isfile(fullfile(r,['nsga2_' tag '.mat'])), t=tic; ev_nsga2(P{k,1},200,100,s,[],q); fprintf('优化 %s %.0f s\n',tag,toc(t)); end
    g=fullfile(r,['front_' tag '_sample.csv']);
    if ~isfile(g)
        T=rd(fullfile(r,['front_' tag '.csv'])); [~,d]=ismember(T.dev,{'igbt750','igbt1200','sic750','sic1200','igbt1700','sic1700'}); [~,o]=sortrows([d T.eff]); o=o(unique(round(linspace(1,height(T),20)))); writetable(T(o,:),g);
    end
end, end, end
ev_scenario('reset'); ev_opt_pool(2);
for k=1:numel(tags), g=['verify_' tags{k} '.csv']; if ~isfile(fullfile(r,g)), fprintf('%d/%d %s ',k,numel(tags),tags{k}); ev_opt_verify({[tags{k} '_sample']},2,['tmp_' g]); movefile(fullfile(r,['tmp_' g]),fullfile(r,g)); end, end
fprintf('ALL DONE %s\n',string(datetime)); delete(gcp('nocreate'));
end
function T=rd(f), o=detectImportOptions(f); o=setvartype(o,{'dev','mod'},'char'); T=readtable(f,o); end
