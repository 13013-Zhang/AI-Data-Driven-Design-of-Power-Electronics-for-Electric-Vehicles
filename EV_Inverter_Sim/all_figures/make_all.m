function make_all()
%MAKE_ALL  重画本文件夹里的全部图。只读已有数据，不启动仿真；中英文各存一份，估计 20 到 30 分钟。
%   高压波形数据缺少时，先运行 hv_wave_run（约 7 分钟，会启动仿真）。
fig_48V; fig_3V; fig_scope; fig_hv_wave; fig_results; fprintf('全部画完，图片在 %s\n',fileparts(mfilename('fullpath')));
end
