function S = wave_load(id,m)
%WAVE_LOAD  读一个工况的波形并算出相电压、线电压和按开关周期的平均值。m=2 取模型 B（只有 val_ 编号有）
if nargin<2, m=1; end, L=load(fullfile(fileparts(mfilename('fullpath')),'data',char(id)+".mat"),'W'); W=L.W(m); y=double(W.y); S=rmfield(W,'y'); S.id=string(id);
S.ms=(0:size(y,1)-1)'*W.Ts*1e3; S.i=y(:,1:3); S.v=y(:,4:6); S.vdc=y(:,7); S.Te=y(:,9); S.ph=S.v-mean(S.v,2); S.ll=S.v-S.v(:,[2 3 1]); S.rl=strcmp(W.C.load,'RL'); S.six=strcmp(W.C.mod,'SIXSTEP'); n=round(1/W.C.fsw/W.Ts); g=@(x) movmean(x,n,'Endpoints','fill');
if S.six, g=@(x) x; end, S.phA=g(S.ph); S.llA=g(S.ll); S.vA=g(S.v);                 % 六步方波每个基波周期只切换 6 次，不取平均
if S.rl, S.last=movmean(sum(S.v.*S.i,2),n,'Endpoints','fill')/1e3; S.lastN='三相输出功率'; S.lastU='kW'; S.op='RL 负载'; else, S.last=S.Te; S.lastN='电机转矩'; S.lastU='Nm'; S.op=sprintf('%.0f rpm，%.3g Nm',W.C.speed,W.C.torque); end
S.txt=sprintf('%g V %s，%s，%g kHz，%s',W.C.Vdc,W.C.dev,W.C.mod,W.C.fsw/1e3,S.op);
end
