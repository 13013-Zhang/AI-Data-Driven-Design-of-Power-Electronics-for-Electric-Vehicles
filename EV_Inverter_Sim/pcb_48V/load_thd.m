function [S,H] = load_thd(x,h,f1,c,fc)
%LOAD_THD  由一相电流波形算 THD。[S,H] = load_thd(x,h,f1,c)：x 为电流，h 为采样间隔 (s)，f1 为基波 (Hz)，c 为取几个整周期。
% 只取 f1 的整数倍频率。三线制负载里没有零序电流，所以去掉零序谱线：在 k*fc + n*f1 中 n 是 3 的倍数的那些。
% 两个示波器通道相减后剩下的共模电压只出现在这些谱线上，去掉以后，通道增益差 1%% 到 3%% 几乎不影响结果。
% S.THD2k：到 2 kHz；S.THD30k：到 30.5 kHz；S.THD2k_all、S.THD30k_all：不去零序谱线。H(n) 为第 n 次的有效值。
if nargin<5, fc=10e3; end
n=round(c/f1/h); x=double(x(1:n)); X=abs(fft(x-mean(x)))/n*sqrt(2); N=round(30.5e3/f1); H=X(1+c*(1:N)'); o=(1:N)'; r=round(fc/f1); q=o-r*round(o/r); z=mod(q,3)==0; f=o*f1; u=o>1;
p=@(k) 100*norm(H(k))/H(1); S=struct('I1',H(1),'THD2k',p(u&~z&f<=2000),'THD30k',p(u&~z),'THD2k_all',p(u&f<=2000),'THD30k_all',p(u));
end
