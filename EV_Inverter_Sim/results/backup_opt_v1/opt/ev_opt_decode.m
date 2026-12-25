function T = ev_opt_decode(x,Q)
%EV_OPT_DECODE  把 0..1 的编码变成设计参数（每行一个设计）
n=size(x,1); d=min(1+floor(6*x(:,1)),6); m=min(1+floor(4*x(:,2)),4); ig=mod(d,2)==1;
hi=40e3*ones(n,1); hi(ig)=20e3; lo=Q.fswMin; fsw=round(lo*(hi/lo).^x(:,3),-1); fsw=max(fsw,lo);
a=Q.capR(d,1); b=Q.capR(d,2); nCap=a(:)+min(floor((b(:)-a(:)+1).*x(:,4)),b(:)-a(:));
T=table(reshape(Q.dev(d),[],1),reshape(Q.mod(m),[],1),fsw,nCap,1+2*x(:,5),1+2*x(:,6),0.7+0.8*x(:,7),'VariableNames',{'dev','mod','fsw','nCap','RgOnX','RgOffX','Lscale'});
if isfield(Q,'Lfix') && ~isempty(Q.Lfix), T.Lscale(:)=Q.Lfix; end
end
