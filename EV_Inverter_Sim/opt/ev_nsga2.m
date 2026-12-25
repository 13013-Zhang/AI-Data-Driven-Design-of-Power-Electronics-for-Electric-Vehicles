function S = ev_nsga2(kind,nPop,nGen,seed,Lfix,ver)
%EV_NSGA2  NSGA-II 多目标优化：效率高、体积小、成本低。
%  S = ev_nsga2('GPR',200,100,1)    kind='ANN' / 'GPR' / 'SIM'（直接反复仿真，很慢）
% 每一代都保存进度，另开一个 MATLAB 运行 ev_opt_progress 可实时查看。
if nargin<4, seed=1; end, if nargin<5, Lfix=[]; end, if nargin<6, ver=1; end          % Lfix=1：电机电感固定为原值，不参加优化
if isstruct(ver), Q=ver; ver=Q.ver; else, Q=ev_opt_problem(ver); end, Q.Lfix=Lfix; rng(seed); tag=sprintf('%s_s%d',kind,seed); if ~isempty(Lfix), tag=[tag '_Lfix']; end, if ver>1, tag=sprintf('%s_v%d',tag,ver); end, if isfield(Q,'tag'), tag=[kind '_' Q.tag]; end, r=fullfile(ev_setup,'results','opt'); H=[]; t0=tic;
x=lhsdesign(nPop,7); [F,G,R]=ev_opt_eval(ev_opt_decode(x,Q),Q,kind); nEval=nPop; [rk,cd]=ranks(F,G);
for g=0:nGen
    if g>0
        a=pick(rk,cd,nPop); b=pick(rk,cd,nPop); y=cross_mut(x(a,:),x(b,:));
        [Fy,Gy,Ry]=ev_opt_eval(ev_opt_decode(y,Q),Q,kind); nEval=nEval+nPop;
        x=[x;y]; F=[F;Fy]; G=[G;Gy]; R=[R;Ry]; %#ok<AGROW>
        [~,u]=unique([round(F,4) G],'rows','stable'); d=setdiff((1:size(x,1))',u);      % 重复的设计排到最后，保持多样性
        [rk,cd]=ranks(F,G); rk(d)=rk(d)+1e6; [~,o]=sortrows([rk -cd]); o=o(1:nPop);
        x=x(o,:); F=F(o,:); G=G(o); R=R(o,:); [rk,cd]=ranks(F,G);
    end
    f=G==0 & rk==1; H=[H;g nGen nEval nnz(G==0) nnz(f) hv(F(f,:)) toc(t0)]; %#ok<AGROW>
    h=array2table(H,'VariableNames',{'gen','nGen','evals','feasible','front','hypervolume','seconds'}); save_csv(h,fullfile(r,['hist_' tag '.csv']));
    if any(f), save_csv(sortrows(R(f,:),'cost'),fullfile(r,['front_' tag '.csv'])); end
end
S=struct('front',sortrows(R(f,:),'cost'),'hist',h,'pop',R,'x',x,'kind',kind,'seed',seed); save(fullfile(r,['nsga2_' tag '.mat']),'S');
end
function save_csv(T,f), t=[f '.tmp']; writetable(T,t,'FileType','text'); try, movefile(t,f,'f'); catch, end, end   % 正被读取时跳过，下一代再存
function i=pick(rk,cd,n)      % 二元锦标赛选择
a=randi(numel(rk),n,1); b=randi(numel(rk),n,1); w=rk(a)<rk(b)|(rk(a)==rk(b)&cd(a)>=cd(b)); i=b; i(w)=a(w);
end
function y=cross_mut(p,q)
[n,m]=size(p); y=p; u=rand(n,m); b=(2*u).^(1/16); k=u>.5; b(k)=(1./(2-2*u(k))).^(1/16);          % SBX 交叉，eta=15
c=rand(n,m)<.5 & rand(n,1)<.9; s=.5*((1+b).*p+(1-b).*q); c(:,1:2)=false; y(c)=s(c);
e=rand(n,2)<.5; z=q(:,1:2); w=y(:,1:2); w(e)=z(e); y(:,1:2)=w;                                      % 器件和调制方式：整体交换
u=rand(n,m); dl=(2*u).^(1/21)-1; k=u>.5; dl(k)=1-(2-2*u(k)).^(1/21); c=rand(n,m)<1/m; c(:,1:2)=false; y(c)=y(c)+dl(c);   % 多项式变异
e=rand(n,2)<.1; w=y(:,1:2); v=rand(n,2); w(e)=v(e); y(:,1:2)=w; y=min(max(y,0),1);
end
function [rk,cd]=ranks(F,G)   % 带限制的非支配排序 + 拥挤距离
n=size(F,1); D=false(n);
for i=1:n
    D(i,:)=(G(i)==0 & G'>0) | (G(i)>0 & G'>G(i)) | (G(i)==0 & G'==0 & all(F(i,:)<=F,2)' & any(F(i,:)<F,2)');
end
rk=zeros(n,1); cd=zeros(n,1); c=sum(D,1)'; l=1; left=true(n,1);
while any(left)
    f=find(left&c==0); rk(f)=l; left(f)=false; c=c-sum(D(f,:),1)'; l=l+1;
    for j=1:size(F,2), [v,o]=sort(F(f,j)); s=max(v(end)-v(1),eps); q=[inf;(v(3:end)-v(1:end-2))/s;inf]; if numel(f)<3, q=inf(numel(f),1); end, cd(f(o))=cd(f(o))+q; end
end
end
function h=hv(F)              % 超体积（归一化，越大越好）。参考点：损耗 10%，体积 7 L，成本 10000 美元
h=0; if isempty(F), return, end
F=F./[10 7 1e4]; F=sortrows(F(all(F<1,2),:),3); z=[F(:,3);1];
for i=1:size(F,1), A=sortrows(F(1:i,1:2)); y=1; a=0; for k=1:i, if A(k,2)<y, a=a+(1-A(k,1))*(y-A(k,2)); y=A(k,2); end, end, h=h+a*(z(i+1)-z(i)); end
end
