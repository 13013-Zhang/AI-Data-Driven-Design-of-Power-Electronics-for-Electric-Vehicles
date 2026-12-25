function ev_line(sys,varargin)
%EV_LINE  按端口名连线。 ev_line(sys,'A/1','B/2') 信号线；'A/L1'、'A/R2' 为 Simscape 物理端口
for k=1:2:numel(varargin)
    add_line(sys,port(sys,varargin{k},'Outport'),port(sys,varargin{k+1},'Inport'),'autorouting','smart');
end
end
function h = port(sys,s,kind)
j=find(s=='/',1,'last'); ph=get_param([sys '/' s(1:j-1)],'PortHandles'); n=s(j+1:end);
switch n(1)
    case 'L', h=ph.LConn(str2double(n(2:end)));
    case 'R', h=ph.RConn(str2double(n(2:end)));
    otherwise, h=ph.(kind)(str2double(n));
end
end
