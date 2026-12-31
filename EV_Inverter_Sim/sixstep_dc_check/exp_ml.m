function exp_ml(kind)
%EXP_ML  训练数据去掉全部六步方波后，用原来选定的设置重新训练，看其他调制方式的预测变不变。不改 results
here=fileparts(mfilename('fullpath')); addpath(fileparts(here)); root=ev_setup; S=ev_ml_data; six=strcmp(S.T.mod,'SIXSTEP'); tv=S.set~=3; te=S.set==3; Q=ev_opt_problem(2); np=size(Q.pts,1);
V=readtable(fullfile(root,'results','opt','verify_v2.csv'),'TextType','char','VariableNamingRule','preserve'); n=height(V); W=V(repelem((1:n)',np),{'dev','mod','fsw','nCap','RgOnX','RgOffX','Lscale'}); W.speed=repmat(Q.pts(:,1),n,1); W.torque=repmat(Q.pts(:,2),n,1); Xv=ev_ml_features(W);
Z=ev_ml_out(S.Y); J=[1 2 4 5 6]; P0=nan(height(S.T),8); P1=P0; D0=nan(n*np,8); D1=D0;
for j=J
    q=load(fullfile(root,'results','ml',sprintf('%s_%s.mat',kind,S.names{j})),'R'); R=q.R; i=tv&S.use(:,j)&~six; t=tic; m=fit1(kind,R.cfg{R.best},S.X(i,:),S.Y(i,j));
    P0(:,j)=predict(R.model,S.X); P1(:,j)=predict(m,S.X); D0(:,j)=predict(R.model,Xv); D1(:,j)=predict(m,Xv); fprintf('%s %s %.0fs\n',kind,S.names{j},toc(t));
end
P0=ev_ml_out(P0); P1=ev_ml_out(P1); D0=ev_ml_out(D0); D1=ev_ml_out(D1); nm={'eff','TjT','TjD','THD','Icap','ripple'}; A={};
for j=J, f=@(P,g) mean(abs(P(g&S.use(:,j),j)-Z(g&S.use(:,j),j))); g=te&~six; h=te&six; A(end+1,:)={kind,nm{j},nnz(g),f(P0,te),f(P0,h),f(P0,g),f(P1,g),mean(abs(D1(:,j)-D0(:,j))),max(abs(D1(:,j)-D0(:,j)))}; end %#ok<AGROW>
A=cell2table(A,'VariableNames',{'model','target','nNonSix','MAE_all_official','MAE_six_official','MAE_nonsix_official','MAE_nonsix_without_six','optDesign_meanChange','optDesign_maxChange'}); disp(A); writetable(A,fullfile(here,'data',['ml_' kind '.csv']));
save(fullfile(here,'data',['ml_' kind '.mat']),'D0','D1','n','np','W');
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
