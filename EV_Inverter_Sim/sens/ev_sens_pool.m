function ev_sens_pool()
%EV_SENS_POOL  去掉单次优化的随机误差：把所有情况和 4 个起点找到的设计放在一起，在每种假设下重新打分、微调，再选出最优设计
% 单次优化的结果先备份为 front_<编号>_raw.csv，再覆盖 front_<编号>.csv；之后运行 ev_sens_verify 用仿真核对
L=ev_sens_cases; r=fullfile(ev_setup,'results','sens'); c=onCleanup(@()ev_scenario('reset')); X=table(); rng(11); t0=tic;
for k=1:numel(L), f=fullfile(r,['front_' L(k).id '.csv']); b=fullfile(r,['front_' L(k).id '_raw.csv']); if ~isfile(b), copyfile(f,b); end, X=[X;rd(b)]; end %#ok<AGROW>
for s=1:4, T=rd(fullfile(r,'..','opt',sprintf('front_GPR_s%d_v2.csv',s))); X=[X;T(:,X.Properties.VariableNames)]; end %#ok<AGROW>
X=unique(X(:,1:7),'rows');
for k=1:numel(L)
    s=L(k); Q=ev_opt_problem(2); for h=fieldnames(s.req)', Q.(h{1})=s.req.(h{1}); end, ev_scenario(s.phys);
    [F,G,R]=ev_opt_eval(X,Q,'GPR'); [F,R]=keep(F,G,R); R.G(:)=0;
    for it=1:3
        Y=R(repmat((1:height(R))',ceil(3000/height(R)),1),1:7); n=height(Y); z=@(a)a*randn(n,1);
        Y.fsw=min(max(round(Y.fsw.*(1+z(.02)),-1),Q.fswMin),20e3+20e3*startsWith(Y.dev,'sic')); Y.RgOnX=min(3,max(1,round(Y.RgOnX.*(1+z(.03)),2))); Y.RgOffX=min(3,max(1,round(Y.RgOffX.*(1+z(.03)),2))); Y.Lscale=min(max(round(Y.Lscale+z(.02),2),.7),1.5);
        [Fy,Gy,Ry]=ev_opt_eval(Y,Q,'GPR'); [F,R]=keep([F;Fy],[zeros(height(R),1);Gy],[R;Ry]);
    end
    writetable(sortrows(R,'cost'),fullfile(r,['front_' s.id '.csv'])); fprintf('%s  %d designs  %.0f s\n',s.id,height(R),toc(t0));
end
end
function [F,R]=keep(F,G,R)      % 只留合格且没有被其他设计全面超过的；太多时每种器件和电容数各留效率最高的一批
i=G==0; F=F(i,:); R=R(i,:); [~,u]=unique(round(F,4),'rows'); F=F(u,:); R=R(u,:); n=size(F,1); b=false(n,1);
for j=1:n, b(j)=any(all(F<=F(j,:),2)&any(F<F(j,:),2)); end, F=F(~b,:); R=R(~b,:);
end
function T=rd(f), o=detectImportOptions(f); o=setvartype(o,{'dev','mod'},'char'); T=readtable(f,o); end
