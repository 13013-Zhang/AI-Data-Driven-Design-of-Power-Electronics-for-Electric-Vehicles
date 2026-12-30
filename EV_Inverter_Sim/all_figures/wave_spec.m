function [fr,z] = wave_spec(S,x)
%WAVE_SPEC  频谱，频率单位 kHz，幅值为占基波的百分比；取整数个基波周期，画到开关频率的 4.5 倍
n1=round(1/S.f1/S.Ts); n=floor(numel(x)/n1)*n1; X=abs(fft(x(1:n))); fr=(0:n-1)'/(n*S.Ts)/1e3; [~,b]=min(abs(fr-S.f1/1e3)); z=100*X/X(b); k=fr>0&fr<=4.5*S.C.fsw/1e3; fr=fr(k); z=z(k);
end
