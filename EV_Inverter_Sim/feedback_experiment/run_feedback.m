function run_feedback()
%RUN_FEEDBACK  补充实验：把 34 个核对不合格的设计加入训练，看重新优化后合格率能否提高
% 三种做法，优化设置、随机种子和抽样方法都相同：
%   base   原模型，THD 余量 3%（已有结果，见 results/opt/verify_v2.csv）
%   m6     原模型，THD 余量 6%（只加大余量，不加数据，用来对照）
%   fb     加入 34 个不合格设计后重新训练的模型，THD 余量 3%
% 本文件夹是独立副本，不会改动上一级文件夹里的结果。中断后重新运行会接着做。
cd(fileparts(mfilename('fullpath'))); root=ev_setup; assert(endsWith(root,'feedback_experiment')); r=fullfile(root,'results','opt'); m=fullfile(root,'results','ml');
diary(fullfile(root,'run_feedback.log')); done=onCleanup(@()diary('off')); fprintf('开始 %s\n',string(datetime));
%% 1. 重新仿真 34 个不合格设计，取得每个工况的数据
f=fullfile(root,'results','feedback_points.csv'); Q=ev_opt_problem(2);
if ~isfile(f)
    V=rd(fullfile(r,'verify_v2.csv')); V=V(V.ok==0,1:7); assert(height(V)==34); p=size(Q.pts,1); W=V(repelem((1:34)',p),:); W.speed=repmat(Q.pts(:,1),34,1); W.torque=repmat(Q.pts(:,2),34,1);
    ev_opt_pool(2); q=table2struct(W); n=height(W); Y=nan(n,9); t=tic;
    parfor k=1:n, R=ev_point(q(k)); if R.ok&&R.valid, Y(k,:)=[R.Ploss R.Pout R.TjT R.TjD R.THDi R.IcapRms R.dVdcPct R.volume R.cost]; end, end
    W=[W array2table(Y,'VariableNames',{'Ploss','Pout','TjT','TjD','THDi','IcapRms','dVdcPct','volume','cost'})]; writetable(W,f); fprintf('重新仿真 %d 个工况点，有效 %d 个，%.0f s\n',n,nnz(~isnan(Y(:,1))),toc(t));
end
W=rd(f); W=W(~isnan(W.Ploss),:);
%% 2. 用原来选定的设置重新训练（测试集不参与）
S=ev_ml_data; tv=S.set~=3; te=S.set==3; Xn=ev_ml_features(W);
Yn=[log(W.Ploss./(W.Pout+W.Ploss)) log(W.TjT-65+1) log(W.TjD-65+1) log(W.THDi) log(W.IcapRms) log(W.dVdcPct) log(W.volume) log(W.cost)];
for c={'GPR','ANN'}, for j=1:8
    g=fullfile(m,sprintf('%sfb_%s.mat',c{1},S.names{j})); if isfile(g), continue, end
    q=load(fullfile(m,sprintf('%s_%s.mat',c{1},S.names{j})),'R'); R=q.R;
    if j<=6, i=tv&S.use(:,j); t=tic; R.model=fit1(c{1},R.cfg{R.best},[S.X(i,:);Xn],[S.Y(i,j);Yn(:,j)]); if strcmp(c{1},'ANN'), R.model=compact(R.model); end, R.refitTime=toc(t); fprintf('%s %s 重新训练 %.0f s\n',c{1},S.names{j},R.refitTime); end   % 体积和成本由公式计算，不重新训练
    save(g,'R');
end, end
%% 3. 测试集误差：加数据前后
P=table(S.T.dev(te),S.T.mod(te),S.T.THDi(te),'VariableNames',{'dev','mod','THD'}); A=table(); Z=ev_ml_out(S.Y(te,:));
for c={'GPR','GPRfb','ANN','ANNfb'}, Yp=ev_ml_predict(c{1},S.T(te,:)); P.(c{1})=Yp(:,4); for j=1:6, u=S.use(te,j); d=Yp(u,j)-Z(u,j); A=[A;{c{1},S.names{j},nnz(u),mean(abs(d)),max(abs(d)),1-sum(d.^2)/sum((Z(u,j)-mean(Z(u,j))).^2)}]; end, end %#ok<AGROW>
A.Properties.VariableNames={'model','target','n','MAE','MaxErr','R2'}; writetable(A,fullfile(root,'results','feedback_test_errors.csv')); writetable(P,fullfile(root,'results','feedback_test_thd.csv')); disp(A);
%% 4. 重新优化
tags={};
for s=1:4, for c={'GPR','ANN'}
    q=Q; q.margin.THD=0.06; q.tag=sprintf('m6_s%d',s); tags{end+1}=one(c{1},q,s,r); %#ok<AGROW>
    q=Q; q.tag=sprintf('fb_s%d',s); tags{end+1}=one([c{1} 'fb'],q,s,r); %#ok<AGROW>
end, end
%% 5. 每个前沿抽 20 个设计仿真核对（抽样方法与原来相同：按器件、效率排序后等间隔）
for k=1:numel(tags)
    g=fullfile(r,['front_' tags{k} '_sample.csv']); if isfile(g), continue, end
    T=rd(fullfile(r,['front_' tags{k} '.csv'])); [~,d]=ismember(T.dev,{'igbt750','igbt1200','sic750','sic1200','igbt1700','sic1700'}); [~,o]=sortrows([d T.eff]); o=o(unique(round(linspace(1,height(T),20)))); writetable(T(o,:),g);
end
for k=1:numel(tags), g=['verify_' tags{k} '.csv']; if ~isfile(fullfile(r,g)), ev_opt_verify({[tags{k} '_sample']},2,['tmp_' g]); movefile(fullfile(r,['tmp_' g]),fullfile(r,g)); end, end
fprintf('全部完成 %s\n',string(datetime));
end
function tag=one(kind,q,s,r)
tag=[kind '_' q.tag]; if isfile(fullfile(r,['nsga2_' tag '.mat'])), return, end
t=tic; ev_nsga2(kind,200,100,s,[],q); fprintf('优化 %s %.0f s\n',tag,toc(t));
end
function m=fit1(kind,c,X,y)      % 与 ml/ev_ml_train.m 中的 fit1 相同
if strcmp(kind,'ANN')
    rng(3); m=fitrnet(X,y,'LayerSizes',c{1},'Lambda',c{2},'Activations',c{3},'Standardize',true,'IterationLimit',2000);
else
    d=size(X,2); th=[2*ones(d,1);std(y)]; sg=0.05*std(y); o={'KernelFunction',c{1},'BasisFunction','constant','Standardize',false};
    rng(3); q=randperm(numel(y)); for h=[4 2], i=q(1:floor(numel(y)/h)); m=fitrgp(X(i,:),y(i),o{:},'KernelParameters',th,'Sigma',sg); th=m.KernelInformation.KernelParameters; sg=m.Sigma; end
    m=fitrgp(X,y,o{:},'KernelParameters',th,'Sigma',sg,'FitMethod','none');
end
end
function T=rd(f), o=detectImportOptions(f); o=setvartype(o,{'dev','mod'},'char'); T=readtable(f,o); end
