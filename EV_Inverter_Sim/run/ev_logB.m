function y = ev_logB(out,P,~)
%EV_LOGB  模型 B：信号与 A 同序，损耗从 Simscape 日志读取（六管合计的累计能量，J）
% 列 10..14 = 晶体管导通 | 二极管导通 | 开通+关断 | 0 | 反向恢复
y=ev_logA(out); n=size(y,1); t=(0:n-1)'*P.Ts; E=zeros(n,5); s=out.simlog; id=s.childIds; id=id(startsWith(id,'Q'));
assert(numel(id)==6,'没有找到 6 个开关管的日志');
for k=1:6
    q=s.(id{k}); d=q.diode;
    E(:,1)=E(:,1)+cumT(q,t);
    E(:,2)=E(:,2)+cum2(d,t);
    E(:,3)=E(:,3)+val(q.accumulatedSwitchingLosses,t,'J');
    E(:,5)=E(:,5)+val(d.accumulatedReverseRecoveryLoss,t,'J');
end
y=[y(:,1:9) E y(:,10)];
end
function v=val(z,t,u), v=interp1(z.series.time,z.series.values(u),t,'previous','extrap'); end
function c=cumT(q,t)
% Simscape 的 onStateLosses 记录在大电流时偶尔出现单个采样点的负尖峰（约 -1.5e7 W，而同一时刻 v*i 只有几百瓦）。
% 导通损耗不可能为负，这些点改用同一时刻的 v*i；其余采样点不变。
p=val(q.onStateLosses,t,'W'); n=p<-1; if any(n), vi=val(q.v,t,'V').*val(q.i,t,'A'); p(n)=max(vi(n),0); end, c=cumsum(p)*(t(2)-t(1));
end
function c=cum2(d,t), c=cumsum(max(val(d.v,t,'V').*val(d.i,t,'A'),0))*(t(2)-t(1)); end
