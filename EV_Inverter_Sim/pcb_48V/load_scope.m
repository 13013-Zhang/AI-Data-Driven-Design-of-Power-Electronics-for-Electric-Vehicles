function S = load_scope(name,R,f1,cal)
%LOAD_SCOPE  由示波器 CSV 算一相负载电流和 THD。测量电阻两端各接一个通道，地线夹都接母线负端。
%  load_scope('L1_12V_svpwm100',4.72,50)                     4.72 是这只电阻的万用表读数 (ohm)，50 是基波 (Hz)
%  load_scope('L1_12V_svpwm100',4.72,50,'L0_12V_same_point')  另外用"两支探头接同一点"的文件修正两个通道的增益差
%  读 Oscilloscope_Data/Load/<name>_CH1.csv 和 _CH2.csv。name 也可以带完整路径。
% 电流 = (CH1 - CH2) / R。取整数个基波周期，只算 f1 的整数倍频率；THD 去掉了零序谱线，理由见 load_thd.m。
ev=fileparts(fileparts(mfilename('fullpath'))); d=fullfile(fileparts(ev),'Oscilloscope_Data','Load');
[a,h]=rd(name,d); b=rd(name,d,2); g=1;
if mod(1e4,f1), error('基波要能整除 10 kHz，例如 5、10、20、50 Hz；30 Hz 不行'); end
if nargin>3, x=rd(cal,d); y=rd(cal,d,2); n=floor(numel(x)*h*50)/50/h; n=round(n); x=x(1:n); y=y(1:n); g=std(x)/std(y); fprintf('通道增益比 CH1/CH2 = %.4f；同一点相减后还剩 %.1f mV（有效值）\n',g,1e3*std(x/g-y)); end
i=(a/g-b)/R; c=floor(numel(i)*h*f1+1e-6); if c<1, error('记录长度不到一个基波周期'); end
[S,H]=load_thd(i,h,f1,c); S.Irms=S.I1*sqrt(1+(S.THD30k/100)^2); S.h5=100*H(5)/H(1); S.h7=100*H(7)/H(1); S.cycles=c;
fprintf('%s：电流 %.3f A（有效值），THD %.2f%%（到 2 kHz），%.2f%%（到 30 kHz）；5 次 %.2f%%，7 次 %.2f%%；用了 %d 个周期\n',name,S.Irms,S.THD2k,S.THD30k,S.h5,S.h7,c);
k=max(1,round(1e-5/h)); i=i-mean(i); t=(0:numel(i)-1)'*h*1e3; figure('Color','w','Name',name); tiledlayout(2,1);
nexttile; q=movmean(i,k); plot(t(1:k:end),q(1:k:end)); grid on; xlabel('时间 (ms)'); ylabel('相电流 (A)'); title(name,'Interpreter','none');
nexttile; bar(2:25,100*H(2:25)/H(1)); grid on; xlabel('谐波次数'); ylabel('占基波 (%)');
end
function [x,h]=rd(n,d,c)
if nargin<3, c=1; end, f=sprintf('%s_CH%d.csv',n,c); if ~isfile(f), f=fullfile(d,f); end
z=fopen(f); fgetl(z); s=split(string(fgetl(z)),','); fclose(z); h=str2double(s(2)); M=readmatrix(f,'NumHeaderLines',12,'Delimiter',','); x=M(:,2);
end
