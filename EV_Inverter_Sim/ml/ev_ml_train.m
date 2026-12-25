function ev_ml_train(kind,targets)
%EV_ML_TRAIN  训练一类代理模型。kind='ANN'、'GPR' 或 'RF'（随机森林）。三者用完全相同的数据划分和选参方法
% 1) 在训练集上试几种设置，用验证集选最好的； 2) 用选定设置在 训练+验证 上做 5 折交叉验证；
% 3) 用 训练+验证 重新训练最终模型； 测试集在这里完全不使用。
S=ev_ml_data; root=ev_setup; if nargin<2, targets=1:numel(S.names); end
if strcmp(kind,'ANN')
    cfg={}; for l={[32 32],[64 64],[64 64 32]}, for g=[1e-5 1e-4], for a={'tanh'}, cfg{end+1}={l{1},g,a{1}}; end, end, end %#ok<AGROW>
elseif strcmp(kind,'RF'), cfg={}; for g=[1 3], for a=[6 12 18], cfg{end+1}={g,a}; end, end   % 叶子最少样本数 x 每次分叉考虑的输入个数 %#ok<AGROW>
else, cfg={{'ardsquaredexponential'},{'ardmatern52'}}; end
for j=targets
    f=fullfile(root,'results','ml',sprintf('%s_%s.mat',kind,S.names{j})); if isfile(f), continue, end
    u=S.use(:,j); tr=u&S.set==1; va=u&S.set==2; tv=tr|va; t0=tic; e=zeros(1,numel(cfg));
    for c=1:numel(cfg), m=fit1(kind,cfg{c},S.X(tr,:),S.Y(tr,j)); e(c)=sqrt(mean((predict(m,S.X(va,:))-S.Y(va,j)).^2)); end
    [~,b]=min(e); rng(2); cv=cvpartition(nnz(tv),'KFold',5); i=find(tv); pcv=nan(height(S.T),1);
    for k=1:5, a=i(training(cv,k)); h=i(test(cv,k)); m=fit1(kind,cfg{b},S.X(a,:),S.Y(a,j)); pcv(h)=predict(m,S.X(h,:)); end
    M=fit1(kind,cfg{b},S.X(tv,:),S.Y(tv,j)); if ~strcmp(kind,'GPR'), M=compact(M); end
    R=struct('model',M,'cfg',{cfg},'valErr',e,'best',b,'pcv',pcv,'trainTime',toc(t0),'name',S.names{j}); save(f,'R');
    fprintf('%s %s  val RMSE(log): %s  best %d  %.0fs\n',kind,S.names{j},num2str(e,'%.4f '),b,toc(t0));
end
end
function m=fit1(kind,c,X,y)
if strcmp(kind,'ANN')
    rng(3); m=fitrnet(X,y,'LayerSizes',c{1},'Lambda',c{2},'Activations',c{3},'Standardize',true,'IterationLimit',2000);
elseif strcmp(kind,'RF')
    rng(3); m=fitrensemble(X,y,'Method','Bag','NumLearningCycles',300,'Learners',templateTree('MinLeafSize',c{1},'NumVariablesToSample',c{2}));
else
    % 先用一部分数据估计核参数（快），再用全部数据做预测
    d=size(X,2); th=[2*ones(d,1);std(y)]; sg=0.05*std(y); o={'KernelFunction',c{1},'BasisFunction','constant','Standardize',false};
    rng(3); q=randperm(numel(y)); for h=[4 2], i=q(1:floor(numel(y)/h)); m=fitrgp(X(i,:),y(i),o{:},'KernelParameters',th,'Sigma',sg); th=m.KernelInformation.KernelParameters; sg=m.Sigma; end
    m=fitrgp(X,y,o{:},'KernelParameters',th,'Sigma',sg,'FitMethod','none');
end
end
