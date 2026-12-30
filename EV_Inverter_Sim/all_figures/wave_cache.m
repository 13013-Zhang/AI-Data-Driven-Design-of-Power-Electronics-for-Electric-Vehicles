function z = wave_cache()
%WAVE_CACHE  把 Simulink 缓存临时改到系统临时文件夹，不影响正在打开的模型；z 清除时恢复原设置
fc=Simulink.fileGenControl('getConfig'); cc=fullfile(tempdir,'hv_wave_cache'); if ~isfolder(cc), mkdir(cc); end
Simulink.fileGenControl('set','CacheFolder',cc,'CodeGenFolder',cc); z=onCleanup(@() Simulink.fileGenControl('setConfig','config',fc));
end
